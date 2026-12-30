import Foundation
import PDFKit

func require(_ ok: Bool, _ message: String) {
  if !ok {
    FileHandle.standardError.write(Data(("更新日志检查失败 · " + message + "\n").utf8))
    exit(1)
  }
}

let project = try String(contentsOfFile: "Flylo.xcodeproj/project.pbxproj", encoding: .utf8)
let versions = Set(project.components(separatedBy: "MARKETING_VERSION = ").dropFirst().map {
  String($0.prefix { $0 != ";" }).trimmingCharacters(in: .whitespacesAndNewlines)
})
require(versions.count == 1, "请统一各配置的 MARKETING_VERSION")
let version = versions.first!
let readme = try String(contentsOfFile: "README.md", encoding: .utf8)
let path = "docs/Flylo-Changelog.pdf"
require(readme.contains("](\(path))"), "README 缺少 PDF 入口")
require(readme.contains("## \(version) · "), "README 缺少 \(version) 的新版摘要")
let pdf = PDFDocument(url: URL(fileURLWithPath: path))
let cover = pdf?.page(at: 0)?.string ?? ""
let range = cover.components(separatedBy: .newlines).map {
  $0.filter { !$0.isWhitespace }
}
require(range.contains("0.1—" + version), "请将 PDF 封面的版本范围更新到 \(version)")
let hasEntry = (1..<(max(1, pdf?.pageCount ?? 0))).contains { index in
  (pdf?.page(at: index)?.string ?? "").components(separatedBy: .newlines).contains {
    $0.split(whereSeparator: { $0.isWhitespace }).first == Substring(version)
  }
}
require(hasEntry, "PDF 正文缺少 \(version) 版本记录")
print("OK: README 与 PDF 更新日志已覆盖 Flylo \(version)")
