import Foundation
import zlib

enum CarrierIndex {
  static let aliases = [
    "FV": ["俄罗斯罗刹航空", "Rossiya", "Rossiya Airlines", "俄罗斯航空 Rossiya"],
    "MU": ["中国东方航空", "东方航空", "东航", "China Eastern"], "CA": ["中国国际航空", "国航", "Air China"],
    "CZ": ["中国南方航空", "南方航空", "南航", "China Southern"], "HU": ["海南航空", "海航", "Hainan Airlines"],
    "CX": ["国泰航空", "Cathay Pacific"], "SQ": ["新加坡航空", "Singapore Airlines"],
    "9D": ["天骄航空", "Genghis Khan Airlines"], "EK": ["阿联酋航空", "Emirates"],
    "HO": ["吉祥航空", "Juneyao Air"], "NH": ["全日空", "All Nippon Airways"], "ZH": ["深圳航空", "深航"],
    "3U": ["四川航空", "川航"], "MF": ["厦门航空", "厦航"], "FM": ["上海航空", "上航"], "9C": ["春秋航空"],
    "JL": ["日本航空", "Japan Airlines"], "KE": ["大韩航空", "Korean Air"], "TG": ["泰国航空", "Thai Airways"],
    "BA": ["英国航空", "British Airways"], "DL": ["达美航空", "Delta Air Lines"],
    "UA": ["美国联合航空", "United Airlines"], "AA": ["美国航空", "American Airlines"],
    "AF": ["法国航空", "Air France"], "LH": ["汉莎航空", "Lufthansa"],
  ]
  static let names: [String: String] = {
    var d = TicketHints.airlines
    for f in Flight.samples { d[f.airlineCode] = f.airline }
    for (key, list) in aliases { d[key] = list[0] }
    let extra = """
      DP 胜利航空|SC 山东航空|KN 中国联合航空|G5 华夏航空|GS 天津航空|8L 祥鹏航空|BK 奥凯航空|JD 首都航空|PN 西部航空|EU 成都航空|NS 河北航空|QW 青岛航空|GJ 长龙航空|DR 瑞丽航空|AQ 九元航空|UQ 乌鲁木齐航空|FU 福州航空|TV 西藏航空|KY 昆明航空|OQ 重庆航空|DZ 东海航空|GX 北部湾航空|GT 桂林航空|Y8 金鹏航空|RY 江西航空|LT 龙江航空|GY 多彩贵州航空|A6 红土航空|CN 大新华航空|JR 幸福航空|9H 长安航空|HX 香港航空|UO 香港快运|HB 大湾区航空|NX 澳门航空|CI 中华航空|BR 长荣航空|JX 星宇航空|IT 台湾虎航|AE 华信航空|B7 立荣航空|MM 乐桃航空|GK 捷星日本|BC 天马航空|7G 星悦航空|ZG ZIPAIR|HD 北海道国际航空|NU 日本越洋航空|6J 亚洲天网航空|OZ 韩亚航空|7C 济州航空|LJ 真航空|TW 德威航空|BX 釜山航空|RS 首尔航空|YP Air Premia|MH 马来西亚航空|AK 亚洲航空|D7 亚洲航空长途|OD 峇迪航空马来西亚|FY 飞萤航空|TR 酷航|3K 捷星亚洲|VN 越南航空|VJ 越捷航空|QH 竹子航空|FD 泰国亚洲航空|XJ 泰国亚洲航空长途|SL 泰国狮航|DD 皇雀航空|GA 印度尼西亚鹰航|QG 连城航空|JT 狮子航空|ID 峇迪航空|QZ 印尼亚洲航空|PR 菲律宾航空|5J 宿务太平洋航空|Z2 菲律宾亚洲航空|K6 柬埔寨国家航空|6E 靛蓝航空|IX 印度快运航空|SG 香料航空|QP 阿卡萨航空|UK 塔新航空|PK 巴基斯坦国际航空|BG 孟加拉航空|RA 尼泊尔航空|EY 阿提哈德航空|FZ 迪拜航空|SV 沙特阿拉伯航空|GF 海湾航空|G9 阿拉伯航空|RJ 皇家约旦航空|KU 科威特航空|TK 土耳其航空|J9 半岛航空|PC 飞马航空|XQ 太阳快运航空|XY 纳斯航空|KL 荷兰皇家航空|OS 奥地利航空|SN 布鲁塞尔航空|EN 多洛米蒂航空|EW 欧洲之翼航空|4Y 发现航空|DE 神鹰航空|VS 维珍航空|SK 北欧航空|DY 挪威航空|D8 挪威航空瑞典|TP 葡萄牙航空|AZ 意大利航空 ITA|UX 欧罗巴航空|A3 爱琴海航空|OU 克罗地亚航空|FB 保加利亚航空|KM 马耳他航空|CY 塞浦路斯航空|U2 易捷航空|FR 瑞安航空|W6 维兹航空|VY 伏林航空|HV 泛航航空|TO 法国泛航航空|LS Jet2|S7 西伯利亚航空|SU 俄罗斯航空|HY 乌兹别克斯坦航空|LY 以色列航空|AS 阿拉斯加航空|WN 西南航空|F9 边疆航空|NK 精神航空|G4 忠实航空|WS 西捷航空|AM 墨西哥航空|Y4 沃拉里斯航空|VB 愉快空中巴士|CM 巴拿马航空|JQ 捷星航空|VA 维珍澳大利亚航空|MS 埃及航空|SA 南非航空|DT 安哥拉航空|FA FlySafair|UT 优梯航空|U6 乌拉尔航空|JU 塞尔维亚航空|RO 罗马尼亚航空|OK 捷克航空|WK 雪绒花航空|NO Neos|OR 荷兰途易航空|V7 Volotea|ME 中东航空|JA 捷聪航空|SY 太阳城航空
      """
    for field in extra.split(separator: "|") {
      let pair = field.split(separator: " ", maxSplits: 1)
      if pair.count == 2 { d[String(pair[0])] = String(pair[1]) }
    }
    for (key, row) in Atlas.operators where d[key] == nil {
      d[key] = row[2].isEmpty ? row[0] : row[2]
    }
    d["FV"] = "俄罗斯罗刹航空"
    return d
  }()
  static func number(_ input: String) -> String {
    input.uppercased().filter { !$0.isWhitespace && $0 != "-" }
  }
  static let exactNames: [String: String] = {
    var d = [String: String]()
    for (key, name) in names { d[name.uppercased()] = key }
    for (key, r) in Atlas.operators { d[r[0].uppercased()] = key }
    return d
  }()
  static func identify(_ s: String) -> String? {
    let upper = s.uppercased()
    if names[upper] != nil { return upper }
    if let exact = exactNames[upper] { return exact }
    let matches = LogoSource.codes.filter { code in
      ([names[code]!] + (aliases[code] ?? [])).contains { upper.contains($0.uppercased()) }
    }
    return matches.count == 1 ? matches[0] : nil
  }
  static func code(for number: String) -> String? {
    let n = self.number(number)
    guard n.range(of: "^[A-Z0-9]{2}[0-9]{1,4}[A-Z]?$", options: .regularExpression) != nil else {
      return nil
    }
    let k = String(n.prefix(2))
    return names[k] != nil ? k : nil
  }
  static func port(_ raw: String) -> Port? {
    Atlas.identify(raw)
  }
}
struct ConnectionBatch {
  var rows: [Flight] = []
  var skipped = 0, duplicates = 0
  var pending = [IntakeDraft]()
  var labels = [UUID: String]()
  var source = "行程"
  mutating func accept(_ d: IntakeDraft) {
    if d.reason.isEmpty, let f = d.flight {
      labels[f.id] = d.source
      add(f)
    } else {
      skipped += 1
      if pending.count < 500 { pending.append(d) }
    }
  }
  private var seen: Set<String>
  init(_ existing: [Flight]) { seen = Set(existing.filter { !$0.sample }.map(ImportBatch.key)) }
  mutating func completeModels(using history: [Flight]) {
    var models = [String: Set<String>]()
    for f in history where !f.sample && !f.registration.isEmpty && !f.aircraft.isEmpty {
      models[f.registration, default: []].insert(f.aircraft.uppercased())
    }
    for i in rows.indices where rows[i].aircraft.isEmpty {
      if let choices = models[rows[i].registration], choices.count == 1, let model = choices.first {
        rows[i].aircraft = model
        labels[rows[i].id, default: "行程"] += " · 机型来自同注册号历史记录"
      }
    }
  }
  mutating func add(_ f: Flight) {
    guard f.from.code != f.to.code else {
      skipped += 1
      return
    }
    guard seen.insert(ImportBatch.key(f)).inserted else {
      duplicates += 1
      return
    }
    rows.append(f.normalizedPorts())
  }
  static func day(_ raw: String) -> String? {
    let fmt = DateFormatter()
    fmt.locale = Locale(identifier: "en_US_POSIX")
    fmt.isLenient = false
    fmt.dateFormat = "yyyy-MM-dd"
    fmt.timeZone = .gmt
    if let x = Double(raw), x >= 20000, x < 100000 {
      return fmt.string(from: Date(timeIntervalSince1970: (floor(x) - 25569) * 86400))
    }
    let chars = raw.split(whereSeparator: { !$0.isNumber })
    if chars.count >= 3, chars[0].count == 4, let y = Int(chars[0]), let m = Int(chars[1]),
      let d = Int(chars[2]), (1950...2150).contains(y), (1...12).contains(m), (1...31).contains(d)
    {
      let v = String(format: "%04d-%02d-%02d", y, m, d)
      if let date = fmt.date(from: v), fmt.string(from: date) == v { return v }
    }
    if let date = TicketHints(text: raw).day {
      fmt.timeZone = .current
      return fmt.string(from: date)
    }
    return nil
  }
  mutating func table(_ data: [[String]]) throws {
    guard
      let ix = data.prefix(20).firstIndex(where: {
        $0.contains {
          ["航班号", "航班编号", "航班", "flight", "flightnumber"].contains(
            $0.lowercased().replacingOccurrences(of: " ", with: ""))
        }
      })
    else { throw SyncIssue("没找到航班号表头，请使用行程明细表。") }
    let keys = data[ix].map { $0.lowercased().replacingOccurrences(of: " ", with: "") }
    for (index, row) in data.enumerated().dropFirst(ix + 1)
    where row.contains(where: { !$0.isEmpty }) {
      func v(_ aliases: String...) -> String {
        for a in aliases {
          if let i = keys.firstIndex(of: a), i < row.count, !row[i].isEmpty { return row[i] }
        }
        return ""
      }
      let no = CarrierIndex.number(v("航班号", "航班编号", "航班", "flight", "flightnumber"))
      let company = v("航司", "航空公司", "承运人", "航司名称", "airline")
      let status = v("航班状态", "状态", "status").uppercased()
      if ["取消", "已取消", "已退票", "退票", "CANCELLED", "CANCELED", "REFUNDED"].contains(status)
        || SmartText.cancelled(status)
      {
        skipped += 1
        continue
      }
      var d = IntakeDraft()
      d.source = "\(source) · 第 \(index+1) 行"
      d.number = no
      d.company = company
      d.day =
        Self.day(
          v("日期", "航班日期", "起飞日期", "出发日期", "乘机日期", "乘机时间", "计划起飞时间", "起飞时间", "date", "departuredate")
        ) ?? ""
      d.origin = v(
        "出发机场", "起飞机场", "始发机场", "出发地", "始发地", "出发", "起飞地", "出发城市", "from", "origin",
        "departureairport")
      d.destination = v(
        "到达机场", "降落机场", "目的机场", "抵达机场", "目的地", "到达地", "到达", "降落地", "到达城市", "to", "destination",
        "arrivalairport")
      d.seat = v("座位号", "座位", "seat")
      d.model = v("机型", "飞机型号", "aircraft", "aircrafttype")
      d.reg = v("飞机注册号", "注册号", "机号", "registration", "tailnumber")
      d.fields = [
        "terminal": v("出发航站楼", "起飞航站楼", "departure_terminal"),
        "arrivalTerminal": v("到达航站楼", "降落航站楼", "arrival_terminal"), "gate": v("登机口", "gate"),
        "cabin": Self.cabin(v("舱位等级", "舱等", "舱位", "客舱等级", "cabin")),
      ]
      let trip = v("trip", "旅行分组")
      if !trip.isEmpty { d.trip = trip }
      let takeoff = v("takeoff", "实际起飞时间")
      let landing = v("landing", "实际降落时间")
      for (key, value, shift) in [
        ("TAKEOFF", takeoff, v("takeoff_day_offset")),
        ("LANDING", landing, v("landing_day_offset")),
      ] {
        if let (h, m) = LogMoment.parse(value) {
          d.log.values[key] = String(format: "%02d:%02d", h, m)
          if let off = Int(shift), (-1...2).contains(off) {
            d.log.values[key + " DAY"] = String(off)
          }
        }
      }
      if d.log.hasTimes {
        let basis = v("clock_basis", "时间基准")
        d.log.values["CLOCK BASIS"] = basis.isEmpty ? "原表时区" : basis
      }
      if d.flight == nil { d.reason = "请补充日期、航班号或准确机场" }
      accept(d)
    }
  }
  static func cabin(_ s: String) -> String {
    let k = s.uppercased()
    if k.contains("头等") || k == "FIRST" || k.contains("FIRST CLASS") || k == "F" { return "First" }
    if k.contains("商务") || k.contains("公务") || k.contains("BUSINESS") || k == "J" {
      return "Business"
    }
    if k.contains("高端经济") || k.contains("超级经济") || k.contains("PREMIUM ECONOMY") {
      return "Premium Economy"
    }
    if k.contains("经济") || k.contains("ECONOMY") || k == "Y" { return "Economy" }
    return ""
  }
  mutating func message(_ text: String) {
    if SmartText.cancelled(text) {
      skipped += 1
      return
    }
    let parts = SmartText.segments(text)
    if parts.isEmpty {
      skipped += 1
      return
    }
    for (i, part) in parts.enumerated() {
      let d = IntakeDraft.extract(part, source: source + " · 第 " + String(i + 1) + " 段")
      if d.number.isEmpty && d.origin.isEmpty && d.destination.isEmpty {
        skipped += 1
        continue
      }
      accept(d)
    }
  }
}
struct SyncIssue: LocalizedError {
  let text: String
  init(_ text: String) { self.text = text }
  var errorDescription: String? { text }
}

