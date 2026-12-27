import SwiftUI

struct Port: Codable, Hashable {
  var code, city: String
  var lat, lon: Double
  static func normalized(_ code: String) -> String {
    if ["敖镇", "敖镇机场", "鄂托克前旗"].contains(code) { return "A41" }
    if code == "平房" || code == "哈尔滨平房" { return "A61" }
    let k = code.uppercased()
    return k.count == 4 ? Atlas.icao[k] ?? Atlas.gaAliases[k] ?? k : k
  }
  static let all: [String: Port] = Atlas.fields.mapValues { $0.port }.merging(legacy) { new, old in
    old.code == "HET" ? new : old
  }
  static let legacy: [String: Port] = {
    let rows = """
      HET 呼和浩特 40.852 111.824
      HLH 乌兰浩特 46.195 122.008
      TEX 特柳赖德 37.954 -107.909
      DUT 乌纳拉斯卡 53.9 -166.544
      ANC 安克雷奇 61.174 -149.998
      PDL 蓬塔德尔加达 37.741 -25.698
      HOR 奥尔塔 38.52 -28.716
      GOH 努克 64.191 -51.678
      JEG 阿西亚特 68.72 -52.785
      HKK 霍基蒂卡 -42.714 170.985
      KUM 屋久岛 30.386 130.66
      KOJ 鹿儿岛 31.803 130.719
      WWK 韦瓦克 -3.584 143.669
      WAW 华沙 52.1657 20.9671
      BWN 斯里巴加湾 4.9442 114.928
      WHN 武汉 30.26 114.06
      SHS 荆州 30.292 112.448
      WDS 十堰 32.592 110.908
      LLV 吕梁 37.683 111.143
      DAT 大同 40.06 113.48
      CIH 长治 36.248 113.126
      A61 哈尔滨 45.598 126.65
      LDS 伊春 47.752 129.019
      A41 鄂托克前旗 38.23 107.52
      DSN 鄂尔多斯 39.493 109.861
      KOI 柯克沃尔 58.9578 -2.905
      WRY 韦斯特雷 59.3503 -2.95
      GLA 格拉斯哥 55.8719 -4.4331
      BRR 巴拉 57.0228 -7.4431
      TQP 特雷佩尔 -21.8349 140.888
      DBO 达博 -32.2167 148.575
      KBL 喀布尔 34.5659 69.2123
      NOU 努美阿 -22.014 166.213
      NAN 南迪 -17.755 177.443
      PPT 帕皮提 -17.553 -149.607
      BOM 孟买 19.089 72.868
      MRU 毛里求斯 -20.43 57.68
      POM 莫尔兹比港 -9.443 147.22
      BNE 布里斯班 -27.384 153.117
      ALA 阿拉木图 43.35 77.04
      CMB 科伦坡 7.18 79.88
      EBB 恩德培 0.042 32.44
      MCT 马斯喀特 23.59 58.28
      KEF 雷克雅未克 63.985 -22.606
      LGW 伦敦 51.15 -0.19
      GYD 巴库 40.47 50.05
      LUX 卢森堡 49.62 6.2
      AJU 阿拉卡茹 -10.985 -37.07
      MUC 慕尼黑 48.35 11.79
      SHE 沈阳 41.64 123.48
      FNJ 平壤 39.22 125.67
      HNL 檀香山 21.32 -157.92
      OGG 卡胡卢伊 20.90 -156.43
      ALS 阿拉莫萨 37.43 -105.87
      DEN 丹佛 39.86 -104.67
      DFW 达拉斯 32.90 -97.04
      PVG 上海 31.14 121.81
      SHA 上海 31.2 121.34
      HGH 杭州 30.23 120.43
      PEK 北京 40.08 116.58
      PKX 北京 39.51 116.41
      CAN 广州 23.39 113.3
      SZX 深圳 22.64 113.81
      HKG 香港 22.31 113.92
      MFM 澳门 22.15 113.59
      TPE 台北 25.08 121.23
      NKG 南京 31.74 118.86
      NGB 宁波 29.83 121.46
      CTU 成都 30.58 103.95
      TFU 成都 30.31 104.44
      CKG 重庆 29.72 106.64
      XIY 西安 34.45 108.75
      KMG 昆明 25.1 102.93
      XMN 厦门 24.54 118.13
      SYX 三亚 18.3 109.41
      HAK 海口 19.94 110.46
      URC 乌鲁木齐 43.91 87.47
      WIL 内罗毕 -1.322 36.815
      ASV 安博塞利 -2.645 37.253
      ADD 亚的斯亚贝巴 8.978 38.799
      KGL 基加利 -1.969 30.14
      CMN 卡萨布兰卡 33.367 -7.59
      VCP 坎皮纳斯 -23.007 -47.135
      SDU 里约 -22.91 -43.163
      AEP 布宜诺斯艾利斯 -34.559 -58.416
      BRC 巴里洛切 -41.151 -71.157
      BOG 波哥大 4.702 -74.147
      MDE 麦德林 6.165 -75.423
      SCL 圣地亚哥 -33.393 -70.786
      LIM 利马 -12.022 -77.114
      RIX 里加 56.924 23.971
      YTZ 多伦多 43.628 -79.396
      YUL 蒙特利尔 45.47 -73.74
      CHC 基督城 -43.49 172.532
      WUH 武汉 30.78 114.21
      CSX 长沙 28.19 113.22
      TAO 青岛 36.36 120.09
      HRB 哈尔滨 45.62 126.25
      NRT 东京 35.77 140.39
      HND 东京 35.55 139.78
      KIX 大阪 34.43 135.24
      CTS 札幌 42.77 141.69
      ICN 首尔 37.46 126.44
      SIN 新加坡 1.36 103.99
      BKK 曼谷 13.69 100.75
      DMK 曼谷 13.91 100.61
      HKT 普吉 8.11 98.32
      CNX 清迈 18.77 98.96
      MNL 马尼拉 14.51 121.02
      KUL 吉隆坡 2.75 101.71
      DPS 巴厘岛 -8.75 115.17
      SGN 胡志明市 10.82 106.65
      HAN 河内 21.22 105.81
      DEL 新德里 28.56 77.1
      DXB 迪拜 25.25 55.36
      DOH 多哈 25.27 51.61
      AUH 阿布扎比 24.43 54.65
      IST 伊斯坦布尔 41.27 28.75
      LHR 伦敦 51.47 -0.45
      FRA 法兰克福 50.03 8.57
      CDG 巴黎 49.01 2.55
      AMS 阿姆斯特丹 52.31 4.76
      ZRH 苏黎世 47.46 8.55
      MAD 马德里 40.47 -3.56
      FCO 罗马 41.8 12.25
      HEL 赫尔辛基 60.32 24.96
      SVO 莫斯科 55.97 37.41
      JFK 纽约 40.64 -73.78
      EWR 纽瓦克 40.69 -74.17
      LAX 洛杉矶 33.94 -118.41
      SFO 旧金山 37.62 -122.38
      SEA 西雅图 47.45 -122.31
      ORD 芝加哥 41.97 -87.9
      BOS 波士顿 42.36 -71.01
      YVR 温哥华 49.19 -123.18
      YYZ 多伦多 43.68 -79.63
      GIG 里约热内卢 -22.81 -43.25
      MAO 马瑙斯 -3.04 -60.05
      GRU 圣保罗 -23.43 -46.47
      MEX 墨西哥城 19.44 -99.07
      SYD 悉尼 -33.94 151.18
      MEL 墨尔本 -37.67 144.84
      AKL 奥克兰 -37.01 174.79
      JNB 约翰内斯堡 -26.13 28.24
      CAI 开罗 30.12 31.41
      NBO 内罗毕 -1.319 36.928
      MBA 蒙巴萨 -4.035 39.594
      CPT 开普敦 -33.97 18.602
      LOS 拉各斯 6.577 3.321
      ACC 阿克拉 5.605 -0.167
      CGK 雅加达 -6.126 106.656
      LED 圣彼得堡 59.80 30.263
      USM 苏梅岛 9.548 100.062
      KTM 加德满都 27.697 85.359
      PKR 博卡拉 28.184 84.014
      DAR 达累斯萨拉姆 -6.879 39.203
      ZNZ 桑给巴尔 -6.222 39.225
      """
    var result = [String: Port]()
    for row in rows.split(separator: "\n") {
      let v = row.split(separator: " ").map(String.init)
      result[v[0]] = Port(code: v[0], city: v[1], lat: Double(v[2])!, lon: Double(v[3])!)
    }
    return result
  }()
}

