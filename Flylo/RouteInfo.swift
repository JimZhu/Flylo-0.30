import SwiftUI

extension Port {
  // Presentation only. Persisted airports, route identity and coordinates stay intact.
  static let airportNames: [String: String] = [
    "HET": "呼和浩特白塔",
    "HLH": "乌兰浩特义勒力特",
    "TEX": "特柳赖德区域",
    "DUT": "乌纳拉斯卡汤姆麦德森",
    "ANC": "安克雷奇史蒂文斯",
    "PDL": "蓬塔德尔加达若昂保罗二世",
    "HOR": "奥尔塔机场",
    "GOH": "努克国际",
    "JEG": "阿西亚特机场",
    "HKK": "霍基蒂卡机场",
    "KUM": "屋久岛机场",
    "KOJ": "鹿儿岛机场",
    "WWK": "韦瓦克博拉姆",
    "WAW": "华沙肖邦", "BWN": "斯里巴加湾文莱国际",
    "WHN": "武汉汉南", "SHS": "荆州沙市", "WDS": "十堰武当山", "LLV": "吕梁大武", "DAT": "大同云冈", "CIH": "长治王村",
    "A61": "哈尔滨平房", "LDS": "伊春林都", "A41": "鄂托克前旗敖镇", "DSN": "鄂尔多斯伊金霍洛",
    "KOI": "柯克沃尔机场", "WRY": "韦斯特雷机场", "GLA": "格拉斯哥国际", "BRR": "巴拉海滩", "TQP": "特雷佩尔机场",
    "DBO": "达博城市区域",
    "KBL": "喀布尔国际", "NOU": "努美阿通图塔", "NAN": "南迪国际", "PPT": "帕皮提法阿", "BOM": "孟买贾特拉帕蒂",
    "MRU": "毛里求斯拉姆古兰",
    "POM": "莫尔兹比港杰克逊", "BNE": "布里斯班国际", "ALA": "阿拉木图国际", "CMB": "科伦坡班达拉奈克", "EBB": "恩德培国际",
    "MCT": "马斯喀特国际", "KEF": "雷克雅未克凯夫拉维克", "GYD": "巴库阿利耶夫", "LUX": "卢森堡芬德尔",
    "AJU": "阿拉卡茹圣玛丽亚", "MUC": "慕尼黑施特劳斯", "SHE": "沈阳桃仙", "FNJ": "平壤顺安", "HNL": "檀香山井上",
    "OGG": "卡胡卢伊机场", "ALS": "阿拉莫萨圣路易斯谷",
    "DEN": "丹佛国际", "DFW": "达拉斯沃思堡", "WIL": "内罗毕威尔逊", "ASV": "安博塞利机场", "ADD": "亚的斯亚贝巴博莱",
    "KGL": "基加利国际", "CMN": "卡萨布兰卡穆罕默德五世",
    "VCP": "坎皮纳斯维拉科波斯", "AEP": "布宜诺斯艾利斯纽贝里", "BRC": "巴里洛切国际", "BOG": "波哥大埃尔多拉多", "MDE": "麦德林科尔多瓦",
    "SCL": "圣地亚哥贝尼特斯", "LIM": "利马查韦斯", "RIX": "里加国际", "YTZ": "多伦多比利毕晓普", "YUL": "蒙特利尔特鲁多",
    "CHC": "基督城国际",
    "NBO": "内罗毕肯雅塔", "MBA": "蒙巴萨莫伊", "CPT": "开普敦国际", "LOS": "拉各斯穆尔塔拉", "ACC": "阿克拉科托卡",
    "CGK": "雅加达苏加诺哈达", "LED": "圣彼得堡普尔科沃", "USM": "苏梅岛机场", "KTM": "加德满都特里布万", "PKR": "博卡拉国际",
    "DAR": "达累斯萨拉姆尼雷尔", "ZNZ": "桑给巴尔卡鲁姆",
    "PVG": "上海浦东", "SHA": "上海虹桥", "HGH": "杭州萧山", "PEK": "北京首都", "PKX": "北京大兴",
    "CAN": "广州白云", "SZX": "深圳宝安", "HKG": "香港赤鱲角", "MFM": "澳门国际", "TPE": "台北桃园",
    "NKG": "南京禄口", "NGB": "宁波栎社", "CTU": "成都双流", "TFU": "成都天府", "CKG": "重庆江北",
    "XIY": "西安咸阳", "KMG": "昆明长水", "XMN": "厦门高崎", "SYX": "三亚凤凰", "HAK": "海口美兰",
    "URC": "乌鲁木齐天山", "WUH": "武汉天河", "CSX": "长沙黄花", "TAO": "青岛胶东", "HRB": "哈尔滨太平",
    "NRT": "东京成田", "HND": "东京羽田", "KIX": "大阪关西", "CTS": "札幌新千岁", "ICN": "首尔仁川",
    "SIN": "新加坡樟宜", "BKK": "曼谷素万纳普", "DMK": "曼谷廊曼", "HKT": "普吉国际", "CNX": "清迈国际",
    "MNL": "马尼拉阿基诺", "KUL": "吉隆坡国际", "DPS": "巴厘岛伍拉莱", "SGN": "胡志明市新山一",
    "HAN": "河内内排", "DEL": "新德里英迪拉·甘地", "DXB": "迪拜国际", "DOH": "多哈哈马德",
    "AUH": "阿布扎比扎耶德", "IST": "伊斯坦布尔新机场", "LHR": "伦敦希思罗", "FRA": "法兰克福国际",
    "CDG": "巴黎戴高乐", "AMS": "阿姆斯特丹史基浦", "ZRH": "苏黎世国际", "MAD": "马德里巴拉哈斯",
    "FCO": "罗马菲乌米奇诺", "HEL": "赫尔辛基万塔", "SVO": "莫斯科谢列梅捷沃", "JFK": "纽约肯尼迪",
    "EWR": "纽瓦克自由", "LAX": "洛杉矶国际", "SFO": "旧金山国际", "SEA": "西雅图塔科马",
    "ORD": "芝加哥奥黑尔", "BOS": "波士顿洛根", "YVR": "温哥华国际", "YYZ": "多伦多皮尔逊",
    "GIG": "里约加利昂", "MAO": "马瑙斯爱德华多·戈梅斯", "GRU": "圣保罗瓜鲁柳斯",
    "MEX": "墨西哥城贝尼托·华雷斯", "SYD": "悉尼金斯福德·史密斯", "MEL": "墨尔本图拉马林",
    "AKL": "奥克兰国际", "JNB": "约翰内斯堡坦博", "CAI": "开罗国际",
    "TSA": "台北松山", "GMP": "首尔金浦", "ITM": "大阪伊丹", "LGW": "伦敦盖特威克", "LCY": "伦敦城市",
    "STN": "伦敦斯坦斯特德", "LTN": "伦敦卢顿", "ORY": "巴黎奥利", "LGA": "纽约拉瓜迪亚", "SDU": "里约桑托斯杜蒙特",
    "CGH": "圣保罗孔戈尼亚斯", "DWC": "迪拜阿勒马克图姆", "SAW": "伊斯坦布尔萨比哈", "AVV": "墨尔本阿瓦隆",
  ]
  func detailName(_ terminal: String) -> String {
    let label = Traveller.terminal(terminal)
    let name = airportName + (label.isEmpty ? "" : " " + label)
    return airportName.hasSuffix(code) ? name : name + " · " + code
  }
  var airportName: String {
    if code == "HET" && lat < 40.7 { return "呼和浩特盛乐" }
    return Self.airportNames[code.uppercased()] ?? Atlas.fields[code].map {
      $0.chinese.isEmpty ? $0.name : $0.chinese
    }
      ?? (city.isEmpty || city == code ? code : city + " " + code)
  }
}
extension Port {
  var mapName: String {
    let name = airportName
    let extra = [
      "GIG": "里约", "SDU": "里约", "TSA": "台北", "GMP": "首尔", "ITM": "大阪", "LGW": "伦敦", "LCY": "伦敦",
      "STN": "伦敦", "LTN": "伦敦", "ORY": "巴黎", "LGA": "纽约", "CGH": "圣保罗", "DWC": "迪拜", "SAW": "伊斯坦布尔",
      "AVV": "墨尔本",
    ]
    let prefix = extra[code.uppercased()] ?? Self.all[code.uppercased()]?.city ?? city
    guard !prefix.isEmpty, name.hasPrefix(prefix), name.count > prefix.count else { return name }
    return prefix + " " + name.dropFirst(prefix.count).trimmingCharacters(in: .whitespaces)
  }
}
struct RouteCaption: View {
  let f: Flight
  var body: some View {
    let a = f.from.mapName + f.traveller.departure
    let b = f.to.mapName + f.traveller.arrival
    ViewThatFits(in: .horizontal) {
      HStack(spacing: 7) {
        Circle().fill(Color.ember).frame(width: 7, height: 7)
        Text(a)
        Image(systemName: "arrow.right").font(.caption)
        Text(b)
        Text(" /  " + f.number).foregroundStyle(.secondary)
      }.fixedSize()
      HStack(spacing: 5) {
        Circle().fill(Color.ember).frame(width: 6, height: 6)
        Text(a)
        Image(systemName: "arrow.right").font(.caption2)
        Text(b)
        Text(" / " + f.number).foregroundStyle(.secondary)
      }.font(.system(size: 12, weight: .medium)).fixedSize()
      HStack(spacing: 6) {
        VStack(spacing: 2) {
          Text(a)
          Text(f.from.code).font(.caption2.monospaced()).foregroundStyle(
            .secondary)
        }.frame(maxWidth: .infinity)
        VStack(spacing: 1) {
          Image(systemName: "arrow.right").foregroundStyle(Color.ember)
          Text(f.number).font(.caption2.monospaced()).foregroundStyle(.secondary)
        }.fixedSize()
        VStack(spacing: 2) {
          Text(b)
          Text(f.to.code).font(.caption2.monospaced())
            .foregroundStyle(.secondary)
        }.frame(maxWidth: .infinity)
      }.lineLimit(1).minimumScaleFactor(0.62)
    }.font(.system(size: 14, weight: .medium)).accessibilityElement(children: .ignore)
      .accessibilityLabel("\(f.number)，从\(a) 飞往 \(b)")
  }
}

