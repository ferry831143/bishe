import { Want } from '@kit.AbilityKit';
import { FormExtensionAbility, formBindingData, formProvider } from '@kit.FormKit';
import { DesktopCards } from '../common/DesktopCards';
import { preferences } from '@kit.ArkData';

export default class EntryFormAbility extends FormExtensionAbility {
  onAddForm(want: Want): formBindingData.FormBindingData {
    const id = String(want.parameters?.['ohos.extra.param.key.form_identity'] ?? '');
    const name = String(want.parameters?.['ohos.extra.param.key.form_name'] ?? 'PackingCard');
    DesktopCards.register(this.context, id, name);
    return formBindingData.createFormBindingData(DesktopCards.read(this.context, name));
  }

  onUpdateForm(formId: string): void {
    preferences.removePreferencesFromCacheSync(this.context, 'schoolmate_desktop_cards');
    const pref = preferences.getPreferencesSync(this.context, { name: 'schoolmate_desktop_cards' });
    const entries = JSON.parse(pref.getSync('cards', '[]') as string) as Record<string, string>[];
    const card = entries.find((entry: Record<string, string>) => entry['id'] === formId);
    if (card === undefined) return;
    formProvider.updateForm(formId,
      formBindingData.createFormBindingData(DesktopCards.read(this.context, card['name']))).catch(() => {});
  }

  onRemoveForm(formId: string): void {
    DesktopCards.remove(this.context, formId);
  }
}