struct Logbook: Codable, Equatable {
  var values = [String: String]()
  var photo: String?
  var memory: Journey?
  var exists: Bool {
    memory?.hasContent == true || photo != nil || values.values.contains { !$0.isEmpty }
  }
  static let groups = [
    ("飞机与机组", ["REG", "PAX", "CREW"]),
    ("起飞与着陆 · kt", ["V1", "VR", "V2", "VLOF", "VREF", "VAPP", "DEP RWY", "ARR RWY"]),
    ("重量与燃油 · kg", ["TOW", "LW", "ZFW", "PAYLOAD", "BLOCK FUEL", "TRIP FUEL", "LANDING FUEL"]),
    ("巡航", ["FL", "MACH", "GS", "OAT"]),
    ("时间 · 原表时区", ["OFF BLOCK", "TAKEOFF", "LANDING", "ON BLOCK"]),
  ]
  static let labels = [
    "REG": "注册号", "PAX": "乘客", "CREW": "机组", "V1": "决断速度", "VR": "抬轮速度", "V2": "起飞安全速度",
    "VLOF": "离地速度", "VREF": "着陆参考速度", "VAPP": "进近速度", "DEP RWY": "起飞跑道", "ARR RWY": "着陆跑道",
    "TOW": "起飞重量", "LW": "着陆重量", "ZFW": "无燃油重量", "PAYLOAD": "业载", "BLOCK FUEL": "停机位油量",
    "TRIP FUEL": "航段耗油", "LANDING FUEL": "着陆余油", "FL": "高度层", "MACH": "马赫数", "GS": "地速 kt",
    "OAT": "气温 °C", "OFF BLOCK": "实际推出", "TAKEOFF": "实际起飞", "LANDING": "实际降落", "ON BLOCK": "实际到达",
  ]
}

