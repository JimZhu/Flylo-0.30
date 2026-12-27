# Flylo 0.27 行程导入与联网制票

## 不登录也能试

在添加登机牌页选择航司，或者从相册选清晰、有航司文字或航班号的截图。识别在设备上完成，只有图形标志的照片可能需要手选。检查日期、机场、姓名和承运航司再保存。共享航班可以手选实际承运人，点「自动」切回航班号匹配。

用 AirDrop 将 Examples/TestFlights.xlsx 存到手机「文件」，点添加页的「智能录入」后选择行程文件选择它。在没有同航段记录时，应看到 3 条可选、1 条重复、1 条待补充。选择后才入库。Examples/TestFlights.csv 内容相同。两份均为模拟数据。

也可在 Gmail 页的多段行程邮件框粘贴下列文字，点「识别粘贴内容」。

    CZ 3101 2026年09月15日 CAN → PEK 经济舱 SEAT 03A

## 航旅纵横

通过航旅纵横的行程导出服务，把 Excel 发至邮箱。该服务可能收费。可以保存附件手动选取，或配置下方的 Gmail 功能后搜索带附件的邮件，例如 filename:xlsx 航旅纵横。Flylo 不登录航旅纵横，也不会在后台同步。

支持 XLSX 第一张表及 UTF-8 CSV。老式 XLS、加密文件请先另存为普通 XLSX。优先使用示例表头、完整日期及机场代码，避免只填多机场城市。真实导出表版本可能不同。若表头不兼容，可将对应列复制到示例表后再导入。航班号、日期和起降机场是匹配依据。请核对是否实际乘坐，尤其是改签、代订和联程行程。

[航旅纵横服务说明](https://www.umetrip.com/webStatic/about/increment.html?hrefParam=increment)

## Gmail 真机配置

1. 使用自己的 Apple Team 和与旧版相同的 Bundle Identifier。在 Google Cloud 项目中启用 Gmail API，配置 Google Auth Platform 的应用信息、受众和数据访问权限。外部测试模式下将自己的 Gmail 加入测试用户。
2. 申请 https://www.googleapis.com/auth/gmail.readonly 范围。它允许只读访问整个邮箱，搜索条件只限制本应用实际查找的内容。该范围属于受限范围，面向公众发布前需按 Google 要求处理审核。
3. 创建 iOS 类型 OAuth 客户端，填与签名目标完全一致的 Bundle Identifier。若客户端 ID 是 123-abc.apps.googleusercontent.com，在 Xcode 选择 Flylo target，Build Settings 切到 All，搜索 FLYLO_GOOGLE_ID，将所用配置（Debug、Release、CloudDebug 或 CloudRelease） 的 unconfigured 改为 123-abc。Config/Info.plist 会自动拼出完整 ID 和反向回调 scheme。无需密钥、密码或应用专用密码。
4. 重新构建运行，在添加页选择 Gmail，核对搜索条件后点「授权并查找航班」。通过 Google 登录页授权。可用 subject:itinerary after:2025/01/01 before:2026/01/01 等条件分批扫描。每次在前台检查最多 100 封匹配邮件，可停止。勾选核对后的行程才会加入票夹。
5. 当前通过系统认证窗口和 PKCE 连接 Google，访问令牌仅用于本次读取，不保留刷新令牌。下次需再次发起授权。可在 Google 账号的第三方连接管理页撤销授权。

支持常见 UTF-8 纯文本与 HTML 多段行程。每封最多处理 4 个符合格式的 XLSX、CSV 或 PDF 附件。图片附件可先保存至相册再导入。明显的取消通知会被过滤，航段配对不清时请分段粘贴。邮件格式多样，仍可能漏识别或误识别。没有使用真实邮箱或个人行程表做联调。

[Google iOS OAuth](https://developers.google.com/identity/protocols/oauth2/native-app) · [权限范围](https://developers.google.com/workspace/gmail/api/auth/scopes) · [邮件搜索](https://developers.google.com/workspace/gmail/api/guides/filtering)

## 票面与隐私

内置专用票样优先。其他航司可按标志主色生成纪念版式，离线时使用本地素材或通用样式。网络素材服务会收到航司代码和常规网络请求信息，不发送照片、旅客姓名、行程表或邮件正文。可在飞行统计的票样设置关闭联网。导出图片和备份可能含个人资料，分享前请核对。

可选更新方式是把 Examples/styles.json 放在自己控制的公开 HTTPS 静态地址，在票样设置粘贴直链后下载验证。仅使用受信任的地址，不在 URL 中放令牌。示例为 version 1，styles 按航司代码指定 route 或 compact 版式及六位十六进制 ink 和 stripe。更新只包含数据，随包未开通托管服务。可恢复内置票样。已保存的专用设计保留在票面信息中。

Flylo 生成的票面仅供纪念，不能用于值机或登机。
