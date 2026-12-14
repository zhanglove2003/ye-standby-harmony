import { ThemeStore } from '../engine/ThemeStore';
import BuildProfile from '../../../../build/default/generated/profile/default/BuildProfile';

/**
 * Debug-only floating simulator panel (auto-hidden in release builds via BuildProfile.DEBUG).
 * Lets you simulate ambient lux, gyro sway, charging/battery, mock albums and burn-in.
 */
@ComponentV2
export struct DebugSimulatorPanel {
  private store: ThemeStore = ThemeStore.get();
  @Local expanded: boolean = false;
  @Local lux: number = 50;
  @Event onLuxChange: (lux: number) => void = (lux: number) => {
  };
  @Event onGyroSwayChange: (on: boolean) => void = (on: boolean) => {
  };
  @Event onBurnInTrigger: () => void = () => {
  };
  @Event onChargingChange: (charging: boolean) => void = (charging: boolean) => {
  };

  @Builder
  debugPanel() {
    Column({ space: 8 }) {
      Row() {
        Text('Debug 仿真台').fontSize(13).fontColor('#FFE7EAF1').fontWeight(FontWeight.Bold)
        Blank()
        Text('×').fontSize(18).fontColor('#FF98A2B3').onClick(() => {
          this.expanded = false;
          this.store.debugPanelVisible = false;
        })
      }.width('100%')

      // Ambient lux
      Row() {
        Text('环境光 ' + Math.round(this.lux) + ' Lux').fontSize(12).fontColor('#FFE7EAF1')
        Blank()
        Button('2 Lux').height(26).fontSize(11).onClick(() => {
          this.lux = 2;
          this.onLuxChange(2);
        })
        Button('50 Lux').height(26).fontSize(11).margin({ left: 4 }).onClick(() => {
          this.lux = 50;
          this.onLuxChange(50);
        })
      }.width('100%')

      Slider({ value: this.lux, min: 0, max: 100, step: 1 }).width('100%').onChange((value: number) => {
        this.lux = value;
        this.onLuxChange(value);
      })

      // Gyro sway
      Row() {
        Text('陀螺仪自动摇摆 90°~180°').fontSize(12).fontColor('#FFE7EAF1')
        Blank()
        Toggle({ type: ToggleType.Switch, isOn: this.store.gyroSway }).onChange((isOn: boolean) => {
          this.onGyroSwayChange(isOn);
        })
      }.width('100%')

      // Charging / battery
      Row() {
        Text('插电充电').fontSize(12).fontColor('#FFE7EAF1')
        Blank()
        Toggle({ type: ToggleType.Switch, isOn: this.store.isCharging }).onChange((isOn: boolean) => {
          this.onChargingChange(isOn);
        })
      }.width('100%')

      Row() {
        Text('电量 ' + Math.round(this.store.batteryLevel) + '%').fontSize(12).fontColor('#FFE7EAF1')
        Blank()
        Slider({ value: this.store.batteryLevel, min: 0, max: 100, step: 1 }).width('55%')
          .onChange((value: number) => {
            this.store.batteryLevel = value;
          })
      }.width('100%')

      // Mock albums
      Row({ space: 6 }) {
        Text('模拟专辑').fontSize(12).fontColor('#FFE7EAF1')
        Button('蓝').height(26).fontSize(11).onClick(() => {
          this.store.setSimulatedAlbum(0);
        })
        Button('橙').height(26).fontSize(11).onClick(() => {
          this.store.setSimulatedAlbum(1);
        })
        Button('紫').height(26).fontSize(11).onClick(() => {
          this.store.setSimulatedAlbum(2);
        })
        Button('无').height(26).fontSize(11).onClick(() => {
          this.store.setSimulatedAlbum(-1);
        })
      }.width('100%')

      // Burn-in fast forward
      Button('防烧屏快进（立即微移一次）').height(30).fontSize(12).width('100%').onClick(() => {
        this.onBurnInTrigger();
      })
    }
    .width(300)
    .padding(12)
    .backgroundColor('#CC161A22')
    .borderRadius(16)
    .border({ width: 1, color: '#26FFFFFF' })
  }

  build() {
    if (BuildProfile.DEBUG) {
      Stack({ alignContent: Alignment.BottomEnd }) {
        if (this.expanded) {
          Column() {
            this.debugPanel()
          }
          .margin({ right: 16, bottom: 64 })
        }
        // Floating debug ball
        Text(this.expanded ? '×' : '🐞')
          .width(44)
          .height(44)
          .fontSize(18)
          .textAlign(TextAlign.Center)
          .fontColor('#FFFFFFFF')
          .backgroundColor('#CC2A3142')
          .borderRadius(22)
          .border({ width: 1, color: '#40FFFFFF' })
          .margin({ right: 16, bottom: 12 })
          .onClick(() => {
            this.expanded = !this.expanded;
            this.store.debugPanelVisible = this.expanded;
          })
      }
      .width('100%')
      .height('100%')
      .hitTestBehavior(HitTestMode.Transparent)
    }
  }
}
