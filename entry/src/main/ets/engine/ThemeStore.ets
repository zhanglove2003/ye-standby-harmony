import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { batteryInfo } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const DOMAIN = 0x0001;
const TAG = 'ThemeStore';
const FOCUS_SECONDS = 25 * 60;
const BREAK_SECONDS = 5 * 60;

function pad2(n: number): string {
  return n < 10 ? '0' + n : '' + n;
}

/**
 * Global observable state for Ye (液) standby clock.
 * ArkTS state management V2: only @Trace fields re-render their consumers.
 */
@ObservedV2
export class ThemeStore {
  private static instance: ThemeStore | null = null;

  static get(): ThemeStore {
    if (ThemeStore.instance === null) {
      ThemeStore.instance = new ThemeStore();
    }
    return ThemeStore.instance;
  }

  private pref: preferences.Preferences | null = null;

  // ----- Preset / appearance -----
  @Trace presetId: string = 'liquid_air';
  @Trace nightRed: boolean = false;
  @Trace windowBrightness: number = 1.0;
  @Trace accentGlowColor: string = '#4DA3FF';
  @Trace accentGlowSoft: string = '#334DA3FF';

  // ----- UX / guards -----
  @Trace guardEnabled: boolean = true;
  @Trace antiTouchLock: boolean = false;
  @Trace idleSleeping: boolean = false;
  @Trace ambientAnimReady: boolean = false;
  @Trace privacyAccepted: boolean = false;
  @Trace showControlCapsule: boolean = false;
  @Trace debugPanelVisible: boolean = false;

  // ----- Sensors / battery (debug-simulatable) -----
  @Trace ambientLux: number = 50;
  @Trace gyroAngle: number = 120;
  @Trace gyroSway: boolean = false;
  @Trace batteryLevel: number = -1;
  @Trace chargeLabel: string = '状态未知';
  @Trace isCharging: boolean = false;

  // ----- Stage layout -----
  @Trace giantClock: boolean = false;
  @Trace clockTime: string = '--:--';
  @Trace clockDate: string = '';
  @Trace slotClockIndex: number = 0;
  @Trace slotRightIndex: number = 0;

  // ----- Pomodoro -----
  @Trace pomodoroRunning: boolean = false;
  @Trace pomodoroSeconds: number = FOCUS_SECONDS;
  @Trace pomodoroMode: string = 'focus';
  @Trace pomodoroEndAtMs: number = 0;

  // ----- Anti burn-in offset (vp) -----
  @Trace burnInOffsetX: number = 0;
  @Trace burnInOffsetY: number = 0;

  // ----- Debug glow palette -----
  @Trace glowPalette: number = -1;

  // ----- Deep link entry -----
  @Trace deepLinkOpened: boolean = false;

  /** Update clock time and date from current local wall clock. */
  syncClockNow(): void {
    const now = new Date();
    const nextTime = pad2(now.getHours()) + ':' + pad2(now.getMinutes());
    const nextDate = now.getFullYear() + '-' + pad2(now.getMonth() + 1) + '-' + pad2(now.getDate());
    if (this.clockTime !== nextTime) {
      this.clockTime = nextTime;
    }
    if (this.clockDate !== nextDate) {
      this.clockDate = nextDate;
    }
  }

  /** Synchronously snapshot battery SOC and charge label without side effects. */
  syncBatterySnapshot(): void {
    try {
      const soc: number = batteryInfo.batterySOC;
      this.batteryLevel = soc >= 0 && soc <= 100 ? soc : -1;
      const status: batteryInfo.BatteryChargeState = batteryInfo.chargingStatus;
      if (status === batteryInfo.BatteryChargeState.NONE) {
        this.chargeLabel = '状态未知';
        this.isCharging = false;
        return;
      }
      const charging: boolean = status === batteryInfo.BatteryChargeState.ENABLE ||
        status === batteryInfo.BatteryChargeState.FULL;
      this.isCharging = charging;
      this.chargeLabel = status === batteryInfo.BatteryChargeState.FULL ? '已充满' :
        (charging ? '充电中' : '未充电');
    } catch (err) {
      hilog.warn(DOMAIN, TAG, 'syncBatterySnapshot failed: %{public}s', JSON.stringify(err));
    }
  }

