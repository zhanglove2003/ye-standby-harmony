/**
 * Per-widget error sandbox: a failed widget renders an inline fallback card
 * instead of white-screening or crashing the whole stage.
 */
@ComponentV2
export struct WidgetErrorBoundary {
  @Param hasError: boolean = false;
  @Param fallbackText: string = '组件暂不可用';
  @BuilderParam content: () => void = this.emptyContent;

  @Builder
  emptyContent() {
  }

  build() {
    if (this.hasError) {
      Column({ space: 6 }) {
        Text('⚠').fontSize(20).fontColor('#CCFFB020')
        Text(this.fallbackText).fontSize(12).fontColor('#99FFFFFF')
      }
      .width('100%')
      .height('100%')
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)
      .borderRadius(24)
      .backgroundColor('#14FFFFFF')
      .border({ width: 1, color: '#26FFFFFF' })
    } else {
      this.content()
    }
  }
}
