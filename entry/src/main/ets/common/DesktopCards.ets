import { preferences } from '@kit.ArkData';
import { formBindingData, formProvider } from '@kit.FormKit';
import { PackItem, StudentInfo } from '../model/AppModels';

export interface DesktopCardData {
  title: string;
  headline: string;
  detail: string;
  footer: string;
  accent: string;
  route: string;
}

interface CardRegistration { id: string; name: string }

export class DesktopCards {
  static readonly DATA_PREF: string = 'shuren_report_store';
  private static readonly REGISTRY_PREF: string = 'schoolmate_desktop_cards';

  static route(name: string): string {
    if (name === 'PackingCard') return 'pages/PackingListPage';
    if (name === 'TripCard') return 'pages/EditProfilePage';
    if (name === 'DocumentCard') return 'pages/OcrPrecheckPage';
    return 'pages/FlowTreePage';
  }

  static data(name: string, logged: boolean, studentJson: string, packJson: string, flowJson: string, ocr: string): DesktopCardData {
    const data: DesktopCardData = {
      title: '报到进度', headline: '0 / 8 项', detail: '点击查看报到步骤', footer: '树人智行 · 点击打开',
      accent: '#238D67', route: DesktopCards.route(name)
    };
    if (name === 'PackingCard') { data.title = '行李清单'; data.accent = '#238D67'; }
    if (name === 'TripCard') { data.title = '我的行程'; data.accent = '#234E7B'; }
    if (name === 'DocumentCard') { data.title = '证件准备'; data.accent = '#516BB5'; }
    if (!logged) {
      data.headline = '请先登录'; data.detail = '登录后查看你的报到信息'; return data;
    }
    try {
      const student = JSON.parse(studentJson) as StudentInfo;
      if (name === 'PackingCard') {
        const items = JSON.parse(packJson) as PackItem[];
        const remaining = items.filter((item: PackItem) => !item.checked);
        data.headline = items.length === 0 ? '尚未创建清单' : (remaining.length === 0 ? '行李已备齐' : `还差 ${remaining.length} 件`);
        data.detail = remaining.length > 0 ? remaining.slice(0, 3).map((item: PackItem) => item.name).join('、') : '点击查看或添加物品';
      } else if (name === 'TripCard') {
        data.headline = student.trainNo || '尚未登记车次';
        data.detail = `${student.station || '待填写站点'}\n${student.arriveTime || '待填写到达时间'}`;
      } else if (name === 'DocumentCard') {
        data.headline = ocr === 'passed' ? '材料信息一致' : '待核对材料';
        data.detail = '录取通知书 · 身份证\n点击查看材料准备情况';
      } else {
        const done = JSON.parse(flowJson) as string[];
        const milestones: string[] = ['register', 'info', 'ocr', 'bind', 'arrive', 'campus', 'materials', 'dorm'];
        const count = milestones.filter((id: string) => done.indexOf(id) >= 0 || (id === 'ocr' && ocr === 'passed')).length;
        data.headline = `${count} / 8 项已完成`;
        data.detail = count === 8 ? '报到步骤全部完成' : '办完一步，点击确认完成';
      }
    } catch (e) {
      data.headline = '等待更新'; data.detail = '点击打开应用查看';
    }
    return data;
  }

  static current(name: string): DesktopCardData {
    return DesktopCards.data(name, AppStorage.get<boolean>('loggedIn') ?? false,
      AppStorage.get<string>('studentJson') ?? '{}', AppStorage.get<string>('packJson') ?? '[]',
      AppStorage.get<string>('flowDoneJson') ?? '[]', AppStorage.get<string>('ocrState') ?? 'none');
  }

  private static registry(context: Context): preferences.Preferences {
    preferences.removePreferencesFromCacheSync(context, DesktopCards.REGISTRY_PREF);
    return preferences.getPreferencesSync(context, { name: DesktopCards.REGISTRY_PREF });
  }

  static register(context: Context, id: string, name: string): void {
    if (!id || id === '0') return;
    const pref = DesktopCards.registry(context);
    let entries: CardRegistration[] = [];
    try { entries = JSON.parse(pref.getSync('cards', '[]') as string) as CardRegistration[]; } catch (e) {}
    entries = entries.filter((entry: CardRegistration) => entry.id !== id);
    entries.push({ id: id, name: name });
    pref.putSync('cards', JSON.stringify(entries));
    pref.flushSync();
  }

  static remove(context: Context, id: string): void {
    const pref = DesktopCards.registry(context);
    let entries: CardRegistration[] = [];
    try { entries = JSON.parse(pref.getSync('cards', '[]') as string) as CardRegistration[]; } catch (e) {}
    pref.putSync('cards', JSON.stringify(entries.filter((entry: CardRegistration) => entry.id !== id)));
    pref.flushSync();
  }

  static read(context: Context, name: string): DesktopCardData {
    preferences.removePreferencesFromCacheSync(context, DesktopCards.DATA_PREF);
    const pref = preferences.getPreferencesSync(context, { name: DesktopCards.DATA_PREF });
    return DesktopCards.data(name, pref.getSync('loggedIn', false) as boolean,
      pref.getSync('studentJson', '{}') as string, pref.getSync('packJson', '[]') as string,
      pref.getSync('flowDoneJson', '[]') as string, pref.getSync('ocrState', 'none') as string);
  }

  static async refresh(context: Context): Promise<void> {
    const pref = DesktopCards.registry(context);
    const entries = JSON.parse(pref.getSync('cards', '[]') as string) as CardRegistration[];
    for (const entry of entries) {
      try {
        await formProvider.updateForm(entry.id, formBindingData.createFormBindingData(DesktopCards.current(entry.name)));
      } catch (e) { /* 系统可能已删除临时预览卡片，由生命周期回调清理。 */ }
    }
  }
}
