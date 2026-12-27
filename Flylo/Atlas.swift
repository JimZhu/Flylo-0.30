import SwiftUI

struct FieldInfo {
  let code, icao, region, name, city, locality, localName, zone: String
  let lat, lon: Double
  let scheduled: Bool
  var chinese: String {
    if localName.isEmpty { return locality }
    var label = localName
    if label.hasSuffix("机场") { label = String(label.dropLast(2)) }
    if label.hasSuffix("国际") && label != locality + "国际" { label = String(label.dropLast(2)) }
    return label
  }
  var english: String { city.isEmpty ? name : city }
  var port: Port {
    Port(code: code, city: locality.isEmpty ? english : locality, lat: lat, lon: lon)
  }
}
struct AircraftInfo {
  let code, brand: String
  let models, commercial: [String]
  var maker: String { Atlas.makers[brand] ?? brand }
  var title: String { models.first ?? code }
}
enum Atlas {
  static func bytes(_ name: String) -> Data {
    #if os(macOS)
      let url = URL(fileURLWithPath: "Flylo/" + name + ".json")
    #else
      guard let url = Bundle.main.url(forResource: name, withExtension: "json") else {
        return Data()
      }
    #endif
    return (try? Data(contentsOf: url, options: .mappedIfSafe)) ?? Data()
  }
  static func load<T: Decodable>(_ name: String, _ empty: T) -> T {
    (try? JSONDecoder().decode(T.self, from: bytes(name))) ?? empty
  }
  static let regions = load("Regions", [String: String]())
  static let operators = load("Operators", [String: [String]]())
  static let former = load("Former", [[String]]())
  static let fields: [String: FieldInfo] = {
    guard let rows = try? JSONSerialization.jsonObject(with: bytes("Airfields")) as? [String: [Any]]
    else { return [:] }
    var result = [String: FieldInfo]()
    for (k, a) in rows where a.count == 10 {
      guard let lat = a[6] as? Double, let lon = a[7] as? Double else { continue }
      func s(_ n: Int) -> String { a[n] as? String ?? "" }
      result[k] = FieldInfo(
        code: k, icao: s(0), region: s(1), name: s(2), city: s(3), locality: s(4), localName: s(5),
        zone: s(8), lat: lat, lon: lon, scheduled: (a[9] as? Int) == 1)
    }
    return result
  }()
  static let gaAliases = ["ZYNJ": "NJJ", "ZUBC": "BCJ", "ZSYH": "YHJ"]
  static let gaKeys = Set(
    "ZUXJ ZYFK ZYGH ZSFD ZUSN ZBTG ZLPC ZYFX ZGYJ ZGLD A41 A61".split(separator: " ").map(
      String.init))
  static func gaNote(_ key: String) -> String {
    if gaKeys.contains(key) { return key.count == 4 ? "通航 · GPS 标识" : "通航 · 票面代码" }
    if let code = gaAliases.first(where: { $0.value == key })?.key { return "GPS " + code }
    return ""
  }
  static let icao: [String: String] = {
    var d = [String: String]()
    for k in fields.keys.sorted() where k.count == 3 {
      if let v = fields[k], v.icao.count == 4 { d[v.icao] = k }
    }
    return d
  }()
  static let makers = [
    "GULFSTREAM AEROSPACE": "湾流", "HAWKER BEECHCRAFT": "豪客比奇", "CIRRUS": "西锐",
    "AIRBUS HELICOPTERS": "空客直升机", "CANADAIR": "加拿大飞机公司", "HARBIN": "哈尔滨飞机工业", "LEARJET": "里尔",
    "BOEING": "波音", "AIRBUS": "空客", "CESSNA": "塞斯纳", "PILATUS": "皮拉图斯", "BOMBARDIER": "庞巴迪",
    "COMAC": "中国商飞", "EMBRAER": "巴西航空工业", "SU KHOI": "苏霍伊", "SUKHOI": "苏霍伊", "ILYUSHIN": "伊留申",
    "BEECH": "比奇", "BEECHCRAFT": "比奇", "BELL": "贝尔", "DASSAULT": "达索",
    "DE HAVILLAND CANADA": "加拿大德哈维兰", "TUPOLEV": "图波列夫", "ANTONOV": "安东诺夫", "GULFSTREAM": "湾流",
    "FOKKER": "福克", "DOUGLAS": "道格拉斯", "DORNIER": "多尼尔", "PIPER": "派珀", "SAAB": "萨博",
    "LOCKHEED": "洛克希德", "YAKOVLEV": "雅科夫列夫", "MCDONNELL DOUGLAS": "麦道", "ROBINSON": "罗宾逊",
    "SIKORSKY": "西科斯基", "HONDA": "本田", "ATR": "ATR", "TEXTRON": "德事隆", "LEONARDO": "莱昂纳多",
  ]
  static let planes: [String: AircraftInfo] = {
    guard let rows = try? JSONSerialization.jsonObject(with: bytes("Types024")) as? [String: [Any]]
    else { return [:] }
    var result = [String: AircraftInfo]()
    for (k, a) in rows where a.count == 3 {
      guard let m = a[0] as? String, let n = a[1] as? [String], let c = a[2] as? [String] else {
        continue
      }
      result[k] = AircraftInfo(code: k, brand: m, models: n, commercial: c)
    }
    return result
  }()
  static let aircraftKeys: [String: String] = {
    var d = [String: Set<String>]()
    for (k, v) in planes {
      for x in v.models + v.commercial {
        let name = x.uppercased().filter { $0.isLetter || $0.isNumber }
        if name.count >= 3 { d[name, default: []].insert(k) }
      }
    }
    return d.compactMapValues { $0.count == 1 ? $0.first : nil }
  }()
  static func plane(_ raw: String) -> AircraftInfo? {
    let key = raw.uppercased().filter { $0.isLetter || $0.isNumber }
    return planes[key] ?? aircraftKeys[key].flatMap { planes[$0] }
  }
  static let byName: [String: Set<String>] = {
    var d = [String: Set<String>]()
    for (k, v) in Port.all {
      let r = fields[k]
      for name in [v.airportName, v.city, r?.name, r?.city, r?.localName, r?.locality].compactMap({
        $0
      }) where !name.isEmpty {
        let token = key(name)
        if token.count >= 2 { d[token, default: []].insert(k) }
      }
    }
    d["呼和浩特白塔"] = ["HET"]
    d["乌鲁木齐地窝堡"] = ["URC"]
    return d
  }()
  static func key(_ s: String) -> String {
    s.uppercased().replacingOccurrences(of: "通用机场", with: "").replacingOccurrences(
      of: "国际机场", with: ""
    ).replacingOccurrences(
      of: "机场", with: ""
    ).filter { !$0.isWhitespace }
  }
  static func identify(_ raw: String) -> Port? {
    let k = Port.normalized(raw.trimmingCharacters(in: .whitespacesAndNewlines))
    if let direct = Port.all[k] { return direct }
    let tok = key(k)
    if tok == "哈尔滨平房" { return Port.all["A61"] }
    if tok == "鄂托克前旗敖镇" { return Port.all["A41"] }
    if let codes = byName[tok], codes.count == 1, let c = codes.first { return Port.all[c] }
    let parts = k.split { !$0.isASCII || !$0.isLetter }.map(String.init)
    let codes = Set(parts.compactMap { Port.all[Port.normalized($0)]?.code })
    if codes.count == 1, let c = codes.first, k.contains(where: { $0.asciiValue == nil }) {
      return Port.all[c]
    }
    return nil
  }
  static let labels: [(String, String)] = byName.compactMap { key, values in
    guard key.count >= 3,
      key.unicodeScalars.contains(where: { (0x4E00...0x9FFF).contains($0.value) }),
      values.count == 1, let code = values.first
    else { return nil }
    return (key, code)
  }
  static func detect(_ content: String) -> [String] {
    guard content.unicodeScalars.contains(where: { (0x4E00...0x9FFF).contains($0.value) }) else {
      return []
    }
    let text = key(content)
    var hits = labels.compactMap { label, code -> (String, Range<String.Index>)? in
      guard let r = text.range(of: label) else { return nil }
      return (code, r)
    }
    hits.sort {
      $0.1.lowerBound == $1.1.lowerBound
        ? $0.1.upperBound > $1.1.upperBound : $0.1.lowerBound < $1.1.lowerBound
    }
    var end = text.startIndex
    var result = [String]()
    for (id, r) in hits where r.lowerBound >= end {
      if !result.contains(id) { result.append(id) }
      end = r.upperBound
    }
    return result
  }
}
extension Port {
  var china: Bool {
    ["A61", "A41"].contains(code)
      || ["CN", "HK", "MO", "TW"].contains(Atlas.fields[code]?.region ?? "")
      || zone?.identifier == "Asia/Shanghai"
  }
  var localizedLabel: String {
    if code == "HET" { return airportName }
    if let label = Self.airportNames[code] { return label }
    if let a = Atlas.fields[code], !a.chinese.isEmpty { return a.chinese }
    return city.isEmpty || city == code ? Atlas.fields[code]?.english ?? code : city
  }
}

