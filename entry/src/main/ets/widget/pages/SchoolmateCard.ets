import { CardContent } from '../CardContent';

@Entry
@Component
struct SchoolmateCard {
  @LocalStorageProp('title') title: string = '树人智行';
  @LocalStorageProp('headline') headline: string = '请先登录';
  @LocalStorageProp('detail') detail: string = '登录后查看你的报到信息';
  @LocalStorageProp('footer') footer: string = '树人智行 · 点击打开';
  @LocalStorageProp('accent') accent: string = '#238D67';
  @LocalStorageProp('route') route: string = 'pages/PackingListPage';

  build() {
    Column() {
    CardContent({ title: this.title, headline: this.headline, detail: this.detail, footer: this.footer, accent: this.accent })
      .onClick(() => {
        postCardAction(this, { action: 'router', abilityName: 'EntryAbility', params: { cardRoute: this.route } });
      })
    }.width('100%').height('100%')
  }
}
