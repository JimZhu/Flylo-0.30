import SwiftUI

enum Alliance: String, CaseIterable {
  case star = "星空联盟"
  case sky = "天合联盟"
  case one = "寰宇一家"
  case independent = "其他"
  static func lookup(_ code: String) -> Alliance {
    switch code {
    case "A3", "AC", "CA", "AI", "NZ", "NH", "OZ", "OS", "AV", "SN", "CM", "OU", "MS", "ET", "BR",
      "AZ", "LO", "LH", "ZH", "SQ", "SA", "LX", "TP", "TG", "TK", "UA":
      return .star
    case "AR", "AM", "UX", "AF", "CI", "MU", "DL", "GA", "KQ", "KL", "KE", "ME", "SK", "SV", "RO",
      "VN", "VS", "MF":
      return .sky
    case "AS", "AA", "BA", "CX", "FJ", "AY", "HA", "IB", "JL", "MH", "WY", "QF", "QR", "AT", "RJ",
      "UL":
      return .one
    default: return .independent
    }
  }
  var tint: Color {
    switch self {
    case .star: return .white
    case .sky: return .cyan
    case .one: return Color(red: 0.62, green: 0.57, blue: 1)
    case .independent: return .ember
    }
  }
}
extension Flight {
  var airlineCode: String {
    if let mark = boarding?["operatorCode"] { return mark }
    if airline.contains("楚天通航") || airline.contains("楚天通用航空") { return "GA-CT" }
    if airline.contains("河北通航") || airline.contains("河北中航通用航空") { return "GA-HB" }
    if airline.contains("飞龙通用航空") || airline.contains("飞龙通航") { return "GA-FL" }
    if airline.contains("江西快线") { return "GA-KX" }
    return String(number.uppercased().filter { !$0.isWhitespace }.prefix(2))
  }
}
struct FleetType {
  static func ascending(_ a: String, _ b: String) -> Bool {
    a.localizedStandardCompare(b) == .orderedAscending
  }
  let maker, model: String
  // Each row lists a family, displayed subtype and optional equipment aliases.
  static let catalogue = """
    AN148 An-148 A148
    J328 328JET DORNIER328JET 328-310
    F70 Fokker_70
    SB20 Saab_2000
    DHC8 Dash_8-200 DH8B DHC8200
    DHC8 Dash_8-300 DH8C DHC8300
    A380 A380-861
    A220 A220-100 A221 221 BCS1
    A220 A220-300 A223 223 BCS3
    A300 A300-600 A306 AB6
    A310 A310-200
    A310 A310-300
    A310 A310-304
    A318 A318-100
    A319 A319-100
    A319 A319neo A19N 31N A319N
    A320 A320-100
    A320 A320-200 A320211 A320212 A320214 A320215 A320216 A320231 A320232 A320233
    A320 A320ceo
    A320 A320neo A20N 32N A320N A320200N A320200NEO A320251N A320252N A320253N A320271N A320272N A320273N
    A321 A321-100
    A321 A321-200
    A321 A321neo 32Q A21N A321N A321200NEO
    A321 A321LR A321NEOLR
    A321 A321XLR A321NEOXLR
    A330 A330-200 A332 332
    A330 A330-200F
    A330 A330-300 A333 333
    A330 A330-800neo A338 338 A330800
    A330 A330-900neo A339 339 A330900
    A340 A340-200 A342 342
    A340 A340-300 A343 343
    A340 A340-500 A345 345
    A340 A340-600 A346 346
    A350 A350-900 A359 359 A350941
    A350 A350-900ULR A350ULR
    A350 A350-1000 A35K 35K A351 351 A3501041
    A380 A380-800 A388 388
    B717 B717-200 B712 712
    MD80 MD-81
    MD80 MD-82
    MD80 MD-83
    MD80 MD-87
    MD80 MD-88
    MD90 MD-90-30
    PC12 PC-12/47E
    PC12 PC-12_NG
    Y12 Y-12E 运12E
    KODIAK100 Kodiak_100 KODI 大棕熊100
    KINGAIR350 King_Air_350 B350 空中国王350
    TU204 Tu-204-300 T204300
    TU204 Tu-204-100B
    B737 B737-100 B731 731
    B737 B737-200 B732 732
    B737 B737-300 B733 733
    B737 B737-400 B734 734
    B737 B737-500 B735 735
    B737 B737-600 B736 736
    B737 B737-700 73G 73W
    B737 B737-800 B738 738 73H 73K
    B737 B737-900 B739 739
    B737 B737-900ER
    B737 B737_MAX_7 B37M 7M7 B7377
    B737 B737_MAX_8 B38M 7M8 B7378 B7378MAX
    B737 B737_MAX_9 B39M 7M9 B7379
    B737 B737_MAX_10 B3XM 7MJ B73710
    B747 B747-100
    B747 B747-200
    B747 B747-300
    B747 B747-400 B744 744
    B747 B747-8 B748 748
    B747 B747-8I 74H
    B757 B757-200 B752 752
    B757 B757-300 B753 753
    B767 B767-200 B762 762
    B767 B767-200ER
    B767 B767-300 B763 763
    B767 B767-300ER
    B767 B767-400ER 764 B764
    B777 B777-200 B772 772
    B777 B777-200ER
    B777 B777-200LR B77L 77L
    B777 B777-300 B773 773
    B777 B777-300ER B77W 77W
    B777 B777-8 B778
    B777 B777-9 B779
    B777 B777F
    B787 B787-8 B788 788
    B787 B787-9 B789 789
    B787 B787-10 B78X 78X 781
    E190 E190 E90
    E195 E195 E95
    C909 C909 ARJ21 ARJ21-700 AJ27 909
    C919 C919 C19 919
    SSJ100 SSJ100 SU95 RRJ95 SU9 SUPERJET100 FFJ100
    E190 E190-E2 E290
    E195 E195-E2 E295
    E170 E170 E70
    E175 E175 E75 E75L E75S
    CRJ705 CRJ705 CRA
    E175 E175-E2
    ATR72 ATR_72-500 AT75
    ATR72 ATR_72-600 AT76
    ATR42 ATR_42-500 AT45
    ATR42 ATR_42-600 AT46
    C208 C208_Caravan 208CARAVAN
    C208 C208B_Grand_Caravan C208B 208B 208BGRANDCARAVAN C208BCARAVAN 208BCARAVAN
    C208 C208B_Grand_Caravan_EX 208BGRANDCARAVANEX C208BEX 208BEX
    BN2 BN-2B-26_Islander BN2B26 BN2P
    DHC6 DHC-6-300_Twin_Otter DHC6300 DH3
    DHC6 DHC-6-400_Twin_Otter DHC6400
    SF34 Saab_340B+ SF340B SF34B SAAB340B
    F100 Fokker_100 F28MK0100
    CRJ900 CRJ900 CRJ9
    Q400 Dash_8_Q400 DH8D DHC8400 DASH8400
    """.split(separator: "\n").map { $0.split(separator: " ").map(String.init) }
  static let variants: [String: (family: String, detail: String)] = {
    var result = [String: (String, String)]()
    for row in catalogue {
      let name = row[1].replacingOccurrences(of: "_", with: " ")
      let family = row[0].replacingOccurrences(of: "ATR", with: "ATR ")
      for item in row.dropFirst() {
        let key = item.uppercased().filter { $0.isLetter || $0.isNumber }
        result[key] = (family, name)
        if (key.first == "B" || key.first == "A") && key != "B350" {
          result[String(key.dropFirst())] = (family, name)
        }
      }
    }
    return result
  }()
  let subtype: String
  static let aliases = [
    "A350": "359 35K 351 A359 A35K A351", "A330": "332 333 338 339 A332 A333 A338 A339 33X",
    "A340": "342 343 345 346 A342 A343 A345 A346", "A380": "388 A388",
    "A320": "A20N 32N 32A 32S", "A321": "A21N 32Q 32B", "A319": "A19N 31N",
    "A220": "BCS1 BCS3 221 223 A221 A223",
    "B737":
      "731 732 733 734 735 736 73G 738 739 73H 73J 73W 73K 73L 73M 73X 73Y 7M7 7M8 7M9 7MJ B731 B732 B733 B734 B735 B736 B737 B738 B739 B37M B38M B39M B3XM",
    "B747": "744 748 74H 74E B744 B748", "B757": "752 753 B752 B753",
    "B767": "762 763 764 B762 B763 B764",
    "B777": "772 773 77L 77W 77X 77Y B772 B773 B77L B77W B778 B779",
    "B787": "788 789 781 78X B788 B789 B78X",
    "E170": "E70 E170", "E175": "E75 E75L E75S E7W", "E190": "E90 E290", "E195": "E95 E295",
    "C909": "ARJ21 ARJ21700 AJ27 909", "C919": "919 C19", "ATR 72": "AT72 AT73 AT75 AT76 AT7",
    "ATR 42": "AT42 AT43 AT45 AT46 AT4",
  ].reduce(into: [String: String]()) { table, pair in
    for key in pair.value.split(separator: " ") { table[String(key)] = pair.key }
  }
  init(_ raw: String) {
    let original = raw.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
    var s = original.filter { $0.isLetter || $0.isNumber }
    for prefix in [
      "BEECHCRAFT", "比奇", "哈尔滨飞机工业", "QUEST", "奎斯特", "AIRBUS", "空中客车", "空客", "波音", "BOEING",
      "巴西航空工业", "巴航工业", "中国商飞", "COMAC", "BOMBARDIER",
      "庞巴迪", "SUKHOI", "苏霍伊", "雅克夫列夫", "UAC", "CESSNA", "塞斯纳", "麦道", "麦克唐纳道格拉斯", "MCDONNELLDOUGLAS",
      "PILATUS", "皮拉图斯", "图波列夫", "TUPOLEV",
    ] where s.hasPrefix(prefix) { s.removeFirst(prefix.count) }
    for prefix in ["EMBRAER", "EMB", "ERJ"] where s.hasPrefix(prefix) {
      s = String(s.dropFirst(prefix.count))
      if !s.hasPrefix("E") { s = "E" + s }
    }
    if s.hasPrefix("ТУ") { s = "TU" + s.dropFirst(2) }
    if s == "运12" { s = "Y12" }
    if s == "T204" { s = "TU204" }
    if s == "80" && original.hasPrefix("麦道") { s = "MD80" }
    if s == "208" { s = "C208" }
    let match = Self.variants[s]
    let cleaned = s
    s = match?.family.replacingOccurrences(of: " ", with: "") ?? Self.aliases[s] ?? s
    for (company, types) in [
      ("空客", "300 310 318 319 320 321 330 340 350 380 220"),
      ("波音", "707 717 727 737 747 757 767 777 787"),
      ("塞斯纳", "C208"), ("巴西航空工业", "E135 E140 E145 E170 E175 E190 E195"),
      ("苏霍伊", "SSJ100"), ("中国商飞", "C909 C919 C929"), ("ATR", "ATR42 ATR72"),
      ("比奇", "KINGAIR350"), ("哈尔滨飞机工业", "Y12"), ("奎斯特", "KODIAK100"),
      ("麦道", "MD80 MD90"), ("皮拉图斯", "PC12"), ("图波列夫", "TU204"),
      ("布里顿·诺曼", "BN2"), ("安东诺夫", "AN148"), ("费尔柴尔德·多尼尔", "J328"), ("加拿大德哈维兰", "DHC6 DHC8"),
      ("萨博", "SF34 SAAB340 SB20"), ("福克", "F100 FOKKER100 F70"),
      ("庞巴迪", "CRJ1000 CRJ900 CRJ705 CRJ700 CRJ200 CRJ100 Q400"),
    ] {
      let letter = company == "空客" ? "A" : company == "波音" ? "B" : ""
      for type in types.split(separator: " ") where s.hasPrefix(type) || s.hasPrefix(letter + type)
      {
        maker = company
        let labels = [
          "AN148": "An-148", "J328": "328JET", "SB20": "Saab 2000", "DHC8": "Dash 8",
          "F70": "Fokker 70", "Y12": "Y-12", "KODIAK100": "Kodiak 100",
          "KINGAIR350": "King Air 350", "BN2": "BN-2",
          "DHC6": "DHC-6", "SF34": "Saab 340", "SAAB340": "Saab 340",
          "F100": "Fokker 100", "FOKKER100": "Fokker 100", "MD80": "MD-80", "MD90": "MD-90",
          "PC12": "PC-12", "TU204": "Tu-204",
        ]
        model = labels[String(type)] ?? (company == "ATR" ? "ATR " + type.suffix(2) : letter + type)
        if let match {
          subtype = match.detail
        } else if s == model.replacingOccurrences(of: " ", with: "") || s == type
          || Self.aliases[cleaned] != nil
        {
          subtype = "子型号未注明"
        } else {
          subtype = original
        }
        return
      }
    }
    if let hit = Atlas.plane(original) {
      maker = hit.maker
      model = hit.title
      subtype = hit.code
      return
    }
    subtype = ""
    maker = "其他与未记录"
    model = original.isEmpty ? "未记录机型" : original
  }
}
struct Breakdown {
  var alliances: [Alliance: Int] = [:]
  var details: [String: [String: Int]] = [:]
  var fleet: [String: [String: Int]] = [:]
  init(_ flights: [Flight]) {
    for f in flights {
      alliances[Alliance.lookup(f.airlineCode), default: 0] += 1
      let plane = FleetType(f.aircraft)
      if !plane.subtype.isEmpty {
        details[plane.model, default: [:]][plane.subtype, default: 0] += 1
      }
      fleet[plane.maker, default: [:]][plane.model, default: 0] += 1
    }
  }
  func total(_ name: String) -> Int { fleet[name]?.values.reduce(0, +) ?? 0 }
  static let order = [
    "空客", "波音", "中国商飞", "巴西航空工业", "ATR", "苏霍伊", "塞斯纳", "庞巴迪", "麦道", "皮拉图斯", "图波列夫", "布里顿·诺曼",
    "加拿大德哈维兰", "萨博", "福克", "比奇", "哈尔滨飞机工业", "奎斯特", "安东诺夫", "费尔柴尔德·多尼尔",
  ]
  var makers: [String] {
    let other = "其他与未记录"
    return Self.order.filter { fleet[$0] != nil }
      + fleet.keys.filter { !Self.order.contains($0) && $0 != other }.sorted()
      + (fleet[other] == nil ? [] : [other])
  }
}
struct CountLine: View {
  let title: String
  let count, total: Int
  let tint: Color
  var logo = false
  var body: some View {
    VStack(spacing: 7) {
      HStack {
        Text(title)
        if logo { Insignia(name: title) }
        Spacer()
        Text("\(count) 次").monospacedDigit().foregroundStyle(.secondary)
      }
      GeometryReader { geo in
        Capsule().fill(.secondary.opacity(0.16)).overlay(alignment: .leading) {
          Capsule().fill(tint).frame(width: geo.size.width * Double(count) / Double(max(1, total)))
        }
      }.frame(height: 4)
    }.padding(.vertical, 4).accessibilityElement(children: .combine)
  }
}
struct FleetGroup: View {
  let name: String
  let data: Breakdown
  let total: Int
  var body: some View {
    let rows = data.fleet[name] ?? [:]
    VStack(alignment: .leading, spacing: 9) {
      HStack {
        Text(name).font(.headline).lineLimit(1).minimumScaleFactor(0.75)
        Insignia(name: name)
        Spacer()
        Text("\(data.total(name)) 次").monospacedDigit()
      }
      ForEach(
        rows.keys.sorted(by: FleetType.ascending), id: \.self
      ) { key in
        VStack(alignment: .leading, spacing: 5) {
          CountLine(title: key, count: rows[key] ?? 0, total: total, tint: .ember).font(
            .subheadline.bold())
          let values = data.details[key] ?? [:]
          let variants = (values.count == 1 && values[key] != nil) ? [:] : values
          ForEach(
            variants.keys.sorted { lhs, rhs in
              if lhs == rhs { return false }
              if lhs == "子型号未注明" { return false }
              if rhs == "子型号未注明" { return true }
              return lhs.localizedStandardCompare(rhs) == .orderedAscending
            }, id: \.self
          ) { subtype in
            HStack(spacing: 7) {
              Circle().fill(Color.ember.opacity(0.65)).frame(width: 4, height: 4)
              Text(subtype)
              Spacer()
              Text("\(variants[subtype] ?? 0) 次").monospacedDigit()
            }.padding(.leading, 5).font(.footnote).foregroundStyle(.secondary).accessibilityElement(
              children: .combine)
          }
        }
      }
    }.padding(.vertical, 5)
  }
}

