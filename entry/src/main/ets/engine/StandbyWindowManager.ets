import { window } from '@kit.ArkUI';
import { common } from '@kit.AbilityKit';
import { BusinessError, commonEventManager } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { ThemeStore } from './ThemeStore';

const DOMAIN = 0x0001;
const TAG = 'StandbyWindowManager';

/**
 * Owns the standby window: immersive landscape, keep-screen-on, window brightness,
 * charging broadcast listening and restoring system defaults on exit.
 */
export class StandbyWindowManager {
  private static readonly UNPLUG_EXIT_MS: number = 10000;
  private win: window.Window | null = null;
  private context: common.UIAbilityContext | null = null;
  private store: ThemeStore = ThemeStore.get();
  private subscriber: commonEventManager.CommonEventSubscriber | null = null;
  private unplugTimer: number = -1;

  async attach(context: common.UIAbilityContext): Promise<void> {
    hilog.info(DOMAIN, TAG, 'attach: entering fullscreen landscape keep-on');
    this.context = context;
    this.win = await window.getLastWindow(context);
    await this.win.setWindowKeepScreenOn(true);
    await this.win.setWindowLayoutFullScreen(true);
    await this.win.setWindowSystemBarEnable([]);
    await this.win.setPreferredOrientation(window.Orientation.AUTO_ROTATION_LANDSCAPE);
    await this.applyBrightness();
    await this.subscribeCharging();
  }

  async applyBrightness(): Promise<void> {
    if (this.win === null) {
      return;
    }
    const target: number = this.store.nightRed ? 0.08 : this.store.windowBrightness;
    await this.win.setWindowBrightness(target);
  }

  async setKeepScreenOn(on: boolean): Promise<void> {
    if (this.win === null) {
      return;
    }
    await this.win.setWindowKeepScreenOn(on);
  }

  private async subscribeCharging(): Promise<void> {
    if (this.subscriber !== null) {
      return;
    }
    const events: string[] = [
      commonEventManager.Support.COMMON_EVENT_CHARGING,
      commonEventManager.Support.COMMON_EVENT_DISCHARGING
    ];
    this.subscriber = await commonEventManager.createSubscriber({ events: events });
    commonEventManager.subscribe(this.subscriber,
      (err: BusinessError, data: commonEventManager.CommonEventData) => {
        if (err) {
          return;
        }
        this.handleChargingChange(data.event === commonEventManager.Support.COMMON_EVENT_CHARGING);
      });
  }

  /**
   * Single entry for real charging broadcasts and Debug-panel simulation.
   * Plugging in cancels the unplug countdown; unplugging for 10s exits standby
   * (cancels keep-screen-on and restores system brightness).
   */
  handleChargingChange(charging: boolean): void {
    this.store.isCharging = charging;
    if (charging) {
      this.cancelUnplugTimer();
      this.restoreStandbyWindow();
      return;
    }
    if (this.unplugTimer < 0) {
      this.unplugTimer = setTimeout(() => {
        this.unplugTimer = -1;
        this.exitStandbyOnUnplug();
      }, StandbyWindowManager.UNPLUG_EXIT_MS);
    }
  }

  private cancelUnplugTimer(): void {
    if (this.unplugTimer >= 0) {
      clearTimeout(this.unplugTimer);
      this.unplugTimer = -1;
    }
  }

  private async restoreStandbyWindow(): Promise<void> {
    if (this.win === null) {
      return;
    }
    await this.win.setWindowKeepScreenOn(true);
    await this.applyBrightness();
  }

  private async exitStandbyOnUnplug(): Promise<void> {
    hilog.info(DOMAIN, TAG, 'Unplugged for 10s: exiting standby and restoring system defaults');
    await this.detach();
    if (this.context !== null) {
      this.context.terminateSelf();
    }
  }

  /** Restore system defaults when leaving the standby stage / going background. */
  async detach(): Promise<void> {
    hilog.info(DOMAIN, TAG, 'detach: restoring system defaults');
    this.cancelUnplugTimer();
    if (this.subscriber !== null) {
      commonEventManager.unsubscribe(this.subscriber);
      this.subscriber = null;
    }
    if (this.win === null) {
      return;
    }
    await this.win.setWindowKeepScreenOn(false);
    await this.win.setWindowBrightness(-1);
    await this.win.setPreferredOrientation(window.Orientation.UNSPECIFIED);
    await this.win.setWindowSystemBarEnable(['status', 'navigation']);
  }
}
