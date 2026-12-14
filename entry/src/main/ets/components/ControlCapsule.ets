import { ThemeStore } from '../engine/ThemeStore';

/**
 * Control capsule summoned by double tap: red-light switch, anti-touch lock
 * (long-press 1.5s to unlock), brightness slider and preset drawer entry.
 */
@ComponentV2
export struct ControlCapsule {
  private store: ThemeStore = ThemeStore.get();
  @Param visible: boolean = false;
  @Event onOpenPreset: () => void = () => {
  };
  @Event onOpenGuide: () => void = () => {
  };
  @Event onBrightnessChange: () => void = () => {
  };
  @Event onActivity: () => void = () => {
  };

  build() {
    if (this.visible) {
      Row({ space: 14 }) {
        // Red-light toggle
        Row({ space: 6 }) {
          Text(this.store.nightRed ? '🔴' : '⚪').fontSize(16)
          Text('红光').fontSize(12).fontColor('#FFE7EAF1')
        }
        .onClick(() => {
          if (this.store.antiTouchLock) {
            return;
          }
          this.store.nightRed = !this.store.nightRed;
          this.store.persist();
          this.onBrightnessChange();
          this.onActivity();
        })

        Divider().vertical(true).height(20).color('#26FFFFFF')

        // Anti-touch lock
        Row({ space: 6 }) {
          Text(this.store.antiTouchLock ? '🔒' : '🔓').fontSize(16)
          Text(this.store.antiTouchLock ? '长按解锁' : '防误触').fontSize(12).fontColor('#FFE7EAF1')
        }
        .onClick(() => {
          if (!this.store.antiTouchLock) {
            this.store.antiTouchLock = true;
            this.store.persist();
          }
          this.onActivity();
        })
        .gesture(
          LongPressGesture({ repeat: false, duration: 1500 }).onAction(() => {
            if (this.store.antiTouchLock) {
              this.store.antiTouchLock = false;
              this.store.persist();
            }
            this.onActivity();
          })
        )

        Divider().vertical(true).height(20).color('#26FFFFFF')

        // Brightness
        Row({ space: 6 }) {
          Text('亮度').fontSize(12).fontColor('#FFE7EAF1')
          Slider({ value: this.store.windowBrightness, min: 0.1, max: 1.0, step: 0.02 })
            .width(110)
            .enabled(!this.store.antiTouchLock)
            .onChange((value: number, mode: SliderChangeMode) => {
              this.store.windowBrightness = value;
              this.onBrightnessChange();
              if (mode === SliderChangeMode.End) {
                this.store.persist();
              }
              this.onActivity();
            })
        }

        Divider().vertical(true).height(20).color('#26FFFFFF')

        // Preset drawer
        Row({ space: 6 }) {
          Text('🎨').fontSize(16)
          Text('换装').fontSize(12).fontColor('#FFE7EAF1')
        }
        .onClick(() => {
          if (this.store.antiTouchLock) {
            return;
          }
          this.onActivity();
          this.onOpenPreset();
        })

        Divider().vertical(true).height(20).color('#26FFFFFF')

        // Setup guide
        Row({ space: 6 }) {
          Text('🧭').fontSize(16)
          Text('引导').fontSize(12).fontColor('#FFE7EAF1')
        }
        .onClick(() => {
          if (this.store.antiTouchLock) {
            return;
          }
          this.onActivity();
          this.onOpenGuide();
        })
      }
      .padding({ left: 18, right: 18, top: 10, bottom: 10 })
      .backgroundColor('#CC161A22')
      .borderRadius(999)
      .border({ width: 1, color: '#40FFFFFF' })
      .onTouch((event: TouchEvent) => {
        if (event.type === TouchType.Down) {
          this.onActivity();
        }
      })
    }
  }
}
