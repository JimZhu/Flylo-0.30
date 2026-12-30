# Flylo｜个人飞行记录与旅行收藏 App

**iOS 17+ · SwiftUI · 0.31 · Jim Zhu**

Flylo 是一款专为高频出差人士、旅行者及航空爱好者打造的 iOS 应用。项目灵感源于影视制片工作中频繁的跨国拍摄与差旅需求，通过交互式 3D 地球展示全球飞行足迹，结合拟真电子登机牌、FlyLog 飞行日志、飞行数据统计及旅行明信片等功能，将分散的出行记录与旅途记忆整合为可视化的个人旅行档案。项目采用 SwiftUI 原生开发，兼顾专业性与情感价值，让每一段航程都成为工作与生活中值得珍藏的数字记忆。

[**查看完整图文更新日志（PDF）**](docs/Flylo-Changelog.pdf) · 项目介绍、功能概览与历版界面

## 0.31 · 项目差旅

在「个人中心 → 项目差旅」新建项目，选择已有航段。一次勘景和多次跨国拍摄可以归入同一项目，原有旅行分组保持不变。项目页可查看航线、里程与有效飞行时长，逐段记录机票金额和报销进度，按原币种汇总并导出 CSV。

## 用 Xcode 运行

1. 打开根目录的 `Flylo.xcodeproj`，选择普通的 `Flylo` Scheme。
2. 可先选择 iOS 模拟器。真机运行时，在 Signing & Capabilities 选择自己的 Team，确认 Bundle Identifier。覆盖已有安装前请先导出备份，并沿用原签名和标识符。
3. 点击 Run。可先试用演示空间，普通版不要求配置 Google 或 iCloud。

## 开发与测试

- [0.31 测试清单](TESTING.md) · [智能导入](Import-027.md) · [Gmail 和数据连接](Connections.md) · [可选 iCloud 配置](iCloud-Setup.md)
- 安装完整 Xcode 后，在项目根目录运行 `bash Checks/run.sh`。测试数据在 `Examples/`。
- MP4 导出仍需真机验证，无法编码时可选 GIF。
- 提交前检查 `git diff --cached`，尤其是 Xcode 工程设置。不要提交个人航班、原票、会员卡、签名证书或 OAuth 凭据。可将本地备份放在根目录的 `Backups/`。

## 资源与用途

登机牌和会员卡仅供收藏，不能用于乘机或证明会员权益。机场代码和航线用于旅行记录，不能用作导航资料。

详见 [第三方数据声明](NOTICE.txt)、[航空资料来源](Flylo/AtlasCredits.txt) 与 [标识来源](LogoSources.txt)。工程包含第三方品牌标识，公开分发前请核实相关授权。
