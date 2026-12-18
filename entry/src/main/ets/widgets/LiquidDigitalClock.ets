/**
 * Liquid digital clock: large tabular numerals with soft accent glow.
 */
import { ColorTint } from '../engine/ColorTint';
import { ThemeStore } from '../engine/ThemeStore';

@ComponentV2
export struct LiquidDigitalClock {
  @Local store: ThemeStore = ThemeStore.get();
  @Param nightRed: boolean = false;
  @Param glowColor: string = '#4DA3FF';
  @Param idleSleeping: boolean = false;
  @Param compact: boolean = false;

  build() {
    Column({ space: 4 }) {
      Text(this.store.clockTime)
        .fontSize(this.compact ? 68 : 148)
        .fontWeight(FontWeight.Lighter)
        .fontColor(this.nightRed ? '#E6FF2A2A' : '#F5FFFFFF')
        .fontFeature('"tnum" 1')
        .letterSpacing(2)
        .textShadow(this.nightRed || this.idleSleeping
          ? { radius: 0, color: '#00000000', offsetX: 0, offsetY: 0 }
          : { radius: 26, color: ColorTint.withAlpha(this.glowColor, '80'), offsetX: 0, offsetY: 0 })
    }
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
  }
}