#if os(iOS)
  struct AircraftInput: View {
    @Binding var value: String
    var body: some View {
      HStack {
        TextField("机型，例如 A350-900", text: $value).textInputAutocapitalization(.characters)
          .autocorrectionDisabled()
        Menu {
          ForEach(Breakdown.order, id: \.self) { maker in
            Menu(maker) {
              let series = Set(FleetType.catalogue.map { $0[0] }).sorted(by: FleetType.ascending)
                .filter { name in
                  let company = FleetType(name).maker
                  return company == maker
                }
              ForEach(series, id: \.self) { name in
                Menu(FleetType(name).model) {
                  Button("子型号未注明") { value = FleetType(name).model }
                  ForEach(FleetType.catalogue.filter { $0[0] == name }.map { $0[1] }, id: \.self) {
                    detail in
                    let display = detail.replacingOccurrences(of: "_", with: " ")
                    Button(display) { value = display }
                  }
                }
              }
            }
          }
        } label: {
          Label("选机型", systemImage: "chevron.up.chevron.down").font(.subheadline)
        }.fixedSize()
      }
      NavigationLink {
        AtlasList(kind: .plane) { value = $0 }
      } label: {
        Label("搜索全球机型", systemImage: "magnifyingglass")
      }
      if !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
        let plane = FleetType(value)
        Text(
          [plane.maker, plane.model, plane.subtype].filter { !$0.isEmpty }.joined(
            separator: "  ·  ")
        ).foregroundStyle(.secondary).font(.caption)
      }
    }
  }
#endif
