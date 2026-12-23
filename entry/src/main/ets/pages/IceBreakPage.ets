// 社交破冰：本机多账号真人双向确认匹配。
import { router, promptAction } from '@kit.ArkUI';
import { C } from '../common/Theme';
import { SvgIcon } from '../common/Icons';
import { MatchInboxItem, MatchService } from '../common/MatchService';
import { StudentAvatar } from '../common/Visuals';

@Entry
@Component
struct IceBreakPage {
  @State submitting: boolean = false;
  @State statusText: string = '';
  @State candidates: MatchInboxItem[] = [];
  @StorageLink('localMatchesJson') @Watch('refreshCandidates') matchesJson: string = '[]';

  aboutToAppear(): void {
    this.refreshCandidates();
  }

  private async refreshCandidates(): Promise<void> {
    const items = await MatchService.inbox();
    this.candidates = items.filter((item: MatchInboxItem) => item.status === 'discovered');
  }

  private addFriend(item: MatchInboxItem): void {
    try {
      MatchService.requestFriend(item.id);
      this.statusText = '好友申请已发送，对方同意后即可聊天';
      this.refreshCandidates();
    } catch (e) {
      promptAction.showToast({ message: (e as Error).message });
    }
  }

  private async submitMatch(): Promise<void> {
    if (this.submitting) return;
    this.submitting = true;
    this.statusText = '正在从已注册用户中随机匹配…';
    try {
      this.statusText = await MatchService.createRequest();
      await this.refreshCandidates();
    } catch (e) {
      this.statusText = (e as Error).message;
    } finally {
      this.submitting = false;
    }
  }

  build() {
    Column() {
      Row() {
        SvgIcon({ name: 'back', iconSize: 24, color: C.TEXT, strokeWidth: 2 })
          .onClick(() => { router.back(); }).margin({ right: 12 })
        Text('社交破冰 · 盲盒匹配').fontSize(19).fontWeight(FontWeight.Bold).fontColor(C.TEXT)
        Blank()
        SvgIcon({ name: 'shield', iconSize: 21, color: C.TEXT_SUB, strokeWidth: 1.8 })
      }.width('100%').padding({ left: 16, right: 16, top: 14, bottom: 10 })

      Scroll() {
        Column({ space: 16 }) {
          if (this.statusText.length > 0) {
            Text(this.statusText).fontSize(13).fontColor(C.TEXT).lineHeight(20).width('100%')
              .padding(14).backgroundColor('#EEF7F2').borderRadius(12)
          }

          ForEach(this.candidates, (item: MatchInboxItem) => {
            Column({ space: 12 }) {
              Row({ space: 12 }) {
                StudentAvatar({ name: item.nickname, avatarSize: 56 })
                Column({ space: 5 }) {
                  Text(item.nickname).fontSize(17).fontWeight(FontWeight.Bold).fontColor(C.TEXT)
                  Text(`${item.major || '专业未填写'} · ${item.hometown || '生源地未填写'}`)
                    .fontSize(12).fontColor(C.TEXT_SUB)
                }.alignItems(HorizontalAlign.Start).layoutWeight(1)
              }.width('100%')
              Button('添加好友').width('100%').height(42).backgroundColor(C.PRIMARY)
                .onClick(() => { this.addFriend(item); })
            }.width('100%').padding(16).backgroundColor(C.CARD).borderRadius(16)
          }, (item: MatchInboxItem) => item.id)

          Button(this.submitting ? '正在抽取…' : '随机抽一位同学')
            .width('100%').height(48).fontSize(16)
            .backgroundColor(C.PRIMARY)
            .onClick(() => { this.submitMatch(); })
          Button('查看匹配通知').width('100%').height(46).fontSize(15)
            .backgroundColor('#E6F3EC').fontColor(C.PRIMARY_DARK)
            .onClick(() => { router.pushUrl({ url: 'pages/MessageCenterPage' }); })
        }.width('100%').padding({ left: 14, right: 14, top: 8, bottom: 24 })
      }.layoutWeight(1).scrollable(ScrollDirection.Vertical)
    }.width('100%').height('100%').backgroundColor(C.BG)
  }
}
