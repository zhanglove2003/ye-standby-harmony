import { router } from '@kit.ArkUI';
import { ThemeStore } from '../engine/ThemeStore';

@Entry
@ComponentV2
struct SetupGuidePage {
  private store: ThemeStore = ThemeStore.get();

  @Builder
  step(index: string, title: string, desc: string) {
    Row({ space: 14 }) {
      Text(index)
        .width(30)
        .height(30)
        .fontSize(14)
        .fontWeight(FontWeight.Bold)
        .textAlign(TextAlign.Center)
        .fontColor('#FF0B1018')
        .backgroundColor('#FF8FD3FF')
        .borderRadius(15)
      Column({ space: 4 }) {
        Text(title).fontSize(15).fontWeight(FontWeight.Medium).fontColor('#FFF5FFFFFF')
        Text(desc).fontSize(12).fontColor('#99FFFFFF')
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
    }
    .width('100%')
    .padding(14)
    .backgroundColor('#14FFFFFF')
    .borderRadius(18)
    .border({ width: 1, color: '#26FFFFFF' })
    .alignItems(VerticalAlign.Top)
  }

  build() {
    Column({ space: 12 }) {
      Row() {
        Text('设置引导').fontSize(20).fontWeight(FontWeight.Bold).fontColor('#FFF5FFFFFF')
        Blank()
        Button('返回待机台')
          .height(32)
          .fontSize(13)
          .onClick(() => {
            router.back();
          })
      }
      .width('100%')

      Scroll() {
        Column({ space: 10 }) {
          this.step('1', '横屏放置，插电即待机',
            '把手机横放并接通电源，待机台钟自动进入常亮横屏；拔掉电源 10 秒后自动退场并恢复系统设置。')
          this.step('2', '手势操作',
            '单击无响应防误触；左右滑动在「双联组件 ↔ 巨幕时钟」间切换；上下滑动切换右侧组件（时钟 / 电量波浪 / 音乐光晕 / 番茄钟）。')
          this.step('3', '双击唤出控制胶囊',
            '双击屏幕唤出控制胶囊，5 秒无操作自动淡出；可开关红光、调亮度、换装，或开启防误触锁（长按锁头 1.5 秒解锁）。')
          this.step('4', '五套预设一键换装',
            '液态空气 / 深红暗夜 / 复古翻页 / 黑胶霓虹 / 极简 OLED。')
          this.step('5', '深链直达',
            '支持 yeliquid://standby/open 深链直接拉起待机台（当前状态：' +
              (this.store.deepLinkOpened ? '已通过深链启动' : '可通过深链启动') + '）。')
          this.step('6', '隐私与离线',
            '100% 纯离线运行，零敏感权限，不联网、不收集、不上传任何数据；环境光与陀螺仪数据仅在本地实时处理。')
        }
        .width('100%')
      }
      .layoutWeight(1)
      .width('100%')
      .scrollBar(BarState.Off)
      Button('模拟插电预览')
        .width('100%')
        .height(46)
        .fontSize(15)
        .fontWeight(FontWeight.Medium)
        .fontColor('#FF0B1220')
        .backgroundColor('#FF8FD3FF')
        .borderRadius(23)
        .onClick(() => {
          this.store.isCharging = true;
          this.store.persist();
          router.back();
        })
    }
    .width('100%')
    .height('100%')
    .padding({ left: 28, right: 28, top: 56, bottom: 20 })
    .backgroundColor('#000000')
  }
}
