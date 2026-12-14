/**
 * First-launch privacy dialog: offline-first, zero sensitive permissions.
 */
@ComponentV2
export struct PrivacyDialog {
  @Param visible: boolean = false;
  @Event onAccept: () => void = () => {
  };
  @Event onGuide: () => void = () => {
  };
  @Event onReject: () => void = () => {
  };

  @Builder
  bullet(text: string) {
    Row({ space: 8 }) {
      Text('·').fontSize(14).fontColor('#FF8FD3FF')
      Text(text).fontSize(12).fontColor('#CCFFFFFF').layoutWeight(1)
    }
    .width('100%')
    .alignItems(VerticalAlign.Top)
  }

  build() {
    if (this.visible) {
      Column({ space: 14 }) {
        Text('隐私优先 · 零敏感权限')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor('#FFF5FFFFFF')

        Text('「液 · 待机台钟」100% 纯离线运行，不联网、不收集、不上传任何数据。')
          .fontSize(13)
          .fontColor('#CCFFFFFF')

        Column({ space: 6 }) {
          this.bullet('不申请相机、麦克风、定位、通讯录等敏感权限')
          this.bullet('仅使用环境光与陀螺仪传感器，本地实时处理，不落盘')
          this.bullet('音乐封面光晕仅在系统授权后本地读取，无权限时自动降级')
          this.bullet('所有偏好设置仅保存在本机')
        }
        .width('100%')

        Row({ space: 12 }) {
          Button('拒绝并退出')
            .height(36)
            .fontSize(13)
            .backgroundColor('#1AFFFFFF')
            .fontColor('#CCFFFFFF')
            .onClick(() => {
              this.onReject();
            })
          Button('查看设置引导')
            .height(36)
            .fontSize(13)
            .backgroundColor('#26FFFFFF')
            .onClick(() => {
              this.onGuide();
            })
          Button('同意并进入')
            .height(36)
            .fontSize(13)
            .onClick(() => {
              this.onAccept();
            })
        }
        .justifyContent(FlexAlign.End)
        .width('100%')
      }
      .width('62%')
      .padding(24)
      .backgroundColor('#F2161A22')
      .borderRadius(28)
      .border({ width: 1, color: '#33FFFFFF' })
    }
  }
}
