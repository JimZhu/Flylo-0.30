# Flylo 0.26 · 签名与双机验证

首次测试建议先在个人中心 → 数据与存储导出个人 .flylo 备份。保留旧 App，沿用原 Team 和 Bundle Identifier。备份含个人信息，文件没有单独加密。请勿使用生产资料调试。

## 本机安装

1. 打开 Flylo.xcodeproj，选中 Flylo target，进入 Signing & Capabilities，设置原团队及原有的 Bundle Identifier。检查各构建配置的 Bundle Identifier 一致。原 Gmail 用户继续填写自己的 FLYLO_GOOGLE_ID。
2. 选用 Flylo 方案和目标设备，运行。此方案不请求 CloudKit 权限，保留 0.25.2 的票夹、收藏卡与本地备份。
3. 个人中心 → iCloud 同步 → 体验同步和冲突处理。此处仅模拟版本选择，显示的数字为示意，任何方案都不会通过演示上传数据。

## 开通真实 iCloud

1. 使用具有 iCloud 能力的 Apple Developer 团队。在 Apple Developer 的 Certificates, Identifiers & Profiles 中为该 App ID 启用 iCloud / CloudKit 并关联团队拥有的容器。容器标识按 iCloud. 加实际 Bundle Identifier 构成，区分大小写。工程不含团队证书。
2. 选择共享方案 Flylo iCloud，Run 使用 CloudDebug，Archive 使用 CloudRelease。两者均使用 Config/FlyloCloud.entitlements。确保 Signing & Capabilities 中 CloudKit 关联正确容器并让 Xcode 更新描述文件。如 Xcode 要求手工添加 iCloud capability，请将它限定在云端配置，保留本机 Debug / Release 不依赖 iCloud。若必须使用已有的其他容器，请同步改动 entitlements 与 CloudBridge.swift 中的容器 ID。
3. 在设备设置中登录用于测试的 iCloud 账户，确认 Flylo 可使用 iCloud。用相同团队、Bundle ID、容器和环境安装到两台设备。开发环境和生产环境独立。开发时由具有相应权限的团队成员在开发容器创建首条测试数据。发布 TestFlight 或 App Store 前在 CloudKit Console 检查并部署 schema 到生产环境。
4. 数据使用用户私有数据库。自定义 zone 为 FlyloPersonal026。记录类型 FlyloEntry，字段 fingerprint 与 caption 为 String，payload 为 Asset。无需为列表查询配置自定义索引。检查差异可能创建空 zone，仅核对元数据。点击确认后才同步实际记录。

## 验收步骤

1. A 设备切换至「我的飞行」，添加一条测试航班、照片和明信片，创建一个旅行。打开 iCloud 同步，选定个人资料与会员卡、开场偏好是否参与。检查差异，确认上传。首次检查时若云端已有记录，请先核对。
2. B 设备切到同一账户下的个人票夹。勾选相同范围，检查待下载数量并确认。查看照片、旅行封面、FlyLog、明信片及会员卡尾号。再次检查应无差异。设备原有航班会一起合并上传。独立添加同一航班可能有两条不同 ID，可在记录检查里人工核对。
3. 可选开启前台自动同步。进入已解锁的个人首页约 2 秒后检查，停留时约每 3 分钟重试，可能产生蜂窝流量。切至后台、离线或在演示空间时不依赖持续运行，回到个人首页或手动检查即可继续。调整范围后须重新确认并开启自动同步。
4. 关闭自动同步。两端分别修改同一条航班后先让 A 同步，再由 B 检查。必须明确选择一个完整版本，不会逐字段拼接。航班删除需要确认。会员资料和卡片整体同步，卡片数量发生变化时可能也会提示选择。若另一设备在预览期间更新，按提示重新检查。
5. 本机停用同步不会删除云端内容。要测试两端删除，请先备份，删除单条测试航班后在两台设备依次检查，确认删除方向。云端保留仅用于识别已删除记录的标记。换账户前先停用并妥善处理原账户的本地资料，开启新账户同步时请核对上传清单。
6. 每个航段连同全部相关附件打包，上限 48 MB。大文件先导出 .flylo 备份，再调整照片。遇到网络中断、账户不可用或同时修改，已写入云端的项目不会回滚，重新检查后可继续。同步不提供历史版本。演示航班、隐私锁、邮箱登录授权及联网图标缓存不参与同步。已经写入航班的个人信息和原票会随该航段上传。

Apple 开发文档

- https://developer.apple.com/documentation/cloudkit/enabling-cloudkit-in-your-app
- https://developer.apple.com/documentation/cloudkit/deploying-an-icloud-container-s-schema
