import Foundation

struct ImportBatch {
  var records = [Flight]()
  var duplicates = 0
  var skipped = [Int]()
  var error: String?
  static func key(_ f: Flight) -> String {
    var no = CarrierIndex.number(f.number)
    if CarrierIndex.code(for: no) != nil {
      let digits = no.dropFirst(2).drop(while: { $0 == "0" })
      if digits.first?.isNumber == true { no = String(no.prefix(2)) + digits }
    }
    return [f.day, no, f.from.code, f.to.code]
      .joined(separator: "|")
  }
  // One record per line. Support quoted values including commas and doubled quotes.
  static func cells(_ line: String) -> [String] {
    var values = [String]()
    var field = ""
    var inside = false
    var it = line.makeIterator()
    var cursor = it.next()
    while let c = cursor {
      cursor = it.next()
      if c == "\"" {
        if inside && cursor == "\"" {
          field.append(c)
          cursor = it.next()
        } else {
          inside.toggle()
        }
      } else if c == "," && !inside {
        values.append(field)
        field = ""
      } else {
        field.append(c)
      }
    }
    values.append(field)
    return inside ? [] : values.map { $0.trimmingCharacters(in: .whitespaces) }
  }
  init(text: String, existing: [Flight]) {
    let lines = text.replacingOccurrences(of: "\u{feff}", with: "").split(
      omittingEmptySubsequences: false, whereSeparator: { $0.isNewline })
    let base = ["date", "flight", "from", "to", "airline", "aircraft", "seat"]
    let header = Self.cells(String(lines.first ?? "").lowercased())
    let columns = header.last == "registration" ? Array(header.dropLast()) : header
    guard columns == base || columns == base + ["departure_terminal", "arrival_terminal"] else {
      error =
        "表头应为 date,flight,from,to,airline,aircraft,seat，可追加 departure_terminal,arrival_terminal，末列可选 registration"
      return
    }
    guard lines.count <= 2002 else {
      error = "请分批导入，每批最多 2,000 行。"
      return
    }
    var seen = Set(existing.filter { !$0.sample }.map(Self.key))
    var ports = Port.all
    for f in existing {
      ports[f.from.code] = f.from
      ports[f.to.code] = f.to
    }
    let fmt = DateFormatter()
    fmt.locale = Locale(identifier: "en_US_POSIX")
    fmt.dateFormat = "yyyy-MM-dd"
    fmt.isLenient = false
    for (idx, line) in lines.enumerated().dropFirst() where !line.isEmpty {
      let row = Self.cells(String(line))
      guard row.count == header.count, let date = fmt.date(from: row[0]),
        fmt.string(from: date) == row[0],
        let a = ports[Port.normalized(row[2])] ?? Atlas.identify(row[2]),
        let b = ports[Port.normalized(row[3])] ?? Atlas.identify(row[3]),
        a.code != b.code,
        !row[1].isEmpty, !row[4].isEmpty
      else {
        skipped.append(idx + 1)
        continue
      }
      var f = Flight(
        from: a, to: b, airline: row[4], number: row[1].uppercased(), day: row[0], seat: row[6],
        aircraft: row[5],
        boarding: columns.count == 9 ? ["terminal": row[7], "arrivalTerminal": row[8]] : nil)
      if header.last == "registration" { f.registration = row.last ?? "" }
      f.fillKnownRegistration()
      if seen.insert(Self.key(f)).inserted {
        records.append(f.normalizedPorts())
      } else {
        duplicates += 1
      }
    }
    records.sort { $0.day > $1.day }
  }
}