enum LogMoment: String, CaseIterable, Identifiable {
  case out = "OFF BLOCK"
  case takeoff = "TAKEOFF"
  case landing = "LANDING"
  case arrival = "ON BLOCK"
  var id: String { rawValue }
  var title: String {
    switch self {
    case .out: return "实际推出"
    case .takeoff: return "实际起飞"
    case .landing: return "实际降落"
    case .arrival: return "实际到达"
    }
  }
  var inbound: Bool { self == .landing || self == .arrival }
  var dayKey: String { rawValue + " DAY" }
  static func dayName(_ day: Int) -> String {
    switch day {
    case -1: return "前一天"
    case 1: return "次日"
    case 2: return "后天"
    default: return "当日"
    }
  }
  static func parse(_ text: String) -> (Int, Int)? {
    let clean = text.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(
      of: "：", with: ":")
    let parts = clean.split(separator: ":", omittingEmptySubsequences: false)
    if parts.count == 2, (1...2).contains(parts[0].count), parts[1].count == 2,
      parts.allSatisfy({ $0.allSatisfy(\.isNumber) }), let h = Int(parts[0]), let m = Int(parts[1]),
      (0...23).contains(h), (0...59).contains(m)
    {
      return (h, m)
    }
    if clean.count == 4, clean.allSatisfy(\.isNumber) {
      return parse(String(clean.prefix(2)) + ":" + String(clean.suffix(2)))
    }
    return nil
  }
}
extension Logbook {
  var hasTimes: Bool { LogMoment.allCases.contains { !(values[$0.rawValue] ?? "").isEmpty } }
  var basis: String { values["CLOCK BASIS"] ?? (hasTimes ? "原表时区" : "机场当地时间") }
  func day(_ moment: LogMoment) -> Int { Int(values[moment.dayKey] ?? "") ?? 0 }
  func displayTime(_ moment: LogMoment) -> String {
    guard let raw = values[moment.rawValue], !raw.isEmpty else { return "—" }
    let offset = day(moment)
    return raw + (offset == 0 ? "" : " " + LogMoment.dayName(offset))
  }
  mutating func setTime(_ moment: LogMoment, text: String, offset: Int, basis: String) {
    let clean = text.trimmingCharacters(in: .whitespacesAndNewlines)
    if clean.isEmpty {
      values[moment.rawValue] = nil
      values[moment.dayKey] = nil
    } else if let (h, m) = LogMoment.parse(clean) {
      values[moment.rawValue] = String(format: "%02d:%02d", h, m)
      values[moment.dayKey] = offset == 0 ? nil : String(offset)
      values["CLOCK BASIS"] = basis
    }
    if !hasTimes { values["CLOCK BASIS"] = nil }
  }
}
struct FlightTimes: View {
  let f: Flight
  let log: Logbook
  var edit: ((LogMoment) -> Void)? = nil
  var body: some View {
    VStack(spacing: 14) {
      HStack(spacing: 10) {
        primary(.takeoff, f.from)
        Image(systemName: "arrow.right").foregroundStyle(.secondary).font(.caption)
        primary(.landing, f.to)
      }
      let duration = AirTime.calculate(f, log: log)
      HStack(alignment: .firstTextBaseline) {
        Label("空中时长", systemImage: "clock").fixedSize()
        Spacer()
        Text(duration.label).monospacedDigit().multilineTextAlignment(.trailing)
          .foregroundStyle(duration.minutes == nil ? Color.secondary : Color.ember)
      }.font(.subheadline.weight(.medium))
      if edit != nil || log.values["ON BLOCK"] != nil || log.values["OFF BLOCK"] != nil {
        Divider()
        HStack(spacing: 12) {
          secondary(.out)
          secondary(.arrival)
        }
      }
    }.padding(.vertical, 4)
  }
  @ViewBuilder func control<V: View>(_ m: LogMoment, @ViewBuilder label: () -> V) -> some View {
    if let edit {
      Button {
        edit(m)
      } label: {
        label().contentShape(Rectangle())
      }.buttonStyle(.plain)
        .accessibilityLabel(m.title + " " + log.displayTime(m))
    } else {
      label().accessibilityElement(children: .combine)
    }
  }
  func primary(_ m: LogMoment, _ port: Port) -> some View {
    control(m) {
      VStack(alignment: .leading, spacing: 5) {
        HStack(spacing: 4) {
          Image(systemName: m.inbound ? "flag.checkered" : "airplane.departure")
          Text(m.title)
          Spacer(minLength: 0)
          if edit != nil { Image(systemName: "pencil").font(.caption) }
        }.font(.subheadline.weight(.medium)).foregroundStyle(Color.ember)
        Text(log.displayTime(m) == "—" && edit != nil ? "添加时间" : log.displayTime(m))
          .font(.system(size: 24, weight: .semibold, design: .rounded)).monospacedDigit()
        Text(port.airportName).font(.caption).foregroundStyle(.secondary)
      }.frame(maxWidth: .infinity, alignment: .leading).lineLimit(1).minimumScaleFactor(0.55)
    }
  }
  func secondary(_ m: LogMoment) -> some View {
    control(m) {
      HStack(spacing: 4) {
        Text(m.title).foregroundStyle(.secondary)
        Spacer(minLength: 1)
        Text(log.displayTime(m) == "—" && edit != nil ? "添加" : log.displayTime(m)).monospacedDigit()
      }.frame(maxWidth: .infinity, minHeight: 34).font(.footnote).lineLimit(1).minimumScaleFactor(
        0.65)
    }
  }
}
