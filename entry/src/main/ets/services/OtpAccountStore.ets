import { relationalStore } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { asset } from '@kit.AssetStoreKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { util } from '@kit.ArkTS';
import { OtpAccount, OtpType, defaultAccount } from '../model/OtpAccount';
import { base32Normalize } from '../utils/Base32';
import { accountKey, duplicateGroups, hasDuplicate } from './AccountDedup';

// AGC 云空间的数据类型名必须与表名一致，只允许字母和数字且以字母开头
export const ACCOUNT_TABLE = 'OtpAccount';

// 端云同步表的列不能带 NOT NULL，且只能新增不能修改删除
const CREATE_SQL = `CREATE TABLE IF NOT EXISTS ${ACCOUNT_TABLE} (
  id TEXT PRIMARY KEY,
  name TEXT DEFAULT '',
  note TEXT DEFAULT '',
  type TEXT DEFAULT 'totp',
  period INTEGER DEFAULT 30,
  digits INTEGER DEFAULT 6,
  algorithm TEXT DEFAULT 'SHA1',
  counter INTEGER DEFAULT 0,
  iconKey TEXT DEFAULT '',
  orderIndex INTEGER DEFAULT 0,
  createdAt INTEGER DEFAULT 0,
  updatedAt INTEGER DEFAULT 0,
  secret TEXT
)`;

// 结构版本：3 为账号表已是端云同步结构、密钥全部在 secret 列、加密字段不存空串
const VERSION_CURRENT = 3;
// AGC 上设为 Encrypted String 的列；云空间加密空串会失败并导致整条记录上传失败，空值一律存 NULL
const ENCRYPTED_COLUMNS: string[] = ['name', 'note', 'secret'];
// 旧账号表：列带 NOT NULL 约束，密钥在 Asset Kit
const LEGACY_TABLE = 'otp_account';
const LEGACY_COLUMNS = 'id, name, note, type, period, digits, algorithm, counter, iconKey, orderIndex, createdAt, updatedAt';
const LEGACY_ALIAS_PREFIX = 'otp_secret_';

const CONFIG: relationalStore.StoreConfig = {
  name: 'rotor.db',
  securityLevel: relationalStore.SecurityLevel.S3
};

let storePromise: Promise<relationalStore.RdbStore> | null = null;

function utf8(s: string): Uint8Array {
  return new util.TextEncoder('utf-8').encodeInto(s);
}

function legacyQuery(id: string): asset.AssetMap {
  const q: asset.AssetMap = new Map();
  q.set(asset.Tag.ALIAS, utf8(LEGACY_ALIAS_PREFIX + id));
  return q;
}

// 读 Asset Kit 中的旧密钥，不存在返回空串，其他错误抛出
async function readLegacySecret(id: string): Promise<string> {
  try {
    const q = legacyQuery(id);
    q.set(asset.Tag.RETURN_TYPE, asset.ReturnType.ALL);
    const arr = await asset.query(q);
    if (arr.length === 0) {
      return '';
    }
    const sec = arr[0].get(asset.Tag.SECRET) as Uint8Array;
    return util.TextDecoder.create('utf-8').decodeToString(sec);
  } catch (e) {
    if ((e as BusinessError).code === asset.ErrorCode.NOT_FOUND) {
      return '';
    }
    throw new Error(String(e));
  }
}

async function removeLegacySecret(id: string): Promise<void> {
  try {
    await asset.remove(legacyQuery(id));
  } catch (e) {
    if ((e as BusinessError).code !== asset.ErrorCode.NOT_FOUND) {
      console.error('[OtpAccountStore.removeLegacySecret]', JSON.stringify(e));
    }
  }
}

async function tableExists(s: relationalStore.RdbStore, name: string): Promise<boolean> {
  try {
    const rs = await s.querySql('SELECT name FROM sqlite_master WHERE type = ? AND name = ?', ['table', name]);
    const found = rs.goToFirstRow();
    rs.close();
    return found;
  } catch (e) {
    throw new Error(String(e));
  }
}

async function hasColumn(s: relationalStore.RdbStore, table: string, column: string): Promise<boolean> {
  try {
    const rs = await s.querySql(`SELECT name FROM pragma_table_info('${table}') WHERE name = ?`, [column]);
    const found = rs.goToFirstRow();
    rs.close();
    return found;
  } catch (e) {
    throw new Error(String(e));
  }
}

