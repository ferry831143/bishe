import { Want } from '@kit.AbilityKit';
import { router } from '@kit.ArkUI';

export class CardNavigation {
  static receive(want: Want): void {
    let route = want.parameters?.['cardRoute'];
    const params = want.parameters?.['params'];
    if (typeof params === 'string') {
      try {
        const parsed = JSON.parse(params) as Record<string, string>;
        route = parsed['cardRoute'];
      } catch (e) { return; }
    }
    const allowed: string[] = ['pages/PackingListPage', 'pages/EditProfilePage', 'pages/OcrPrecheckPage', 'pages/FlowTreePage'];
    if (typeof route === 'string' && allowed.indexOf(route) >= 0) AppStorage.setOrCreate<string>('pendingCardRoute', route);
  }

  static async openPending(): Promise<void> {
    const route = AppStorage.get<string>('pendingCardRoute') ?? '';
    if (!route || !(AppStorage.get<boolean>('loggedIn') ?? false)) return;
    await router.pushUrl({ url: route });
    AppStorage.setOrCreate<string>('pendingCardRoute', '');
  }
}