struct Flight: Identifiable, Codable, Equatable {
  var id = UUID()
  var from, to: Port
  var airline, number, day, seat, aircraft: String
  var log = Logbook()
  var sample = false
  var trip: String?
  var tripCover: String?
  var passFile: String?
  var showOriginal: Bool?
  var boarding: [String: String]?
  var files: Set<String> {
    Set([tripCover, passFile, log.photo].compactMap { $0 } + (log.memory?.photos ?? []))
  }
  var style: (Color, String) {
    switch number.uppercased().prefix(2) {
    case "CX": return (Color(red: 0, green: 0.39, blue: 0.39), "CATHAY")
    case "NH": return (.blue, "ANA")
    case "EK": return (Color(red: 0.77, green: 0.04, blue: 0.13), "Emirates")
    case "SQ": return (Color(red: 0.07, green: 0.16, blue: 0.3), "SINGAPORE AIRLINES")
    case "MU": return (Color(red: 0.09, green: 0.22, blue: 0.53), "CHINA EASTERN")
    case "TG": return (.purple, "THAI")
    case "LA": return (.indigo, "LATAM")
    default: return (Color(red: 0.18, green: 0.27, blue: 0.37), String(number.prefix(2)))
    }
  }
  var distance: Int { Int((from.point.angle(to.point) * 6371).rounded()) }
  private static func make(
    _ origin: String, _ destination: String, _ carrier: String, _ number: String, _ day: String,
    _ type: String, _ off: String, _ on: String, _ gate: String, _ seat: String, _ depart: String,
    _ arrive: String
  ) -> Flight {
    var f = Flight(
      from: Port.onDate(origin, day), to: Port.onDate(destination, day), airline: carrier,
      number: number,
      day: day.count == 10 ? day : "2026-" + day, seat: seat, aircraft: type, sample: true)
    let (hour, minute) = LogMoment.parse(off) ?? (12, 0)
    func earlier(_ delta: Int) -> String {
      let t = (hour * 60 + minute + 1440 - delta) % 1440
      return String(format: "%02d:%02d", t / 60, t % 60)
    }
    f.boarding = [
      "gate": gate, "time": earlier(43), "departure": earlier(13), "closes": earlier(25),
      "terminal": depart, "arrivalTerminal": arrive, "class": "Y", "cabin": "Economy",
      "group": "2", "seq": String(number.suffix(3)),
    ]
    f.log.values = ["TAKEOFF": off, "LANDING": on, "CLOCK BASIS": "机场当地时间"]
    return f
  }
  // Historical route references and fictional log fields are documented in ClassicFlights.md.
  static let classics: [Flight] = {
    var items = [
      make(
        "SHE", "FNJ", "高丽航空", "JS156", "2025-10-11", "Tu-204-300", "13:46", "15:29", "12", "06A",
        "3",
        "2"),
      make(
        "DFW", "ORD", "美国航空", "AA80", "2019-09-04", "MD-83", "09:13", "11:22", "C2", "14A", "C", "3"
      ),
      make(
        "ALS", "DEN", "Boutique Air", "4B561", "2020-08-07", "PC-12", "08:10", "09:03", "", "03A",
        "",
        ""),
      make(
        "HNL", "OGG", "夏威夷航空", "HA216", "2024-03-06", "B717-200", "08:44", "09:07", "15", "07F",
        "1",
        ""),
      make(
        "OGG", "HNL", "夏威夷航空", "HA225", "2024-03-09", "B717-200", "11:18", "11:43", "21", "10A", "",
        "1"),
      make(
        "HND", "CTS", "日本航空", "JL509", "2011-05-17", "MD-90-30", "09:38", "10:58", "16", "12K", "1",
        "国内"),
      make(
        "FRA", "JFK", "汉莎航空", "LH404", "2018-06-22", "A340-600", "17:24", "19:31", "Z12", "34K",
        "1",
        "1"),
      make(
        "LHR", "SFO", "英国航空", "BA285", "2017-04-18", "B747-400", "11:27", "13:49", "B34", "23A",
        "5",
        "国际"),
      make(
        "SYD", "LAX", "澳洲航空", "QF11", "2024-06-16", "A380-800", "10:42", "06:55", "9", "62K", "1",
        "B"
      ),
      make(
        "JFK", "LAX", "达美航空", "DL415", "2023-09-23", "B757-200", "16:20", "18:54", "B22", "24F",
        "4",
        "3"),
    ]
    items[1].registration = "N984TW"
    return items
  }()
  private static func tracked(
    _ a: String, _ b: String, _ name: String, _ number: String, _ date: String, _ type: String,
    _ off: String, _ on: String, _ gate: String, _ seat: String, _ terminal: String,
    _ arrival: String, _ dep: String, _ reg: String, _ playback: String
  ) -> Flight {
    var f = make(a, b, name, number, date, type, off, on, gate, seat, terminal, arrival)
    f.registration = reg
    f.boarding?["departure"] = dep
    f.boarding?["playback"] = playback
    if let (hour, minute) = LogMoment.parse(dep) {
      for (key, lead) in [("time", 35), ("closes", 15)] {
        let m = (hour * 60 + minute + 1440 - lead) % 1440
        f.boarding?[key] = String(format: "%02d:%02d", m / 60, m % 60)
      }
    }
    if number == "TN8" { f.log.values[LogMoment.takeoff.dayKey] = "1" }
    if ["TN8", "FI680", "UL504", "VN19", "LA3880"].contains(number) {
      f.log.values[LogMoment.landing.dayKey] = "1"
    }
    switch number {
    case "AF1123":
      f.boarding?["cabin"] = "Business"
      f.boarding?["class"] = "J"
    case "FJ910":
      f.boarding?["program"] = "国泰会员"
      f.boarding?["tier"] = "钻石卡"
    case "VN19":
      f.boarding?["program"] = "东方万里行"
      f.boarding?["tier"] = "金卡"
    default: break
    }
    return f
  }
  static let trackedSamples: [Flight] = [
    tracked(
      "NOU", "SYD", "喀里多尼亚国际航空", "SB140", "2026-12-08", "A320neo", "09:00", "11:54", "", "5A", "",
      "1", "08:30", "F-ONEA", "42e33fde"),
    tracked(
      "SYD", "NAN", "斐济航空", "FJ910", "2026-12-06", "A350-900", "14:25", "19:00", "34", "6A", "1",
      "", "14:00", "DQ-FAJ", "42dd7c41"),
    tracked(
      "PPT", "LAX", "大溪地航空", "TN8", "2026-12-01", "B787-9", "00:06", "09:33", "", "7A", "1", "B",
      "23:45", "F-OTOA", "42d06583"),
    tracked(
      "BOM", "MRU", "毛里求斯航空", "MK749", "2026-12-09", "A330-900neo", "09:08", "13:13", "72", "8A",
      "2", "", "08:35", "3B-NBV", "42e7ce76"),
    tracked(
      "POM", "BNE", "新几内亚航空", "PX3", "2026-12-13", "B737-800", "11:10", "13:57", "", "9A", "I", "I",
      "09:45", "P2-PXA", "42f613c3"),
    tracked(
      "ALA", "IST", "阿斯塔纳航空", "KC911", "2026-12-16", "A321LR", "17:07", "20:46", "", "10A", "", "",
      "16:50", "EI-KGD", "43013861"),
    tracked(
      "LHR", "CMB", "斯里兰卡航空", "UL504", "2026-12-02", "A330-300", "21:40", "13:30", "29", "11A", "3",
      "", "20:40", "4R-ALO", "42d2861e"),
    tracked(
      "EBB", "NBO", "卢旺达航空", "WB464", "2026-12-01", "Q400", "03:50", "04:57", "", "12A", "", "1E",
      "03:35", "9XR-WM", "42cba785"),
    tracked(
      "MCT", "DXB", "阿曼航空", "WY603", "2026-12-05", "B737 MAX 8", "09:00", "09:39", "C2", "13A", "",
      "1", "08:50", "A4O-MO", "42daaf40"),
    tracked(
      "SEA", "KEF", "冰岛航空", "FI680", "2026-12-13", "A321LR", "14:52", "06:13", "S3", "14A", "", "",
      "14:35", "TF-IAA", "42f8b374"),
    tracked(
      "LGW", "GYD", "阿塞拜疆航空", "J2108", "2026-12-11", "A320neo", "10:59", "19:52", "50", "15A", "N",
      "1", "10:25", "VP-BCK", "42f02362"),
    tracked(
      "LUX", "CDG", "卢森堡航空", "LG8013", "2026-12-04", "Q400", "11:23", "12:10", "B03", "16A", "A",
      "2G", "10:50", "LX-LGE", "42d7d7e4"),
    tracked(
      "HAN", "CDG", "越南航空", "VN19", "2026-12-07", "A350-900", "23:45", "06:39", "", "17A", "2",
      "2A", "23:20", "VN-A896", "42e24613"),
    tracked(
      "GRU", "AJU", "南美航空", "LA3880", "2026-12-11", "A321-200", "22:38", "00:46", "211", "18A", "2",
      "T1", "20:20", "PT-MXQ", "42f2cd8a"),
    tracked(
      "MUC", "CDG", "法国航空", "AF1123", "2026-12-01", "A220-300", "07:24", "08:38", "D16", "19A", "1",
      "2F", "07:05", "F-HPNC", "42cc3d07"),
  ]
  static let newRoutes: [Flight] = {
    var result = [
      tracked(
        "KBL", "URC", "阿富汗阿丽亚娜航空", "FG331", "2026-12-16", "A310-304", "11:25", "17:45", "", "08A",
        "I", "", "09:35", "YA-FGF", "430093f2"),
      tracked(
        "HEL", "PVG", "吉祥航空", "HO1608", "2026-12-11", "B787-9", "18:23", "09:02", "49", "02A", "2",
        "", "16:40", "B-226M", "42f1091d"),
      tracked(
        "ALA", "DEL", "阿斯塔纳航空", "KC907", "2026-12-10", "A320neo", "09:11", "12:33", "", "18F", "2",
        "3", "06:55", "EI-KIB", "42eb66cf"),
      tracked(
        "HND", "HKG", "全日空", "NH859", "2026-12-09", "B767-300ER", "09:21", "13:00", "68", "20A",
        "2", "1", "08:50", "JA623A", "42e75a22"),
      tracked(
        "SIN", "LHR", "新加坡航空", "SQ322", "2026-12-11", "A380-800", "23:52", "06:17", "A5", "03A",
        "3", "2", "23:25", "9V-SKU", "42f10077"),
      tracked(
        "DXB", "LAX", "阿联酋航空", "EK215", "2026-12-11", "A380-800", "09:18", "13:31", "B13", "09K",
        "3", "B", "08:30", "A6-EVS", "42ef6c17"),
      tracked(
        "BKK", "LHR", "泰国航空", "TG910", "2026-12-14", "B777-300ER", "00:51", "06:59", "D2", "01A",
        "", "2", "00:25", "HS-TTA", "42f81896"),
      tracked(
        "HKG", "LAX", "国泰航空", "CX880", "2026-12-12", "B777-300ER", "00:53", "20:17", "9", "34K",
        "1", "B", "00:30", "B-KQI", "42f13ac6"),
      tracked(
        "HND", "LHR", "日本航空", "JL43", "2026-12-11", "A350-1000", "10:10", "14:17", "142", "11A",
        "3", "3", "09:50", "JA06WJ", "42eeef55"),
      tracked(
        "ICN", "JFK", "大韩航空", "KE81", "2026-12-11", "A380-800", "10:41", "09:46", "232", "30A", "2",
        "1", "10:00", "HL7621", "42ef0025"),
    ]
    for i in result.indices {
      let n = result[i].number
      if ["HO1608", "SQ322"].contains(n) { result[i].log.values[LogMoment.landing.dayKey] = "1" }
      if n == "CX880" {
        result[i].log.values[LogMoment.landing.dayKey] = "-1"
        result[i].boarding?["tier"] = "钻石卡"
      }
      if ["HO1608", "EK215", "JL43"].contains(n) {
        result[i].boarding?["cabin"] = "Business"
        result[i].boarding?["class"] = "J"
      }
      if ["SQ322", "TG910"].contains(n) {
        result[i].boarding?["cabin"] = n == "SQ322" ? "Suites" : "First"
        result[i].boarding?["class"] = "F"
      }
      if n == "NH859" { result[i].boarding?["tier"] = "Diamond" }
    }
    return result
  }()
  static let confirmed: [String: (String, String, String)] = [
    "LH506": ("B747-8I", "D-ABYN", ""),
    "BT617": ("A220-300", "YL-ABV", ""),
    "EK381": ("A380-800", "A6-EEW", ""),
    "NH008": ("B777-300ER", "JA791A", ""),
    "MU523": ("A350-900", "B-329E", ""),
    "SQ222": ("A380-800", "9V-SKY", ""),
    "SQ892": ("B777-300ER", "9V-SWU", ""),
    "CX252": ("B777-300ER", "B-KPW", ""),
    "LX638": ("A220-300", "YL-AAX", ""),
    "AY1335": ("A321-200", "OH-LZM", ""),
    "4Z927": ("E195-E2", "ZS-LKG", "42b51ba4"),
    "AT970": ("B737-800", "CN-RGK", "42a8295b"),
    "ET318": ("B777-300ER", "ET-APX", "42f3810c"),
  ]
  static func revised(_ input: Flight) -> Flight {
    var f = input
    if f.airlineCode == "AD"
      && ["巴西蓝色航空", "巴西蓝航空", "Azul", "Azul Brazilian Airlines"].contains(f.airline)
    {
      f.airline = "巴西蔚蓝航空"
    }
    guard f.sample, let (type, reg, link) = confirmed[f.number],
      var original = baseline.first(where: { $0.number == f.number })
    else { return f }
    original.id = f.id
    guard original == f else { return f }
    f.aircraft = type
    f.registration = reg
    if !link.isEmpty { f.boarding?["playback"] = link }
    return f
  }
  static let islandRoutes: [Flight] = {
    var h = tracked(
      "HAK", "PEK", "海南航空", "HU7181", "2026-12-13", "B787-9", "08:20", "11:17", "48", "03A", "2",
      "2", "08:00", "B-207J", "42f5f747")
    h.boarding?["cabin"] = "Business"
    h.boarding?["class"] = "J"
    h.boarding?["group"] = "1"
    var b = tracked(
      "KOI", "WRY", "洛根航空", "GBLDV", "2026-12-01", "BN-2B-26 Islander", "08:32", "08:47", "", "02A",
      "", "", "", "G-BLDV", "42cc8733")
    b.boarding?["operatorCode"] = "LM"
    b.boarding?["time"] = ""
    b.boarding?["closes"] = ""
    return [
      h, b,
      tracked(
        "GLA", "BRR", "洛根航空", "LM455", "2026-12-01", "DHC-6-300 Twin Otter", "14:28", "", "1",
        "03B", "M", "", "13:35", "G-BVVK", "42cd68c6"),
      tracked(
        "SYD", "DBO", "澳洲区域快线航空", "ZL6832", "2026-12-01", "Saab 340B+", "", "", "", "04A", "", "",
        "15:15", "VH-ZRK", "42cc05fc"),
      tracked(
        "BNE", "TQP", "澳洲联盟航空", "QQ8860", "2026-12-10", "Fokker 100", "", "", "", "08A", "", "",
        "05:55", "VH-UQF", "42eacdd7"),
    ]
  }()
  func normalizedPorts() -> Flight {
    var copy = self
    if ["敖镇", "敖镇机场"].contains(from.code) { copy.from.code = "A41" }
    if ["敖镇", "敖镇机场"].contains(to.code) { copy.to.code = "A41" }
    if ["江西快线通勤航空", "江西快线通航", "江西快线通勤航空有限公司"].contains(airline) { copy.airline = "江西快线" }
    if airlineCode == "FV"
      && ["俄罗斯航空 Rossiya", "Rossiya", "俄罗斯航空", "Rossiya Airlines"].contains(airline)
    {
      copy.airline = "俄罗斯罗刹航空"
    }
    if from.code == "HET" { copy.from = Port.onDate("HET", day) }
    if to.code == "HET" { copy.to = Port.onDate("HET", day) }
    if from.code == "平房" { copy.from.code = "A61" }
    if to.code == "平房" { copy.to.code = "A61" }
    return copy
  }
  static func upgradedGA(_ old: Flight) -> Flight {
    guard old.sample, old.airlineCode.hasPrefix("GA-") else { return old }
    var f = old
    let info: (number: String, reg: String, dep: String)
    switch (f.airlineCode, f.number, f.day, f.from.code, f.to.code, f.aircraft) {
    case ("GA-HB", "DEMO01", "2023-09-27", "LLV", "DAT", "King Air 350"):
      info = ("T21035", "B-10KN", "14:00")
    case ("GA-HB", "DEMO02", "2023-09-30", "CIH", "DAT", "King Air 350"):
      info = ("T21031", "B-10DZ", "12:30")
    case ("GA-FL", "DEMO03", "2020-12-22", "A61", "LDS", "Y-12E"): info = ("L81101", "B-3831", "")
    case ("GA-CT", "585501", "2024-10-15", "WHN", "WDS", "Kodiak 100"):
      info = (f.number, "B-10HF", "10:00")
    default: return old
    }
    f.number = info.number
    if f.registration.isEmpty { f.registration = info.reg }
    if (f.boarding?["departure"] ?? "").isEmpty { f.boarding?["departure"] = info.dep }
    return f
  }
  static let regional017 = legacy017.map(upgradedGA)
  static let legacy017: [Flight] = {
    // Short-haul examples use timetable data only. Never infer aircraft IDs or airborne time.
    func ga(
      _ a: String, _ b: String, _ company: String, _ mark: String, _ no: String, _ date: String,
      _ plane: String, _ depart: String = ""
    ) -> Flight {
      var f = make(a, b, company, no, date, plane, "", "", "", "02A", "", "")
      f.boarding = ["operatorCode": mark, "departure": depart, "cabin": "Economy", "class": "Y"]
      f.log = Logbook()
      return f
    }
    var sq = tracked(
      "SIN", "NRT", "新加坡航空", "SQ12", "2026-12-01", "B777-300ER", "09:38", "16:50", "A14", "01F",
      "3", "1", "09:20", "9V-SNA", "42cbb87a")
    var ca = tracked(
      "PEK", "CAN", "中国国际航空", "CA1365", "2026-12-11", "B747-400", "16:14", "19:13", "D36", "02A",
      "3", "3", "16:00", "B-2472", "42ef7d5d")
    sq.boarding?["cabin"] = "First"
    sq.boarding?["class"] = "F"
    ca.boarding?["cabin"] = "First"
    ca.boarding?["class"] = "F"
    return [
      ga("WHN", "WDS", "湖北楚天通航", "GA-CT", "585501", "2024-10-15", "Kodiak 100", "10:00"),
      ga("WHN", "SHS", "湖北楚天通航", "GA-CT", "585503", "2024-10-16", "Kodiak 100", "12:30"),
      ga("LLV", "DAT", "河北通航", "GA-HB", "DEMO01", "2023-09-27", "King Air 350"),
      ga("CIH", "DAT", "河北通航", "GA-HB", "DEMO02", "2023-09-30", "King Air 350"),
      ga("A61", "LDS", "中国飞龙通用航空", "GA-FL", "DEMO03", "2020-12-22", "Y-12E"),
      ga("A41", "DSN", "江西快线", "GA-KX", "KXA9201", "2019-07-18", "PC-12 NG", "08:30"),
      sq, ca,
      tracked(
        "SHA", "HAK", "海南航空", "HU7320", "2026-12-11", "B737-800", "09:30", "12:28", "32", "26A",
        "2", "2", "09:10", "B-1727", "42eef924"),
    ]
  }()
  static let priorSamples = baseline.map(revised) + newRoutes + islandRoutes + regional017
  static let routes020 = [
    make(
      "MAD", "BOS", "伊比利亚航空", "IB347", "2025-04-12", "A321XLR", "12:45", "14:31", "S28", "04A",
      "4S", "E"),
    make(
      "AMS", "GLA", "荷兰皇家航空", "KL941", "2025-05-14", "E175", "10:04", "10:21", "B12", "08A", "1",
      "1"),
    make(
      "WAW", "MUC", "波兰航空", "LO351", "2024-03-11", "E170", "08:04", "09:22", "24", "06C", "A", "2"),
    make(
      "YYZ", "YUL", "加拿大航空", "AC7402", "2016-09-17", "CRJ705", "16:20", "17:18", "D5", "09A", "1",
      "主楼"),
    make(
      "YUL", "CDG", "越洋航空", "TS110", "2025-07-24", "A321LR", "21:40", "10:02", "55", "14F", "主楼",
      "3"),
    make(
      "BOS", "JFK", "捷蓝航空", "B6117", "2025-09-19", "A220-300", "15:21", "16:06", "C12", "07A", "C",
      "5"),
    make(
      "DXB", "MCT", "迪拜航空", "FZ045", "2025-04-23", "B737 MAX 9", "08:33", "09:16", "F6", "11A", "2",
      "主楼"),
    make(
      "BWN", "LHR", "文莱皇家航空", "BI003", "2025-06-20", "B787-8", "00:52", "07:47", "3", "02K", "主楼",
      "4"),
    make(
      "DEL", "LHR", "印度航空", "AI111", "2025-04-05", "A350-900", "07:04", "12:00", "16", "24A", "3",
      "2"),
    make(
      "EWR", "LHR", "美国联合航空", "UA110", "2025-08-05", "B767-400ER", "19:04", "06:56", "C87", "03A",
      "C", "2"),
  ].map { original in
    var f = original
    if ["TS", "UA"].contains(f.airlineCode) { f.log.values["LANDING DAY"] = "1" }
    if ["IB", "BI", "UA"].contains(f.airlineCode) {
      f.boarding?["cabin"] = "Business"
      f.boarding?["class"] = "J"
    }
    switch f.airlineCode {
    case "IB":
      f.log.memory = Journey(
        photos: ["Sunset.png"],
        layers: [
          Scrap(kind: .photo, value: "Sunset.png", x: 94, y: 190, size: 0.87, angle: -7),
          Scrap(
            kind: .lettering, value: "To Boston,\nwith love.", x: 266, y: 235, size: 0.64,
            angle: -3, fontIndex: 1, textColor: "254982", italic: true),
          Scrap(kind: .sticker, value: "AIR MAIL", x: 90, y: 307, size: 0.89, angle: -8),
        ], theme: 3)
    case "KL":
      f.log.memory = Journey(
        photos: [],
        layers: [
          Scrap(
            kind: .lettering, value: "亲爱的朋友，\n今天飞过北海。\n\n下次见面，再慢慢聊。", x: 170, y: 237, size: 1,
            angle: 0, fontIndex: 1, textColor: "643E2A"),
          Scrap(kind: .sticker, value: "✈️", x: 275, y: 325, size: 0.86, angle: 18),
        ], theme: 4)
    case "BI":
      f.log.memory = Journey(
        photos: ["Sunset.png"],
        layers: [
          Scrap(kind: .photo, value: "Sunset.png", x: 159, y: 228, size: 1.50, angle: -6),
          Scrap(
            kind: .lettering, value: "Last light over Brunei", x: 185, y: 363, size: 1.1, angle: -4,
            fontIndex: 1, textColor: "116A71", italic: true, underline: true),
        ], theme: 5)
    default: break
    }
    return f.withTestLog()
  }
  static let routes021: [Flight] = {
    func record(
      _ a: String, _ b: String, _ name: String, _ no: String, _ date: String, _ type: String,
      _ off: String, _ on: String, _ dep: String, _ reg: String, _ playback: String
    ) -> Flight {
      var row = tracked(a, b, name, no, date, type, off, on, "", "", "", "", dep, reg, playback)
      row.boarding?["historical"] = "1"
      for key in ["group", "seq", "time", "closes"] { row.boarding?[key] = nil }
      if playback.isEmpty { row.boarding?["playback"] = nil }
      if no == "JS151" {
        row.boarding?["terminal"] = "2"
        row.boarding?["arrivalTerminal"] = "2"
      }
      if no == "EK412" {
        row.boarding?["terminal"] = "1"
        row.boarding?["gate"] = "57"
      }
      if no == "NZ5830" { row.boarding?["gate"] = "D5" }
      if no == "PX120" { row.boarding?["terminal"] = "D" }
      if no == "VC1104" { row.boarding?["arrivalTerminal"] = "S" }
      if no == "JL3746" {
        row.boarding?["gate"] = "1"
        row.boarding?["arrivalTerminal"] = "D"
      }
      if no == "JL3746" { row.boarding?["operatorCode"] = "JC" }
      if no == "9D5671" {
        var journal = Journey(photos: ["Sunset.png"])
        journal.landscape = true
        journal.message = "从呼和浩特飞往乌兰浩特。\n\n窗下的草原一直铺到天边。想把今天看到的这片天空，寄一份给你。"
        row.log.memory = journal
      }
      return row
    }
    return [
      record("HET", "HLH", "天骄航空", "9D5671", "2026-07-20", "C909", "10:56", "12:19", "", "", ""),
      record(
        "FNJ", "PEK", "高丽航空", "JS151", "2026-12-08", "An-148", "", "09:40", "08:35", "P-672",
        "42e3875c"),
      record(
        "TEX", "DEN", "丹佛航空联运", "KG3714", "2026-12-01", "328JET", "12:51", "13:28", "12:55",
        "N395DC", "42ce6d47"),
      record(
        "DUT", "ANC", "阿留申航空", "VC1104", "2026-12-03", "Saab 2000", "18:10", "20:16", "17:40",
        "N681SA", "42d70ebb"),
      record(
        "PDL", "HOR", "亚速尔群岛航空", "SP7440", "2026-12-06", "Dash 8-200", "10:24", "11:17", "10:15",
        "CS-TRB", "42de4c34"),
      record(
        "GOH", "JEG", "格陵兰航空", "GL814", "2026-12-08", "Dash 8-200", "16:23", "17:31", "16:30",
        "OY-GRP", "42e645a7"),
      record(
        "CHC", "HKK", "新西兰航空", "NZ5830", "2026-12-07", "Dash 8-300", "08:54", "09:34", "08:45",
        "ZK-NEK", "42df814b"),
      record(
        "KUM", "KOJ", "日本空中通勤", "JL3746", "2026-12-01", "ATR 42-600", "14:00", "14:27", "13:45",
        "JA02JC", "42cc27f5"),
      record(
        "POM", "WWK", "新几内亚航空", "PX120", "2026-12-12", "Fokker 70", "15:06", "", "10:50", "P2-ANR",
        "42f334c5"),
      record(
        "SYD", "CHC", "阿联酋航空", "EK412", "2026-12-11", "A380-861", "09:49", "14:25", "09:00",
        "A6-EOF", "42ee44cd"),
    ]
  }()
  static let samples = priorSamples.map { $0.withTestLog() } + routes020 + routes021

