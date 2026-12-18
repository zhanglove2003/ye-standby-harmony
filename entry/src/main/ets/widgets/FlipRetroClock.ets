/**
 * Retro flip clock: two split-flap cards with a scaleY flip transition
 * whenever the hour or minute changes.
 */
import { ThemeStore } from '../engine/ThemeStore';

@ComponentV2
export struct FlipRetroClock {
  @Local store: ThemeStore = ThemeStore.get();
  @Param nightRed: boolean = false;
  @Param glowColor: string = '#FFB45C';
  @Param compact: boolean = false;
  @Local flipH: boolean = false;
  @Local flipM: boolean = false;
  private flipTimer: number = -1;

  aboutToDisappear(): void {
    if (this.flipTimer !== -1) {
      clearTimeout(this.flipTimer);
    }
  }

  @Monitor('store.clockTime')
  onTimeChange(monitor: IMonitor): void {
    const previous = monitor.value<string>('store.clockTime')!.before;
    if (this.flipTimer !== -1) {
      clearTimeout(this.flipTimer);
    }
    this.flipH = previous.substring(0, 2) !== this.store.clockTime.substring(0, 2);
    this.flipM = previous.substring(3) !== this.store.clockTime.substring(3);
    this.flipTimer = setTimeout(() => {
      this.flipH = false;
      this.flipM = false;
      this.flipTimer = -1;
    }, 220);
  }

  @Builder
  flap(hour: boolean) {
    Column() {
      Text(hour ? this.store.clockTime.substring(0, 2) : this.store.clockTime.substring(3))
        .fontSize(this.compact ? 52 : 96)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.nightRed ? '#E6FF2A2A' : '#FFF5E9D6')
        .fontFeature('"tnum" 1')
    }
    .width(this.compact ? 104 : 170)
    .height(this.compact ? 86 : 150)
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
    .backgroundColor(this.nightRed ? '#1A0A0A' : '#2B1A0E')
    .borderRadius(16)
    .border({ width: 1, color: this.nightRed ? '#55FF2A2A' : '#55FFB45C' })
    .shadow({ radius: 18, color: this.nightRed ? '#33FF2A2A' : '#44FFB45C', offsetX: 0, offsetY: 6 })
    .scale({ x: 1, y: (hour ? this.flipH : this.flipM) ? 0.04 : 1 })
    .animation({ duration: 220, curve: Curve.EaseInOut })
  }

  build() {
    Row({ space: 10 }) {
      this.flap(true)
      Text(':')
        .fontSize(this.compact ? 44 : 80)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.nightRed ? '#CCFF2A2A' : '#CCFFB45C')
      this.flap(false)
    }
    .justifyContent(FlexAlign.Center)
    .alignItems(VerticalAlign.Center)
  }
}
