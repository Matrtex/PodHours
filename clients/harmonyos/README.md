# PodHours for HarmonyOS NEXT (鸿蒙原生工程)

本目录为 **HarmonyOS NEXT（API 12+ / Stage 模型 / ArkTS）** 原生客户端工程，复用全仓共享的离线工作台、1,777 款设备目录、15 大全球节日主题与多厂商健康解析器，并结合鸿蒙系统原生能力提供：

- **`@kit.ArkWeb` 离线同源容器**：虚拟同源域 `https://appassets.harmonyos.podhours` 拦截加载 `rawfile/web/` 静态资源，断网即可完整运行；动态同步深浅状态栏与系统文件选择器（`.zip / .xml / .json / .csv`）。
- **`@kit.AudioKit` + `@kit.ArkData` 本机耳机聆听监听**：识别当前蓝牙/USB/有线耳机路由（如 HUAWEI FreeBuds 系列），根据系统媒体音量保守估算参考声压（dB），将有效佩戴片段持久化保存在本机首选项并支持一键载入报告或导出 `PodHours-Local-Sessions.json`。
- **`@kit.HealthServiceKit` 健康服务桥接**：请求 `ohos.permission.READ_HEALTH_DATA` 读取近 30 天步数与心率摘要；若当前尚未配置 AppGallery Connect `client_id` 签名权限，将自动优雅降级，并支持一键跳转「华为运动健康」导出个人数据隐私包（ZIP / JSON）。

> **平台能力客观说明**：截至目前，HarmonyOS Health Service Kit 与 Android Health Connect 均未向第三方应用开放系统级「耳机音频暴露分贝（Headphone Audio Exposure）」直读数据类型。因此鸿蒙端采用 **「华为运动健康隐私包导入 + 本机 AudioKit 耳机时长/音量记录 + HealthServiceKit 步数/心率摘要」** 的三路融合架构，原始健康数据始终只在本机处理。

---

## 本地构建步骤（DevEco Studio 5.0+）

1. 在仓库根目录或本目录同步最新离线前端资源（打包前执行，构建产物目录已被 `.gitignore` 忽略）：
   ```bash
   node harmonyos/scripts/sync-web-assets.mjs
   ```
2. 使用 **DevEco Studio 5.0+** 打开 `harmonyos/` 目录。
3. 在 **File → Project Structure → Signing Configs** 配置你自己的 HarmonyOS 调试或发布签名（若需启用 `Health Service Kit` 直读，另需在 AppGallery Connect 开通 Health Service Kit 并在 `entry/src/main/module.json5` 的 `metadata` 填入 `client_id`）。
4. 点击 **Run** 或执行 Hvigor 构建生成 `.hap` 安装包。