  /** Start or resume the Pomodoro countdown anchored to an absolute end timestamp. */
  startOrResumePomodoro(now: number = Date.now()): void {
    if (this.pomodoroRunning) {
      this.syncPomodoro(now);
      return;
    }
    const baseSeconds = this.pomodoroSeconds > 0
      ? this.pomodoroSeconds
      : (this.pomodoroMode === 'focus' ? FOCUS_SECONDS : BREAK_SECONDS);
    this.pomodoroSeconds = baseSeconds;
    this.pomodoroEndAtMs = now + baseSeconds * 1000;
    this.pomodoroRunning = true;
  }

  /** Pause the Pomodoro countdown after capturing remaining seconds from wall clock. */
  pausePomodoro(now: number = Date.now()): void {
    this.syncPomodoro(now);
    this.pomodoroRunning = false;
    this.pomodoroEndAtMs = 0;
  }

  /** Reset Pomodoro back to a fresh 25-minute focus session. */
  resetPomodoro(): void {
    this.pomodoroRunning = false;
    this.pomodoroEndAtMs = 0;
    this.pomodoroMode = 'focus';
    this.pomodoroSeconds = FOCUS_SECONDS;
  }

  /**
   * Reconcile remaining Pomodoro seconds using absolute wall-clock delta so
   * power-saving sleep or background timer throttling never pauses the timer.
   * Returns true if the active phase completed during this sync.
   */
  syncPomodoro(now: number = Date.now()): boolean {
    if (!this.pomodoroRunning || this.pomodoroEndAtMs <= 0) {
      return false;
    }
    const remainingMs = this.pomodoroEndAtMs - now;
    if (remainingMs > 0) {
      const nextSeconds = Math.ceil(remainingMs / 1000);
      if (nextSeconds !== this.pomodoroSeconds) {
        this.pomodoroSeconds = nextSeconds;
      }
      return false;
    }
    this.pomodoroRunning = false;
    this.pomodoroEndAtMs = 0;
    this.pomodoroMode = this.pomodoroMode === 'focus' ? 'break' : 'focus';
    this.pomodoroSeconds = this.pomodoroMode === 'focus' ? FOCUS_SECONDS : BREAK_SECONDS;
    return true;
  }

  async init(context: common.Context): Promise<void> {
    try {
      this.pref = await preferences.getPreferences(context, { name: 'ye_settings' });
      const settings = await this.pref.getAll() as Record<string, preferences.ValueType>;
      this.presetId = (settings['presetId'] ?? 'liquid_air') as string;
      this.nightRed = (settings['nightRed'] ?? false) as boolean;
      this.windowBrightness = (settings['windowBrightness'] ?? 1.0) as number;
      this.guardEnabled = (settings['guardEnabled'] ?? true) as boolean;
      this.antiTouchLock = (settings['antiTouchLock'] ?? false) as boolean;
      this.privacyAccepted = (settings['privacyAccepted'] ?? false) as boolean;
      this.slotClockIndex = (settings['slotClockIndex'] ?? 0) as number;
      this.slotRightIndex = (settings['slotRightIndex'] ?? 0) as number;
    } catch (err) {
      hilog.warn(DOMAIN, TAG, 'init preferences failed: %{public}s', JSON.stringify(err));
    }
  }

  /** Debug glow palette selection; tints the ambient glow color. */
  setGlowPalette(index: number): void {
    this.glowPalette = index;
    if (index === 0) {
      this.accentGlowColor = '#4DA3FF';
    } else if (index === 1) {
      this.accentGlowColor = '#FF9F4D';
    } else if (index === 2) {
      this.accentGlowColor = '#C86BFF';
    }
  }

  async persist(): Promise<void> {
    if (this.pref === null) {
      return;
    }
    try {
      await this.pref.put('presetId', this.presetId);
      await this.pref.put('nightRed', this.nightRed);
      await this.pref.put('windowBrightness', this.windowBrightness);
      await this.pref.put('guardEnabled', this.guardEnabled);
      await this.pref.put('antiTouchLock', this.antiTouchLock);
      await this.pref.put('privacyAccepted', this.privacyAccepted);
      await this.pref.put('slotClockIndex', this.slotClockIndex);
      await this.pref.put('slotRightIndex', this.slotRightIndex);
      await this.pref.flush();
    } catch (err) {
      hilog.warn(DOMAIN, TAG, 'persist preferences failed: %{public}s', JSON.stringify(err));
    }
  }
}
