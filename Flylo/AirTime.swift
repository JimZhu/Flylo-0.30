import SwiftUI

extension Port {
  static let zones: [String: String] = {
    let rows = """
      Pacific/Noumea NOU
      Pacific/Fiji NAN
      Pacific/Tahiti PPT
      Asia/Kolkata BOM
      Indian/Mauritius MRU
      Pacific/Port_Moresby POM
      Australia/Brisbane TQP BNE
      Asia/Almaty ALA
      Asia/Colombo CMB
      Africa/Kampala EBB
      Asia/Muscat MCT
      Atlantic/Reykjavik KEF
      Asia/Baku GYD
      Europe/Luxembourg LUX
      America/Maceio AJU
      Europe/Berlin MUC
      Asia/Kabul KBL
      Asia/Pyongyang FNJ
      Pacific/Honolulu HNL OGG
      America/Denver ALS DEN
      Asia/Shanghai WHN SHS WDS LLV DAT CIH A61 LDS A41 HET HLH DSN SHE PVG SHA HGH PEK PKX CAN SZX NKG NGB CTU TFU CKG XIY KMG XMN SYX HAK URC WUH CSX TAO HRB
      Asia/Hong_Kong HKG
      Asia/Macau MFM
      Asia/Taipei TPE TSA
      America/Denver TEX
      America/Anchorage ANC
      America/Nome DUT
      Atlantic/Azores PDL HOR
      America/Nuuk GOH JEG
      Pacific/Auckland HKK
      Pacific/Port_Moresby WWK
      Asia/Tokyo KUM KOJ NRT HND KIX CTS ITM
      Asia/Seoul ICN GMP
      Asia/Singapore SIN
      Asia/Bangkok BKK DMK HKT CNX USM
      Asia/Manila MNL
      Asia/Kuala_Lumpur KUL
      Asia/Jakarta CGK
      Asia/Makassar DPS
      Asia/Ho_Chi_Minh SGN HAN
      Asia/Kolkata DEL
      Asia/Dubai DXB AUH DWC
      Asia/Qatar DOH
      Europe/Istanbul IST SAW
      Europe/London KOI WRY GLA BRR LHR LGW LCY LTN STN
      Europe/Warsaw WAW
      Asia/Brunei BWN
      Europe/Berlin FRA
      Europe/Paris CDG ORY
      Europe/Amsterdam AMS
      Europe/Zurich ZRH
      Europe/Madrid MAD
      Europe/Rome FCO
      Europe/Helsinki HEL
      Europe/Moscow SVO LED
      America/New_York JFK EWR BOS LGA
      America/Los_Angeles LAX SFO SEA
      America/Chicago ORD DFW
      America/Vancouver YVR
      America/Toronto YYZ
      America/Sao_Paulo GIG GRU SDU CGH
      America/Manaus MAO
      America/Mexico_City MEX
      Australia/Sydney DBO SYD
      Australia/Melbourne MEL AVV
      Pacific/Auckland AKL
      Africa/Johannesburg JNB CPT
      Africa/Cairo CAI
      Africa/Nairobi NBO MBA
      Africa/Nairobi WIL
      Africa/Nairobi ASV
      Africa/Addis_Ababa ADD
      Africa/Kigali KGL
      Africa/Casablanca CMN
      America/Sao_Paulo VCP
      America/Argentina/Buenos_Aires AEP
      America/Argentina/Salta BRC
      America/Bogota BOG
      America/Bogota MDE
      America/Santiago SCL
      America/Lima LIM
      Europe/Riga RIX
      America/Toronto YTZ
      America/Toronto YUL
      Pacific/Auckland CHC
      Africa/Lagos LOS ABV
      Africa/Accra ACC
      Africa/Dar_es_Salaam DAR ZNZ
      Asia/Kathmandu KTM PKR
      """
    var result = Atlas.fields.mapValues { $0.zone }
    for line in rows.split(separator: "\n") {
      let tokens = line.split(separator: " ")
      for code in tokens.dropFirst() { result[String(code)] = String(tokens[0]) }
    }
    return result
  }()
  var zone: TimeZone? { Self.zones[code.uppercased()].flatMap(TimeZone.init(identifier:)) }
}

