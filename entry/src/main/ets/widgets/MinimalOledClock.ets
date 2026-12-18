/**
 * Minimal OLED clock: ultra-thin outline numerals for the OLED Zero preset.
 */
import { ThemeStore } from '../engine/ThemeStore';

@ComponentV2
export struct MinimalOledClock {
  @Local store: ThemeStore = ThemeStore.get();
  @Param nightRed: boolean = false;
  @Param glowColor: string = '#7CFFB2';
  @Param compact: boolean = false;

  build() {
    Column({ space: 6 }) {
      Text(this.store.clockTime)
        .fontSize(this.compact ? 62 : 132)
        .fontWeight(FontWeight.Lighter)
        .fontColor(this.nightRed ? '#E6FF2A2A' : this.glowColor)
        .fontFeature('"tnum" 1')
        .letterSpacing(6)
      Row()
        .width(this.compact ? 64 : 120)
        .height(1)
        .backgroundColor(this.nightRed ? '#66FF2A2A' : this.glowColor)
        .opacity(0.6)
    }
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
  }
}
