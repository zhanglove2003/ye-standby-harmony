# 液（Ye）· 鸿蒙液态玻璃待机台钟 — 项目开发总纲与实施手册

> 本文档为 `C:\Users\Snow\Desktop\ye_1.md` 的仓库内归档版本，作为开发唯一依据。

## 1. 立项锁定档案

| 维度 | 最终锁定配置 |
| :--- | :--- |
| 应用名称 | **液**（英文：**Ye**，副标题：液 · 液态玻璃待机台钟） |
| 包名 | `com.yeliquid.standby` |
| 应用图标 | 鸿蒙分层图标 `layered_image`：纯黑背景 + 前景液态玻璃圆环/胶囊 + 悬浮 `09:41` + 左上镜面高光 |
| 技术栈 | HarmonyOS Stage 模型 + ArkTS 状态管理 V2（`@ComponentV2` / `@ObservedV2` / `@Trace`） |
| V1.0 适配 | 直板手机正反横屏（布局预留断点） |
| V1.0 网络与商业模式 | 100% 纯离线、零后端、完全免费无广告 |
| 上架主体 | 个人开发者账号（华为 AppGallery） |
| 无真机闭环 | DevEco Studio 本地模拟器 + 内置 Debug 仿真面板 + AGC 云调试/云测试 |

## 2. 合规双轨架构

- **轨道 A（V1.0 主线）**：全屏沉浸式液态待机台钟 App，纯黑 OLED 背景 `#000000` + `setWindowKeepScreenOn(true)` 常亮 + 15 秒保姆向导引导用户绑定系统「智慧场景」插电自动拉起。
- **轨道 B（V2.0 加分项）**：`@kit.FormKit` 2×2 原生待机屏保卡片。

## 3. Liquid Glass 视觉规范

| 维度 | 日间液态模式 | 夜间红光模式 |
| :--- | :--- | :--- |
| 主背景 | `#000000` | `#000000`（严格纯黑） |
| 底层流光 | 径向渐变 15%~25% | 关闭 0% |
| 玻璃基底 `backgroundEffect` | radius 42, saturation 1.45, brightness 1.08, color `#18FFFFFF` | radius 16, saturation 1.0, brightness 0.6, color `#12FF1E1E` |
| 高光描边 `overlay` | strokeWidth 1.2vp，线性渐变（`#7AFFFFFF → #14FFFFFF → #40FFFFFF`） | strokeWidth 1.0vp，柔红微光（`#4DFF2A2A → #0DFFFFFF → #26FF2A2A`） |
| 主数字 / 次级文字 | `#F5FFFFFF` / `#99FFFFFF` | `#E6FF2A2A` / `#80FF3B30` |

- 同心圆角：外层玻璃卡片 32vp，内圆角 = 外圆角 − 边距。
- 等宽数字：所有时间/倒计时/电量开启 `fontFeature: '"tnum" 1'`。
- 弹簧曲线：按压缩放 `0.96`、胶囊弹层统一 `curves.springMotion(0.32, 0.75)`。

## 4. 傻瓜式体验与零崩溃铁律

1. 冷启动 3 秒见效，同意隐私协议后零敏感权限申请，直接进入默认 `Liquid Air` 双联待机台；媒体权限仅主动点音乐卡片时懒请求。
2. 5 套大师一键预设：`Liquid Air`（默认）、`Crimson Night`、`Flip Retro`、`Vinyl Glow`、`OLED Zero`。
3. 极简三手势：单击空白无响应；左右滑切换双联组件台↔全屏巨幕时钟；上下滑切换槽位组件/巨幕样式；双击空白居中浮现液态玻璃控制胶囊（5 秒无操作淡出；开启防误触锁后禁用滑动，长按锁头 1.5 秒解锁）。
4. 后台静默护机状态机（默认开启「整夜安心护屏」）：
   - 15 秒静置休眠：注销陀螺仪、定格波浪与高频流光；触屏 0 延迟恢复。
   - 60 秒防烧屏微移：每 60 秒耗时 800ms 在 `[-10vp, +10vp]` 平滑微移。
   - 环境光 5 秒防抖：`< 5 Lux` 持续 5 秒切入红光模式并压亮度至 `0.08`；`> 15 Lux` 持续 5 秒恢复日间。
   - 拔电安全退场：拔电 10 秒后取消常亮并交还系统亮度。
5. 组件级异常沙箱：单组件失败仅展示优雅默认态，严禁白屏/闪退；退后台 100% 释放定时器、传感器与常亮锁。

## 5. Debug 仿真控制台（仅 Debug 生效，Release 自动屏蔽）

隐藏悬浮调试球，一键模拟：环境光滑块（2 Lux / 50 Lux）、陀螺仪自动摇摆（90°~180°）、充电/电量模拟（0%~100%）、3 张模拟音乐专辑、防烧屏时间快进。

## 6. 工程目录结构

```text
ye-standby-harmony/
├── .github/workflows/ci.yml
├── docs/{YE_STANDBY_MASTER_PLAN.md, PRIVACY_POLICY.md}
├── AppScope/app.json5
└── entry/src/main/
    ├── module.json5
    └── ets/
        ├── entryability/EntryAbility.ets
        ├── engine/{StandbyWindowManager,SensorDirector,AntiBurnInEngine,ThemeStore}.ets
        ├── components/{LiquidGlassCard,ControlCapsule,PresetDrawer,WidgetErrorBoundary,DebugSimulatorPanel}.ets
        ├── widgets/{LiquidDigitalClock,FlipRetroClock,MinimalOledClock,BatteryWaveWidget,MusicGlowWidget,PomodoroWidget,PresetRegistry}.ets
        └── pages/{StandbyStagePage,SetupGuidePage}.ets
```

## 7. 阶段实施手册

### Phase 0：环境、模拟器与 GitHub 仓库初始化
新建 Stage 空白工程（bundleName `com.yeliquid.standby`）、`.gitignore`、私有仓库 `ye-standby-harmony`、`main`/`feat`/`dev` 分支与 CI。

### Phase 1：底层四大引擎 + Debug 仿真面板
`StandbyWindowManager`、`SensorDirector`、`AntiBurnInEngine`、`ThemeStore`、`DebugSimulatorPanel`。

### Phase 2：液态玻璃视觉引擎与横屏主舞台
`LiquidGlassCard`、`StandbyStagePage`、`ControlCapsule`、`PresetDrawer`。

### Phase 3：4 大核心组件、5 套预设与异常沙箱
时钟组（LiquidDigitalClock / FlipRetroClock / MinimalOledClock）、`BatteryWaveWidget`、`MusicGlowWidget`、`PomodoroWidget`、`PresetRegistry`、`WidgetErrorBoundary`。

### Phase 4：傻瓜式「插电自启」闭环与隐私合规
DeepLink `yeliquid://standby/open`、`SetupGuidePage`、首次隐私弹窗。

### Phase 5：AGC 云调试真机实测与稳定性压测
云调试 / 云测试、真机核验、中断回归、Profiler。

### Phase 6：合规打包与华为应用市场上架
ICP 备案、GitHub Pages 隐私页、Release `.app` 签名打包、宣传图、提交审核、`v1.0.0` 标签。

## 8. 进度核销台账

见 `C:\Users\Snow\Desktop\ye_1.md` 与 Magpie Artifacts「液 · 待机台钟 · 任务进度台账」。
