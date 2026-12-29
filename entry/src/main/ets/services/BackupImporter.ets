import { common } from '@kit.AbilityKit';
import { fileIo } from '@kit.CoreFileKit';
import { util } from '@kit.ArkTS';
import { defaultAccount, OtpAccount, OtpType } from '../model/OtpAccount';
import { ImportResult, OtpAccountStore } from './OtpAccountStore';
import { decryptBackup, BackupFile } from '../utils/BackupCrypto';

interface BackupAccount {
  name: string;
  note: string;
  type: string;
  period: number;
  digits: number;
  algorithm: string;
  counter: number;
  iconKey: string;
  secret: string;
}

interface BackupPlain {
  accounts: BackupAccount[];
}

export async function importBackup(ctx: common.UIAbilityContext, uri: string, password: string): Promise<ImportResult> {
  let text = '';
  let f: fileIo.File | undefined;
  try {
    f = await fileIo.open(uri, fileIo.OpenMode.READ_ONLY);
    const size: number = (await fileIo.stat(f.fd)).size;
    const buf = new ArrayBuffer(size);
    await fileIo.read(f.fd, buf);
    text = util.TextDecoder.create('utf-8').decodeToString(new Uint8Array(buf));
  } catch (e) {
    console.error('[BackupImporter.read]', e);
    throw e as Error;
  } finally {
    if (f) {
      try {
        await fileIo.close(f);
      } catch (_e) {
        // 关闭失败忽略
      }
    }
  }
  const file: BackupFile = JSON.parse(text) as BackupFile;
  const plainText = await decryptBackup(password, file);
  const plain: BackupPlain = JSON.parse(plainText) as BackupPlain;

  const accounts: OtpAccount[] = [];
  for (const a of plain.accounts) {
    if (!a.secret) {
      continue;
    }
    const acct = defaultAccount();
    acct.name = a.name || '';
    acct.note = a.note || '';
    acct.type = a.type === 'hotp' ? OtpType.HOTP : OtpType.TOTP;
    acct.period = a.period || 30;
    acct.digits = a.digits || 6;
    acct.algorithm = (a.algorithm === 'SHA256' || a.algorithm === 'SHA512') ? a.algorithm : 'SHA1';
    acct.counter = a.counter || 0;
    acct.iconKey = a.iconKey || '';
    acct.secret = a.secret;
    accounts.push(acct);
  }
  return OtpAccountStore.insertNew(ctx, accounts);
}
