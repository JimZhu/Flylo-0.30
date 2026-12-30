# Flylo 版本维护

每次发布新版本（含补丁版）时，在同一次版本更新中同步维护以下内容。

1. 保持 Xcode 各配置的 MARKETING_VERSION、App 关于页和 README 版本一致。更新 README 的最新版摘要，保留指向 docs/Flylo-Changelog.pdf 的相对链接。
2. 更新 docs/Flylo-Changelog.pdf，沿用固定文件名。更新封面、版本范围、日期、功能概览和最新版专题。保留全部历史记录，为新版本补充功能变化、修复、已知限制与配图。合并交付的版本需注明。
3. 使用示例数据制作配图，区分实机截图、开发预览和组件渲染，不要公开私人行程、会员号或密钥。检查排版、页码和 PDF 书签。
4. 在项目根目录运行 bash Checks/run.sh。若版本检查失败，先修正文档或版本号再发布。提交后核对 GitHub 上的 README 链接与 PDF。
