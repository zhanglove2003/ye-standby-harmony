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
  @Trace privacyAccepted: boolean = false;
  @Trace showControlCapsule: boolean = false;
  @Trace debugPanelVisible: boolean = false;

  // ----- Sensors / battery (debug-simulatable) -----
  @Trace ambientLux: number = 50;
  @Trace gyroAngle: number = 120;
  @Trace gyroSway: boolean = false;
  @Trace batteryLevel: number = 82;
  @Trace isCharging: boolean = true;

  // ----- Stage layout -----
  @Trace giantClock: boolean = false;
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
    // Fire all reads first so the preference IO overlaps, then apply.
    const pPreset = this.pref.get('presetId', 'liquid_air');
    const pNight = this.pref.get('nightRed', false);
    const pBrightness = this.pref.get('windowBrightness', 1.0);
    const pGuard = this.pref.get('guardEnabled', true);
    const pLock = this.pref.get('antiTouchLock', false);
    const pPrivacy = this.pref.get('privacyAccepted', false);
    const pClock = this.pref.get('slotClockIndex', 0);
    const pRight = this.pref.get('slotRightIndex', 0);
    this.presetId = (await pPreset) as string;
    this.nightRed = (await pNight) as boolean;
    this.windowBrightness = (await pBrightness) as number;
    this.guardEnabled = (await pGuard) as boolean;
    this.antiTouchLock = (await pLock) as boolean;
    this.privacyAccepted = (await pPrivacy) as boolean;
    this.slotClockIndex = (await pClock) as number;
    this.slotRightIndex = (await pRight) as number;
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
