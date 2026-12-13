# 后续规划与待外部配置事项 / Roadmap & Pending External Setup

简体中文 | English

---

## 简体中文

| 功能 | 所需资料与当前状态 |
| --- | --- |
| Apple 登录、账户 UID 与注销 | 需要项目所属 Apple Developer 团队、启用 Sign in with Apple 的 App ID，以及服务端验证和撤销授权凭据。 |
| 正式签名、上架与公证 | 需要 Apple Developer 团队、分发证书、描述文件及公证配置。当前 Release `.ipa` 与 `.dmg` 为 ad-hoc 签名，安装时需要按构建指南重签。 |
| 会员、活动礼盒与兑换码 | 需要 App Store Connect 应用、各档产品 ID、地区价格、试用、权益与兑换规则。 |
| 微信客服 | 需要项目专属的客服链接或二维码。目前全端意见反馈入口已统一接入 GitHub Issues 模板。 |
| 设备图片扩充 | 已完成核心大牌及缺陷设备图重制升级至 53 张透明 WebP（148 项映射、110 款详尽官方参数与 39 组系列规则），冷门与小众型号高清透明图持续按公开授权与人工审校补充。 |
| 厂商聆听历史直读 | 需要硬件厂商开放的音量与时长接口、授权配置和对应真机；现有 Android 工作台支持导出包解析及播放计时估算。 |
| 公开昵称审核 | 需明确审核规则与处理流程；现有排行榜后端已校验昵称格式、字符范围与长度。 |

---

## English

| Feature / Track | Requirements & Current Status |
| --- | --- |
| Sign in with Apple, Account UID & Deletion | Requires an Apple Developer Team, an App ID configured for Sign in with Apple, and server-side token validation/revocation credentials. |
| Official Code Signing, App Store & Notarization | Requires Apple Developer Team certificates, provisioning profiles, and notarization setup. Current Release `.ipa` and `.dmg` packages use ad-hoc signatures. |
| Subscriptions, Promo Bundles & Redeem Codes | Requires App Store Connect product setup, regional pricing, entitlements, and redemption rules. |
| WeChat Customer Support | Requires a project-owned support link or QR code. Currently all in-app and Web feedback buttons route directly to pre-filled GitHub Issue templates. |
| Audio Catalog Artwork Expansion | Core brand imagery and cutouts have reached 53 transparent 512×512 WebP files (148 photo mappings, 110 detailed specs, 39 brand-series rules); niche models continue to be expanded. |
| Vendor Direct Listening History APIs | Requires official vendor SDK/APIs, authorization scopes, and test hardware. Android currently supports Health export parsing and rough media session timing. |
| Public Leaderboard Nickname Moderation | Requires moderation policy definitions and review tooling; the Python backend already enforces strict character, formatting, and length validation. |
