import Foundation
import SwiftUI

struct PassCode {
  let number, origin, destination, seat: String
  let ordinal: Int
  // Read only the single-leg mandatory fields. Ignore passenger, reservation and security data.
  init?(_ raw: String) {
    let bytes = Array(raw.utf8.prefix(60))
    guard bytes.count == 60, bytes.allSatisfy({ $0 >= 32 && $0 < 127 }) else { return nil }
    func field(_ i: Int, _ n: Int) -> String {
      String(decoding: bytes[i..<(i + n)], as: UTF8.self).trimmingCharacters(in: .whitespaces)
    }
    guard field(0, 2) == "M1", let d = Int(field(44, 3)), (1...366).contains(d),
      let a = Port.all[field(30, 3)], let b = Port.all[field(33, 3)], a.code != b.code
    else { return nil }
    let digits = field(39, 5).drop(while: { $0 == "0" })
    let id = field(36, 3) + digits
    guard CarrierIndex.code(for: id) != nil else { return nil }
    number = id
    origin = a.code
    destination = b.code
    ordinal = d
    let position = String(field(48, 4).drop(while: { $0 == "0" }))
    seat =
      position.range(of: "^[0-9]{1,3}[A-Z]$", options: .regularExpression) != nil
      ? (position.count == 2 ? "0" + position : position) : ""
  }
  func matches(_ date: String) -> Bool {
    let fmt = DateFormatter()
    fmt.locale = Locale(identifier: "en_US_POSIX")
    fmt.timeZone = .gmt
    fmt.dateFormat = "yyyy-MM-dd"
    guard let value = fmt.date(from: date) else { return false }
    var cal = Calendar(identifier: .gregorian)
    cal.timeZone = .gmt
    return cal.ordinality(of: .day, in: .year, for: value) == ordinal
  }
}