  // Fictional fixture fields only. Never assign aircraft registrations, runways or crew identities.
  func withTestLog() -> Flight {
    guard sample, boarding?["historical"] != "1", log.values["TEST FIELDS"] == nil else {
      return self
    }
    var f = self
    var book = log
    let type = FleetType(aircraft)
    let tiny = ["C208", "PC-12", "BN-2", "DHC-6", "Y-12", "Kodiak 100", "King Air 350"].contains(
      type.model)
    let wide = ["A300", "A310", "A330", "A340", "A350", "A380", "B747", "B767", "B777", "B787"]
      .contains(type.model)
    let regional = [
      "E170", "E175", "E190", "E195", "ATR 42", "ATR 72", "Saab 340", "Q400", "CRJ705", "CRJ900",
      "C909", "SSJ100", "Fokker 100",
    ].contains(type.model)
    let seed = number.utf8.reduce(0) { $0 + Int($1) }
    let speed = tiny ? 255 : regional ? 570 : wide ? 865 : 790
    let basis = book.basis
    if let a = basis == "UTC" ? TimeZone.gmt : from.zone,
      let b = basis == "UTC" ? TimeZone.gmt : to.zone, ["UTC", "机场当地时间"].contains(basis)
    {
      var cal = Calendar(identifier: .gregorian)
      cal.timeZone = .gmt
      func write(_ m: LogMoment, _ date: Date, _ zone: TimeZone) {
        guard (book.values[m.rawValue] ?? "").isEmpty else { return }
        let local = date.addingTimeInterval(Double(zone.secondsFromGMT(for: date)))
        guard let start = AirTime.instant(day: day, clock: "00:00", shift: 0, zone: .gmt) else {
          return
        }
        let offset = Int(floor(local.timeIntervalSince(start) / 86400))
        let time = String(
          format: "%02d:%02d", cal.component(.hour, from: local),
          cal.component(.minute, from: local))
        book.setTime(m, text: time, offset: offset, basis: basis)
      }
      let depart = book.values["TAKEOFF"] ?? ""
      let planned = boarding?["departure"] ?? ""
      if let start = AirTime.instant(
        day: day, clock: depart.isEmpty ? (planned.isEmpty ? "10:00" : planned) : depart,
        shift: book.day(.takeoff), zone: a)
      {
        let off = start.addingTimeInterval(depart.isEmpty ? 600 : 0)
        write(.takeoff, off, a)
        write(.out, off.addingTimeInterval(-600), a)
        let minutes = max(2, distance * 60 / speed + (tiny ? 4 : 16))
        write(.landing, off.addingTimeInterval(Double(minutes) * 60), b)
        if let end = AirTime.instant(
          day: day, clock: book.values["LANDING"] ?? "", shift: book.day(.landing), zone: b)
        {
          write(.arrival, end.addingTimeInterval(360), b)
        }
      }
    }
    let duration = AirTime.calculate(f, log: book).minutes ?? 60
    let pax =
      tiny ? 4 + seed % 3 : regional ? 43 + seed % 21 : wide ? 180 + seed % 58 : 100 + seed % 28
    let crew = tiny ? 2 : regional ? 4 : wide ? 12 : 6
    let rate = tiny ? 130 : regional ? 1420 : wide ? 6100 : 2490
    let burn = Int(book.values["TRIP FUEL"] ?? "") ?? (duration * rate / 60)
    let reserve = rate * 3 / 4
    let weight =
      Int(book.values["TOW"] ?? "")
      ?? ((tiny ? 2250 : regional ? 23700 : wide ? 137000 : 42800) + pax * 91 + burn + reserve)
    func fill(_ key: String, _ n: Int) {
      if (book.values[key] ?? "").isEmpty { book.values[key] = String(n) }
    }
    fill("PAX", pax)
    fill("CREW", crew)
    fill("TOW", weight)
    fill("LW", weight - burn)
    fill("ZFW", weight - burn - reserve)
    fill("PAYLOAD", pax * 91)
    fill("TRIP FUEL", burn)
    fill("BLOCK FUEL", burn + reserve + rate / 20)
    fill("LANDING FUEL", reserve)
    let v = tiny ? 66 : regional ? 118 : wide ? 149 : 138
    if !tiny { fill("V1", v - 6) }
    fill("VR", v)
    fill("V2", v + 6)
    fill("VLOF", v + 3)
    fill("VREF", v - 5)
    fill("VAPP", v)
    let level = tiny ? 75 : duration < 50 ? 190 : regional ? 270 : 350
    fill("FL", level)
    fill("OAT", 15 - level / 5)
    fill("GS", speed * 100 / 185)
    if book.values["MACH"] == nil {
      book.values["MACH"] = tiny ? "0.22" : regional ? "0.54" : wide ? "0.84" : "0.78"
    }
    book.values["TEST FIELDS"] = book.values.keys.filter { (log.values[$0] ?? "").isEmpty }.sorted()
      .joined(separator: ",")
    f.log = book
    return f
  }
  static let regional: [Flight] = {
    // Fictional schedules for exercising the app. No live timetable is implied.
    return [
      make(
        "NBO", "MBA", "肯尼亚航空", "KQ621", "12-05", "E190", "09:18", "10:09", "6", "08A", "1D", "1"),
      make(
        "JNB", "CPT", "南非 Airlink", "4Z927", "11-24", "E195", "12:32", "14:25", "C12", "11F", "B",
        ""),
      make(
        "LOS", "ACC", "和平航空", "P4773", "10-26", "E195-E2", "16:15", "16:03", "D3", "06A", "2", "3"),
      make("CTU", "KMG", "成都航空", "EU2217", "10-02", "C909", "08:34", "09:49", "32", "09C", "2", ""),
      make(
        "PEK", "SHA", "中国国际航空", "CA1525", "09-26", "C919", "14:08", "15:56", "C28", "12A", "3", "2"),
      make(
        "CGK", "DPS", "印尼翎亚航空", "8B517", "08-22", "C909", "10:21", "12:56", "15", "14F", "3", ""),
      make(
        "LED", "SVO", "俄罗斯罗刹航空", "FV6124", "07-15", "SSJ100", "17:06", "18:09", "108", "05A",
        "1", "B"),
      make(
        "BKK", "USM", "曼谷航空", "PG137", "05-06", "ATR 72-600", "10:17", "11:22", "A5", "04D", "主楼",
        ""),
      make(
        "KTM", "PKR", "雪人航空", "YT673", "04-18", "ATR 72-500", "07:46", "08:11", "4", "07A", "国内", ""
      ),
      make(
        "DAR", "ZNZ", "精密航空", "PW431", "03-05", "ATR 72-500", "15:24", "15:44", "2", "03D", "2", "2"
      ),
    ]
  }()
  static let worldwide: [Flight] = {
    var list = [
      make(
        "WIL", "ASV", "Safarilink", "F2011", "12-18", "C208B Grand Caravan", "08:14", "08:49", "",
        "02A", "", ""),
      make(
        "ADD", "NBO", "埃塞俄比亚航空", "ET318", "12-12", "B737 MAX 8", "10:12", "11:56", "A8", "15A", "2",
        "1A"),
      make(
        "KGL", "NBO", "卢旺达航空", "WB452", "12-03", "CRJ900", "08:31", "10:42", "3", "04F", "", "1A"),
      make(
        "CMN", "MAD", "摩洛哥皇家航空", "AT970", "11-20", "B737-800", "09:23", "10:46", "B6", "17F", "1",
        "4"),
      make(
        "GIG", "GRU", "巴西高尔航空", "G31025", "11-09", "B737-800", "09:12", "10:00", "24", "16A", "2",
        "2"),
      make(
        "VCP", "SDU", "巴西蔚蓝航空", "AD4102", "10-18", "E195-E2", "15:31", "16:22", "9", "05A", "", ""),
      make("AEP", "BRC", "阿根廷航空", "AR1672", "10-11", "E190", "12:04", "14:06", "6", "12A", "", ""),
      make(
        "BOG", "MDE", "哥伦比亚航空", "AV9314", "09-17", "A320neo", "11:13", "11:49", "14", "03C", "1", ""
      ),
      make(
        "SCL", "LIM", "智利天空航空", "H2802", "08-16", "A321neo", "09:24", "12:00", "C2", "18F", "2", ""),
      make(
        "ZRH", "CDG", "瑞士国际航空", "LX638", "07-21", "A220-100", "10:15", "11:17", "A63", "06A", "",
        "1"),
      make(
        "RIX", "AMS", "波罗的海航空", "BT617", "07-09", "A220-300", "08:25", "09:39", "B8", "10F", "", ""),
      make(
        "FRA", "GRU", "汉莎航空", "LH506", "06-07", "B747-8I", "22:16", "04:42", "Z54", "45K", "1", "3"),
      make(
        "HEL", "LHR", "芬兰航空", "AY1335", "05-16", "A321-200", "14:30", "15:18", "42", "14C", "", "3"),
      make(
        "YTZ", "YUL", "波特航空", "PD421", "04-09", "Dash 8 Q400", "13:07", "14:01", "5", "02D", "", ""),
      make(
        "AKL", "CHC", "新西兰航空", "NZ5375", "02-17", "ATR 72-600", "07:20", "09:02", "34", "07A", "国内",
        "国内"),
    ]
    if let i = list.firstIndex(where: { $0.number == "AT970" }) {
      list[i].log.values["CLOCK BASIS"] = "UTC"
      list[i].log.values["TAKEOFF"] = "08:23"
      list[i].log.values["LANDING"] = "09:46"
    }
    if let i = list.firstIndex(where: { $0.number == "LH506" }) {
      list[i].log.values[LogMoment.landing.dayKey] = "1"
    }
    return list
  }()
  static func missingRegional(in list: [Flight]) -> [Flight] {
    missingExamples(regional, in: list)
  }
  static func missingExamples(_ candidates: [Flight], in list: [Flight]) -> [Flight] {
    let existing = Set(
      list.map(upgradedGA).map {
        [$0.number, $0.day, $0.from.code, $0.to.code].joined(separator: "|")
      })
    return candidates.map(revised).map { $0.withTestLog() }.filter {
      !existing.contains([$0.number, $0.day, $0.from.code, $0.to.code].joined(separator: "|"))
    }
  }
  static let baseline: [Flight] = {
    func item(
      _ a: String, _ b: String, _ name: String, _ num: String, _ date: String, _ seat: String,
      _ type: String, _ log: Bool = false
    ) -> Flight {
      var f = Flight(
        from: Port.onDate(a, "2026-" + date), to: Port.onDate(b, "2026-" + date), airline: name,
        number: num, day: "2026-" + date,
        seat: seat, aircraft: type, sample: true)
      let idx =
        ["CX", "TG", "MU", "NH", "LA", "EK", "SQ"].firstIndex(of: String(num.prefix(2))) ?? 0
      f.boarding = [
        "gate": ["32", "B6", "H21", "54", "12", "A3", "D7"][idx],
        "time": ["18:40", "09:10", "07:35", "16:20", "11:30", "01:55", "13:15"][idx],
        "group": String(idx % 5 + 1), "cabin": "Economy",
        "class": "Y", "terminal": ["1", "4", "1", "1", "2", "3", "3"][idx],
        "seq": ["047", "012", "089", "036", "052", "115", "073"][idx],
        "departure": ["19:20", "09:50", "08:15", "17:00", "12:10", "02:35", "13:55"][idx],
        "closes": ["19:05", "09:35", "08:00", "16:45", "11:55", "02:20", "13:40"][idx],
      ]
      f.boarding?["arrivalTerminal"] =
        [
          "CX101": "1", "TG601": "主楼", "MU523": "2", "NH008": "I", "LA3880": "1", "EK247": "2",
          "EK381": "3", "SQ892": "1", "SQ222": "3", "CX252": "1",
        ][num]
      if log {
        f.log.memory = Journey.example
        f.log.values = [
          "V1": "143", "VR": "149", "V2": "155", "FL": "370", "TOW": "205600", "TRIP FUEL": "14400",
          "NOTE": "窗外的天色从橘黄变成深蓝。小桌板上，机长在 FlyLog 里画了一架小飞机。",
          "CREW": "14", "OFF BLOCK": "18:57", "TAKEOFF": "19:12", "LANDING": "06:25",
          "ON BLOCK": "06:36", "CLOCK BASIS": "机场当地时间", "LANDING DAY": "1", "ON BLOCK DAY": "1",
          "DEP RWY": "07R", "ARR RWY": "16L",
        ]
      }
      return f
    }
    return [
      item("HKG", "SYD", "国泰航空", "CX101", "12-06", "26A", "A350-900", true),
      item("HGH", "BKK", "泰国航空", "TG601", "11-16", "12K", "B787-8"),
      item("PVG", "NRT", "中国东方航空", "MU523", "09-15", "32A", "A330-300"),
      item("NRT", "SFO", "全日空", "NH008", "09-10", "18F", "B777-300ER"),
      item("GIG", "MAO", "南美航空", "LA3880", "06-13", "08A", "A320"),
      item("DXB", "GIG", "阿联酋航空", "EK247", "06-09", "22K", "B777-200LR"),
      item("HKG", "DXB", "阿联酋航空", "EK381", "06-08", "17A", "B777-300ER"),
      item("SIN", "HKG", "新加坡航空", "SQ892", "04-12", "03K", "A350-900"),
      item("SYD", "SIN", "新加坡航空", "SQ222", "03-28", "44C", "A380-800"),
      item("LHR", "HKG", "国泰航空", "CX252", "01-25", "28D", "B777-300ER"),
    ] + regional + worldwide + classics + trackedSamples
  }()
}

