import { curves } from '@kit.ArkUI';
import { ColorTint } from '../engine/ColorTint';

/**
 * Core Liquid Glass container: conditional ambient glow + high-transparency
 * backgroundEffect glass + specular highlight stroke + spring press bounce.
 */
@ComponentV2
export struct LiquidGlassCard {
  @Param nightRed: boolean = false;
  @Param radius: number = 32;
  @Param glowColor: string = '#4DA3FF';
  @Param specularAngle: number = 120;
  @Param idleSleeping: boolean = false;
  @Param interactive: boolean = true;
  @BuilderParam content: () => void = this.emptyContent;
  @Local pressed: boolean = false;

  @Builder
  emptyContent() {
  }

  build() {
    Stack() {
      // Ambient colored glow behind the glass (disabled in night red / idle sleep)
      if (!this.nightRed && !this.idleSleeping) {
        Row()
          .width('88%')
          .height('88%')
          .borderRadius(this.radius + 30)
          .radialGradient({
            center: ['50%', '50%'],
            radius: '55%',
            colors: [[ColorTint.withAlpha(this.glowColor, '33'), 0.0], ['#00000000', 1.0]]
          })
          .blur(32)
      }

      // Glass body
      Column() {
        this.content()
      }
      .width('100%')
      .height('100%')
      .borderRadius(this.radius)
      .clip(true)
      .backgroundEffect(this.nightRed
        ? { radius: 16, saturation: 1.0, brightness: 0.6, color: '#12FF1E1E' }
        : { radius: 42, saturation: 1.45, brightness: 1.08, color: '#18FFFFFF' })

      // Specular highlight stroke + diagonal sheen
      Row()
        .width('100%')
        .height('100%')
        .borderRadius(this.radius)
        .border({ width: this.nightRed ? 1.0 : 1.2, color: this.nightRed ? '#4DFF2A2A' : '#40FFFFFF' })
        .linearGradient({
          angle: this.specularAngle,
          colors: this.nightRed
            ? [['#4DFF2A2A', 0.0], ['#0DFFFFFF', 0.5], ['#26FF2A2A', 1.0]]
            : [['#7AFFFFFF', 0.0], ['#14FFFFFF', 0.5], ['#40FFFFFF', 1.0]]
        })
        .opacity(0.32)
        .hitTestBehavior(HitTestMode.None)
    }
    .width('100%')
    .height('100%')
    .scale({ x: this.pressed ? 0.96 : 1, y: this.pressed ? 0.96 : 1 })
    .animation({ curve: curves.springMotion(0.32, 0.75) })
    .onTouch((event: TouchEvent) => {
      if (!this.interactive) {
        return;
      }
      if (event.type === TouchType.Down) {
        this.pressed = true;
      } else if (event.type === TouchType.Up || event.type === TouchType.Cancel) {
        this.pressed = false;
      }
    })
  }
}
