import { ThemeStore } from '../engine/ThemeStore';

/**
 * Battery + charging wave widget: liquid fill level with a gently moving wave
 * drawn on a Canvas (no per-frame component state updates, so page gestures are
 * never interrupted). Frozen while idle-sleeping to save power.
 */
@ComponentV2
export struct BatteryWaveWidget {
  private store: ThemeStore = ThemeStore.get();
  @Param nightRed: boolean = false;
  @Param glowColor: string = '#4DA3FF';
  @Param idleSleeping: boolean = false;
  @Param compact: boolean = false;
  private timer: number = -1;
  private phase: number = 0;
  private settings: RenderingContextSettings = new RenderingContextSettings(true);
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings);

  aboutToAppear(): void {
    this.timer = setInterval(() => {
      if (!this.store.privacyAccepted || this.store.idleSleeping) {
        return;
      }
      this.phase = (this.phase + 0.05) % 1;
      this.draw();
    }, 50);
  }

  aboutToDisappear(): void {
    if (this.timer !== -1) {
      clearInterval(this.timer);
      this.timer = -1;
    }
  }

  private rgba(hex: string, alpha: number): string {
    const r: number = parseInt(hex.substring(1, 3), 16);
    const g: number = parseInt(hex.substring(3, 5), 16);
    const b: number = parseInt(hex.substring(5, 7), 16);
    return 'rgba(' + r + ',' + g + ',' + b + ',' + alpha + ')';
  }

  private roundRectPath(x: number, y: number, w: number, h: number, r: number): void {
    this.ctx.beginPath();
    this.ctx.moveTo(x + r, y);
    this.ctx.lineTo(x + w - r, y);
    this.ctx.arcTo(x + w, y, x + w, y + r, r);
    this.ctx.lineTo(x + w, y + h - r);
    this.ctx.arcTo(x + w, y + h, x + w - r, y + h, r);
    this.ctx.lineTo(x + r, y + h);
    this.ctx.arcTo(x, y + h, x, y + h - r, r);
    this.ctx.lineTo(x, y + r);
    this.ctx.arcTo(x, y, x + r, y, r);
    this.ctx.closePath();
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
    const shellX: number = 8;
    const shellY: number = 22;
    const shellW: number = 64;
    const shellH: number = h - 30;
    const shellR: number = 12;

    // Battery cap
    this.ctx.fillStyle = night ? 'rgba(255,42,42,0.8)' : 'rgba(255,255,255,0.55)';
    this.roundRectPath(shellX + shellW / 2 - 11, 6, 22, 12, 4);
    this.ctx.fill();

    // Inner fill with moving wave surface
    const inset: number = 5;
    const innerX: number = shellX + inset;
    const innerY: number = shellY + inset;
    const innerW: number = shellW - inset * 2;
    const innerH: number = shellH - inset * 2;
    const fillH: number = innerH * level;
    const surfaceY: number = innerY + innerH - fillH;
    const amp: number = this.store.isCharging ? 4 : 2;
    this.ctx.save();
    this.roundRectPath(innerX, innerY, innerW, innerH, shellR - inset);
    this.ctx.clip();
    this.ctx.beginPath();
    this.ctx.moveTo(innerX, surfaceY);
    for (let i = 0; i <= 20; i++) {
      const px: number = innerX + (innerW * i) / 20;
      const py: number = surfaceY + Math.sin((i / 20) * Math.PI * 2 + this.phase * Math.PI * 2) * amp;
      this.ctx.lineTo(px, py);
    }
    this.ctx.lineTo(innerX + innerW, innerY + innerH);
    this.ctx.lineTo(innerX, innerY + innerH);
    this.ctx.closePath();
    const fillColor: string = night ? '#FF2A2A' : this.glowColor;
    this.ctx.fillStyle = this.rgba(fillColor, 0.55);
    this.ctx.fill();
    // Wave highlight line
    this.ctx.strokeStyle = this.rgba(fillColor, 0.9);
    this.ctx.lineWidth = 2;
    this.ctx.beginPath();
    for (let i = 0; i <= 20; i++) {
      const px: number = innerX + (innerW * i) / 20;
      const py: number = surfaceY + Math.sin((i / 20) * Math.PI * 2 + this.phase * Math.PI * 2) * amp;
      if (i === 0) {
        this.ctx.moveTo(px, py);
      } else {
        this.ctx.lineTo(px, py);
      }
    }
    this.ctx.stroke();
    this.ctx.restore();

    // Shell stroke
    this.ctx.strokeStyle = night ? 'rgba(255,42,42,0.8)' : 'rgba(255,255,255,0.4)';
    this.ctx.lineWidth = 2;
    this.roundRectPath(shellX, shellY, shellW, shellH, shellR);
    this.ctx.stroke();
  }

  build() {
    Row({ space: 18 }) {
      Canvas(this.ctx)
        .width(80)
        .height(this.compact ? 112 : 150)
        .onReady(() => {
          this.draw();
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