// Bounded, in-memory reader for ordinary Excel shared-string and inline-string worksheets.
final class SheetReader: NSObject, XMLParserDelegate {
  var shared = [String](), rows = [[String]](), row = [String]()
  var col = 0, kind = "", value = "", reading = false, invalid = false
  static let broken = SyncIssue("无法读取工作簿，请将行程明细放在首个工作表，另存为未加密的 XLSX 或 UTF-8 CSV。")
  func read(_ data: Data, excel: Bool) throws -> [[String]] {
    guard data.count <= 12_000_000 else { throw SyncIssue("文件超过 12 MB，请分批导入。") }
    if !excel {
      guard let s = String(data: data, encoding: .utf8) else { throw Self.broken }
      let list = s.replacingOccurrences(of: "\u{feff}", with: "").split(whereSeparator: {
        $0.isNewline
      })
      guard list.count < 5021 else { throw SyncIssue("每次最多导入 5000 行。") }
      return list.map { ImportBatch.cells(String($0)) }
    }
    let bytes = [UInt8](data)
    func int(_ p: Int, _ n: Int = 2) -> Int {
      guard p >= 0, p + n <= bytes.count else { return -1 }
      return (0..<n).reduce(0) { $0 | (Int(bytes[p + $1]) << (8 * $1)) }
    }
    guard bytes.count >= 22,
      let e = stride(from: bytes.count - 22, through: max(0, bytes.count - 65557), by: -1).first(
        where: { int($0, 4) == 0x0605_4b50 }), int(e + 10) < 2000
    else { throw Self.broken }
    var pos = int(e + 16, 4)
    var files = [String: Data]()
    for _ in 0..<int(e + 10) {
      guard pos >= 0, pos + 46 <= e, int(pos, 4) == 0x0201_4b50 else { throw Self.broken }
      let entry = pos
      let n = int(pos + 28)
      let start = pos + 46
      pos = start + n + int(pos + 30) + int(pos + 32)
      guard pos <= e else { throw Self.broken }
      let name = String(decoding: bytes[start..<start + n], as: UTF8.self)
      guard name == "xl/sharedStrings.xml" || name == "xl/worksheets/sheet1.xml" else { continue }
      let length = int(entry + 20, 4)
      let size = int(entry + 24, 4)
      let p = int(entry + 42, 4)
      let method = int(entry + 10)
      let offset = p + 30 + int(p + 26) + int(p + 28)
      guard int(p, 4) == 0x0403_4b50, offset >= 0, offset + length <= e, size > 0,
        size <= 16_000_000, length > 0, files[name] == nil
      else { throw Self.broken }
      var xml = Data(bytes[offset..<offset + length])
      if method == 8 {
        var buf = [UInt8](repeating: 0, count: size)
        var stream = z_stream()
        guard inflateInit2_(&stream, -15, ZLIB_VERSION, Int32(MemoryLayout<z_stream>.size)) == Z_OK
        else { throw Self.broken }
        defer { inflateEnd(&stream) }
        let result = xml.withUnsafeMutableBytes { (src: UnsafeMutableRawBufferPointer) in
          buf.withUnsafeMutableBytes { (dst: UnsafeMutableRawBufferPointer) in
            stream.next_in = src.bindMemory(to: Bytef.self).baseAddress
            stream.avail_in = uInt(length)
            stream.next_out = dst.bindMemory(to: Bytef.self).baseAddress
            stream.avail_out = uInt(size)
            return inflate(&stream, Z_FINISH)
          }
        }
        guard result == Z_STREAM_END, stream.total_out == size else { throw Self.broken }
        xml = Data(buf)
      } else if method != 0 {
        throw Self.broken
      }
      let sum = xml.withUnsafeBytes {
        crc32(0, $0.bindMemory(to: Bytef.self).baseAddress, uInt($0.count))
      }
      guard xml.count == size, sum == int(entry + 16, 4), !xml.contains(0),
        xml.range(of: Data("<!DOCTYPE".utf8)) == nil
      else { throw Self.broken }
      files[name] = xml
    }
    for key in ["xl/sharedStrings.xml", "xl/worksheets/sheet1.xml"] {
      guard let xml = files[key] else { continue }
      let p = XMLParser(data: xml)
      p.shouldResolveExternalEntities = false
      p.shouldProcessNamespaces = true
      p.delegate = self
      guard p.parse(), !invalid else { throw Self.broken }
    }
    guard !rows.isEmpty else { throw Self.broken }
    return rows
  }
  func parser(
    _ parser: XMLParser, didStartElement name: String, namespaceURI: String?,
    qualifiedName: String?, attributes attr: [String: String] = [:]
  ) {
    switch name {
    case "row": row = []
    case "c":
      kind = attr["t"] ?? ""
      value = ""
      let chars = (attr["r"] ?? "").utf8.prefix(4).prefix(while: { (65...90).contains($0) })
      col = chars.isEmpty ? row.count : chars.reduce(0) { $0 * 26 + Int($1) - 64 } - 1
    case "si": value = ""
    case "t", "v": reading = true
    default: break
    }
  }
  func parser(_ parser: XMLParser, foundCharacters s: String) {
    if reading {
      value += s
      if value.utf8.count > 65536 {
        invalid = true
        parser.abortParsing()
      }
    }
  }
  func parser(
    _ parser: XMLParser, didEndElement name: String, namespaceURI: String?, qualifiedName: String?
  ) {
    switch name {
    case "si": shared.append(value)
    case "t", "v": reading = false
    case "c":
      if col >= 0 && col < 100 {
        while row.count <= col { row.append("") }
        if kind == "s", let i = Int(value), shared.indices.contains(i) { value = shared[i] }
        row[col] = value.trimmingCharacters(in: .whitespacesAndNewlines)
      }
    case "row": rows.append(row)
    default: break
    }
    if rows.count > 5020 || shared.count > 150000 {
      invalid = true
      parser.abortParsing()
    }
  }
}

