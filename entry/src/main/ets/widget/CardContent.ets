@Component
export struct CardContent {
  @Prop title: string = '行李清单';
  @Prop headline: string = '请先登录';
  @Prop detail: string = '点击查看你的报到信息';
  @Prop footer: string = '树人智行 · 点击打开';
  @Prop accent: string = '#238D67';

  build() {
    Column({ space: 8 }) {
      Row({ space: 7 }) {
        Circle().width(8).height(8).fill(this.accent)
        Text(this.title).fontSize(14).fontWeight(FontWeight.Medium).fontColor('#354450').maxLines(1)
      }.width('100%')
      Text(this.headline).fontSize(22).fontWeight(FontWeight.Bold).fontColor(this.accent)
        .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')
      Text(this.detail).fontSize(12).fontColor('#55656B').maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')
      Blank()
      Text(this.footer).fontSize(10).fontColor('#71827C').maxLines(1).width('100%')
    }.width('100%').height('100%').alignItems(HorizontalAlign.Start).padding(16)
      .backgroundColor('#F0F8F4').borderRadius(20)
  }
}
