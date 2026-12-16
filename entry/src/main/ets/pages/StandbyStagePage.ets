import { common } from '@kit.AbilityKit';
import { router } from '@kit.ArkUI';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { ThemeStore } from '../engine/ThemeStore';
import { StandbyWindowManager } from '../engine/StandbyWindowManager';
import { SensorDirector } from '../engine/SensorDirector';
import { AntiBurnInEngine } from '../engine/AntiBurnInEngine';
import { DebugSimulatorPanel } from '../components/DebugSimulatorPanel';
import { LiquidGlassCard } from '../components/LiquidGlassCard';
import { ControlCapsule } from '../components/ControlCapsule';
import { PresetDrawer } from '../components/PresetDrawer';
import { WidgetErrorBoundary } from '../components/WidgetErrorBoundary';
import { PrivacyDialog } from '../components/PrivacyDialog';
import { PresetRegistry } from '../widgets/PresetRegistry';
import { LiquidDigitalClock } from '../widgets/LiquidDigitalClock';
import { FlipRetroClock } from '../widgets/FlipRetroClock';
import { MinimalOledClock } from '../widgets/MinimalOledClock';
import { BatteryWaveWidget } from '../widgets/BatteryWaveWidget';
import { MusicGlowWidget } from '../widgets/MusicGlowWidget';
import { PomodoroWidget } from '../widgets/PomodoroWidget';

function pad2(n: number): string {
  return n < 10 ? '0' + n : '' + n;
}

const CAPSULE_HIDE_MS = 5000;
const SWIPE_THRESHOLD = 50;
const WIDGET_SLOT_COUNT = 4;

@Entry
@ComponentV2
struct StandbyStagePage {
  private store: ThemeStore = ThemeStore.get();
  private windowMgr: StandbyWindowManager = new StandbyWindowManager();
  private sensorDirector: SensorDirector = new SensorDirector();
  private burnIn: AntiBurnInEngine = new AntiBurnInEngine();
  @Local timeText: string = '00:00:00';
  @Local hhmmText: string = '00:00';
  @Local dateText: string = '';
  @Local presetOpen: boolean = false;
  private clockTimer: number = -1;
  private capsuleTimer: number = -1;
  private deferTimer: number = -1;
  private started: boolean = false;
  private touchStartX: number = 0;
  private touchStartY: number = 0;
  private touchLastX: number = 0;
  private touchLastY: number = 0;
  private readonly slotIndices: number[] = [0, 1, 2, 3];

  aboutToAppear(): void {
    this.sensorDirector.onNightRedChange = () => {
      this.windowMgr.applyBrightness();
      this.store.persist();
    };
    this.tick();
    this.clockTimer = setInterval(() => {
      this.tick();
    }, 1000);
  }

  onPageShow(): void {
    hilog.info(0x0001, 'YeStage', 'onPageShow started=%{public}s', this.started ? '1' : '0');
    if (this.started) {
      return;
    }
    this.started = true;
    const ctx = getContext(this) as common.UIAbilityContext;
    this.windowMgr.attach(ctx);
    // Sensors and burn-in shift are not needed for the first frame; start them
    // after startup settles so they do not compete with initial rendering.
    this.deferTimer = setTimeout(() => {
      this.deferTimer = -1;
      if (this.started) {
        this.sensorDirector.start();
        this.burnIn.start();
      }
    }, 300);
  }

  onPageHide(): void {
    hilog.info(0x0001, 'YeStage', 'onPageHide');
    this.started = false;
    if (this.deferTimer !== -1) {
      clearTimeout(this.deferTimer);
      this.deferTimer = -1;
    }
    this.clearCapsuleTimer();
    this.sensorDirector.stop();
    this.burnIn.stop();
    this.windowMgr.detach();
  }

  aboutToDisappear(): void {
    if (this.clockTimer !== -1) {
      clearInterval(this.clockTimer);
      this.clockTimer = -1;
    }
    if (this.deferTimer !== -1) {
      clearTimeout(this.deferTimer);
      this.deferTimer = -1;
    }
    this.clearCapsuleTimer();
    this.sensorDirector.stop();
    this.burnIn.stop();
  }

