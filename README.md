# 液（Ye）· 液态玻璃待机台钟

HarmonyOS Stage 模型 + ArkTS 状态管理 V2 打造的全屏沉浸式液态玻璃待机台钟。
100% 纯离线、零后端、零敏感权限、完全免费无广告。

## 开发文档

- 任务总纲：[`docs/YE_STANDBY_MASTER_PLAN.md`](docs/YE_STANDBY_MASTER_PLAN.md)
- 隐私政策：[`docs/PRIVACY_POLICY.md`](docs/PRIVACY_POLICY.md)（GitHub Pages: https://zhanglove2003.github.io/ye-standby-privacy/PRIVACY_POLICY.html）
- 审核备注：[`docs/REVIEW_NOTES.md`](docs/REVIEW_NOTES.md)
- 宣传图：[`docs/promo/`](docs/promo/)

## 工程约束

- `bundleName`: `com.yeliquid.standby`
- `compatibleSdkVersion`: `6.1.0(23)`（≤ 23，兼容远程真机 / 云调试）
- 目标设备：直板手机正反横屏（V1.0）

## 分支模型

- `main`：纯文档
- `feat`：稳定代码集成
- `dev`：日常开发

## 本地构建

```bash
devecocli build
```