// 在一个事务内建新表、搬入旧表数据并删除旧表，失败整体回滚；旧表已有 secret 列时一并搬入
async function moveLegacyTable(s: relationalStore.RdbStore): Promise<void> {
  const columns = (await hasColumn(s, LEGACY_TABLE, 'secret')) ? `${LEGACY_COLUMNS}, secret` : LEGACY_COLUMNS;
  let tx: relationalStore.Transaction | null = null;
  try {
    tx = await s.createTransaction();
    await tx.execute(CREATE_SQL);
    await tx.execute(`INSERT INTO ${ACCOUNT_TABLE} (${columns}) SELECT ${columns} FROM ${LEGACY_TABLE}`);
    await tx.execute(`DROP TABLE ${LEGACY_TABLE}`);
    await tx.commit();
  } catch (e) {
    if (tx !== null) {
      try {
        await tx.rollback();
      } catch (re) {
        console.error('[OtpAccountStore.moveLegacyTable] rollback', JSON.stringify(re));
      }
    }
    throw new Error(String(e));
  }
}

// 把 Asset Kit 中的密钥逐行写入 secret 列，写入成功才删除原条目；全部处理无异常时返回 true
async function migrateSecrets(s: relationalStore.RdbStore): Promise<boolean> {
  const ids: string[] = [];
  try {
    const rs = await s.querySql(`SELECT id FROM ${ACCOUNT_TABLE} WHERE secret IS NULL OR secret = ''`);
    while (rs.goToNextRow()) {
      ids.push(rs.getString(0));
    }
    rs.close();
  } catch (e) {
    console.error('[OtpAccountStore.migrateSecrets] list', JSON.stringify(e));
    return false;
  }
  let ok = true;
  let moved = 0;
  for (const id of ids) {
    try {
      const sec = await readLegacySecret(id);
      if (sec.length === 0) {
        continue;
      }
      const pred = new relationalStore.RdbPredicates(ACCOUNT_TABLE);
      pred.equalTo('id', id);
      const bucket: relationalStore.ValuesBucket = { 'secret': sec };
      const n = await s.update(bucket, pred);
      if (n === 1) {
        await removeLegacySecret(id);
        moved += 1;
      } else {
        ok = false;
      }
    } catch (e) {
      console.error('[OtpAccountStore.migrateSecrets]', id, JSON.stringify(e));
      ok = false;
    }
  }
  console.info(`[OtpAccountStore.migrateSecrets] moved ${moved} of ${ids.length}, ok=${ok}`);
  return ok;
}

async function clearEmptyEncrypted(s: relationalStore.RdbStore): Promise<void> {
  try {
    for (const col of ENCRYPTED_COLUMNS) {
      await s.executeSql(`UPDATE ${ACCOUNT_TABLE} SET ${col} = NULL WHERE ${col} = ''`);
    }
  } catch (e) {
    throw new Error(String(e));
  }
}

// 按表的实际状态迁移：没有新表时从旧表搬数据或新建，再把 Asset Kit 中的密钥补进 secret 列、加密字段的空串改为 NULL，全部完成才记版本
async function migrate(s: relationalStore.RdbStore): Promise<void> {
  try {
    const hasTable = await tableExists(s, ACCOUNT_TABLE);
    if (hasTable && s.version >= VERSION_CURRENT) {
      return;
    }
    if (!hasTable) {
      if (await tableExists(s, LEGACY_TABLE)) {
        await moveLegacyTable(s);
        console.info('[OtpAccountStore.migrate] legacy table moved');
      } else {
        await s.executeSql(CREATE_SQL);
      }
    }
    if (await migrateSecrets(s)) {
      await clearEmptyEncrypted(s);
      s.version = VERSION_CURRENT;
      console.info(`[OtpAccountStore.migrate] version -> ${VERSION_CURRENT}`);
    }
  } catch (e) {
    console.error('[OtpAccountStore.migrate]', JSON.stringify(e));
  }
}

async function openStore(ctx: common.Context): Promise<relationalStore.RdbStore> {
  try {
    return await relationalStore.getRdbStore(ctx, CONFIG);
  } catch (e) {
    console.error('[OtpAccountStore.openStore]', JSON.stringify(e));
    throw new Error(String(e));
  }
}