  private tick(): void {
    const now = new Date();
    this.timeText = pad2(now.getHours()) + ':' + pad2(now.getMinutes()) + ':' + pad2(now.getSeconds());
    this.hhmmText = pad2(now.getHours()) + ':' + pad2(now.getMinutes());
    this.dateText = now.getFullYear() + '-' + pad2(now.getMonth() + 1) + '-' + pad2(now.getDate());
  }

  private clearCapsuleTimer(): void {
    if (this.capsuleTimer !== -1) {
      clearTimeout(this.capsuleTimer);
      this.capsuleTimer = -1;
    }
  }

  private resetCapsuleTimer(): void {
    this.clearCapsuleTimer();
    if (!this.store.showControlCapsule || this.store.antiTouchLock) {
      return;
    }
    this.capsuleTimer = setTimeout(() => {
      this.capsuleTimer = -1;
      this.store.showControlCapsule = false;
    }, CAPSULE_HIDE_MS);
  }

  private toggleCapsule(): void {
    hilog.info(0x0001, 'YeStage', 'toggleCapsule lock=%{public}s privacy=%{public}s show=%{public}s',
      this.store.antiTouchLock ? '1' : '0',
      this.store.privacyAccepted ? '1' : '0', this.store.showControlCapsule ? '1' : '0');
    if (this.store.antiTouchLock || !this.store.privacyAccepted) {
      return;
    }
    if (this.store.showControlCapsule) {
      this.clearCapsuleTimer();
      this.store.showControlCapsule = false;
    } else {
      this.store.showControlCapsule = true;
      this.resetCapsuleTimer();
    }
  }

  private onStageTouchDown(x: number, y: number): void {
    this.touchStartX = x;
    this.touchStartY = y;
    this.touchLastX = x;
    this.touchLastY = y;
    this.sensorDirector.touch();
    if (this.store.showControlCapsule) {
      this.resetCapsuleTimer();
    }
  }

  private onStageTouchUp(): void {
    if (!this.store.privacyAccepted) {
      return;
    }
    if (this.store.antiTouchLock || this.store.showControlCapsule || this.store.debugPanelVisible || this.presetOpen) {
      return;
    }
    const dx: number = this.touchLastX - this.touchStartX;
    const dy: number = this.touchLastY - this.touchStartY;
    const adx: number = Math.abs(dx);
    const ady: number = Math.abs(dy);
    if (adx >= SWIPE_THRESHOLD && adx > ady * 1.2) {
      // horizontal: dual <-> giant clock
      this.store.giantClock = !this.store.giantClock;
      this.sensorDirector.touch();
    } else if (ady >= SWIPE_THRESHOLD && ady > adx * 1.2) {
      // vertical: switch right widget slot
      const dir: number = dy < 0 ? 1 : -1;
      this.store.slotRightIndex = (this.store.slotRightIndex + dir + WIDGET_SLOT_COUNT) % WIDGET_SLOT_COUNT;
      this.store.persist();
      this.sensorDirector.touch();
    }
  }

  @Builder
  statusBar() {
    Row({ space: 10 }) {
      Text(this.store.isCharging ? '⚡ ' + Math.round(this.store.batteryLevel) + '%' : '🔋 ' + Math.round(this.store.batteryLevel) + '%')
        .fontSize(12)
        .fontColor(this.store.nightRed ? '#80FF3B30' : '#99FFFFFF')
        .fontFeature('"tnum" 1')
      if (this.store.nightRed) {
        Text('夜间红光').fontSize(12).fontColor('#80FF3B30')
      }
      if (this.store.idleSleeping) {
        Text('休眠省电').fontSize(12).fontColor('#80FF3B30')
      }
    }
  }