struct IntakeDraft: Identifiable {
  var id = UUID()
  var source = "", reason = "", number = "", day = "", origin = "", destination = "", company = "",
    seat = "", model = "", reg = ""
  var fields = [String: String]()
  var log = Logbook()
  var trip: String?
  init() {}
  init(_ row: Flight, source: String) {
    id = row.id
    self.source = source
    number = row.number
    day = row.day
    origin = row.from.code
    destination = row.to.code
    company = row.airline
    seat = row.seat
    model = row.aircraft
    reg = row.registration
    fields = row.boarding ?? [:]
    log = row.log
    trip = row.trip
  }
  var normalized: String { CarrierIndex.number(number) }
  var airline: String {
    let key = CarrierIndex.code(for: normalized)
    return company.isEmpty ? (key.flatMap { CarrierIndex.names[$0] } ?? "") : company
  }
  var flight: Flight? {
    guard
      normalized.range(
        of: "^(?=[A-Z0-9]{0,2}[A-Z])[A-Z0-9]{2,3}[0-9]{1,4}[A-Z]?$", options: .regularExpression)
        != nil,
      !airline.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
      day.count == 10, ConnectionBatch.day(day) == day,
      let a = Atlas.identify(origin), let b = Atlas.identify(destination), a.code != b.code
    else { return nil }
    var row = Flight(
      id: id, from: a, to: b, airline: airline, number: normalized, day: day,
      seat: seat.uppercased(), aircraft: model, log: log, trip: trip, boarding: fields)
    row.registration = reg
    return row.normalizedPorts()
  }
  static func extract(_ input: String, source: String, barcode: PassCode? = nil) -> Self {
    var d = Self()
    d.source = source
    let text = SmartText.clean(input)
    let h = TicketHints(text: text)
    d.number = h.multiple ? "" : h.number
    if d.number.isEmpty && !h.multiple { d.company = h.carrier }
    d.day = SmartText.date(text)
    if h.ports.count == 2 {
      d.origin = h.ports[0]
      d.destination = h.ports[1]
    }
    if let pair = SmartText.route(text) {
      d.origin = pair.0
      d.destination = pair.1
    }
    d.seat = h.seat
    d.fields = [
      "terminal": h.departureTerminal, "arrivalTerminal": h.arrivalTerminal,
      "cabin": ConnectionBatch.cabin(text),
    ]
    d.fields["gate"] = SmartText.match(
      #"(?:登机口|GATE)[ \t:：]*([A-Z]?[0-9]{1,3}[A-Z]?)(?![A-Z0-9])"#, text)
    d.fields["time"] = SmartText.match(
      #"(?:登机时间|BOARDING TIME)[ \t:：]*([0-2][0-9]:[0-5][0-9])"#, text)
    d.model = SmartText.match(
      #"(?:机型|AIRCRAFT|EQUIPMENT)[ \t:：]*([A-Z]{0,3}[ ]?[0-9]{2,4}(?:-?[A-Z0-9]{1,5})?)(?![A-Z0-9])"#,
      text)
    d.reg = SmartText.match(
      #"(?:注册号|机号|REG(?:ISTRATION)?\.?)[ \t:：]*([A-Z0-9]{1,3}-[A-Z0-9]{3,6}|N[0-9]{1,5}[A-Z]{0,2})(?![A-Z0-9])"#,
      text)
    if let barcode {
      d.source += " · 条码"
      let conflict =
        h.multiple || (!d.number.isEmpty && d.normalized != barcode.number)
        || (!d.origin.isEmpty
          && (barcode.origin != d.origin || barcode.destination != d.destination))
      if conflict {
        d.reason = "条码与文字不一致，请对照原票"
        d.fields = [:]
        d.model = ""
        d.reg = ""
        d.seat = ""
      }
      d.number = barcode.number
      d.origin = barcode.origin
      d.destination = barcode.destination
      if !barcode.seat.isEmpty { d.seat = barcode.seat }
      if !barcode.matches(d.day) {
        d.day = ""
        d.reason = "条码仅提供年内第 \(barcode.ordinal) 天，请核对完整出发日期"
      }
    }
    if h.multiple && barcode == nil { d.reason = "多个航班号无法明确配对，请拆分核对" }
    if SmartText.cancelled(text) {
      d.reason = "含取消或退票提示，请核对"
      d.number = ""
    }
    if d.reason.isEmpty && d.flight == nil { d.reason = "请核对航班号、完整日期和两座机场" }
    return d
  }
}
enum SmartText {
  static func clean(_ input: String) -> String {
    String(input.prefix(60000)).folding(
      options: .widthInsensitive, locale: Locale(identifier: "en_US_POSIX")
    ).uppercased().replacingOccurrences(of: "\r\n", with: "\n").replacingOccurrences(
      of: "\r", with: "\n"
    ).replacingOccurrences(
      of: #"(?<![A-Z0-9])([A-Z][A-Z0-9]|[0-9][A-Z])-[ \t]?([0-9]{1,4})(?![0-9])"#, with: "$1$2",
      options: .regularExpression)
  }
  static func match(_ pattern: String, _ text: String, _ index: Int = 1) -> String {
    guard let re = try? NSRegularExpression(pattern: pattern),
      let m = re.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
      let r = Range(m.range(at: index), in: text)
    else { return "" }
    return String(text[r])
  }
  static func date(_ text: String) -> String {
    let pattern =
      #"(?<![0-9])(?:(?:19|20)\d{2}[-./年]\d{1,2}[-./月]\d{1,2}|\d{1,2}[ -]?[A-Z]{3}[ -]?(?:19|20)\d{2}|[A-Z]{3} \d{1,2},? (?:19|20)\d{2})(?![0-9])"#
    let labeled = match(
      #"(?:出发日期|起飞日期|航班日期|DEPARTURE DATE|FLIGHT DATE)[ :\t]*("# + pattern + ")", text)
    if !labeled.isEmpty { return ConnectionBatch.day(labeled) ?? "" }
    let regex = try! NSRegularExpression(pattern: pattern)
    let parts = Set(
      regex.matches(in: text, range: NSRange(text.startIndex..., in: text)).prefix(15).compactMap {
        m -> String? in
        guard let r = Range(m.range, in: text) else { return nil }
        return ConnectionBatch.day(String(text[r]))
      })
    return parts.count == 1 ? parts.first! : ""
  }
  static func route(_ text: String) -> (String, String)? {
    let pat =
      #"(?<![A-Z0-9])([A-Z]{3,4}|A41|A61)(?:[ \t]+T\d{1,2})?[ \t]*(?:→|->|–|—|-|至|飞往|\bTO\b)[ \t]*([A-Z]{3,4}|A41|A61)(?![A-Z0-9])"#
    guard let a = Port.all[Port.normalized(match(pat, text))],
      let b = Port.all[Port.normalized(match(pat, text, 2))], a.code != b.code
    else { return nil }
    return (a.code, b.code)
  }
  static func cancelled(_ s: String) -> Bool {
    s.range(
      of: #"已退票|已取消|取消通知|航班取消|退票成功|^退票|CANCELLED|CANCELED|REFUND CONFIRMED|FLIGHT CANCELLATION"#,
      options: [.regularExpression, .caseInsensitive]) != nil
  }
  static func segments(_ raw: String) -> [String] {
    let text = clean(raw)
    let lines = text.components(separatedBy: .newlines).map {
      $0.trimmingCharacters(in: .whitespaces)
    }.filter { !$0.isEmpty }
    let spans = lines.indices.filter { i in
      let line = lines[i]
      let n = match(
        #"(?<![A-Z0-9])((?:[A-Z][A-Z0-9]|[0-9][A-Z])[ \t]?[0-9]{1,4})(?![A-Z0-9])"#, line)
      return !n.isEmpty && CarrierIndex.code(for: n) != nil
    }
    if spans.count < 2 { return [text] }
    if spans.count > 100 { return [] }
    // Split complete rows directly. Only group wrapped rows when flight numbers start each leg.
    if spans.allSatisfy({ route(lines[$0]) != nil || TicketHints(text: lines[$0]).ports.count == 2 }
    ) && spans.contains(where: { !date(lines[$0]).isEmpty }) {
      return spans.map { lines[$0] }
    }
    if spans.first == 0 || !spans.contains(where: { !date(lines[$0]).isEmpty }) {
      let blocks = spans.enumerated().map { i, j in
        lines[j..<(i + 1 < spans.count ? spans[i + 1] : lines.count)].joined(separator: "\n")
      }
      if blocks.allSatisfy({ !date($0).isEmpty && route($0) != nil }) { return blocks }
    }
    return [text]
  }
}
struct IntakeSummary: View {
  let ready, pending, duplicates, skipped: Int
  var body: some View {
    HStack(spacing: 4) {
      item("可导入", ready, .primary)
      item("待补充", pending, .ember)
      item("重复", duplicates, .secondary)
      item("已跳过", skipped, .secondary)
    }
  }
  func item(_ s: String, _ n: Int, _ tint: Color) -> some View {
    VStack(spacing: 5) {
      Text("\(n)").font(.system(size: 23, weight: .medium, design: .rounded)).foregroundStyle(tint)
      Text(s).foregroundStyle(.secondary).font(.caption).lineLimit(1).minimumScaleFactor(0.7)
    }.frame(maxWidth: .infinity).padding(.vertical, 10).background(
      .primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 12))
  }
}
struct IntakeLine: View {
  let row: Flight
  let source: String
  let selected: Bool
  var body: some View {
    HStack(spacing: 10) {
      Image(systemName: selected ? "checkmark.circle.fill" : "circle").foregroundStyle(
        selected ? Color.ember : Color.secondary)
      VStack(alignment: .leading, spacing: 6) {
        Text("\(row.from.code) → \(row.to.code)   \(row.number)").font(.headline.monospacedDigit())
        Text([row.day, row.airline].joined(separator: " · ")).font(.callout)
        Text([source, row.seat, row.aircraft].filter { !$0.isEmpty }.joined(separator: " · ")).font(
          .caption
        ).foregroundStyle(.secondary)
      }
      Spacer(minLength: 0)
    }.contentShape(Rectangle())
  }
}
