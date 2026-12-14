/**
 * Retro flip clock: two split-flap cards with a scaleY flip transition
 * whenever the hour or minute changes.
 */
@ComponentV2
export struct FlipRetroClock {
  @Param time: string = '00:00';
  @Param nightRed: boolean = false;
  @Param glowColor: string = '#FFB45C';
  @Param compact: boolean = false;
  @Local hh: string = '00';
  @Local mm: string = '00';
  @Local flipH: boolean = false;
  @Local flipM: boolean = false;
  private initialized: boolean = false;

  aboutToAppear(): void {
    const parts: string[] = this.time.split(':');
    if (parts.length >= 2) {
      this.hh = parts[0];
      this.mm = parts[1];
      this.initialized = true;
    }
  }

  @Monitor('time')
  onTimeChange(): void {
    const parts: string[] = this.time.split(':');
    if (parts.length < 2) {
      return;
    }
    const newH: string = parts[0];
    const newM: string = parts[1];
    if (!this.initialized) {
      this.hh = newH;
      this.mm = newM;
      this.initialized = true;
      return;
    }
    if (newH !== this.hh) {
      this.hh = newH;
      this.flipH = true;
      setTimeout(() => {
        this.flipH = false;
      }, 220);
    }
    if (newM !== this.mm) {
      this.mm = newM;
      this.flipM = true;
      setTimeout(() => {
        this.flipM = false;
      }, 220);
    }
  }

  @Builder
  flap(digits: string, flipping: boolean) {
    Column() {
      Text(digits)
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
    .scale({ x: 1, y: flipping ? 0.04 : 1 })
    .animation({ duration: 220, curve: Curve.EaseInOut })
  }

  build() {
    Row({ space: 10 }) {
      this.flap(this.hh, this.flipH)
      Text(':')
        .fontSize(this.compact ? 44 : 80)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.nightRed ? '#CCFF2A2A' : '#CCFFB45C')
      this.flap(this.mm, this.flipM)
    }
    .justifyContent(FlexAlign.Center)
    .alignItems(VerticalAlign.Center)
  }
}