enum DirectoryKind: String, CaseIterable {
  case airport = "全球机场"
  case company = "航空公司"
  case history = "历史航司代码"
  case plane = "飞机机型"
  var symbol: String {
    switch self {
    case .airport: return "globe.asia.australia"
    case .company: return "airplane"
    case .history: return "clock.arrow.circlepath"
    case .plane: return "airplane.circle"
    }
  }
  var hint: String {
    switch self {
    case .airport: return "机场、城市、中英文或代码"
    case .company, .history: return "航司名称或代码"
    case .plane: return "机型、制造商、IATA 或 ICAO"
    }
  }
  var count: Int {
    switch self {
    case .airport: return Port.all.count
    case .company: return CarrierIndex.names.count
    case .history: return Atlas.former.count
    case .plane: return Atlas.planes.count
    }
  }
  var entries: [DirectoryItem] {
    switch self {
    case .airport: return DirectoryItem.ports
    case .company: return DirectoryItem.companies
    case .history: return DirectoryItem.past
    case .plane: return DirectoryItem.planes
    }
  }
}
struct DirectoryItem: Identifiable {
  let id, code, title, subtitle, search: String
  let priority: Int
  init(
    _ key: String, _ label: String, _ note: String, _ extras: [String], rank: Int = 0,
    unique: String? = nil
  ) {
    id = unique ?? key
    code = key
    title = label
    subtitle = note
    search = FlightSearch.clean(([key, label, note] + extras).joined(separator: " "))
    priority = rank
  }
  static let ports: [DirectoryItem] = Port.all.map { key, p in
    let a = Atlas.fields[key]
    let area = Atlas.regions[a?.region ?? ""] ?? ""
    let note = [area, Atlas.gaNote(key), a?.icao == key ? "ICAO" : a?.icao ?? "", a?.english ?? ""]
      .filter {
        !$0.isEmpty
      }.joined(separator: " · ")
    let rank = Port.legacy[key] != nil ? 0 : (a?.scheduled == true ? 1 : 2)
    return DirectoryItem(
      key, p.airportName, note,
      [
        Atlas.gaNote(key).isEmpty ? "" : "通用机场 " + p.airportName + "通用机场", a?.name ?? "",
        a?.localName ?? "", p.city, a?.locality ?? "",
        key == "HET" ? "白塔 Baita" : "", key == "URC" ? "地窝堡 Diwopu" : "", p.zone?.identifier ?? "",
      ], rank: rank)
  }.sorted { ($0.priority, $0.code) < ($1.priority, $1.code) }
  static let companies: [DirectoryItem] = {
    let local = Set(LogoSource.codes)
    return CarrierIndex.names.map { k, name in
      let row = Atlas.operators[k] ?? ["", "", ""]
      let note = [row[1], name == row[0] ? "" : row[0]].filter { !$0.isEmpty }.joined(
        separator: " · ")
      return DirectoryItem(
        k, name, note, (CarrierIndex.aliases[k] ?? []) + [FlightSearch.alias[k] ?? ""],
        rank: local.contains(k) ? 0 : 1)
    }.sorted { ($0.priority, $0.code) < ($1.priority, $1.code) }
  }()
  static let past: [DirectoryItem] = Atlas.former.enumerated().map { i, r in
    DirectoryItem(
      r[0], r[1], r[2] + "  ·  " + (r[3].isEmpty ? "…" : r[3]) + " – " + r[4], [], unique: String(i)
    )
  }
  static let planes: [DirectoryItem] = Atlas.planes.map { k, a in
    let item = FleetType(k)
    let name =
      item.subtype.isEmpty || item.subtype == k || item.subtype == "子型号未注明" ? a.title : item.subtype
    let rank = Breakdown.order.firstIndex(of: item.maker) ?? 100
    return DirectoryItem(
      k, item.maker + "  " + name, ([a.brand] + a.commercial).joined(separator: " · "),
      a.models + [a.maker, item.model], rank: rank)
  }.sorted { ($0.priority, $0.code) < ($1.priority, $1.code) }
  static func find(_ text: String, in items: [DirectoryItem]) -> [DirectoryItem] {
    let terms = text.split(whereSeparator: { $0.isWhitespace }).map {
      FlightSearch.clean(String($0))
    }
    if terms.isEmpty { return items }
    var list = items.filter { e in terms.allSatisfy { e.search.contains($0) } }
    if terms.count == 1, let i = list.firstIndex(where: { $0.code == text.uppercased() }) {
      let exact = list.remove(at: i)
      list.insert(exact, at: 0)
    }
    return list
  }
}
#if os(iOS)
  struct OfflineDirectory: View {
    var body: some View {
      List {
        Section {
          ForEach(DirectoryKind.allCases, id: \.self) { kind in
            NavigationLink {
              AtlasList(kind: kind)
            } label: {
              HStack {
                Label(kind.rawValue, systemImage: kind.symbol)
                Spacer()
                Text(kind.count.formatted()).monospacedDigit().foregroundStyle(.secondary)
              }
            }
          }
        } header: {
          Text("设备内置   /   0.24")
        } footer: {
          Text("无需联网。含历史设施与通航机场，不表示已开放售票。没有三字码的机场按 ICAO 检索。历史代码可能由其他航司复用，不参与自动匹配。")
        }
        Section("使用说明") {
          Text("输入机场中文名、英文名或代码，在添加航班时直接选取。当地时间按出发日期和系统时区规则计算。部分机场仅有中文城市名或原文。")
          Text("机型按 ICAO 代码整理，多个衍生型号可能共享代码。登记时优先选用原票的具体子型号。")
          NavigationLink("资料来源与许可") {
            ScrollView {
              Text(
                (Bundle.main.url(forResource: "AtlasCredits", withExtension: "txt").flatMap {
                  try? String(contentsOf: $0, encoding: .utf8)
                }) ?? ""
              ).font(.footnote).textSelection(.enabled).padding()
            }.navigationTitle("资料来源与许可")
          }
        }.font(.footnote)
      }.navigationTitle("离线航空资料库")
    }
  }
  struct AtlasList: View {
    let kind: DirectoryKind
    var pick: ((String) -> Void)? = nil
    @Environment(\.dismiss) var dismiss
    @LocalState var query = ""
    var body: some View {
      let hits = DirectoryItem.find(query, in: kind.entries)
      List {
        if hits.isEmpty { ContentUnavailableView.search(text: query) }
        ForEach(hits) { e in
          if let pick {
            Button {
              pick(e.code)
              dismiss()
            } label: {
              entry(e)
            }.buttonStyle(.plain)
          } else {
            NavigationLink {
              DirectoryDetail(kind: kind, item: e)
            } label: {
              entry(e)
            }
          }
        }
      }.navigationTitle(kind.rawValue).navigationBarTitleDisplayMode(.inline).searchable(
        text: $query, prompt: kind.hint
      ).autocorrectionDisabled()
    }
    func entry(_ e: DirectoryItem) -> some View {
      HStack(spacing: 12) {
        Text(e.code).font(.system(.headline, design: .monospaced)).foregroundStyle(Color.ember)
          .frame(width: 60, alignment: .leading)
        VStack(alignment: .leading, spacing: 4) {
          Text(e.title).font(.body)
          if !e.subtitle.isEmpty {
            Text(e.subtitle).foregroundStyle(.secondary).font(.caption).lineLimit(2)
          }
          if kind == .airport, let z = Port.all[e.code]?.zone {
            Text(z.identifier).font(.caption2.monospaced()).foregroundStyle(.secondary)
          }
        }
      }.padding(.vertical, 4).frame(maxWidth: .infinity, alignment: .leading).contentShape(
        Rectangle())
    }
  }
  struct DirectoryDetail: View {
    func localTime(_ zone: TimeZone) -> String {
      let f = DateFormatter()
      f.timeZone = zone
      f.dateFormat = "MM-dd HH:mm (ZZZZ)"
      return f.string(from: Date())
    }
    let kind: DirectoryKind
    let item: DirectoryItem
    var body: some View {
      let key = item.code
      List {
        Section {
          Text(item.title).font(.title2.bold())
          if !item.subtitle.isEmpty { Text(item.subtitle).foregroundStyle(.secondary) }
        }
        if kind == .airport, let p = Port.all[key] {
          let a = Atlas.fields[key]
          Section("机场信息") {
            if let a {
              Text(a.name)
              if Atlas.gaKeys.contains(key) { LabeledContent("GPS 标识", value: key) }
              if !a.localName.isEmpty { Text(a.localName) }
              if key.count == 3 && !Atlas.gaKeys.contains(key) {
                LabeledContent("IATA", value: key)
              }
              if !a.icao.isEmpty { LabeledContent("ICAO", value: a.icao) }
            } else {
              LabeledContent("通航代码", value: key)
            }
            LabeledContent("坐标", value: String(format: "%.4f, %.4f", p.lat, p.lon))
            if let z = p.zone {
              LabeledContent("时区", value: z.identifier)
              LabeledContent("当前机场时间", value: localTime(z))
            }
          }
        } else if kind == .plane, let a = Atlas.planes[key] {
          LabeledContent("ICAO", value: key)
          LabeledContent("制造商", value: a.maker)
          Section("该代码下的型号名称") { ForEach(a.models, id: \.self) { n in Text(n) } }
        } else if kind == .company {
          if LogoSource.codes.contains(key) {
            CarrierMark(code: key).frame(width: 160, height: 56).padding(8).background(
              .white, in: RoundedRectangle(cornerRadius: 8))
          }
          LabeledContent("航司代码", value: key)
          LabeledContent("航空联盟", value: Alliance.lookup(key).rawValue)
        } else if kind == .history {
          Text("历史名称，仅供核对旧票。")
        }
      }.textSelection(.enabled).navigationTitle(key)
    }
  }
#endif

extension Port {
  static func onDate(_ code: String, _ day: String) -> Port {
    if code == "HET" && day.count == 10 && day < "2026-11-26", let old = legacy[code] { return old }
    return all[code] ?? Port(code: code, city: code, lat: 0, lon: 0)
  }
}
