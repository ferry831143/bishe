import { LocalAccount, StudentInfo } from '../model/AppModels';
import { Store } from './Store';

interface LocalMatchRecord {
  id: string;
  fromId: string;
  toId: string;
  status: string;
  createdAt: string;
}

export interface MatchInboxItem {
  id: string;
  direction: string;
  status: string;
  nickname: string;
  createdAt: string;
  major: string;
  hometown: string;
}

export interface DirectMessage {
  id: string;
  matchId: string;
  fromId: string;
  toId: string;
  text: string;
  createdAt: string;
}

export class MatchService {
  private static records(): LocalMatchRecord[] {
    try {
      return JSON.parse(AppStorage.get<string>(Store.K_MATCHES) ?? '[]') as LocalMatchRecord[];
    } catch (e) {
      return [];
    }
  }

  private static saveRecords(records: LocalMatchRecord[]): void {
    Store.saveStr(Store.K_MATCHES, JSON.stringify(records));
  }

  private static current(): StudentInfo {
    return Store.student();
  }

  private static nickname(st: StudentInfo): string {
    if (!st.name) return '匿名同学';
    if (/^99005\d{2}$/.test(st.studentId) && st.name.startsWith('测试同学')) return st.name;
    return `${st.name.substring(0, 1)}同学`;
  }

  static async createRequest(): Promise<string> {
    const me = MatchService.current();
    if (!me.studentId) throw new Error('请先登录');
    Store.ensureCurrentAccount();
    const accounts = Store.accounts();
    const records = MatchService.records().filter((r: LocalMatchRecord) => !(r.fromId === me.studentId && r.status === 'discovered'));
    const candidates: LocalAccount[] = [];
    for (const account of accounts) {
      if (account.student.studentId && account.student.studentId !== me.studentId) {
        const related = records.some((r: LocalMatchRecord) =>
          r.status !== 'rejected' && ((r.fromId === me.studentId && r.toId === account.student.studentId) ||
          (r.toId === me.studentId && r.fromId === account.student.studentId)));
        if (!related) candidates.push(account);
      }
    }
    if (candidates.length === 0) {
      throw new Error('暂无可抽取的其他注册用户');
    }
    const target = candidates[Math.floor(Math.random() * candidates.length)].student;
    records.push({
      id: `${Date.now()}_${me.studentId}_${target.studentId}`,
      fromId: me.studentId,
      toId: target.studentId,
      status: 'discovered',
      createdAt: new Date().toLocaleString()
    } as LocalMatchRecord);
    MatchService.saveRecords(records);
    return `已找到${MatchService.nickname(target)}，查看资料后可添加好友`;
  }

  static requestFriend(id: string): void {
    const me = MatchService.current();
    const records = MatchService.records();
    const index = records.findIndex((r: LocalMatchRecord) => r.id === id && r.fromId === me.studentId && r.status === 'discovered');
    if (index < 0) throw new Error('该申请已处理，请刷新');
    records[index].status = 'pending';
    MatchService.saveRecords(records);
  }

  static async inbox(): Promise<MatchInboxItem[]> {
    const me = MatchService.current();
    const accounts = Store.accounts();
    const result: MatchInboxItem[] = [];
    for (const record of MatchService.records()) {
      if (record.fromId !== me.studentId && record.toId !== me.studentId) continue;
      if (record.status === 'discovered' && record.toId === me.studentId) continue;
      const otherId = record.fromId === me.studentId ? record.toId : record.fromId;
      const account = accounts.find((a: LocalAccount) => a.student.studentId === otherId);
      result.push({
        id: record.id,
        direction: record.toId === me.studentId ? 'incoming' : 'outgoing',
        status: record.status,
        nickname: account === undefined ? '已注销用户' : MatchService.nickname(account.student),
        createdAt: record.createdAt,
        major: account === undefined ? '' : account.student.major,
        hometown: account === undefined ? '' : account.student.hometown
      } as MatchInboxItem);
    }
    return result.reverse();
  }

  static async decide(id: string, accept: boolean): Promise<string> {
    const me = MatchService.current();
    const records = MatchService.records();
    const index = records.findIndex((r: LocalMatchRecord) => r.id === id && r.toId === me.studentId && r.status === 'pending');
    if (index < 0) throw new Error('申请不存在或无权处理');
    records[index].status = accept ? 'accepted' : 'rejected';
    MatchService.saveRecords(records);
    return accept ? '已成为好友，现在可以聊天' : '已拒绝好友申请';
  }

  static messages(matchId: string): DirectMessage[] {
    const me = MatchService.current();
    if (!MatchService.records().some((r: LocalMatchRecord) => r.id === matchId && r.status === 'accepted' &&
      (r.fromId === me.studentId || r.toId === me.studentId))) return [];
    try {
      const all = JSON.parse(AppStorage.get<string>(Store.K_DIRECT_MESSAGES) ?? '[]') as DirectMessage[];
      return all.filter((m: DirectMessage) => m.matchId === matchId);
    } catch (e) {
      return [];
    }
  }

  static sendMessage(matchId: string, text: string): void {
    const me = MatchService.current();
    const records = MatchService.records();
    const match = records.find((r: LocalMatchRecord) => r.id === matchId && r.status === 'accepted' &&
      (r.fromId === me.studentId || r.toId === me.studentId));
    if (match === undefined) throw new Error('尚未匹配成功');
    let all: DirectMessage[] = [];
    try {
      all = JSON.parse(AppStorage.get<string>(Store.K_DIRECT_MESSAGES) ?? '[]') as DirectMessage[];
    } catch (e) {
      all = [];
    }
    all.push({
      id: `${Date.now()}_${all.length}`,
      matchId: matchId,
      fromId: me.studentId,
      toId: match.fromId === me.studentId ? match.toId : match.fromId,
      text: text,
      createdAt: new Date().toLocaleString()
    } as DirectMessage);
    Store.saveStr(Store.K_DIRECT_MESSAGES, JSON.stringify(all));
  }
}
