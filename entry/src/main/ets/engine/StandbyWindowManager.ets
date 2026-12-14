import { window } from '@kit.ArkUI';
import { common } from '@kit.AbilityKit';
import { BusinessError, commonEventManager } from '@kit.BasicServicesKit';
import { ThemeStore } from './ThemeStore';

/**
 * Owns the standby window: immersive landscape, keep-screen-on, window brightness,
 * charging broadcast listening and restoring system defaults on exit.
 */
export class StandbyWindowManager {
  private win: window.Window | null = null;
  private store: ThemeStore = ThemeStore.get();
  private subscriber: commonEventManager.CommonEventSubscriber | null = null;

  async attach(context: common.UIAbilityContext): Promise<void> {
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
        this.store.isCharging = data.event === commonEventManager.Support.COMMON_EVENT_CHARGING;
      });
  }

  /** Restore system defaults when leaving the standby stage / going background. */
  async detach(): Promise<void> {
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