@MainActor final class Archive: ObservableObject {
  @Published var flights: [Flight] = [] { didSet { ordered = nil } }
  private var ordered: [Flight]?
  @Published var selected: UUID?
  // Independent of selection so tapping an already active route can reopen a collapsed pass.
  @Published private(set) var revealRequest = 0
  func locate(_ f: Flight) {
    guard flights.contains(where: { $0.id == f.id }) else { return }
    selected = f.id
    revealRequest &+= 1
  }
  @Published var error: String?
  private var loadFailed = false
  static let folder = URL.applicationSupportDirectory.appending(path: "Flylo")
  static let file = folder.appending(path: "flights.json")
  var current: Flight? { flights.first { $0.id == selected } ?? flights.first }
  var recent: [Flight] {
    if let ordered { return ordered }
    let sorted = flights.sorted { $0.day > $1.day }
    ordered = sorted
    return sorted
  }
  let root: URL
  private var spaceFile: URL { root.appending(path: "space.json") }
  var readable: Bool { !loadFailed && (showcasing || !profileFailed) }
  private var personal = [Flight](), examples = [Flight]()
  private var lastPersonal: UUID?, lastDemo: UUID?
  @Published private(set) var showcasing = false
  @Published private(set) var pilot = Pilot()
  private var profileFailed = false
  var personalCount: Int { personal.count }
  var exampleCount: Int { examples.count }
  private var mine: URL { root.appending(path: "flights.json") }
  private var sampleFile: URL { root.appending(path: "examples.json") }
  private var profileFile: URL { root.appending(path: "pilot.json") }
  private func write(_ records: [Flight], to path: URL) throws {
    try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    try JSONEncoder().encode(records).write(to: path, options: .atomic)
  }
  init(demo: Bool = false, root: URL? = nil) {
    self.root = root ?? Self.folder
    if demo {
      examples = Flight.samples
      showcasing = true
      flights = examples
      selected = examples.first?.id
      return
    }
    let fm = FileManager.default
    do {
      let decoder = JSONDecoder()
      let old =
        fm.fileExists(atPath: mine.path)
        ? try decoder.decode([Flight].self, from: Data(contentsOf: mine)) : []
      personal = old.filter { !$0.sample }.map { $0.normalizedPorts() }
      let mixed = old.filter { $0.sample }
      if !mixed.isEmpty {
        // Commit examples first. Until the second atomic write succeeds the original is authoritative.
        examples = mixed.map { $0.normalizedPorts() }
        try write(examples, to: sampleFile)
        try write(personal, to: mine)
      } else if fm.fileExists(atPath: sampleFile.path) {
        examples = try decoder.decode([Flight].self, from: Data(contentsOf: sampleFile)).map {
          $0.normalizedPorts()
        }
        guard examples.allSatisfy({ $0.sample }) else { throw CocoaError(.fileReadCorruptFile) }
      } else {
        examples = Flight.samples
      }
    } catch {
      loadFailed = true
      self.error = "读取或分离收藏失败。为保护原件已暂停写入，请检查存储空间后重启。"
    }
    if fm.fileExists(atPath: profileFile.path) {
      do { pilot = try JSONDecoder().decode(Pilot.self, from: Data(contentsOf: profileFile)) } catch
      {
        profileFailed = true
        self.error = "资料暂不可读，已停止覆盖。请解锁设备后重新打开。"
      }
    }
    flights = personal
    selected = personal.first?.id
    if !loadFailed, (try? Data(contentsOf: spaceFile)) == Data("true".utf8) {
      showcasing = true
      flights = examples
      selected = examples.first?.id
    }
  }
  func update(_ value: Pilot) -> Bool {
    guard !profileFailed else { return false }
    do {
      try value.write(to: profileFile)
      pilot = value
      return true
    } catch { return false }
  }
  func switchSpace(_ demo: Bool) {
    guard demo != showcasing else { return }
    do {
      try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
      try Data((demo ? "true" : "false").utf8).write(to: spaceFile, options: .atomic)
    } catch { self.error = "未能记住当前空间，请检查可用容量。" }
    if showcasing { lastDemo = selected } else { lastPersonal = selected }
    showcasing = demo
    flights = demo ? examples : personal
    let old = demo ? lastDemo : lastPersonal
    selected = flights.first { $0.id == old }?.id ?? flights.first?.id
  }
  @discardableResult func commit(_ list: [Flight], select: UUID?) -> Bool {
    guard !loadFailed, list.allSatisfy({ $0.sample == showcasing }) else {
      error = "未保存。请确认收藏空间和本地数据状态。"
      return false
    }
    do {
      try write(list, to: showcasing ? sampleFile : mine)
      if showcasing { examples = list } else { personal = list }
      let keep = Set((personal + examples).flatMap(\.files))
      for name in flights.flatMap(\.files)
      where !keep.contains(name) && !name.contains("/") && !name.hasSuffix(".json") {
        try? FileManager.default.removeItem(at: root.appending(path: name))
      }
      flights = list
      selected = select ?? list.first?.id
      return true
    } catch {
      self.error = "收藏未保存，请检查存储空间。"
      return false
    }
  }

}

