import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';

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
  @Trace pomodoroSeconds: number = 25 * 60;
  @Trace pomodoroMode: string = 'focus';

  // ----- Anti burn-in offset (vp) -----
  @Trace burnInOffsetX: number = 0;
  @Trace burnInOffsetY: number = 0;

  // ----- Debug glow palette -----
  @Trace glowPalette: number = -1;

  // ----- Deep link entry -----
  @Trace deepLinkOpened: boolean = false;

  async init(context: common.Context): Promise<void> {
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
    await this.pref.put('presetId', this.presetId);
    await this.pref.put('nightRed', this.nightRed);
    await this.pref.put('windowBrightness', this.windowBrightness);
    await this.pref.put('guardEnabled', this.guardEnabled);
    await this.pref.put('antiTouchLock', this.antiTouchLock);
    await this.pref.put('privacyAccepted', this.privacyAccepted);
    await this.pref.put('slotClockIndex', this.slotClockIndex);
    await this.pref.put('slotRightIndex', this.slotRightIndex);
    await this.pref.flush();
  }
}