enum AirTime: Equatable {
  case recorded(Int)
  case pending(String)
  static func format(_ value: Int) -> String {
    "\(value/60) 小时 \(String(format:"%02d",value%60)) 分"
  }
  var minutes: Int? {
    if case .recorded(let value) = self { return value }
    return nil
  }
  var label: String {
    switch self {
    case .recorded(let value): return Self.format(value)
    case .pending(let reason): return reason
    }
  }
  // Build a nominal wall time without using the phone's time zone. Round-trip possible
  // offsets so missing and repeated civil times are never silently normalized by Calendar.
  static func instant(day: String, clock: String, shift: Int, zone: TimeZone) -> Date? {
    let d = day.split(separator: "-").compactMap { Int($0) }
    guard d.count == 3, (1900...2200).contains(d[0]), (1...12).contains(d[1]),
      (1...31).contains(d[2]),
      (-1...2).contains(shift), let (h, m) = LogMoment.parse(clock)
    else { return nil }
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = .gmt
    let parts = DateComponents(year: d[0], month: d[1], day: d[2], hour: h, minute: m)
    guard parts.isValidDate(in: calendar), let day0 = calendar.date(from: parts) else { return nil }
    let wall = day0.addingTimeInterval(Double(shift) * 86400)
    let offsets = Set(
      [-129600.0, 0, 129600].map { zone.secondsFromGMT(for: wall.addingTimeInterval($0)) })
    let matches = offsets.compactMap { offset -> Date? in
      let instant = wall.addingTimeInterval(-Double(offset))
      return zone.secondsFromGMT(for: instant) == offset ? instant : nil
    }
    return matches.count == 1 ? matches.first : nil
  }
  static func calculate(_ f: Flight, log: Logbook) -> AirTime {
    guard let takeoff = log.values["TAKEOFF"], !takeoff.isEmpty else { return .pending("待填实际起飞") }
    guard let landing = log.values["LANDING"], !landing.isEmpty else { return .pending("待填实际降落") }
    let startZone: TimeZone
    let endZone: TimeZone
    switch log.basis {
    case "机场当地时间":
      guard let a = f.from.zone, let b = f.to.zone else { return .pending("机场时区未知，请用 UTC 录入") }
      startZone = a
      endZone = b
    case "UTC":
      startZone = .gmt
      endZone = .gmt
    default: return .pending("请确认当地时间或 UTC")
    }
    guard let a = instant(day: f.day, clock: takeoff, shift: log.day(.takeoff), zone: startZone),
      let b = instant(day: f.day, clock: landing, shift: log.day(.landing), zone: endZone)
    else {
      return .pending("请核对日期及时间，夏令时重叠可改用 UTC")
    }
    let minutes = Int((b.timeIntervalSince(a) / 60).rounded())
    guard minutes > 0, minutes <= 24 * 60 else { return .pending("请核对跨日标记和时间基准") }
    return .recorded(minutes)
  }
}
struct AirTotals {
  var minutes = 0
  var valid = 0
  var total = 0
  init(_ flights: [Flight]) {
    total = flights.count
    for f in flights {
      if let time = AirTime.calculate(f, log: f.log).minutes {
        valid += 1
        minutes += time
      }
    }
  }
}
struct HoursPanel: View {
  let flights: [Flight]
  var body: some View {
    let total = AirTotals(flights)
    VStack(alignment: .leading, spacing: 10) {
      Label(flights.first?.sample == true ? "示例飞行时长" : "累计飞行时长", systemImage: "clock").font(
        .subheadline)
      Text(AirTime.format(total.minutes)).monospacedDigit().font(
        .system(size: 30, weight: .semibold, design: .rounded)
      ).foregroundStyle(Color.ember)
      Text("已统计 \(total.valid) / \(total.total) 段   ·   \(total.total-total.valid) 段待补充或核对").font(
        .footnote
      ).foregroundStyle(.secondary)
    }.padding(.vertical, 6).frame(maxWidth: .infinity, alignment: .leading)
  }
}