  @Builder
  clockView(compact: boolean) {
    if (PresetRegistry.get(this.store.presetId).clockStyle === 'flip') {
      FlipRetroClock({
        time: this.hhmmText,
        nightRed: this.store.nightRed,
        glowColor: this.store.accentGlowColor,
        compact: compact
      })
    } else if (PresetRegistry.get(this.store.presetId).clockStyle === 'oled') {
      MinimalOledClock({
        time: this.hhmmText,
        nightRed: this.store.nightRed,
        glowColor: this.store.accentGlowColor,
        compact: compact
      })
    } else {
      LiquidDigitalClock({
        time: this.hhmmText,
        nightRed: this.store.nightRed,
        glowColor: this.store.accentGlowColor,
        idleSleeping: this.store.idleSleeping,
        compact: compact
      })
    }
  }

  @Builder
  rightWidget() {
    if (this.store.slotRightIndex === 0) {
      this.clockView(true)
    } else if (this.store.slotRightIndex === 1) {
      BatteryWaveWidget({
        nightRed: this.store.nightRed,
        glowColor: this.store.accentGlowColor,
        idleSleeping: this.store.idleSleeping
      })
    } else if (this.store.slotRightIndex === 2) {
      MusicGlowWidget({
        nightRed: this.store.nightRed,
        glowColor: this.store.accentGlowColor,
        idleSleeping: this.store.idleSleeping
      })
    } else {
      PomodoroWidget({
        nightRed: this.store.nightRed,
        glowColor: this.store.accentGlowColor,
        idleSleeping: this.store.idleSleeping
      })
    }
  }

