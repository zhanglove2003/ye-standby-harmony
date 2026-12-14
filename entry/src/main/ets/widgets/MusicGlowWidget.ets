import { ThemeStore } from '../engine/ThemeStore';

interface MockAlbum {
  title: string;
  artist: string;
  colors: string[];
}

const MOCK_ALBUMS: MockAlbum[] = [
  { title: 'Blue Hour', artist: 'Liquid Tapes', colors: ['#4DA3FF', '#1B4F9C'] },
  { title: 'Amber Drive', artist: 'Retro Waves', colors: ['#FFB45C', '#FF6B3C'] },
  { title: 'Violet Echo', artist: 'Neon Vinyl', colors: ['#C86BFF', '#FF6BD6'] }
];

/**
 * Music glow widget: shows the playing album's cover with a pulsing glow and
 * equalizer bars (drawn on a Canvas to avoid per-frame state churn). Without a
 * playback session (or permission) it degrades to a quiet hint card.
 */
@ComponentV2
export struct MusicGlowWidget {
  private store: ThemeStore = ThemeStore.get();
  @Param nightRed: boolean = false;
  @Param glowColor: string = '#4DA3FF';
  @Param idleSleeping: boolean = false;
  @Param compact: boolean = false;
  private timer: number = -1;
  private pulse: number = 0;
  private settings: RenderingContextSettings = new RenderingContextSettings(true);
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings);

  aboutToAppear(): void {
    this.timer = setInterval(() => {
      if (this.store.idleSleeping) {
        return;
      }
      this.pulse = (this.pulse + 0.07) % (Math.PI * 2);
      this.draw();
    }, 60);
  }

  aboutToDisappear(): void {
    if (this.timer !== -1) {
      clearInterval(this.timer);
      this.timer = -1;
    }
  }

  private album(): MockAlbum {
    const idx: number = this.store.simulatedAlbum;
    if (idx >= 0 && idx < MOCK_ALBUMS.length) {
      return MOCK_ALBUMS[idx];
    }
    return MOCK_ALBUMS[0];
  }

  private draw(): void {
    const w: number = this.ctx.width;
    const h: number = this.ctx.height;
    if (w <= 0 || h <= 0 || this.store.simulatedAlbum < 0) {
      return;
    }
    this.ctx.clearRect(0, 0, w, h);
    const night: boolean = this.store.nightRed;
    const coverW: number = Math.min(w * 0.42, 84);
    const coverH: number = Math.min(h - 10, 84);
    const cx: number = w * 0.26;
    const cy: number = h / 2;

    // Pulsing glow disc behind the cover
    if (!night) {
      const glowAlpha: number = 0.28 + 0.18 * Math.sin(this.pulse);
      this.ctx.beginPath();
      this.ctx.arc(cx, cy, coverW * 0.78, 0, Math.PI * 2);
      this.ctx.fillStyle = this.rgba(this.glowColor, glowAlpha);
      this.ctx.fill();
    }

    // Album cover
    const grad = this.ctx.createLinearGradient(cx - coverW / 2, cy - coverH / 2, cx + coverW / 2, cy + coverH / 2);
    const cols: string[] = this.album().colors;
    grad.addColorStop(0, night ? '#8A1414' : cols[0]);
    grad.addColorStop(1, night ? '#2A0808' : cols[1]);
    this.ctx.fillStyle = grad;
    this.roundRect(cx - coverW / 2, cy - coverH / 2, coverW, coverH, 14);
    this.ctx.fill();

    // Equalizer bars
    const baseX: number = w * 0.54;
    const baseY: number = h / 2 + 22;
    const barColor: string = night ? '#FF2A2A' : this.glowColor;
    for (let i = 0; i < 3; i++) {
      const bh: number = 10 + 22 * Math.abs(Math.sin(this.pulse + i * 0.9));
      const bx: number = baseX + i * 14;
      this.ctx.fillStyle = this.rgba(barColor, 0.85);
      this.roundRect(bx, baseY - bh, 7, bh, 3.5);
      this.ctx.fill();
    }
  }

  private rgba(hex: string, alpha: number): string {
    const r: number = parseInt(hex.substring(1, 3), 16);
    const g: number = parseInt(hex.substring(3, 5), 16);
    const b: number = parseInt(hex.substring(5, 7), 16);
    return 'rgba(' + r + ',' + g + ',' + b + ',' + alpha + ')';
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
    if (this.store.simulatedAlbum < 0) {
      // Graceful fallback: no active playback session / no permission
      Column({ space: 8 }) {
        Text('🎵').fontSize(30).opacity(0.7)
        Text('音乐封面光晕').fontSize(15).fontColor(this.store.nightRed ? '#CCFF2A2A' : '#E6FFFFFF')
        Text('未检测到播放会话（未播放 / 无权限）').fontSize(11)
          .fontColor(this.store.nightRed ? '#80FF3B30' : '#80FFFFFF')
      }
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)
    } else {
      Row({ space: 8 }) {
        Canvas(this.ctx)
          .width(this.compact ? 132 : 150)
          .height(this.compact ? 96 : 108)
          .onReady(() => {
            this.draw();
          })
        Column({ space: 4 }) {
          Text(this.album().title)
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .fontColor(this.store.nightRed ? '#E6FF2A2A' : '#F5FFFFFF')
          Text(this.album().artist)
            .fontSize(11)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .fontColor(this.store.nightRed ? '#80FF3B30' : '#99FFFFFF')
        }
        .alignItems(HorizontalAlign.Start)
        .constraintSize({ maxWidth: 96 })
      }
      .alignItems(VerticalAlign.Center)
      .justifyContent(FlexAlign.Center)
    }
  }
}
