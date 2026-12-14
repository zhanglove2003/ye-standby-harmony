import { ThemeStore } from '../engine/ThemeStore';

const FOCUS_SECONDS = 25 * 60;
const BREAK_SECONDS = 5 * 60;

function pad2(n: number): string {
  return n < 10 ? '0' + n : '' + n;
}

/**
 * Pomodoro widget: 25min focus / 5min break ring countdown with completion glow.
 */
@ComponentV2
export struct PomodoroWidget {
  private store: ThemeStore = ThemeStore.get();
  @Param nightRed: boolean = false;
  @Param glowColor: string = '#4DA3FF';
  @Param idleSleeping: boolean = false;
  @Local finished: boolean = false;
  private timer: number = -1;

  aboutToAppear(): void {
    this.timer = setInterval(() => {
      this.tick();
    }, 1000);
  }

  aboutToDisappear(): void {
    if (this.timer !== -1) {
      clearInterval(this.timer);
      this.timer = -1;
    }
  }

  private tick(): void {
    if (!this.store.pomodoroRunning || this.store.idleSleeping) {
      return;
    }
    if (this.store.pomodoroSeconds > 0) {
      this.store.pomodoroSeconds -= 1;
    }
    if (this.store.pomodoroSeconds <= 0) {
      this.store.pomodoroRunning = false;
      this.finished = true;
      this.store.pomodoroMode = this.store.pomodoroMode === 'focus' ? 'break' : 'focus';
      this.store.pomodoroSeconds = this.store.pomodoroMode === 'focus' ? FOCUS_SECONDS : BREAK_SECONDS;
    }
  }

  private total(): number {
    return this.store.pomodoroMode === 'focus' ? FOCUS_SECONDS : BREAK_SECONDS;
  }

  private progress(): number {
    return 1 - this.store.pomodoroSeconds / this.total();
  }

  private fmt(): string {
    const s: number = Math.max(0, this.store.pomodoroSeconds);
    return pad2(Math.floor(s / 60)) + ':' + pad2(s % 60);
  }

  build() {
    Row({ space: 18 }) {
      Stack() {
        Progress({ value: this.progress(), total: 1, type: ProgressType.Ring })
          .width(96)
          .height(96)
          .color(this.store.nightRed ? '#FF2A2A' : this.glowColor)
          .backgroundColor(this.store.nightRed ? '#26FF2A2A' : '#26FFFFFF')
          .style({ strokeWidth: 6 })
        Text(this.fmt())
          .fontSize(18)
          .fontColor(this.store.nightRed ? '#E6FF2A2A' : '#F5FFFFFF')
          .fontFeature('"tnum" 1')
      }

      Column({ space: 8 }) {
        Text(this.store.pomodoroMode === 'focus' ? '专注 · 25 分钟' : '休息 · 5 分钟')
          .fontSize(15)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.store.nightRed ? '#E6FF2A2A' : '#F5FFFFFF')

        Row({ space: 8 }) {
          Button(this.store.pomodoroRunning ? '暂停' : '开始')
            .height(32)
            .fontSize(12)
            .onClick(() => {
              this.finished = false;
              this.store.pomodoroRunning = !this.store.pomodoroRunning;
            })
          Button('重置')
            .height(32)
            .fontSize(12)
            .backgroundColor('#26FFFFFF')
            .onClick(() => {
              this.store.pomodoroRunning = false;
              this.store.pomodoroMode = 'focus';
              this.store.pomodoroSeconds = FOCUS_SECONDS;
              this.finished = false;
            })
        }

        if (this.finished) {
          Text('✓ 完成，切换下一阶段').fontSize(11).fontColor(this.store.nightRed ? '#CCFF2A2A' : '#CC7CFFB2')
        }
      }
      .alignItems(HorizontalAlign.Start)
    }
    .justifyContent(FlexAlign.Center)
    .alignItems(VerticalAlign.Center)
  }
}