  @Builder
  dualStage() {
    Row({ space: 16 }) {
      Column() {
        LiquidGlassCard({
          nightRed: this.store.nightRed,
          radius: 32,
          glowColor: this.store.accentGlowColor,
          specularAngle: this.store.gyroAngle,
          idleSleeping: this.store.idleSleeping
        }) {
          Column({ space: 6 }) {
            this.clockView(true)
            Text(this.dateText)
              .fontSize(14)
              .fontColor(this.store.nightRed ? '#80FF3B30' : '#99FFFFFF')
              .fontFeature('"tnum" 1')
            Text('上下滑动切换组件 · 左右滑动巨幕')
              .fontSize(10)
              .fontColor(this.store.nightRed ? '#55FF3B30' : '#55FFFFFF')
          }
          .width('100%')
          .height('100%')
          .justifyContent(FlexAlign.Center)
          .alignItems(HorizontalAlign.Center)
        }
      }
      .layoutWeight(1.6)
      .height('100%')

      Column() {
        LiquidGlassCard({
          nightRed: this.store.nightRed,
          radius: 28,
          glowColor: this.store.accentGlowColor,
          specularAngle: this.store.gyroAngle + 35,
          idleSleeping: this.store.idleSleeping
        }) {
          Column({ space: 8 }) {
            Row({ space: 5 }) {
              ForEach(this.slotIndices, (i: number) => {
                Row()
                  .width(i === this.store.slotRightIndex ? 16 : 6)
                  .height(6)
                  .borderRadius(3)
                  .backgroundColor(i === this.store.slotRightIndex
                    ? (this.store.nightRed ? '#FF2A2A' : this.store.accentGlowColor)
                    : '#40FFFFFF')
                  .animation({ duration: 200 })
              }, (i: number) => i.toString())
            }

            WidgetErrorBoundary({ hasError: false, fallbackText: '组件暂不可用' }) {
              this.rightWidget()
            }
          }
          .width('100%')
          .height('100%')
          .justifyContent(FlexAlign.Center)
          .alignItems(HorizontalAlign.Center)
        }
      }
      .layoutWeight(1)
      .height('100%')
    }
    .width('100%')
    .height('100%')
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  giantStage() {
    Column({ space: 10 }) {
      this.clockView(false)
      Text(this.dateText)
        .fontSize(16)
        .fontColor(this.store.nightRed ? '#80FF3B30' : '#99FFFFFF')
        .fontFeature('"tnum" 1')
      Text('左右滑动返回双联')
        .fontSize(10)
        .fontColor(this.store.nightRed ? '#55FF3B30' : '#55FFFFFF')
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
  }

  build() {
    Stack() {
      // Pure-black OLED background
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor('#000000')

      // Burn-in shifted main content
      Column() {
        Row() {
          Text('液 · Ye')
            .fontSize(12)
            .fontColor(this.store.nightRed ? '#66FF3B30' : '#66FFFFFF')
          Blank()
          this.statusBar()
        }
        .width('100%')
        .padding({ left: 24, right: 24, top: 10 })

        if (this.store.giantClock) {
          Column() {
            this.giantStage()
          }
          .layoutWeight(1)
          .width('100%')
        } else {
          Column() {
            this.dualStage()
          }
          .layoutWeight(1)
          .width('100%')
          .padding({ left: 20, right: 20, top: 6, bottom: 14 })
        }
      }
      .width('100%')
      .height('100%')
      .translate({ x: this.store.burnInOffsetX, y: this.store.burnInOffsetY })

      // Control capsule (bottom center)
      Column() {
        ControlCapsule({
          visible: this.store.showControlCapsule,
          onOpenPreset: () => {
            this.store.showControlCapsule = false;
            this.clearCapsuleTimer();
            this.presetOpen = true;
          },
          onOpenGuide: () => {
            this.store.showControlCapsule = false;
            this.clearCapsuleTimer();
            router.pushUrl({ url: 'pages/SetupGuidePage' });
          },
          onBrightnessChange: () => {
            this.windowMgr.applyBrightness();
          },
          onActivity: () => {
            this.resetCapsuleTimer();
          }
        })
      }
      .width('100%')
      .height('100%')
      .justifyContent(FlexAlign.End)
      .alignItems(HorizontalAlign.Center)
      .padding({ bottom: 12 })
      .hitTestBehavior(HitTestMode.Transparent)

      // Debug-only simulator
      DebugSimulatorPanel({
        onLuxChange: (lux: number) => {
          this.sensorDirector.feedSimulatedLux(lux);
        },
        onGyroSwayChange: (on: boolean) => {
          this.sensorDirector.setGyroSway(on);
        },
        onBurnInTrigger: () => {
          this.burnIn.triggerNow();
        },
        onChargingChange: (charging: boolean) => {
          this.windowMgr.handleChargingChange(charging);
        }
      })

      // Preset drawer overlay
      if (this.presetOpen) {
        Column() {
          PresetDrawer({
            visible: this.presetOpen,
            onClose: () => {
              this.presetOpen = false;
            }
          })
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
        .backgroundColor('#66000000')
        .onClick(() => {
          this.presetOpen = false;
        })
      }

      // First-launch privacy dialog
      if (!this.store.privacyAccepted) {
        Column() {
          PrivacyDialog({
            visible: true,
            onAccept: () => {
              this.store.privacyAccepted = true;
              this.store.persist();
            },
            onGuide: () => {
              router.pushUrl({ url: 'pages/SetupGuidePage' });
            },
            onReject: () => {
              const ctx: common.UIAbilityContext = getContext(this) as common.UIAbilityContext;
              ctx.terminateSelf();
            }
          })
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
        .backgroundColor('#99000000')
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#000000')
    .onTouch((event: TouchEvent) => {
      if (event.type === TouchType.Down) {
        this.onStageTouchDown(event.touches[0].x, event.touches[0].y);
      } else if (event.type === TouchType.Move) {
        this.touchLastX = event.touches[0].x;
        this.touchLastY = event.touches[0].y;
      } else if (event.type === TouchType.Up) {
        this.onStageTouchUp();
      }
    })
    .gesture(
      // Only a double tap is claimed here. A single-tap recognizer on the root
      // would swallow every single tap before it reaches the control capsule,
      // the debug panel or any other child onClick, so it is intentionally absent.
      TapGesture({ count: 2 }).onAction(() => {
        this.toggleCapsule();
      })
    )
  }
}
