import { AbilityConstant, ConfigurationConstant, UIAbility, Want } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { window } from '@kit.ArkUI';
import { ThemeStore } from '../engine/ThemeStore';

const DOMAIN = 0x0000;
const TAG = 'YeEntryAbility';
const DEEP_LINK_PREFIX = 'yeliquid://standby/open';

export default class EntryAbility extends UIAbility {
  private storeInit: Promise<void> = Promise.resolve();

  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    try {
      this.context.getApplicationContext().setColorMode(ConfigurationConstant.ColorMode.COLOR_MODE_DARK);
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'Failed to set dark colorMode: %{public}s', JSON.stringify(err));
    }
    if (want.uri !== undefined && want.uri.startsWith(DEEP_LINK_PREFIX)) {
      ThemeStore.get().deepLinkOpened = true;
      hilog.info(DOMAIN, TAG, 'Deep link opened: %{public}s', want.uri);
    }
    // Start reading persisted settings immediately so it overlaps with window
    // creation; the first frame then paints final state instead of defaults.
    this.storeInit = ThemeStore.get().init(this.context);
    hilog.info(DOMAIN, TAG, 'Ability onCreate');
  }

  onDestroy(): void {
    hilog.info(DOMAIN, TAG, 'Ability onDestroy');
  }

  async onWindowStageCreate(windowStage: window.WindowStage): Promise<void> {
    hilog.info(DOMAIN, TAG, 'Ability onWindowStageCreate');
    // Apply fullscreen layout and hide system bars before content loads, so the
    // first frame is already the final layout and does not reflow afterwards.
    const mainWindow: window.Window = windowStage.getMainWindowSync();
    await mainWindow.setWindowLayoutFullScreen(true);
    await mainWindow.setWindowSystemBarEnable([]);
    await this.storeInit;
    windowStage.loadContent('pages/StandbyStagePage', (err) => {
      if (err.code) {
        hilog.error(DOMAIN, TAG, 'Failed to load content: %{public}s', JSON.stringify(err));
        return;
      }
      hilog.info(DOMAIN, TAG, 'Succeeded in loading StandbyStagePage');
    });
  }

  onWindowStageDestroy(): void {
    hilog.info(DOMAIN, TAG, 'Ability onWindowStageDestroy');
  }

  onForeground(): void {
    hilog.info(DOMAIN, TAG, 'Ability onForeground');
  }

  onBackground(): void {
    hilog.info(DOMAIN, TAG, 'Ability onBackground');
  }
}
