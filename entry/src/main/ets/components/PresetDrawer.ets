import { ThemeStore } from '../engine/ThemeStore';
import { ColorTint } from '../engine/ColorTint';
import { PresetDef, PresetRegistry } from '../widgets/PresetRegistry';

/**
 * Preset drawer: 5 one-tap skins. Selecting applies glow color + night-red flag
 * and persists to ThemeStore.
 */
@ComponentV2
export struct PresetDrawer {
  private store: ThemeStore = ThemeStore.get();
  @Param visible: boolean = false;
  @Event onClose: () => void = () => {
  };

  private select(p: PresetDef): void {
    this.store.presetId = p.id;
    this.store.nightRed = p.nightRed;
    this.store.accentGlowColor = p.glow;
    this.store.accentGlowSoft = ColorTint.withAlpha(p.glow, '33');
    this.store.persist();
    this.onClose();
  }

  build() {
    if (this.visible) {
      Column({ space: 14 }) {
        Row() {
          Text('换装 · 预设').fontSize(18).fontColor('#FFE7EAF1').fontWeight(FontWeight.Bold)
          Blank()
          Text('完成').fontSize(14).fontColor('#FF8FD3FF').onClick(() => {
            this.onClose();
          })
        }.width('100%')

        Row({ space: 10 }) {
          ForEach(PresetRegistry.PRESETS, (p: PresetDef) => {
            Column({ space: 8 }) {
              Stack() {
                Row()
                  .width(86)
                  .height(58)
                  .borderRadius(16)
                  .linearGradient({
                    angle: 135,
                    colors: [[p.swatch[0], 0.0], [p.swatch[1], 0.55], [p.swatch[2], 1.0]]
                  })
                Row()
                  .width(86)
                  .height(58)
                  .borderRadius(16)
                  .border({ width: 1, color: '#40FFFFFF' })
              }

              Text(p.name).fontSize(13).fontColor('#FFF5FFFFFF').fontWeight(FontWeight.Medium)
              Text(p.subtitle).fontSize(10).fontColor('#80FFFFFF')
            }
            .padding(10)
            .borderRadius(20)
            .backgroundColor(this.store.presetId === p.id ? '#334DA3FF' : '#14FFFFFF')
            .border({
              width: this.store.presetId === p.id ? 1.5 : 1,
              color: this.store.presetId === p.id ? '#FF8FD3FF' : '#26FFFFFF'
            })
            .onClick(() => {
              this.select(p);
            })
          }, (p: PresetDef) => p.id)
        }
        .width('100%')
        .justifyContent(FlexAlign.SpaceBetween)
      }
      .width('88%')
      .padding(20)
      .backgroundColor('#E610131A')
      .borderRadius(28)
      .border({ width: 1, color: '#26FFFFFF' })
    }
  }
}