struct Scrap: Codable, Identifiable, Equatable {
  enum Kind: String, Codable { case photo, sticker, bubble, cutout, pass, globe, lettering }
  var id = UUID()
  var kind: Kind
  var value: String
  var x = 180.0, y = 215.0, size = 1.0, angle = 0.0
  var fontIndex: Int?
  var textColor: String?
  var bold: Bool?
  var italic: Bool?
  var underline: Bool?
  var strike: Bool?
  mutating func move(_ point: CGPoint) {
    x = min(352, max(8, point.x))
    y = min(442, max(8, point.y))
  }
}
struct Journey: Codable, Equatable {
  var photos = [String]()
  var layers = [Scrap]()
  var theme = 0
  var headline = ""
  var landscape: Bool?
  var cover: String?
  var message: String?
  var recipient: String?
  var address: String?
  var postal: String?
  var zoom: Double?
  var panX: Double?
  var panY: Double?
  var wide: Bool { landscape == true }
  var coverFile: String? {
    if let cover, photos.contains(cover) { return cover }
    return photos.first
  }
  var hasContent: Bool {
    wide || [message, recipient, address, postal].contains { !($0 ?? "").isEmpty } || theme != 0
      || !photos.isEmpty || !layers.isEmpty || !headline.isEmpty
  }
  mutating func arrange(_ mode: Int) {
    let extras = layers.filter { $0.kind != .photo }
    let names = Array(photos.prefix(mode == 0 ? 3 : mode == 1 ? 1 : 6))
    layers =
      names.enumerated().map { i, name in
        var item = Scrap(kind: .photo, value: name)
        if mode == 1 || names.count == 1 {
          item.size = 1.84
          item.y = 223
          item.angle = -3
        } else if mode == 0 {
          item.x = [123, 241, 138][i]
          item.y = [153, 238, 314][i]
          item.angle = [-7, 7, -3][i]
          item.size = [1.17, 1.13, 0.95][i]
        } else {
          item.x = i % 2 == 0 ? 98 : 262
          item.y = Double(i / 2) * 105 + 123
          item.size = 0.77
        }
        return item
      } + extras
  }
}

