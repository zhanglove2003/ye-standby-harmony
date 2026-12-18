import { sensor } from '@kit.SensorServiceKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { ThemeStore } from './ThemeStore';

const DOMAIN = 0x0001;
const TAG = 'SensorDirector';
const AMBIENT_LOW = 5;
const AMBIENT_HIGH = 15;
const AMBIENT_DEBOUNCE_MS = 5000;
const IDLE_SLEEP_MS = 15000;
const SWAY_TICK_MS = 60;

/**
 * Ambient light 5s debounce -> night red mode.
 * Gyroscope low-pass filtered highlight angle + 15s idle auto-unregister.
 * Missing sensors silently degrade (try/catch at hardware boundary).
 */
export class SensorDirector {
  private store: ThemeStore = ThemeStore.get();
  private ambientRegistered: boolean = false;
  private gyroRegistered: boolean = false;
  private gyroUnavailable: boolean = false;
  private ambientTimer: number = -1;
  private pendingNight: boolean | null = null;
  private idleTimer: number = -1;
  private swayTimer: number = -1;
  private swayPhase: number = 0;
  private gyroFiltered: number = 0;
  private ambientCb: ((data: sensor.LightResponse) => void) | null = null;
  private gyroCb: ((data: sensor.GyroscopeResponse) => void) | null = null;
  private simulatedLux: boolean = false;
  onNightRedChange: (() => void) | null = null;

  start(): void {
    this.registerAmbient();
    this.touch();
  }

  /** Call on any user interaction: wake from sleep, re-arm 15s timer, re-enable gyro. */
  touch(): void {
    if (this.store.idleSleeping) {
      this.store.idleSleeping = false;
    }
    this.armIdleTimer();
    this.registerGyro();
  }

  /** Debug: override the hardware light sensor with a simulated lux value. */
  feedSimulatedLux(lux: number): void {
    this.simulatedLux = true;
    this.feedLux(lux);
  }

  /** Debug: hand control back to the real ambient light sensor. */
  useRealSensor(): void {
    this.simulatedLux = false;
  }

  /** Feed a light reading (real sensor or debug simulation) into the 5s debounce. */
  feedLux(lux: number): void {
    this.store.ambientLux = lux;
    let want: boolean | null = null;
    if (lux < AMBIENT_LOW) {
      want = true;
    } else if (lux > AMBIENT_HIGH) {
      want = false;
    }
    if (want === null || this.store.nightRed === want) {
      this.cancelAmbient();
      return;
    }
    if (this.pendingNight === want && this.ambientTimer !== -1) {
      return;
    }
    this.cancelAmbient();
    this.pendingNight = want;
    this.ambientTimer = setTimeout(() => {
      this.ambientTimer = -1;
      if (this.pendingNight !== null) {
        this.store.nightRed = this.pendingNight;
        this.pendingNight = null;
        if (this.onNightRedChange !== null) {
          this.onNightRedChange();
        }
      }
    }, AMBIENT_DEBOUNCE_MS);
  }

  /** Debug: simulate gyroscope swaying between 90 and 180 degrees. */
  setGyroSway(on: boolean): void {
    this.store.gyroSway = on;
    if (on) {
      if (this.swayTimer !== -1) {
        return;
      }
      this.swayTimer = setInterval(() => {
        this.swayPhase += 0.06;
        this.store.gyroAngle = 135 + 45 * Math.sin(this.swayPhase);
      }, SWAY_TICK_MS);
    } else if (this.swayTimer !== -1) {
      clearInterval(this.swayTimer);
      this.swayTimer = -1;
    }
  }

  stop(): void {
    this.cancelAmbient();
    if (this.idleTimer !== -1) {
      clearTimeout(this.idleTimer);
      this.idleTimer = -1;
    }
    this.setGyroSway(false);
    this.unregisterAmbient();
    this.unregisterGyro();
  }

  private cancelAmbient(): void {
    if (this.ambientTimer !== -1) {
      clearTimeout(this.ambientTimer);
      this.ambientTimer = -1;
    }
    this.pendingNight = null;
  }

  private armIdleTimer(): void {
    if (this.idleTimer !== -1) {
      clearTimeout(this.idleTimer);
      this.idleTimer = -1;
    }
    if (!this.store.guardEnabled) {
      return;
    }
    this.idleTimer = setTimeout(() => {
      this.idleTimer = -1;
      this.store.idleSleeping = true;
      this.unregisterGyro();
    }, IDLE_SLEEP_MS);
  }

  private registerAmbient(): void {
    if (this.ambientRegistered) {
      return;
    }
    try {
      this.ambientCb = (data: sensor.LightResponse) => {
        if (this.simulatedLux) {
          return;
        }
        this.feedLux(data.intensity);
      };
      sensor.on(sensor.SensorId.AMBIENT_LIGHT, this.ambientCb);
      this.ambientRegistered = true;
    } catch (e) {
      hilog.warn(DOMAIN, TAG, 'ambient light sensor unavailable: %{public}s', JSON.stringify(e));
    }
  }

  private unregisterAmbient(): void {
    if (!this.ambientRegistered || this.ambientCb === null) {
      return;
    }
    try {
      sensor.off(sensor.SensorId.AMBIENT_LIGHT, this.ambientCb);
    } catch (e) {
      hilog.warn(DOMAIN, TAG, 'ambient off failed: %{public}s', JSON.stringify(e));
    }
    this.ambientRegistered = false;
    this.ambientCb = null;
  }

  private registerGyro(): void {
    if (this.gyroRegistered || this.gyroUnavailable || this.store.idleSleeping) {
      return;
    }
    try {
      this.gyroCb = (data: sensor.GyroscopeResponse) => {
        this.gyroFiltered = this.gyroFiltered * 0.85 + data.x * 0.15;
        let angle: number = this.store.gyroAngle + this.gyroFiltered * 2;
        while (angle < 0) {
          angle += 360;
        }
        this.store.gyroAngle = angle % 360;
      };
      sensor.on(sensor.SensorId.GYROSCOPE, this.gyroCb);
      this.gyroRegistered = true;
    } catch (e) {
      this.gyroUnavailable = true;
      hilog.warn(DOMAIN, TAG, 'gyroscope unavailable: %{public}s', JSON.stringify(e));
    }
  }

  private unregisterGyro(): void {
    if (!this.gyroRegistered || this.gyroCb === null) {
      return;
    }
    try {
      sensor.off(sensor.SensorId.GYROSCOPE, this.gyroCb);
    } catch (e) {
      hilog.warn(DOMAIN, TAG, 'gyro off failed: %{public}s', JSON.stringify(e));
    }
    this.gyroRegistered = false;
    this.gyroCb = null;
  }
}