async function initStore(ctx: common.Context): Promise<relationalStore.RdbStore> {
  const s = await openStore(ctx);
  await migrate(s);
  return s;
}

function getStore(ctx: common.Context): Promise<relationalStore.RdbStore> {
  if (storePromise === null) {
    storePromise = initStore(ctx);
  }
  return storePromise;
}

function colString(rs: relationalStore.ResultSet, name: string, def: string): string {
  try {
    const i = rs.getColumnIndex(name);
    return i < 0 || rs.isColumnNull(i) ? def : rs.getString(i);
  } catch (e) {
    console.error('[OtpAccountStore.colString]', name, JSON.stringify(e));
    return def;
  }
}

function colNumber(rs: relationalStore.ResultSet, name: string, def: number): number {
  try {
    const i = rs.getColumnIndex(name);
    return i < 0 || rs.isColumnNull(i) ? def : rs.getLong(i);
  } catch (e) {
    console.error('[OtpAccountStore.colNumber]', name, JSON.stringify(e));
    return def;
  }
}

// 云端同步下来的行可能有空列，逐列按默认值兜底
function rowToAccount(rs: relationalStore.ResultSet): OtpAccount {
  const a = defaultAccount();
  a.id = colString(rs, 'id', '');
  a.name = colString(rs, 'name', '');
  a.note = colString(rs, 'note', '');
  a.type = colString(rs, 'type', 'totp') === 'hotp' ? OtpType.HOTP : OtpType.TOTP;
  a.period = colNumber(rs, 'period', 30);
  a.digits = colNumber(rs, 'digits', 6);
  const algo = colString(rs, 'algorithm', 'SHA1');
  a.algorithm = (algo === 'SHA256' || algo === 'SHA512') ? algo : 'SHA1';
  a.counter = colNumber(rs, 'counter', 0);
  a.iconKey = colString(rs, 'iconKey', '');
  a.orderIndex = colNumber(rs, 'orderIndex', 0);
  a.createdAt = colNumber(rs, 'createdAt', 0);
  a.updatedAt = colNumber(rs, 'updatedAt', 0);
  a.secret = colString(rs, 'secret', '');
  return a;
}

function nullIfEmpty(v: string): string | null {
  return v.length > 0 ? v : null;
}

// 加密列的空值写 NULL，读取时由 colString 还原为空串
function toBucket(a: OtpAccount): relationalStore.ValuesBucket {
  return {
    'id': a.id, 'name': nullIfEmpty(a.name), 'note': nullIfEmpty(a.note), 'type': a.type,
    'period': a.period, 'digits': a.digits, 'algorithm': a.algorithm,
    'counter': a.counter, 'iconKey': a.iconKey, 'orderIndex': a.orderIndex,
    'createdAt': a.createdAt, 'updatedAt': a.updatedAt, 'secret': nullIfEmpty(a.secret)
  };
}

function byId(id: string): relationalStore.RdbPredicates {
  return new relationalStore.RdbPredicates(ACCOUNT_TABLE).equalTo('id', id);
}

function readAccounts(rs: relationalStore.ResultSet): OtpAccount[] {
  try {
    const out: OtpAccount[] = [];
    while (rs.goToNextRow()) {
      out.push(rowToAccount(rs));
    }
    return out;
  } catch (e) {
    throw new Error(String(e));
  } finally {
    try {
      rs.close();
    } catch (e) {
      console.error('[OtpAccountStore.readAccounts] close', e);
    }
  }
}

// 在同一写事务内查重和写入，按本机入库顺序区分已有记录与云端新记录
async function writeAccounts<T>(store: relationalStore.RdbStore,
  write: (tx: relationalStore.Transaction, accounts: OtpAccount[]) => Promise<T>): Promise<T> {
  let tx: relationalStore.Transaction | null = null;
  try {
    tx = await store.createTransaction({ transactionType: relationalStore.TransactionType.IMMEDIATE });
    const accounts = readAccounts(await tx.querySql(`SELECT * FROM ${ACCOUNT_TABLE} ORDER BY rowid`));
    const result = await write(tx, accounts);
    await tx.commit();
    return result;
  } catch (e) {
    if (tx !== null) {
      try {
        await tx.rollback();
      } catch (re) {
        console.error('[OtpAccountStore.writeAccounts] rollback', JSON.stringify(re));
      }
    }
    throw new Error(String(e));
  }
}