extension Journey {
  static let example = Journey(
    photos: ["Sunset.png"],
    layers: [
      Scrap(kind: .photo, value: "Sunset.png", x: 169, y: 191, size: 1.72, angle: -4),
      Scrap(kind: .globe, value: "航线地球", x: 274, y: 291, size: 0.98, angle: 8),
      Scrap(kind: .pass, value: "纪念票", x: 127, y: 335, size: 0.96, angle: 5),
      Scrap(kind: .bubble, value: "云上看日落", x: 251, y: 103, size: 0.82, angle: 5),
      Scrap(kind: .sticker, value: "AIR MAIL", x: 260, y: 380, size: 0.78, angle: -7),
    ])
}

extension Journey {
  var previewNames: [String] {
    if wide { return coverFile.map { [$0] } ?? [] }
    let used = Set(layers.filter { $0.kind == .photo || $0.kind == .cutout }.map(\.value))
    return photos.filter { used.contains($0) }
  }
  func preparedForEditing() -> Journey {
    var copy = self
    if !Stationery.themes.indices.contains(theme) { copy.theme = 0 }
    var names = Set<String>()
    var ids = Set<UUID>()
    copy.photos = photos.filter { !$0.isEmpty && names.insert($0).inserted }
    copy.layers = layers.map { initial in
      var layer = initial
      if !ids.insert(layer.id).inserted { layer.id = UUID() }
      layer.size = min(2.8, max(0.25, layer.size))
      layer.angle = min(180, max(-180, layer.angle))
      layer.move(CGPoint(x: layer.x, y: layer.y))
      return layer
    }
    return copy
  }
}

