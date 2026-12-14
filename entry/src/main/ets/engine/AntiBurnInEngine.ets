import { ThemeStore } from './ThemeStore';

const MOVE_INTERVAL_MS = 60000;
const MOVE_DURATION_MS = 800;
const MOVE_STEP_MS = 20;
const SAFE_RANGE = 10;

/**
 * Anti burn-in: every 60s smoothly shifts main content inside [-10vp, +10vp]
 * over 800ms, cycling four corners.
 */
export class AntiBurnInEngine {
  private store: ThemeStore = ThemeStore.get();
  private timer: number = -1;
  private animTimer: number = -1;
  private index: number = 0;
  private readonly targetsX: number[] = [-SAFE_RANGE, SAFE_RANGE, SAFE_RANGE, -SAFE_RANGE];
  private readonly targetsY: number[] = [-SAFE_RANGE, -SAFE_RANGE, SAFE_RANGE, SAFE_RANGE];

  start(): void {
    if (this.timer !== -1) {
      return;
    }
    this.timer = setInterval(() => {
      this.step();
    }, MOVE_INTERVAL_MS);
  }

  stop(): void {
    if (this.timer !== -1) {
      clearInterval(this.timer);
      this.timer = -1;
    }
    if (this.animTimer !== -1) {
      clearInterval(this.animTimer);
      this.animTimer = -1;
    }
  }

  /** Debug fast-forward: trigger one 60s micro move immediately. */
  triggerNow(): void {
    this.step();
  }

  private step(): void {
    if (this.animTimer !== -1) {
      clearInterval(this.animTimer);
      this.animTimer = -1;
    }
    const tx: number = this.targetsX[this.index];
    const ty: number = this.targetsY[this.index];
    this.index = (this.index + 1) % 4;
    const sx: number = this.store.burnInOffsetX;
    const sy: number = this.store.burnInOffsetY;
    const steps: number = Math.floor(MOVE_DURATION_MS / MOVE_STEP_MS);
    let i: number = 0;
    this.animTimer = setInterval(() => {
      i++;
      const t: number = Math.min(1, i / steps);
      const e: number = t < 0.5 ? 2 * t * t : 1 - Math.pow(-2 * t + 2, 2) / 2;
      this.store.burnInOffsetX = sx + (tx - sx) * e;
      this.store.burnInOffsetY = sy + (ty - sy) * e;
      if (i >= steps) {
        this.store.burnInOffsetX = tx;
        this.store.burnInOffsetY = ty;
        clearInterval(this.animTimer);
        this.animTimer = -1;
      }
    }, MOVE_STEP_MS);
  }
}
