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

  // ----- Debug music simulation -----
  @Trace simulatedAlbum: number = -1;

  // ----- Deep link entry -----
  @Trace deepLinkOpened: boolean = false;

  async init(context: common.Context): Promise<void> {
    this.pref = await preferences.getPreferences(context, { name: 'ye_settings' });
    this.presetId = (await this.pref.get('presetId', 'liquid_air')) as string;
    this.nightRed = (await this.pref.get('nightRed', false)) as boolean;
    this.windowBrightness = (await this.pref.get('windowBrightness', 1.0)) as number;
    this.guardEnabled = (await this.pref.get('guardEnabled', true)) as boolean;
    this.antiTouchLock = (await this.pref.get('antiTouchLock', false)) as boolean;
    this.privacyAccepted = (await this.pref.get('privacyAccepted', false)) as boolean;
    this.slotClockIndex = (await this.pref.get('slotClockIndex', 0)) as number;
    this.slotRightIndex = (await this.pref.get('slotRightIndex', 0)) as number;
  }

  /** Debug mock album selection; also lifts the cover's dominant color into the theme. */
  setSimulatedAlbum(index: number): void {
    this.simulatedAlbum = index;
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
