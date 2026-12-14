# 第三方开源许可、商标与免责声明

PodHours / PodsStats 整合了多端开源组件及公开参考资料。本文件汇总了项目本体协议、各平台第三方开源许可证、系统权限用途边界，以及设备品牌商标、参考图片与听力测验的合规免责声明。

---

## 一、本项目许可与禁止商用范围

- 原创重构及扩展部分依据仓库根目录 [LICENSE](LICENSE) 中的 **PodHours Non-Commercial License（非商业使用协议）** 发布（Copyright © 2026 Matrtex）：
  - **允许范围**：仅允许个人免费用于学习、学术研究、技术交流与非营利私人自用。
  - **严禁任何形式的商用**：严禁任何个人、团队或商业机构将本软件源码、编译产物、界面设计、设备参数汇编或服务端程序直接或间接用于任何商业或营利场景（包括但不限于：有偿售卖/分发、应用商店收费/内购/广告变现、商业 SaaS 或引流站点部署、企业生产使用、商业软硬件捆绑及未授权的闭源整合）。如需商业合作请事先联系原作者取得单独书面授权。
- 继承自上游项目 [erdong97/podhours-local](https://github.com/erdong97/podhours-local) 的原始代码与资源沿用原项目权利约束。

---

## 二、全端第三方开源组件与图标许可

### 1. Apple 端（iOS / watchOS / macOS / visionOS）
- **ZIPFoundation**（`https://github.com/weichsel/ZIPFoundation`）— **MIT License**
  用于在本机安全解压用户主动导入的 Apple 健康 `export.zip` 数据包。
- **llama.cpp**（`https://github.com/ggml-org/llama.cpp`）— **MIT License**
  完整原文见 [OfflineModel/llama.cpp-LICENSE.txt](OfflineModel/llama.cpp-LICENSE.txt)。用于在受支持设备本地离线运行用户主动导入的 GGUF 模型权重，无任何外部模型推理请求。

### 2. 网页工作台（`server/web/vendor/`）
完整原文见 [server/web/scripts/vendor/NOTICE](server/web/scripts/vendor/NOTICE)：
- **@zip.js/zip.js (2.25.1)** — **BSD 3-Clause License**（Copyright © 2023 Gildas Lormeau）：在浏览器 Web Worker 内本地解压健康压缩包。
- **saxes (6.0.0)** — **ISC License**（Copyright © Isaac Z. Schlueter and Contributors）：流式解析 `export.xml`。
- **xmlchars (2.2.0)** — **MIT License**（Copyright Louis-Dominique Dubeau and contributors）：XML 字符校验。
- **Lucide icons** — **ISC License**（Copyright © 2026 Lucide Icons and Contributors）：设备分类与界面线性图标。
- **Site Christmas Tree**（`https://github.com/eliohead/site-christmas-tree`）— **MIT License**（Copyright © 2026 Site Christmas Tree）：圣诞夜主题使用的圣诞树矢量与栅格插画素材（`slim-elegant` 样式）。

### 3. Windows / Linux 桌面端（`clients/desktop/`）
- **Electron** & **electron-builder** — **MIT License**
  桌面端打包壳及相关构建工具传递依赖（如 `tar`、`minimatch`、`rimraf` 等）均遵循各自随包分发的 MIT / ISC 开源协议。

### 4. Android & Wear OS（`clients/android/`）
- **AndroidX 核心兼容组件** — **Apache License, Version 2.0**
- **Google Play Services Wearable (`play-services-wearable`)** — 受 Google API 服务条款及随附 Apache-2.0 组件条款约束，仅用于在手机与已配对手表间按用户操作单向发送当前报告汇总。

---

## 三、设备品牌商标、图片与规格声明

1. **商标归属与非联名声明**：PodHours / PodsStats 不隶属于 Apple Inc.。AirPods、Apple Watch 为 Apple Inc. 的注册商标；目录中收录的 **1,777** 款音频设备涉及的其余品牌名、系列名及产品型号名称均归各自品牌及版权所有者的商标或注册商标，仅用于用户检索分类与识别自有音频设备，不存在任何官方合作、联名、赞助或背书关系。
2. **图片素材与规格参数说明**：[server/web/device-photos/](server/web/device-photos/) 中内置的 **53** 张透明实物图包含公开授权参考素材及 PodHours 工作台绘制的参考示意图，仅用于在软件界面内辅助识别，详细来源与许可字段记录于 [server/web/device-photos.json](server/web/device-photos.json)。[server/web/device-specs.json](server/web/device-specs.json) 所收录的官方简介与核心声学参数（110 款精选型号与 39 组品牌系列规格）仅供快速查阅参考，具体规格因产品批次、发售地区与固件更新可能有所差异，请以各品牌官方页面为准。

---

## 四、健康数据与听音测验免责声明

- **本地处理原则**：原始健康导出包（`export.zip` / `export.xml`）、HealthKit 明细、本机蓝牙电量检测、音频路由识别以及自定义设备图片均在本地运行与保存，绝不向任何服务器上传原始记录。仅在您主动确认加入「公开排行榜」后，才会向榜单服务端发送您填写的昵称与脱敏后的周期总分钟数。
- **非医疗建议声明**：本软件及网页端提供的「WHO 声暴露安全预算」「高频听力极限扫频」「360° 空间声场盲测」与各类统计图表仅供日常参考、护耳意识提醒与趣味体验，**不构成医疗诊断、助听处方、职业听力防护鉴定或任何临床建议**。实际听感与设备输出受设备音量、佩戴贴合度与环境影响；如出现持续耳鸣、耳痛或听力变化，请立即停止使用耳机并咨询专业医师。