struct MailPart: Decodable {
  struct Body: Decodable {
    var data: String?
    var attachmentId: String?
    var size: Int?
  }
  var mimeType: String?
  var body: Body?
  var filename: String?
  var parts: [MailPart]?
  static func decode(_ raw: String) -> Data? {
    let base = raw.replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
    return Data(base64Encoded: base + String(repeating: "=", count: (4 - base.count % 4) % 4))
  }
  var documents: [(String, Body)] {
    if let name = filename?.lowercased(), let body,
      let suffix = ["xlsx", "pdf", "csv"].first(where: { name.hasSuffix("." + $0) })
    {
      return [(suffix, body)]
    }
    return parts?.flatMap { $0.documents } ?? []
  }
  var workbook: Body? {
    if filename?.lowercased().hasSuffix(".xlsx") == true { return body }
    return parts?.lazy.compactMap { $0.workbook }.first
  }
  var text: String? {
    if let parts {
      for p in parts where p.mimeType == "text/plain" { if let t = p.text { return t } }
      return parts.lazy.compactMap { $0.text }.first
    }
    guard (filename ?? "").isEmpty, ["text/plain", "text/html"].contains(mimeType ?? ""),
      let raw = body?.data, raw.utf8.count <= 1_000_000, let bytes = Self.decode(raw),
      let s = String(data: bytes, encoding: .utf8)
    else { return nil }
    if mimeType == "text/plain" { return String(s.prefix(60000)) }
    return String(s.prefix(120000)).replacingOccurrences(
      of: "(?is)<(style|script)\\b.*?</\\1>", with: " ", options: .regularExpression
    ).replacingOccurrences(
      of: "(?i)<(?:br|/tr|/p|/div)\\b[^>]*>", with: "\n", options: .regularExpression
    ).replacingOccurrences(of: "<[^>]*>", with: " ", options: .regularExpression)
      .replacingOccurrences(of: "&nbsp;", with: " ").replacingOccurrences(
        of: "[ \\t]+", with: " ", options: .regularExpression)
  }
}