struct TicketHints {
  var multiple = false
  var ports = [String]()
  var number = "", carrier = "", seat = ""
  var departureTerminal = "", arrivalTerminal = ""
  var day: Date?
  static let airlines = [
    "MU": "中国东方航空", "CA": "中国国际航空", "CZ": "中国南方航空", "HU": "海南航空", "ZH": "深圳航空", "3U": "四川航空",
    "MF": "厦门航空", "9C": "春秋航空", "CX": "国泰航空", "EK": "阿联酋航空", "SQ": "新加坡航空", "NH": "全日空",
    "9D": "天骄航空", "KG": "丹佛航空联运", "VC": "阿留申航空", "SP": "亚速尔群岛航空", "GL": "格陵兰航空", "PX": "新几内亚航空",
    "JL": "日本航空", "TG": "泰国航空", "LA": "南美航空", "QR": "卡塔尔航空", "UA": "美国联合航空", "DL": "达美航空",
    "LH": "汉莎航空", "AF": "法国航空", "BA": "英国航空",
  ]
  init(text: String) {
    let content = text.uppercased()
    func matches(_ pattern: String, group: Int = 0, target: String? = nil) -> [String] {
      let content = target ?? content
      guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
      return regex.matches(in: content, range: NSRange(content.startIndex..., in: content))
        .compactMap { m in
          guard let r = Range(m.range(at: group), in: content) else { return nil }
          return String(content[r])
        }
    }
    let ignore: Set<String> = [
      "SEAT", "DATE", "FROM", "GATE", "TIME", "PASS", "NAME", "FARE", "CODE", "ZONE", "YOUR",
      "WITH", "THIS", "INFO", "CITY", "ONLY", "TAXI", "LAND", "JUNE", "JULY", "MILE", "MEAL",
      "FREE", "CASH", "CARD", "PAID", "BOOK", "EXIT", "TERM", "FLTS", "STAR", "PLUS", "GOLD", "JAN",
      "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC", "MON", "TUE",
      "WED", "THU", "FRI", "SAT", "SUN", "THE", "FOR", "AND", "AIR", "DEP", "ARR", "YOU", "FLY",
      "GAT", "SEQ", "PNR", "ECO", "TAX", "BAG", "ROW", "SSR", "UTC", "GMT", "NON", "ONE", "END",
      "OFF", "NEW", "DAY", "VIA", "SEE", "TKT", "PAX", "ADT", "ETD", "ETA", "STD", "STA",
    ]
    for id in matches("(?<![A-Z0-9])[A-Z]{3,4}(?![A-Z0-9])|(?<![A-Z0-9])(?:A61|A41)(?![A-Z0-9])")
    where !ignore.contains(id) {
      let k = Port.normalized(id)
      if Port.all[k] != nil && !ports.contains(k) { ports.append(k) }
    }
    if ports.count != 2 {
      let zh = Atlas.detect(content)
      if zh.count == 2 || ports.isEmpty { ports = zh }
    }
    let flightText = content.replacingOccurrences(
      of: #"(?:登机口|GATE|SEAT|座位|登机组别|GROUP|ZONE|登机区)[:： \t\n]*[A-Z]?\d{1,3}[A-Z]?(?![A-Z0-9])"#,
      with: " ", options: .regularExpression
    ).replacingOccurrences(
      of:
        #"(?<![A-Z0-9])(?:A(?:2[12]0|3[0-9]{2})|B7[0-9]{2}|C9[01]9|T[0-9]{1,2})(?:-?[0-9]{3,4}|NEO)?(?![A-Z0-9])"#,
      with: " ", options: .regularExpression)
    let options = matches(
      "(?<![A-Z0-9])(?=[A-Z0-9]?[A-Z])[A-Z0-9]{2}[ \\t]?[0-9]{1,4}(?![A-Z0-9])", target: flightText
    )
    .map {
      $0.replacingOccurrences(of: " ", with: "").replacingOccurrences(of: "\t", with: "")
    }
    multiple = Set(options.filter { CarrierIndex.code(for: $0) != nil }).count > 1
    if let n = options.first(where: { CarrierIndex.names[String($0.prefix(2))] != nil }) {
      number = n
      carrier = CarrierIndex.names[String(n.prefix(2))] ?? ""
    } else if let k = CarrierIndex.identify(text) {
      carrier = CarrierIndex.names[k] ?? ""
    }
    func terminal(_ labels: String, _ airport: String?) -> String {
      let field = #"[ \t:：]*(?:T[ \t]*)?([0-9]{1,2}[A-Z]?|[A-Z])(?=$|[^A-Z0-9])"#
      if let explicit = matches("(?:" + labels + ")" + field, group: 1).first {
        return Traveller.terminal(explicit)
      }
      if let airport,
        let found = matches(airport + #"[ \t·-]+(?:T|TERMINAL)"# + field, group: 1).first
      {
        return Traveller.terminal(found)
      }
      return ""
    }
    departureTerminal = terminal(
      #"出发航站楼|始发航站楼|出发航站|DEP(?:ARTURE)?[ \t]+TERMINAL"#, ports.count == 2 ? ports[0] : nil)
    arrivalTerminal = terminal(
      #"到达航站楼|抵达航站楼|到达航站|ARR(?:IVAL)?[ \t]+TERMINAL"#, ports.count == 2 ? ports[1] : nil)
    seat = matches("(?:座位|SEAT)[:： \\n]*([0-9]{1,3}[A-K])", group: 1).first ?? ""
    if let raw = matches("20[0-9]{2}[-./年][0-9]{1,2}[-./月][0-9]{1,2}").first {
      let parts = raw.split(whereSeparator: { !$0.isNumber })
      let fmt = DateFormatter()
      fmt.locale = Locale(identifier: "en_US_POSIX")
      fmt.dateFormat = "yyyy-M-d"
      fmt.isLenient = false
      day = fmt.date(from: parts.joined(separator: "-"))
    } else if let raw = matches(
      "(?<![0-9])(?:[0-9]{1,2}[ -]?[A-Z]{3}[ -]?20[0-9]{2}|[A-Z]{3} [0-9]{1,2},? 20[0-9]{2})(?![0-9])"
    ).first {
      let fmt = DateFormatter()
      fmt.locale = Locale(identifier: "en_US_POSIX")
      fmt.dateFormat = raw.first?.isNumber == true ? "dMMMyyyy" : "MMMdyyyy"
      day = fmt.date(from: raw.filter { $0.isLetter || $0.isNumber })
    }
  }
}
