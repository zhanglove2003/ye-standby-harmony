import { ThemeStore } from '../engine/ThemeStore';

/**
 * Decorative music-flow widget: a pure ambient animation (pulsing glow + flowing
 * light bars) that never claims to read a playback session or album cover.
 * Frozen while idle-sleeping to save power.
 */
@ComponentV2
export struct MusicGlowWidget {
  @Local store: ThemeStore = ThemeStore.get();
  @Param nightRed: boolean = false;
  @Param glowColor: string = '#4DA3FF';
  @Param idleSleeping: boolean = false;
  @Param compact: boolean = false;
  private timer: number = -1;
  private canvasReady: boolean = false;
  private pulse: number = 0;
  private settings: RenderingContextSettings = new RenderingContextSettings(true);
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings);

  aboutToAppear(): void {
    this.syncAnimTimer();
  }

  aboutToDisappear(): void {
    this.canvasReady = false;
    this.syncAnimTimer();
  }

  @Monitor('store.ambientAnimReady', 'store.privacyAccepted', 'store.idleSleeping')
  private syncAnimTimer(): void {
    const active = this.canvasReady && this.store.privacyAccepted && this.store.ambientAnimReady && !this.store.idleSleeping;
    if (active && this.timer === -1) {
      this.timer = setInterval(() => {
        this.pulse = (this.pulse + 0.105) % (Math.PI * 2);
        this.draw();
      }, 90);
    } else if (!active && this.timer !== -1) {
      clearInterval(this.timer);
      this.timer = -1;
    }
  }

  @Monitor('store.nightRed', 'glowColor')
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

  private draw(): void {
    const w: number = this.ctx.width;
    const h: number = this.ctx.height;
    if (w <= 0 || h <= 0) {
      return;
    }
    this.ctx.clearRect(0, 0, w, h);
    const night: boolean = this.store.nightRed;
    const cx: number = w * 0.30;
    const cy: number = h / 2;
    const discR: number = Math.min(w, h) * 0.30;

    // Soft pulsing halo (ambient only).
    if (!night) {
      const halo: number = 0.18 + 0.10 * Math.sin(this.pulse);
      this.ctx.beginPath();
      this.ctx.arc(cx, cy, discR * 1.35, 0, Math.PI * 2);
      this.ctx.fillStyle = this.rgba(this.glowColor, halo * 0.6);
      this.ctx.fill();
    }
    this.ctx.beginPath();
    this.ctx.arc(cx, cy, discR, 0, Math.PI * 2);
    this.ctx.fillStyle = this.rgba(night ? '#FF2A2A' : this.glowColor, night ? 0.30 : 0.40);
    this.ctx.fill();

    // Flowing light bars.
    const bars: number = 5;
    const barW: number = 7;
    const gap: number = 9;
    const baseX: number = cx + discR * 0.85;
    const maxH: number = h * 0.62;
    const barColor: string = night ? '#FF2A2A' : this.glowColor;
    for (let i = 0; i < bars; i++) {
      const wave: number = Math.sin(this.pulse * 1.25 + i * 0.85);
      const bh: number = maxH * (0.28 + 0.32 * (wave + 1) / 2);
      const bx: number = baseX + i * (barW + gap);
      const by: number = cy - bh / 2;
      const grad = this.ctx.createLinearGradient(bx, by, bx, by + bh);
      grad.addColorStop(0, this.rgba(barColor, 0.20));
      grad.addColorStop(0.5, this.rgba(barColor, 0.85));
      grad.addColorStop(1, this.rgba(barColor, 0.20));
      this.ctx.fillStyle = grad;
      this.roundRect(bx, by, barW, bh, 3.5);
      this.ctx.fill();
    }
  }

  private roundRect(x: number, y: number, w: number, h: number, r: number): void {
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

  build() {
    Row({ space: 10 }) {
      Canvas(this.ctx)
        .width(this.compact ? 150 : 172)
        .height(this.compact ? 100 : 112)
        .onReady(() => {
          this.canvasReady = true;
          this.draw();
          this.syncAnimTimer();
        })
      Column({ space: 4 }) {
        Text('氛围流光')
          .fontSize(15)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.store.nightRed ? '#E6FF2A2A' : '#F5FFFFFF')
        Text('装饰动效 · 随主题变色')
          .fontSize(11)
          .fontColor(this.store.nightRed ? '#80FF3B30' : '#99FFFFFF')
      }
      .alignItems(HorizontalAlign.Start)
      .constraintSize({ maxWidth: 118 })
    }
    .alignItems(VerticalAlign.Center)
    .justifyContent(FlexAlign.Center)
  }
}
