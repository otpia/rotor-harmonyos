import { OtpAccount, OtpType } from '../model/OtpAccount';
import { base32Normalize, isValidBase32 } from '../utils/Base32';

// HOTP 的计数值随使用变化，周期只参与 TOTP 的计算
export function accountKey(a: OtpAccount): string {
  const secret = base32Normalize(a.secret);
  if (!isValidBase32(secret)) {
    return '';
  }
  const period = a.type === OtpType.TOTP ? a.period : 0;
  return `${secret}:${a.type}:${a.algorithm}:${a.digits}:${period}`;
}

export function hasDuplicate(accounts: OtpAccount[], candidate: OtpAccount): boolean {
  const key = accountKey(candidate);
  return key.length > 0 && accounts.some((a: OtpAccount) => a.id !== candidate.id && accountKey(a) === key);
}

export interface DuplicateGroup {
  local: OtpAccount;
  keep: OtpAccount;
  remove: string[];
  counter: number;
}

// 本机先入库的账号提供显示信息，各设备按相同的创建时间和主键顺序保留同一行
export function duplicateGroups(accounts: OtpAccount[]): DuplicateGroup[] {
  const groups = new Map<string, DuplicateGroup>();
  const duplicates: DuplicateGroup[] = [];
  for (const a of accounts) {
    const key = accountKey(a);
    if (!key || !a.id) {
      continue;
    }
    const group = groups.get(key);
    if (!group) {
      groups.set(key, { local: a, keep: a, remove: [], counter: a.counter });
      continue;
    }
    if (group.remove.length === 0) {
      duplicates.push(group);
    }
    const keep = group.keep;
    if (a.createdAt < keep.createdAt || (a.createdAt === keep.createdAt && a.id < keep.id)) {
      group.remove.push(keep.id);
      group.keep = a;
    } else {
      group.remove.push(a.id);
    }
    if (a.type === OtpType.HOTP) {
      group.counter = Math.max(group.counter, a.counter);
    }
  }
  return duplicates;
}
