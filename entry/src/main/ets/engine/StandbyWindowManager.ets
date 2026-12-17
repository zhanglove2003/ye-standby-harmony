import { window } from '@kit.ArkUI';
import { common } from '@kit.AbilityKit';
import { batteryInfo, BusinessError, commonEventManager } from '@kit.BasicServicesKit';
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
    this.win = await window.getLastWindow(context);
    await this.win.setWindowKeepScreenOn(true);
    await this.win.setWindowSystemBarEnable([]);
    await this.applyBrightness();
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
  }

  /**
   * Read the real battery level and charging state from the system.
   * applySideEffects=false seeds the initial state; true reacts to live events
   * (plugging cancels the unplug countdown, unplugging starts it).
   */
  private syncBattery(applySideEffects: boolean): void {
    const soc: number = batteryInfo.batterySOC;
    this.store.batteryLevel = soc >= 0 && soc <= 100 ? soc : -1;
    const status: batteryInfo.BatteryChargeState = batteryInfo.chargingStatus;
    if (status === batteryInfo.BatteryChargeState.NONE) {
      this.store.chargeLabel = '状态未知';
      this.cancelUnplugTimer();
      this.store.isCharging = false;
      return;
    }
    const charging: boolean = status === batteryInfo.BatteryChargeState.ENABLE ||
      status === batteryInfo.BatteryChargeState.FULL;
    if (applySideEffects && charging !== this.store.isCharging) {
      this.handleChargingChange(charging);
    } else {
      this.store.isCharging = charging;
    }
    this.store.chargeLabel = status === batteryInfo.BatteryChargeState.FULL ? '已充满' :
      (charging ? '充电中' : '未充电');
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
    this.batteryGeneration++;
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
    await this.win.setWindowSystemBarEnable(['status', 'navigation']);
  }
}
