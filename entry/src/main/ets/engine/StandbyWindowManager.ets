import { window } from '@kit.ArkUI';
import { common } from '@kit.AbilityKit';
import { BusinessError, commonEventManager } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { ThemeStore } from './ThemeStore';

const DOMAIN = 0x0001;
const TAG = 'StandbyWindowManager';

/**
 * Owns the standby window: immersive landscape, keep-screen-on, window brightness,
 * real battery/charging broadcast listening and restoring system defaults on exit.
 */
export class StandbyWindowManager {
  private static readonly UNPLUG_EXIT_MS: number = 10000;
  private win: window.Window | null = null;
  private context: common.UIAbilityContext | null = null;
  private store: ThemeStore = ThemeStore.get();
  private subscriber: commonEventManager.CommonEventSubscriber | null = null;
  private unplugTimer: number = -1;
  private batteryGeneration: number = 0;

  async attach(context: common.UIAbilityContext): Promise<void> {
    hilog.info(DOMAIN, TAG, 'attach: entering fullscreen landscape keep-on');
    this.context = context;
    this.syncBattery(false);
    this.subscribeBatteryAndCharging();
    try {
      this.win = await window.getLastWindow(context);
      await this.win.setWindowKeepScreenOn(true);
      await this.win.setWindowSystemBarEnable([]);
      await this.applyBrightness();
    } catch (err) {
      hilog.warn(DOMAIN, TAG, 'attach window failed: %{public}s', JSON.stringify(err));
    }
  }

  async applyBrightness(): Promise<void> {
    if (this.win === null) {
      return;
    }
    try {
      const target: number = this.store.nightRed ? 0.08 : this.store.windowBrightness;
      await this.win.setWindowBrightness(target);
    } catch (err) {
      hilog.warn(DOMAIN, TAG, 'applyBrightness failed: %{public}s', JSON.stringify(err));
    }
  }

  async setKeepScreenOn(on: boolean): Promise<void> {
    if (this.win === null) {
      return;
    }
    try {
      await this.win.setWindowKeepScreenOn(on);
    } catch (err) {
      hilog.warn(DOMAIN, TAG, 'setKeepScreenOn failed: %{public}s', JSON.stringify(err));
    }
  }

  private async subscribeBatteryAndCharging(): Promise<void> {
    if (this.subscriber !== null) {
      return;
    }
    const events: string[] = [
      commonEventManager.Support.COMMON_EVENT_BATTERY_CHANGED,
      commonEventManager.Support.COMMON_EVENT_CHARGING,
      commonEventManager.Support.COMMON_EVENT_DISCHARGING
    ];
    const generation = this.batteryGeneration;
    try {
      const subscriber = await commonEventManager.createSubscriber({ events: events });
      if (generation !== this.batteryGeneration) {
        return;
      }
      this.subscriber = subscriber;
      commonEventManager.subscribe(subscriber,
        (err: BusinessError, data: commonEventManager.CommonEventData) => {
          if (generation !== this.batteryGeneration) {
            return;
          }
          if (err) {
            hilog.warn(DOMAIN, TAG, 'battery event error: %{public}s', JSON.stringify(err));
            return;
          }
          this.syncBattery(true);
        });
      this.syncBattery(true);
    } catch (err) {
      hilog.warn(DOMAIN, TAG, 'subscribeBatteryAndCharging failed: %{public}s', JSON.stringify(err));
    }
  }

  /**
   * Read the real battery level and charging state from the system.
   * applySideEffects=false seeds the initial state; true reacts to live events
   * (plugging cancels the unplug countdown, unplugging starts it).
   */
  private syncBattery(applySideEffects: boolean): void {
    const prevCharging: boolean = this.store.isCharging;
    this.store.syncBatterySnapshot();
    if (this.store.chargeLabel === '状态未知') {
      this.cancelUnplugTimer();
      return;
    }
    if (applySideEffects && this.store.isCharging !== prevCharging) {
      const snapshotLabel: string = this.store.chargeLabel;
      this.handleChargingChange(this.store.isCharging);
      if (snapshotLabel === '已充满') {
        this.store.chargeLabel = snapshotLabel;
      }
    }
  }

  /**
   * Single entry for real charging broadcasts and Debug-panel simulation.
   * Plugging in cancels the unplug countdown; unplugging for 10s exits standby
   * (cancels keep-screen-on and restores system brightness).
   */
  handleChargingChange(charging: boolean): void {
    this.store.isCharging = charging;
    this.store.chargeLabel = charging ? '充电中' : '未充电';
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
    try {
      await this.win.setWindowKeepScreenOn(true);
      await this.applyBrightness();
    } catch (err) {
      hilog.warn(DOMAIN, TAG, 'restoreStandbyWindow failed: %{public}s', JSON.stringify(err));
    }
  }

  private async exitStandbyOnUnplug(): Promise<void> {
    hilog.info(DOMAIN, TAG, 'Unplugged for 10s: exiting standby and restoring system defaults');
    await this.detach();
    if (this.context !== null) {
      try {
        this.context.terminateSelf();
      } catch (err) {
        hilog.warn(DOMAIN, TAG, 'terminateSelf failed: %{public}s', JSON.stringify(err));
      }
    }
  }

  /** Restore system defaults when leaving the standby stage / going background. */
  async detach(): Promise<void> {
    this.batteryGeneration++;
    hilog.info(DOMAIN, TAG, 'detach: restoring system defaults');
    this.cancelUnplugTimer();
    if (this.subscriber !== null) {
      try {
        commonEventManager.unsubscribe(this.subscriber);
      } catch (err) {
        hilog.warn(DOMAIN, TAG, 'unsubscribe failed: %{public}s', JSON.stringify(err));
      }
      this.subscriber = null;
    }
    if (this.win === null) {
      return;
    }
    try {
      await this.win.setWindowKeepScreenOn(false);
      await this.win.setWindowBrightness(-1);
      await this.win.setWindowSystemBarEnable(['status', 'navigation']);
    } catch (err) {
      hilog.warn(DOMAIN, TAG, 'detach window restore failed: %{public}s', JSON.stringify(err));
    }
  }
}
