import { ThemeStore } from '../engine/ThemeStore';

/**
 * Battery + charging wave widget: liquid fill level with a gently moving wave
 * drawn on a Canvas (no per-frame component state updates, so page gestures are
 * never interrupted). Frozen while idle-sleeping to save power.
 */
@ComponentV2
export struct BatteryWaveWidget {
  @Local store: ThemeStore = ThemeStore.get();
  @Param nightRed: boolean = false;
  @Param glowColor: string = '#4DA3FF';
  @Param idleSleeping: boolean = false;
  @Param compact: boolean = false;
  private timer: number = -1;
  private canvasReady: boolean = false;
  private cap: Path2D = new Path2D();
  private shell: Path2D = new Path2D();
  private interior: Path2D = new Path2D();
  private phase: number = 0;
  private settings: RenderingContextSettings = new RenderingContextSettings(true);
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings);

  aboutToAppear(): void {
    this.syncAnimTimer();
  }

  aboutToDisappear(): void {
    this.canvasReady = false;
    this.syncAnimTimer();
  }

  @Monitor('store.ambientAnimReady', 'store.privacyAccepted', 'store.idleSleeping', 'store.batteryLevel')
  private syncAnimTimer(): void {
    const active = this.canvasReady && this.store.privacyAccepted && this.store.ambientAnimReady &&
      !this.store.idleSleeping && this.store.batteryLevel >= 0;
    if (active && this.timer === -1) {
      this.timer = setInterval(() => {
        this.phase = (this.phase + 0.08) % 1;
        this.draw();
      }, 80);
    } else if (!active && this.timer !== -1) {
      clearInterval(this.timer);
      this.timer = -1;
    }
  }

  @Monitor('store.batteryLevel', 'store.isCharging', 'store.nightRed', 'glowColor')
  private refreshAppearance(): void {
    if (this.canvasReady) {
      this.draw();
    }
  }

  private rgba(hex: string, alpha: number): string {
    const r: number = parseInt(hex.substring(1, 3), 16);
    const g: number = parseInt(hex.substring(3, 5), 16);
    const b: number = parseInt(hex.substring(5, 7), 16);
    return 'rgba(' + r + ',' + g + ',' + b + ',' + alpha + ')';
  }

  private roundRectPath(left: number, top: number, width: number, height: number, radius: number): Path2D {
    const path = new Path2D();
    const right = left + width;
    const bottom = top + height;
    path.moveTo(left + radius, top);
    path.arcTo(right, top, right, bottom, radius);
    path.arcTo(right, bottom, left, bottom, radius);
    path.arcTo(left, bottom, left, top, radius);
    path.arcTo(left, top, right, top, radius);
    path.closePath();
    return path;
  }

  private draw(): void {
    const w: number = this.ctx.width;
    const h: number = this.ctx.height;
    if (w <= 0 || h <= 0) {
      return;
    }
    this.ctx.clearRect(0, 0, w, h);
    const night: boolean = this.store.nightRed;
    if (this.store.batteryLevel < 0) {
      return;
    }
    const level: number = this.store.batteryLevel / 100;

    // Battery cap
    this.ctx.fillStyle = night ? 'rgba(255,42,42,0.8)' : 'rgba(255,255,255,0.55)';
    this.ctx.fill(this.cap);

    // Inner fill with moving wave surface
    const innerX: number = 13;
    const innerY: number = 27;
    const innerW: number = 54;
    const innerH: number = h - 40;
    const fillH: number = innerH * level;
    const surfaceY: number = innerY + innerH - fillH;
    const amp: number = this.store.isCharging ? 4 : 2;
    this.ctx.save();
    this.ctx.clip(this.interior);
    this.ctx.beginPath();
    const angle = this.phase * Math.PI * 2;
    this.ctx.moveTo(innerX, surfaceY + Math.sin(angle) * amp);
    for (let segment = 1; segment <= 6; segment++) {
      const fraction = segment / 6;
      this.ctx.lineTo(innerX + innerW * fraction, surfaceY + Math.sin(angle + fraction * Math.PI * 2) * amp);
    }
    const fillColor: string = night ? '#FF2A2A' : this.glowColor;
    this.ctx.strokeStyle = this.rgba(fillColor, 0.9);
    this.ctx.lineWidth = 2;
    this.ctx.stroke();
    this.ctx.lineTo(innerX + innerW, innerY + innerH);
    this.ctx.lineTo(innerX, innerY + innerH);
    this.ctx.closePath();
    this.ctx.fillStyle = this.rgba(fillColor, 0.55);
    this.ctx.fill();
    this.ctx.restore();

    // Shell stroke
    this.ctx.strokeStyle = night ? 'rgba(255,42,42,0.8)' : 'rgba(255,255,255,0.4)';
    this.ctx.lineWidth = 2;
    this.ctx.stroke(this.shell);
  }

  build() {
    Row({ space: 18 }) {
      Canvas(this.ctx)
        .width(80)
        .height(this.compact ? 112 : 150)
        .onReady(() => {
          this.cap = this.roundRectPath(29, 6, 22, 12, 4);
          this.shell = this.roundRectPath(8, 22, 64, this.ctx.height - 30, 12);
          this.interior = this.roundRectPath(13, 27, 54, this.ctx.height - 40, 7);
          this.canvasReady = true;
          this.draw();
          this.syncAnimTimer();
        })

      Column({ space: 6 }) {
        Text(this.store.batteryLevel < 0 ? '--%' : this.store.batteryLevel + '%')
          .fontSize(this.compact ? 34 : 48)
          .fontWeight(FontWeight.Lighter)
          .fontColor(this.store.nightRed ? '#E6FF2A2A' : '#F5FFFFFF')
          .fontFeature('"tnum" 1')
        Text(this.store.chargeLabel)
          .fontSize(12)
          .fontColor(this.store.nightRed ? '#80FF3B30' : '#99FFFFFF')
      }
      .alignItems(HorizontalAlign.Start)
    }
    .alignItems(VerticalAlign.Center)
    .justifyContent(FlexAlign.Center)
  }
}