extension Flight {
  static func cleanReg(_ raw: String) -> String { raw.uppercased().filter { !$0.isWhitespace } }
  var registration: String {
    get { Self.cleanReg(log.values["REG"] ?? "") }
    set {
      let r = Self.cleanReg(newValue)
      log.values["REG"] = r.isEmpty ? nil : r
    }
  }
  private static let referenceFlights =
    samples.filter { !$0.registration.isEmpty }
  var referenceFlight: Flight? {
    let id = number.uppercased().filter { !$0.isWhitespace }
    return Self.referenceFlights.first {
      $0.number == id && $0.day == day && $0.from.code == from.code && $0.to.code == to.code
    }
  }
  mutating func fillKnownRegistration() {
    guard registration.isEmpty, let ref = referenceFlight else { return }
    if !aircraft.isEmpty {
      let actual = FleetType(ref.aircraft)
      let input = FleetType(aircraft)
      guard
        actual.model == input.model
          && (input.subtype == "子型号未注明" || input.subtype == actual.subtype)
      else { return }
    }
    registration = ref.registration
  }
  var radarFlight: URL? {
    if airlineCode.hasPrefix("GA-") { return nil }
    let id = number.filter { !$0.isWhitespace }.lowercased()
    guard id.range(of: "^[a-z0-9]{2,3}[0-9]{1,4}[a-z]?$", options: .regularExpression) != nil else {
      return nil
    }
    return URL(string: "https://www.flightradar24.com/data/flights/" + id)
  }
  static func radarAircraft(_ reg: String) -> URL? {
    let id = cleanReg(reg)
    guard id.range(of: "^[A-Z0-9]{1,4}-?[A-Z0-9]{2,6}$", options: .regularExpression) != nil else {
      return nil
    }
    return URL(string: "https://www.flightradar24.com/data/aircraft/" + id.lowercased())
  }
  var radarPlayback: URL? {
    guard let id = referenceFlight?.boarding?["playback"] else { return nil }
    return URL(string: "https://www.flightradar24.com/data/playback/" + id)
  }
}
