import SwiftUI

struct Traveller {
  let data: [String: String]
  let code: String
  static let programs = ClubDesign.programs
  static let levels = [
    "SkyTeam Elite", "SkyTeam Elite Plus", "Star Alliance Silver", "Star Alliance Gold",
    "oneworld Ruby", "oneworld Sapphire", "oneworld Emerald",
  ]
  func value(_ key: String) -> String {
    (data[key] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
  }
  static func terminal(_ raw: String) -> String {
    let text = raw.uppercased().trimmingCharacters(in: .whitespacesAndNewlines)
      .replacingOccurrences(of: "TERMINAL", with: "").replacingOccurrences(of: "航站楼", with: "")
      .trimmingCharacters(in: .whitespaces)
    if text.first?.isNumber == true { return "T" + text }
    return text
  }
  var departure: String { Self.terminal(value("terminal")) }
  var arrival: String { Self.terminal(value("arrivalTerminal")) }
  func location(_ name: String, arrival inbound: Bool = false) -> String {
    let terminal = inbound ? arrival : departure
    return terminal.isEmpty ? name : name + "  " + terminal
  }
  var program: String {
    if !value("program").isEmpty { return value("program") }
    return ClubDesign.index[code]?.name ?? ""
  }
  var tier: String { value("tier") }
  var number: String { value("member").filter { !$0.isWhitespace } }
  var alliance: Alliance { code == "FM" ? .sky : Alliance.lookup(code) }
  var programCode: String {
    [
      "金鹏俱乐部": "HU", "国泰会员": "CX", "国泰航空会员": "CX", "CATHAY": "CX", "东方万里行": "MU", "凤凰知音": "CA",
      "KRISFLYER": "SQ",
      "ANA MILEAGE CLUB": "NH", "MILEAGEPLUS": "UA", "FLYING BLUE": "AF",
    ][program.uppercased()] ?? ""
  }
  var automatic: String {
    let rank =
      ["银卡": "SILVER", "金卡": "GOLD", "白金卡": "PLATINUM", "钻石卡": "DIAMOND"][tier] ?? tier.uppercased()
    switch (programCode, rank) {
    case ("CX", "DIAMOND"): return "oneworld Emerald"
    case ("CX", "GOLD"): return "oneworld Sapphire"
    case ("CX", "SILVER"): return "oneworld Ruby"
    case ("MU", "SILVER"), ("AF", "SILVER"): return "SkyTeam Elite"
    case ("MU", "GOLD"), ("MU", "PLATINUM"), ("AF", "GOLD"), ("AF", "PLATINUM"), ("AF", "ULTIMATE"):
      return "SkyTeam Elite Plus"
    case ("CA", "SILVER"), ("SQ", "SILVER"), ("SQ", "ELITE SILVER"), ("NH", "BRONZE"),
      ("UA", "SILVER"), ("UA", "PREMIER SILVER"):
      return "Star Alliance Silver"
    case ("CA", "GOLD"), ("CA", "PLATINUM"), ("CA", "终身白金卡"), ("SQ", "GOLD"), ("SQ", "ELITE GOLD"),
      ("NH", "PLATINUM"), ("NH", "DIAMOND"), ("UA", "GOLD"), ("UA", "PLATINUM"),
      ("UA", "PREMIER GOLD"), ("UA", "PREMIER PLATINUM"), ("UA", "PREMIER 1K"):
      return "Star Alliance Gold"
    default: return ""
    }
  }
  var level: String {
    if value("level") == "none" { return "" }
    return Self.levels.contains(value("level")) ? value("level") : automatic
  }
  var cabinMark: String {
    let cabin = value("cabin").uppercased()
    if ["SUITES", "SUITE", "套房", "FIRST", "FIRST CLASS", "头等舱", "头等", "F"].contains(cabin) {
      return "FIRST"
    }
    if ["BUSINESS", "BUSINESS CLASS", "商务舱", "公务舱", "商务", "公务", "J", "C", "CLUB WORLD"].contains(
      cabin)
    {
      return "BUSINESS"
    }
    if cabin.isEmpty {
      switch value("class").uppercased() {
      case "F": return "FIRST"
      case "J", "C": return "BUSINESS"
      default: break
      }
    }
    return ""
  }
  var eligibleLevel: String {
    switch alliance {
    case .one: return level.hasPrefix("oneworld ") ? level : ""
    case .sky: return level.hasPrefix("SkyTeam ") ? level : ""
    case .star: return level.hasPrefix("Star Alliance ") ? level : ""
    case .independent: return ""
    }
  }
  var priority: Bool {
    switch value("priority") {
    case "no": return false
    case "yes": return true
    default:
      return !cabinMark.isEmpty
        || ["SkyTeam Elite Plus", "Star Alliance Gold", "oneworld Emerald", "oneworld Sapphire"]
          .contains(eligibleLevel)
    }
  }
  var badge: String {
    guard value("priority") != "no" else { return "" }
    if alliance == .sky && priority { return "SKY PRIORITY" }
    if !eligibleLevel.isEmpty { return eligibleLevel }
    return priority ? (cabinMark.isEmpty ? "PRIORITY" : cabinMark + " PRIORITY") : ""
  }
  var printedCode: String {
    guard !badge.isEmpty && !eligibleLevel.isEmpty else { return "" }
    let issuer = programCode.isEmpty ? code : programCode
    switch eligibleLevel {
    case "Star Alliance Gold": return issuer + "*G"
    case "Star Alliance Silver": return issuer + "*S"
    case "oneworld Emerald": return "OWE"
    case "oneworld Sapphire": return "OWS"
    case "oneworld Ruby": return "OWR"
    case "SkyTeam Elite Plus": return "ELITE PLUS"
    default: return "ELITE"
    }
  }
  func passLine(full: Bool) -> String {
    let id =
      number.isEmpty
      ? "" : (full ? number : "••••" + (number.count > 4 ? String(number.suffix(4)) : ""))
    return [id.isEmpty ? "" : programCode, id, printedCode].filter { !$0.isEmpty }.joined(
      separator: "  ")
  }
  var hasMembership: Bool {
    !tier.isEmpty || !number.isEmpty || !level.isEmpty || priority || !value("program").isEmpty
  }
  func memberLine(full: Bool) -> String {
    let masked = number.count > 4 ? "••••" + String(number.suffix(4)) : "••••"
    return [program, tier, number.isEmpty ? "" : (full ? number : masked)].filter { !$0.isEmpty }
      .joined(separator: "  ")
  }
}
extension Flight {
  var traveller: Traveller { Traveller(data: boarding ?? [:], code: airlineCode) }
}
#if os(iOS)
  struct TravellerFields: View {
    @LocalState private var customKey = ""
    @LocalState private var customText = ""
    @Binding var data: [String: String]
    let number: String
    let history: [Flight]
    var profile: Traveller {
      Traveller(data: data, code: String(number.uppercased().filter { !$0.isWhitespace }.prefix(2)))
    }
    func field(_ key: String, _ initial: String = "") -> Binding<String> {
      Binding(get: { data[key] ?? initial }, set: { data[key] = $0 })
    }
    func entry(_ title: String, _ key: String, _ hint: String, _ choices: [String] = [])
      -> some View
    {
      HStack {
        Text(title).fixedSize()
        TextField(hint, text: field(key)).multilineTextAlignment(.trailing).autocorrectionDisabled()
          .textInputAutocapitalization(.never)
        if !choices.isEmpty {
          Menu {
            Button("自定义…", systemImage: "pencil") {
              customText = data[key] ?? ""
              customKey = key
            }
            Divider()
            ForEach(choices, id: \.self) { choice in Button(choice) { data[key] = choice } }
          } label: {
            Image(systemName: "chevron.up.chevron.down").frame(width: 32, height: 32)
          }
          .accessibilityLabel("选择" + title)
          .alert(
            "自定义" + title,
            isPresented: Binding(get: { customKey == key }, set: { if !$0 { customKey = "" } })
          ) {
            TextField("输入" + title, text: $customText).autocorrectionDisabled()
            Button("取消", role: .cancel) {}
            Button("确定") { data[key] = customText.trimmingCharacters(in: .whitespacesAndNewlines) }
              .disabled(customText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
          }
        }
      }
    }
    var body: some View {
      Section("航站楼") {
        entry("出发航站楼", "terminal", "如 T1")
        entry("到达航站楼", "arrivalTerminal", "如 T2 或国际航站楼")
      }
      Section {
        entry(
          "会员计划", "program", profile.program.isEmpty ? "选填" : profile.program, Traveller.programs)
        if let previous = history.first(where: {
          !$0.sample && !$0.traveller.number.isEmpty && $0.traveller.program == profile.program
            && (!$0.traveller.program.isEmpty || $0.airlineCode == profile.code)
        }), profile.number.isEmpty {
          Button("使用上次会员号 · " + String(previous.traveller.number.suffix(4))) {
            data["member"] = previous.traveller.number
          }
        }
        entry("会员号", "member", "保留前导零")
        entry(
          "会员等级", "tier", "可手动输入", ClubDesign.ranks(profile.code, profile.program))
        Picker("联盟等级", selection: field("level")) {
          Text(profile.automatic.isEmpty ? "自动" : "自动 · " + profile.automatic).tag("")
          Text("不显示").tag("none")
          ForEach(Traveller.levels, id: \.self) { Text($0).tag($0) }
        }
        Picker("显示权益标志", selection: field("priority")) {
          Text("自动").tag("")
          Text("显示").tag("yes")
          Text("隐藏").tag("no")
        }
        if profile.hasMembership {
          VStack(alignment: .leading, spacing: 5) {
            Text(profile.memberLine(full: false)).font(.subheadline)
            if !profile.level.isEmpty { Text(profile.level).font(.caption) }
            if !profile.badge.isEmpty {
              PassStamp(t: profile).frame(width: 178, height: 32)
            }
          }
        }
      } header: {
        Text("常旅客 · 本次航班")
      } footer: {
        Text(
          "会员计划与等级均可选择“自定义”后直接输入。自动按会员计划、等级、承运联盟和客舱匹配。未识别时可手选联盟等级。隐藏权益标志会一并隐藏票面等级代码。标志仅作纪念，以航司实际权益为准。"
        )
      }
    }
  }
#endif