export class ImportResult {
  imported: number = 0;
  duplicates: number = 0;
}

export class OtpAccountStore {
  // 迁移完成后的数据库实例，端云同步与本类共用
  static store(ctx: common.Context): Promise<relationalStore.RdbStore> {
    return getStore(ctx);
  }

  static async insertNew(ctx: common.Context, candidates: OtpAccount[]): Promise<ImportResult> {
    return writeAccounts(await getStore(ctx), async (tx: relationalStore.Transaction, accounts: OtpAccount[]) => {
      const keys = new Set<string>();
      let order = 0;
      for (const a of accounts) {
        keys.add(accountKey(a));
        order = Math.max(order, a.orderIndex);
      }
      const result = new ImportResult();
      const pending = new Map<string, OtpAccount>();
      for (const a of candidates) {
        const key = accountKey(a);
        if (!key) {
          continue;
        }
        const first = pending.get(key);
        if (keys.has(key) || first) {
          if (first && first.type === OtpType.HOTP) {
            first.counter = Math.max(first.counter, a.counter);
          }
          result.duplicates++;
          continue;
        }
        pending.set(key, a);
      }
      for (const a of pending.values()) {
        a.id = util.generateRandomUUID(false);
        a.secret = base32Normalize(a.secret);
        a.orderIndex = ++order;
        a.createdAt = Date.now();
        a.updatedAt = a.createdAt;
        if (await tx.insert(ACCOUNT_TABLE, toBucket(a)) < 0) {
          throw new Error('Insert failed');
        }
        result.imported++;
      }
      return result;
    });
  }

  static async edit(ctx: common.Context, account: OtpAccount): Promise<boolean> {
    return writeAccounts(await getStore(ctx),
      async (tx: relationalStore.Transaction, accounts: OtpAccount[]) => {
        if (hasDuplicate(accounts, account)) {
          return false;
        }
        account.updatedAt = Date.now();
        if (await tx.update(toBucket(account), byId(account.id)) !== 1) {
          throw new Error('Account no longer exists');
        }
        return true;
      });
  }

  static async deduplicate(store: relationalStore.RdbStore, confirmed?: Set<string>): Promise<number> {
    return writeAccounts(store, async (tx: relationalStore.Transaction, accounts: OtpAccount[]) => {
      let count = 0;
      for (const group of duplicateGroups(accounts)) {
        if (confirmed && group.remove.some((id: string) => !confirmed.has(id))) {
          continue;
        }
        const keep = group.keep;
        const local = group.local;
        if (keep.id !== local.id || keep.counter !== group.counter) {
          const changes: relationalStore.ValuesBucket = {
            'name': nullIfEmpty(local.name), 'note': nullIfEmpty(local.note), 'iconKey': local.iconKey,
            'orderIndex': local.orderIndex, 'counter': group.counter, 'updatedAt': Date.now()
          };
          if (await tx.update(changes, byId(keep.id)) !== 1) {
            throw new Error('Merge failed');
          }
        }
        for (const id of group.remove) {
          if (await tx.delete(byId(id)) !== 1) {
            throw new Error('Duplicate removal failed');
          }
          count++;
        }
      }
      return count;
    });
  }

  static async updateOrder(ctx: common.Context, a: OtpAccount): Promise<void> {
    try {
      const s = await getStore(ctx);
      await s.update({ 'orderIndex': a.orderIndex, 'updatedAt': a.updatedAt }, byId(a.id));
    } catch (e) {
      throw new Error(String(e));
    }
  }

  static async updateCounter(ctx: common.Context, a: OtpAccount): Promise<void> {
    try {
      const s = await getStore(ctx);
      await s.update({ 'counter': a.counter, 'updatedAt': a.updatedAt }, byId(a.id));
    } catch (e) {
      throw new Error(String(e));
    }
  }

  static async delete(ctx: common.Context, id: string): Promise<void> {
    try {
      const s = await getStore(ctx);
      await s.delete(byId(id));
    } catch (e) {
      console.error('[OtpAccountStore.delete]', e);
    }
  }

  static async listAll(ctx: common.Context): Promise<OtpAccount[]> {
    try {
      const s = await getStore(ctx);
      return readAccounts(await s.querySql(`SELECT * FROM ${ACCOUNT_TABLE} ORDER BY orderIndex, rowid`));
    } catch (e) {
      throw new Error(String(e));
    }
  }
}
