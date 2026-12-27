import SwiftUI

/// Paper souvenir rendered on a fixed landscape stock. No encoded travel credentials.
struct Ticket: View {
  let f: Flight
  var privateFields = false
  var body: some View {
    Color.clear.aspectRatio(840.0 / 318.0, contentMode: .fit)
      .overlay {
        GeometryReader { g in
          let s = min(g.size.width / 840, g.size.height / 318)
          PaperStock(f: f, privateFields: privateFields).edition
            .frame(width: 840, height: 318)
            .scaleEffect(s).position(x: g.size.width / 2, y: g.size.height / 2)
        }
      }
      .accessibilityElement(children: .ignore)
      .accessibilityLabel(
        "\(f.airline) \(f.number)，\(f.day)，\(f.from.city)至\(f.to.city)，座位\(f.seat)")
  }
}
struct PaperStock: View {
  let f: Flight
  let privateFields: Bool
  var code: String { f.airlineCode }
  var hainanPort: Bool {
    code == "HU" && f.from.code == "HAK" && f.day >= "2025-10-01"
      && f.to.zone?.identifier == "Asia/Shanghai"
  }
  var matched: PassDesign? { PassDesign.unpack(f.boarding?["design022"]) }
  var usesAdaptiveInk: Bool { fixedInk == nil && matched == nil }
  var base: Color {
    if let c=f.boarding?["ink028"],c.count==6,let n=Int(c,radix:16){return rgb(n)}
    if let spec = matched { return rgb(spec.main) }
    if let color = fixedInk { return color }
    if let hex = f.boarding?["brandTint"], hex.count == 6, let color = Int(hex, radix: 16) {
      return rgb(color)
    }
    return rgb(0x253546)
  }
  var fixedInk: Color? {
    switch code {
    case "IB": return rgb(0xBE1425)
    case "KL": return rgb(0x0076B6)
    case "AC": return rgb(0xBD1026)
    case "TS": return rgb(0x006D87)
    case "AI": return rgb(0x942135)
    case "FZ": return rgb(0x176B97)
    case "LO": return rgb(0x15345A)
    case "BI": return rgb(0x64532A)
    case "B6": return rgb(0x142F63)
    case "UA": return rgb(0x143B88)
    case "9D": return rgb(0x122950)
    case "GA-CT": return rgb(0x175985)
    case "GA-FL": return rgb(0x224372)
    case "GA-HB": return rgb(0x276259)
    case "GA-KX": return rgb(0x7D3245)
    case "HU": return rgb(0xBD1526)
    case "ZL": return rgb(0x143559)
    case "QQ": return rgb(0x254463)
    case "LM": return rgb(0x842139)
    case "FG": return rgb(0x005698)
    case "JL": return rgb(0xAE1731)
    case "KE": return rgb(0x17436D)
    case "HO": return rgb(0x501126)
    case "SB": return rgb(0x163B83)
    case "FJ": return rgb(0x27353E)
    case "TN": return rgb(0x006B91)
    case "MK": return rgb(0xB50438)
    case "PX": return rgb(0x981937)
    case "KC": return rgb(0x123371)
    case "UL": return rgb(0x00569A)
    case "WY": return rgb(0x00525B)
    case "FI": return rgb(0x152E61)
    case "J2": return rgb(0x006698)
    case "LG": return rgb(0x14618E)
    case "VN": return rgb(0x005F73)
    case "AF": return rgb(0x101A47)
    case "F2": return rgb(0x705B21)
    case "ET": return rgb(0x196244)
    case "WB": return rgb(0x145986)
    case "AT": return rgb(0x981F32)
    case "G3": return rgb(0xC1400A)
    case "AD": return rgb(0x183969)
    case "AR": return rgb(0x1B658D)
    case "AV": return rgb(0xB11D36)
    case "H2": return rgb(0x652F84)
    case "LX": return rgb(0xB01D2E)
    case "BT": return rgb(0x264569)
    case "LH": return rgb(0x172C51)
    case "AY": return rgb(0x142750)
    case "PD": return rgb(0x284560)
    case "NZ": return rgb(0x272932)
    case "4Z": return rgb(0x1D4168)
    case "KQ": return rgb(0xBB1831)
    case "P4": return rgb(0x224997)
    case "EU": return rgb(0xA32843)
    case "CA": return rgb(0xB51D26)
    case "8B": return rgb(0x075E84)
    case "FV": return rgb(0xA31D32)
    case "PG": return rgb(0x003F79)
    case "YT": return rgb(0x1A6941)
    case "JS": return rgb(0x173688)
    case "4B": return rgb(0x235680)
    case "HA": return rgb(0x542879)
    case "PW": return rgb(0x12695B)
    case "CX": return rgb(0x00685F)
    case "MU": return rgb(0x143775)
    case "NH": return rgb(0x113A94)
    case "EK": return rgb(0xB41623)
    case "SQ": return rgb(0x172F52)
    case "TG": return rgb(0x532264)
    case "LA": return rgb(0x261A5A)
    default: return nil
    }
  }
  var stock: String {
    if let forced = f.boarding?["stock"], !forced.isEmpty { return forced }
    if code == "HU" && traveller.cabinMark == "BUSINESS" { return "gold" }
    if code == "SQ" && f.cabinLabel == "头等舱" { return "red" }
    if traveller.cabinMark == "FIRST" { return "gold" }
    if code == "CA" && traveller.cabinMark == "BUSINESS" { return "silver" }
    if code == "SQ" {
      if traveller.cabinMark == "BUSINESS" { return "blue" }
      return ["PREMIUM ECONOMY", "超级经济舱"].contains(value("cabin")) ? "silver" : "green"
    }
    if code == "HO" && traveller.cabinMark == "BUSINESS" { return "gold" }
    if traveller.cabinMark == "BUSINESS" && ["NH", "MU", "KE"].contains(code) { return "blue" }
    if traveller.cabinMark == "BUSINESS" {
      switch code {
      case "CX", "BR", "EI", "WF": return "green"
      case "EK", "EY", "QR", "TG": return "gold"
      case "JL", "LX", "OS": return "red"
      case "BA", "KL", "AF", "LH": return "silver"
      default: break
      }
    }
    return "standard"
  }
  var strip: Color {
    if stock == "standard", let spec = matched { return rgb(spec.accent) }
    switch stock {
    case "plain": return base.opacity(0.35)
    case "gold": return rgb(0xD3AE68)
    case "blue": return rgb(0x8DB9DE)
    case "red": return rgb(0xAD283B)
    case "silver": return rgb(0xBAC3CC)
    case "green": return rgb(0x95C6A6)
    default: break
    }
    switch code {
    case "KQ", "PW", "YT": return rgb(0xD2AC47)
    case "PG", "8B", "4Z": return rgb(0x32B0CC)
    case "P4", "EU": return rgb(0xE34D45)
    case "SQ": return rgb(0x95C6A6)
    case "NH": return rgb(0x29B2E4)
    case "LA": return rgb(0xC8254D)
    case "TG", "EK": return rgb(0xC9A361)
    case "MU": return rgb(0xD20C32)
    default: return base
    }
  }
  func rgb(_ n: Int) -> Color {
    Color(
      red: Double(n >> 16) / 255, green: Double(n >> 8 & 255) / 255, blue: Double(n & 255) / 255)
  }
  var black: Color { rgb(0x161D23) }
  var paper: Color {
    switch stock {
    case "gold": return code == "HU" ? rgb(0xF9E8BD) : rgb(0xFFFAEC)
    case "silver": return rgb(0xF5F6F8)
    case "blue": return rgb(0xF1F7FC)
    case "plain": return .white
    default: return rgb(0xFEFDF8)
    }
  }
  var seam: CGFloat {
    switch code {
    case "NH": return 626
    case "MU": return 600
    case "LA": return 639
    case "EK": return 581
    default: return 609
    }
  }
  var bar: CGFloat { code == "TG" ? 58 : code == "NH" ? 48 : 52 }
  var seat: String { f.seat.isEmpty ? "—" : f.seat }
  var date: String {
    let fields = f.day.split(separator: "-")
    guard fields.count == 3, let n = Int(fields[1]), (1...12).contains(n) else { return f.day }
    return String(fields[2])
      + ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"][n - 1]
  }
  var num: String {
    ga || f.boarding?["operatorCode"] != nil
      ? f.number : code + " " + String(f.number.dropFirst(2)).trimmingCharacters(in: .whitespaces)
  }
  func value(_ k: String) -> String {
    guard let s = f.boarding?[k], !s.isEmpty else { return "—" }
    return s.uppercased()
  }
  var traveller: Traveller { f.traveller }
  var passenger: String {
    if f.sample && (!privateFields || value("passenger") == "—") { return "FLYLO/TRAVELLER" }
    return privateFields ? value("passenger") : "•••••• / ••••"
  }
  var group: String { code == "LA" ? "GRUPO" : code == "EK" ? "ZONE" : "GROUP" }
  var title: String {
    if chineseRoute { return "登机牌  BOARDING PASS" }
    switch code {
    case "HU": return "登机牌  BOARDING PASS"
    case "MU": return "登机牌  BOARDING PASS"
    case "NH": return "搭乗券  BOARDING PASS"
    case "LA": return "CARTÃO DE EMBARQUE"
    case "TG": return "BOARDING PASS   /   บัตรขึ้นเครื่อง"
    default: return "BOARDING PASS"
    }
  }
  var body: some View {
    ZStack(alignment: .topLeading) {
      paper
      if stock != "plain" && (stock != "standard" || layout028 != "") { watermark }
      if goldHU { feather }
      if code == "CA" && ["gold", "silver"].contains(stock) {
        Rectangle().strokeBorder(strip, lineWidth: 5).frame(width: 840, height: 318)
        Rectangle().fill(strip.opacity(0.16)).frame(width: seam, height: 65).offset(y: 228)
      }
      if code == "HO" && stock != "plain" { blossom }
      if traveller.priority && !traveller.eligibleLevel.isEmpty && stock != "plain" {
        Rectangle().fill(rgb(0xC69743)).frame(width: 5, height: 318 - bar).offset(x: 835, y: bar)
      }
      if code == "MU" && ["SHA", "PVG"].contains(f.from.code) { shanghai }
      header
      if layout028 == "route" {
        routeBody
      } else if layout028 == "compact" {
        compactBody
      } else if ga {
        localTicket
      } else if hainanPort {
        hainan
      } else if code == "SQ" {
        singapore
      } else if code == "MU" {
        eastern
      } else if code == "LA" {
        latin
      } else if code == "EK" {
        emirates
      } else {
        international
      }
      stub
      Canvas { ctx, _ in
        var p = Path()
        p.move(to: CGPoint(x: seam, y: 0))
        p.addLine(to: CGPoint(x: seam, y: 318))
        ctx.stroke(
          p, with: .color(.gray.opacity(0.72)), style: StrokeStyle(lineWidth: 1.6, dash: [3, 4]))
      }
      HStack {
        Text(f.sample ? "FLYLO    /    SAMPLE    •    示例票" : "FLYLO    /    SOUVENIR    •    纪念票")
        Spacer()
        Text("NOT VALID FOR TRAVEL")
      }.font(.system(size: 10, weight: .semibold, design: .monospaced)).tracking(0.7)
        .foregroundStyle(code == "TG" || (code == "SQ" && stock == "red") ? Color.white : base)
        .padding(.horizontal, 14).frame(width: seam, height: 24)
        .background(code == "TG" ? base : code == "SQ" ? strip : base.opacity(0.055)).offset(y: 294)
    }.frame(width: 840, height: 318).clipped().environment(\.colorScheme, .light)
      .environment(\.dynamicTypeSize, .medium).compositingGroup()
      .shadow(color: .black.opacity(0.13), radius: 3, y: 2)
  }
  func line(
    _ s: String, _ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ size: CGFloat, _ color: Color,
    _ weight: Font.Weight = .regular, _ design: Font.Design = .default
  ) -> some View {
    Text(verbatim: s).font(.system(size: size, weight: weight, design: design))
      .foregroundStyle(color).lineLimit(1).minimumScaleFactor(0.4)
      .frame(width: max(1, w), height: size * 1.23, alignment: .leading).clipped().offset(
        x: x, y: y)
  }
  func field(
    _ label: String, _ v: String, _ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ size: CGFloat = 23
  ) -> some View {
    ZStack(alignment: .topLeading) {
      line(label, x, y, width, 12, base, .medium)
      line(v, x, y + 15, width, size, black, .semibold, .monospaced)
    }
  }
  func rule(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat) -> some View {
    Rectangle().fill(base.opacity(0.38)).frame(width: width, height: 0.9).offset(x: x, y: y)
  }
  var chineseRoute: Bool { f.from.china || f.to.china }
  func paired(_ p: Port) -> String {
    let n = airport(p)
    return chineseRoute && n != p.code ? n + "  " + p.code : n
  }
  func airport(_ port: Port) -> String {
    if chineseRoute { return port.localizedLabel }

    let dictionary = [
      "HET": "HOHHOT", "HLH": "ULANHOT", "TEX": "TELLURIDE", "DUT": "UNALASKA", "ANC": "ANCHORAGE",
      "PDL": "PONTA DELGADA", "HOR": "HORTA", "GOH": "NUUK", "JEG": "AASIAAT", "HKK": "HOKITIKA",
      "KUM": "YAKUSHIMA", "KOJ": "KAGOSHIMA", "WWK": "WEWAK", "SHS": "JINGZHOU",
      "MEX": "MEXICO CITY", "IST": "ISTANBUL", "KIX": "OSAKA", "MFM": "MACAU", "DOH": "DOHA",
      "WDS": "SHIYAN", "AUH": "ABU DHABI", "XIY": "XIAN", "SYX": "SANYA", "WHN": "WUHAN HANNAN",
      "PKX": "BEIJING DAXING", "A61": "HARBIN PINGFANG", "KUL": "KUALA LUMPUR", "FCO": "ROME",
      "DAT": "DATONG", "MNL": "MANILA", "CAI": "CAIRO", "HKT": "PHUKET", "WUH": "WUHAN",
      "CIH": "CHANGZHI", "WAW": "WARSAW", "NKG": "NANJING", "CTS": "SAPPORO", "CNX": "CHIANG MAI",
      "TAO": "QINGDAO", "HRB": "HARBIN", "NGB": "NINGBO", "HAN": "HANOI",
      "BWN": "BANDAR SERI BEGAWAN", "YYZ": "TORONTO", "EWR": "NEWARK", "YVR": "VANCOUVER",
      "LDS": "YICHUN", "XMN": "XIAMEN", "BOS": "BOSTON", "SEA": "SEATTLE", "SZX": "SHENZHEN",
      "TPE": "TAIPEI", "TFU": "CHENGDU TIANFU", "DMK": "DON MUEANG", "MEL": "MELBOURNE",
      "CSX": "CHANGSHA", "SGN": "HO CHI MINH CITY", "LLV": "LULIANG", "DSN": "ORDOS",
      "CKG": "CHONGQING", "A41": "AOZHEN",
      "KOI": "KIRKWALL", "WRY": "WESTRAY", "GLA": "GLASGOW", "BRR": "BARRA", "TQP": "TREPELL",
      "DBO": "DUBBO", "HAK": "HAIKOU",
      "KBL": "KABUL", "URC": "URUMQI", "LAX": "LOS ANGELES", "DEL": "NEW DELHI",
      "ICN": "SEOUL INCHEON",
      "WIL": "WILSON", "ASV": "AMBOSELI", "ADD": "ADDIS ABABA", "KGL": "KIGALI",
      "CMN": "CASABLANCA", "VCP": "CAMPINAS", "SDU": "RIO SANTOS DUMONT", "AEP": "BUENOS AIRES",
      "BRC": "BARILOCHE", "BOG": "BOGOTA", "MDE": "MEDELLIN", "SCL": "SANTIAGO", "LIM": "LIMA",
      "RIX": "RIGA", "YTZ": "TORONTO CITY", "YUL": "MONTREAL", "CHC": "CHRISTCHURCH",
      "GRU": "SAO PAULO", "MAD": "MADRID", "ZRH": "ZURICH", "CDG": "PARIS", "AMS": "AMSTERDAM",
      "FRA": "FRANKFURT", "HEL": "HELSINKI", "AKL": "AUCKLAND",
      "NBO": "NAIROBI", "MBA": "MOMBASA", "JNB": "JOHANNESBURG", "CPT": "CAPE TOWN",
      "DAR": "DAR ES SALAAM", "ZNZ": "ZANZIBAR", "LOS": "LAGOS", "ACC": "ACCRA",
      "LED": "ST PETERSBURG", "SVO": "MOSCOW", "CGK": "JAKARTA", "DPS": "DENPASAR", "USM": "SAMUI",
      "PKR": "POKHARA", "KTM": "KATHMANDU", "SHA": "SHANGHAI HONGQIAO", "CTU": "CHENGDU",
      "KMG": "KUNMING",
      "HKG": "HONG KONG", "SYD": "SYDNEY", "HGH": "HANGZHOU", "BKK": "BANGKOK",
      "NRT": "TOKYO NARITA", "HND": "TOKYO HANEDA", "SFO": "SAN FRANCISCO", "GIG": "RIO DE JANEIRO",
      "NOU": "NOUMEA", "NAN": "NADI", "PPT": "PAPEETE", "BOM": "MUMBAI", "MRU": "MAURITIUS",
      "POM": "PORT MORESBY", "BNE": "BRISBANE", "ALA": "ALMATY", "CMB": "COLOMBO", "EBB": "ENTEBBE",
      "MCT": "MUSCAT", "KEF": "KEFLAVIK", "LGW": "LONDON GATWICK", "GYD": "BAKU",
      "LUX": "LUXEMBOURG", "AJU": "ARACAJU", "MUC": "MUNICH", "SHE": "SHENYANG TAOXIAN",
      "FNJ": "PYONGYANG SUNAN", "HNL": "HONOLULU", "OGG": "KAHULUI",
      "ALS": "ALAMOSA", "DEN": "DENVER", "DFW": "DALLAS FT WORTH", "ORD": "CHICAGO OHARE",
      "MAO": "MANAUS", "DXB": "DUBAI", "SIN": "SINGAPORE", "PVG": "SHANGHAI PUDONG",
      "LHR": "LONDON HEATHROW", "JFK": "NEW YORK JFK", "PEK": "BEIJING", "CAN": "GUANGZHOU",
    ]
    return dictionary[port.code] ?? Atlas.fields[port.code]?.english.uppercased() ?? port.code
  }
  var blossom: some View {
    Canvas { context, _ in
      for i in 0..<13 {
        let d = CGFloat(i)
        var p = Path()
        p.move(to: CGPoint(x: -5, y: 280 + d * 2))
        p.addCurve(
          to: CGPoint(x: 865, y: 12 + d * 7), control1: CGPoint(x: 400, y: 400 - d * 8),
          control2: CGPoint(x: 493, y: 50 + d * 17))
        context.stroke(
          p, with: .color((i < 6 ? base : rgb(0xB98B54)).opacity(0.14)), lineWidth: 1.4)
      }
      for (x, y, r) in [(608.0, 175.0, 138.0), (778, 290, 69), (41, 82, 58)] {
        var flower = context
        flower.translateBy(x: x, y: y)
        flower.scaleBy(x: r, y: r)
        for _ in 0..<4 {
          var p = Path()
          p.move(to: .zero)
          p.addCurve(
            to: CGPoint(x: 0, y: -0.92), control1: CGPoint(x: -0.65, y: -0.55),
            control2: CGPoint(x: -0.30, y: -1.17))
          p.addCurve(
            to: .zero, control1: CGPoint(x: 0.43, y: -1.18), control2: CGPoint(x: 0.45, y: -0.55))
          for _ in 0..<9 {
            flower.rotate(by: .degrees(40))
            flower.fill(p, with: .color(base.opacity(0.028)))
            flower.stroke(p, with: .color(rgb(0xAF7447).opacity(0.21)), lineWidth: 0.009)
          }
          flower.rotate(by: .degrees(20))
          flower.scaleBy(x: 0.73, y: 0.73)
        }
      }
    }.allowsHitTesting(false)
  }
  var header: some View {
    let dark = ga || code == "HU" || ["CX", "TG"].contains(code)
    let ink = dark ? Color.white : base
    return ZStack(alignment: .topLeading) {
      Rectangle().fill(dark ? base : paper).frame(width: 840, height: bar)
      if goldHU {
        LinearGradient(
          colors: [rgb(0x805222), rgb(0xA27230), rgb(0x76501E)], startPoint: .leading,
          endPoint: .trailing
        ).frame(width: 840, height: bar)
      }
      Rectangle().fill(strip).frame(width: 840, height: stock == "standard" ? 2 : 5).offset(
        y: bar - 2)
      Group {
        if ga {
          CarrierMark(code: code, reversed: true).frame(width: bar - 9, height: bar - 9)
        } else {
          CarrierMark(code: code, reversed: dark).frame(width: 172, height: bar - 13)
        }
      }.frame(width: 255, height: bar - 5, alignment: .leading).offset(x: 14, y: 1)
      if traveller.priority {
        line(title, 280, bar / 2 - 10, seam - 400, 16, ink, .semibold)
        Text("PRIORITY").font(.system(size: 16, weight: .black)).tracking(0.5).foregroundStyle(
          goldHU ? rgb(0x815328) : dark ? base : .white
        ).frame(width: 98, height: 25).background(ink).offset(x: seam - 111, y: (bar - 25) / 2)
      } else {
        line(title, 280, bar / 2 - 10, seam - 295, 16, ink, .semibold)
      }
      line(
        traveller.cabinMark.isEmpty || value("cabin") == "SUITES"
          ? value("cabin") : traveller.cabinMark, seam + 15, bar / 2 - 10,
        814 - seam, 17, ink, .bold)
    }
  }
  func huBox(_ label: String, _ v: String, _ y: CGFloat, _ tint: Color) -> some View {
    HStack(spacing: 0) {
      Text(label).font(.system(size: 14, weight: .semibold)).foregroundStyle(.white).frame(
        width: 92, height: 44
      ).background(tint)
      Text(v).font(.system(size: 26, weight: .bold, design: .monospaced)).lineLimit(1)
        .minimumScaleFactor(0.55).frame(width: 112, height: 44).foregroundStyle(black)
    }.overlay(Rectangle().stroke(tint.opacity(0.65), lineWidth: 1)).offset(x: 292, y: y)
  }
  var hainan: some View {
    ZStack(alignment: .topLeading) {
      field("姓名  NAME", passenger, 18, 66, 265, 19)
      field("航班  FLIGHT", num, 18, 118, 126, 23)
      field("日期  DATE", date, 153, 118, 128, 23)
      field("自  FROM", traveller.location(f.from.code), 18, 173, 130)
      field("至  TO", traveller.location(f.to.code, arrival: true), 153, 173, 125)
      line(airport(f.from), 18, 219, 122, 17, black)
      line(airport(f.to), 153, 219, 123, 17, black)
      foil.rotationEffect(.degrees(90)).scaleEffect(0.87).offset(x: 74, y: 186)
      huBox("座位 / 区", seat + " / " + value("group"), 70, rgb(0x215692))
      huBox("登机口", value("gate"), 121, rgb(0x477930))
      huBox("登机时间", value("time"), 172, rgb(0x215692))
      field("舱位  CLASS", value("class"), 293, 231, 89, 21)
      field("序号  SEQ", value("seq"), 398, 231, 92, 21)
      if let mark = Insignia(name: "").artwork("FTP") {
        mark.resizable().renderingMode(.original).frame(width: 413, height: 113)
          .frame(width: 79, height: 89, alignment: .topLeading).clipped().offset(x: 514, y: 53)
        Text("海南自由贸易港").font(.system(size: 11, weight: .bold)).foregroundStyle(black).frame(
          width: 98
        ).offset(x: 502, y: 142)
        Text("HAINAN FREE TRADE PORT").font(.system(size: 7, weight: .semibold)).foregroundStyle(
          black
        ).frame(width: 106).offset(x: 498, y: 157)
      }
      foil.scaleEffect(0.65).offset(x: 528, y: 149)
    }
  }
  var goldHU: Bool { code == "HU" && stock == "gold" }
  var ga: Bool { code.hasPrefix("GA-") }
  var feather: some View {
    Canvas { ctx, _ in
      for i in 0..<26 {
        var p = Path()
        let t = CGFloat(i) * 4
        p.move(to: CGPoint(x: -20, y: 300 - t))
        p.addCurve(
          to: CGPoint(x: 855, y: 32 + t), control1: CGPoint(x: 425, y: 350 + t),
          control2: CGPoint(x: 570 - t, y: 18 + t))
        ctx.stroke(p, with: .color(rgb(0xB48436).opacity(0.19)), lineWidth: 1)
      }
    }
  }
  var routeBody: some View {
    ZStack(alignment: .topLeading) {
      field("PASSENGER", passenger, 18, 67, 282, 21)
      field("FLIGHT", num, 319, 67, 128, 21)
      field("DATE", date, 461, 67, 107, 21)
      Rectangle().fill(base.opacity(0.06)).frame(width: seam, height: 93).offset(y: 116)
      line(f.from.code, 18, 118, 206, 42, base, .heavy, .monospaced)
      line(f.to.code, 321, 118, 206, 42, base, .heavy, .monospaced)
      line("→", 247, 125, 53, 28, base)
      line(traveller.location(airport(f.from)), 18, 174, 266, 16, black)
      line(traveller.location(airport(f.to), arrival: true), 321, 174, 240, 16, black)
      field("GATE", value("gate"), 18, 225, 100, 25)
      field("BOARDING", value("time"), 141, 225, 151, 25)
      field("GROUP", value("group"), 320, 225, 100, 25)
      field("SEAT", seat, 453, 225, 106, 25)
    }
  }
  var compactBody: some View {
    ZStack(alignment: .topLeading) {
      Rectangle().fill(base).frame(width: 7, height: 217).offset(x: 13, y: 65)
      field("NAME", passenger, 35, 69, 310, 22)
      field("FLIGHT", num, 370, 69, 123, 22)
      field("DATE", date, 498, 69, 94, 20)
      rule(35, 124, seam - 54)
      field("FROM", traveller.location(paired(f.from)), 35, 138, 246, 23)
      field("TO", traveller.location(paired(f.to), arrival: true), 306, 138, 260, 23)
      field("GATE", value("gate"), 35, 218, 123, 27)
      field("BOARDING TIME", value("time"), 171, 218, 180, 27)
      field("CLASS", value("class"), 355, 218, 100, 27)
      field("SEAT", seat, 466, 218, 100, 27)
    }
  }
  var localTicket: some View {
    ZStack(alignment: .topLeading) {
      field("旅客姓名  PASSENGER", passenger, 20, 66, 294, 20)
      field("航班 / 编号  FLIGHT", num, 333, 66, 156, 20)
      field("日期  DATE", date, 495, 66, 105, 20)
      Rectangle().fill(base.opacity(0.065)).frame(width: seam, height: 90).offset(y: 117)
      line(airport(f.from), 20, 128, 240, 25, black, .semibold)
      line(airport(f.to), 330, 128, 258, 25, black, .semibold)
      line("→", 270, 130, 48, 23, base)
      line(f.from.code, 20, 166, 240, 19, base, .bold, .monospaced)
      line(f.to.code, 330, 166, 240, 19, base, .bold, .monospaced)
      field("计划起飞  DEP", value("departure"), 20, 226, 123, 23)
      field("机型  AIRCRAFT", f.aircraft, 170, 226, 250, 21)
      field("座位  SEAT", seat, 468, 226, 110, 24)
    }
  }
  var international: some View {
    let jp = code == "NH"
    let cx = code == "CX"
    let start: CGFloat = cx ? 18 : 78
    return ZStack(alignment: .topLeading) {
      if !cx { foil.offset(x: 15, y: bar + 19) }
      if cx {
        field("GROUP", value("group"), 18, 62, 76, 29)
        field("NAME OF PASSENGER", passenger, 114, 62, 315, 20)
        field("TERMINAL", value("terminal"), 466, 62, 110)
      } else {
        field(jp ? "お名前 / NAME" : "NAME OF PASSENGER", passenger, start, bar + 9, 350, 20)
        field(group, value("group"), seam - 137, bar + 9, 109)
      }
      rule(start, 111, seam - start - 15)
      field(
        jp ? "出発地 / FROM" : "FROM", traveller.location(f.from.code + " " + airport(f.from)), start,
        118, 210, 23)
      field(
        jp ? "到着地 / TO" : "TO", traveller.location(f.to.code + " " + airport(f.to), arrival: true),
        start + 218, 118,
        seam - start - 231, 23)
      field(jp ? "便名 / FLIGHT" : "FLIGHT", num, start, 174, 131)
      field(jp ? "日付 / DATE" : "DATE", date, start + 143, 174, 108)
      field(jp ? "出発 / DEP" : "DEPARTURE", value("departure"), start + 263, 174, 126)
      field("CLASS", value("class"), start + 406, 174, seam - start - 415)
      rule(start, 224, seam - start - 14)
      field(jp ? "搭乗口 / GATE" : "GATE", value("gate"), start, 232, 132, 32)
      field(jp ? "搭乗時刻 / BOARDING" : "BOARDING TIME", value("time"), start + 145, 232, 168, 32)
      field(jp ? "座席 / SEAT" : "SEAT", seat, start + 328, 232, 118, 32)
      if cx { foil.scaleEffect(0.65, anchor: .topLeading).offset(x: 553, y: 123) }
    }
  }
  var singapore: some View {
    ZStack(alignment: .topLeading) {
      field("NAME OF PASSENGER", passenger, 18, 68, 353, 21)
      field("FLIGHT", num, 375, 68, 111, 22)
      field("DATE", date, 495, 68, 106)
      rule(18, 119, 572)
      field("FROM", traveller.location(paired(f.from)), 18, 128, 228)
      field("TO", traveller.location(paired(f.to), arrival: true), 245, 128, 242)
      field("CLASS", value("class"), 495, 128, 95)
      Rectangle().fill(strip.opacity(0.22)).frame(width: seam, height: 66).offset(y: 181)
      field("BOARDING", value("time"), 18, 187, 152, 29)
      field("GROUP", value("group"), 184, 187, 108, 29)
      field("GATE", value("gate"), 305, 187, 124, 29)
      field("SEAT", seat, 469, 187, 122, 29)
      foil.rotationEffect(.degrees(90)).scaleEffect(0.84).offset(x: 65, y: 191)
      line(f.aircraft, 439, 263, 144, 16, black, .medium, .monospaced)
    }
  }
  var eastern: some View {
    ZStack(alignment: .topLeading) {
      field("旅客姓名 NAME", passenger, 17, 63, 296, 20)
      field("航班 FLIGHT", num, 321, 63, 133, 22)
      field("日期 DATE", date, 466, 63, 112)
      rule(18, 111, 562)
      field("始发站 FROM", traveller.location(airport(f.from) + "  " + f.from.code), 17, 118, 222, 24)
      field(
        "目的站 TO", traveller.location(airport(f.to) + "  " + f.to.code, arrival: true), 247, 118,
        205, 24
      )
      field("舱位 CLASS", value("class"), 467, 118, 111)
      ForEach(0..<3, id: \.self) { i in
        let x = CGFloat(i) * 191 + 16
        Rectangle().stroke(base, lineWidth: 1).frame(width: 184, height: 69).offset(x: x, y: 177)
        line(["登机口 GATE", "登机时间 BOARDING", "座位号 SEAT"][i], x + 9, 182, 170, 13, base, .bold)
        line(
          [value("gate"), value("time"), seat][i], x + 9, 199, 165, 34, black, .bold, .monospaced)
      }
      field("登机序号 SEQ", value("seq"), 18, 252, 121, 16)
      field("登机组别 GROUP", value("group"), 178, 252, 145, 16)
      foil.rotationEffect(.degrees(90)).scaleEffect(0.8).offset(x: 445, y: 191)
    }
  }
  var latin: some View {
    ZStack(alignment: .topLeading) {
      field("PASSAGEIRO / PASSENGER", passenger, 18, 65, 350, 21)
      field("DATA", date, 390, 65, 110)
      field("VOO", num, 505, 65, 116)
      rule(18, 114, 604)
      field("ORIGEM", traveller.location(f.from.code + " " + airport(f.from)), 18, 126, 277, 26)
      field(
        "DESTINO", traveller.location(f.to.code + " " + airport(f.to), arrival: true), 308, 126,
        304, 26)
      Rectangle().fill(base.opacity(0.055)).frame(width: 606, height: 79).offset(x: 17, y: 193)
      field("EMBARQUE", value("time"), 27, 203, 138, 29)
      field("PORTÃO", value("gate"), 180, 203, 122, 29)
      field("GRUPO", value("group"), 320, 203, 122, 29)
      field("ASSENTO", seat, 463, 203, 145, 29)
    }
  }
  var emirates: some View {
    ZStack(alignment: .topLeading) {
      field("NAME", passenger, 17, 63, 335, 20)
      field("FLIGHT", num, 355, 63, 112, 20)
      field("DATE", date, 470, 63, 100, 20)
      rule(18, 109, 546)
      field("FROM", traveller.location(f.from.code + " " + airport(f.from)), 18, 119, 243)
      field("TO", traveller.location(f.to.code + " " + airport(f.to), arrival: true), 273, 119, 264)
      field("GATE", value("gate"), 18, 176, 97, 27)
      field("BOARDING", value("time"), 125, 176, 126, 27)
      field("GATE CLOSES", value("closes"), 262, 176, 137, 27)
      field("DEPARTURE", value("departure"), 410, 176, 148, 27)
      rule(18, 229, 546)
      field("ZONE", value("group"), 18, 237, 91, 28)
      field("SEAT", seat, 142, 237, 108, 28)
      field("TERMINAL", value("terminal"), 276, 237, 123, 28)
      field("SEQ", value("seq"), 411, 237, 100, 23)
    }
  }
  var stub: some View {
    let x = seam + 14
    let width = 812 - seam
    let small = code == "EK" || code == "LA"
    return ZStack(alignment: .topLeading) {
      field(code == "LA" ? "NOME" : "NAME", passenger, x, 65, width, 16)
      line(
        traveller.location(f.from.code) + " – " + traveller.location(f.to.code, arrival: true), x,
        107, width, 22, black, .semibold, .monospaced)
      line(num + "  " + date, x, 141, width, 17, black, .medium, .monospaced)
      field(
        code == "MU" ? "座位号 SEAT" : code == "LA" ? "ASSENTO" : "SEAT", seat, x, 177, width * 0.57,
        31)
      field(
        ga ? "CLASS" : group, value(ga ? "class" : "group"), x + width * 0.6, 177, width * 0.4, 26)
      if !traveller.badge.isEmpty || !traveller.number.isEmpty {
        rule(x, 232, width)
        line(
          traveller.passLine(full: privateFields), x, 238, width, 17, black, .semibold, .monospaced)
        if !traveller.badge.isEmpty {
          PassStamp(t: traveller).frame(width: width, height: 36).offset(x: x, y: 267)
        } else {
          line("SEQ  " + value("seq"), x, 269, width, 18, base, .bold, .monospaced)
        }
      } else if ga {
        rule(x, 240, width)
        field("REGISTRATION", f.registration.isEmpty ? "—" : f.registration, x, 249, width, 19)
      } else if small {
        foil.rotationEffect(.degrees(90)).scaleEffect(0.78).offset(x: x + width / 2 - 24, y: 174)
      } else {
        rule(x, 240, width)
        field(code == "MU" ? "登机序号" : "SEQ", value("seq"), x, 249, 70, 16)
        field("GATE", value("gate"), x + width * 0.48, 249, width * 0.5, 18)
      }
    }
  }
  /// Decorative halftone bars only. Never encode passenger, ticket or booking information.
  private static let printedBars: Path = {
    var p = Path()
    for col in 0..<9 {
      for row in 0..<78 where (col * 23 + row * 37 + row * col * 7) % 13 < 7 {
        p.addRect(CGRect(x: col * 5, y: row * 2, width: 4, height: 2))
      }
    }
    p.addRect(CGRect(x: 0, y: 0, width: 45, height: 2))
    p.addRect(CGRect(x: 0, y: 155, width: 45, height: 2))
    return p
  }()
  var foil: some View {
    Self.printedBars.fill(black.opacity(0.82)).frame(width: 46, height: 158)
  }
  var shanghai: some View {
    Canvas { ctx, _ in
      var path = Path()
      for (i, height) in [34, 58, 24, 91, 66, 140, 110, 72, 37, 66, 28].enumerated() {
        let x = CGFloat(13 * i + 440)
        let y = 285 - CGFloat(height)
        path.move(to: CGPoint(x: x, y: 285))
        path.addLine(to: CGPoint(x: x + 2, y: y))
        path.addLine(to: CGPoint(x: x + 8, y: y - 5))
        path.addLine(to: CGPoint(x: x + 11, y: 285))
      }
      ctx.stroke(path, with: .color(base.opacity(0.12)), lineWidth: 2)
    }
  }
}

#if os(macOS)
  enum ProofImages {
    static func load(_ name: String) -> [String: NSImage] {
      guard let url = Bundle.main.url(forResource: name, withExtension: "json"),
        let data = try? Data(contentsOf: url),
        let items = try? JSONDecoder().decode([String: Data].self, from: data)
      else { return [:] }
      return items.compactMapValues { NSImage(data: $0) }
    }
    static let carriers = load("BrandPack")
    static let marks = load("AllianceMarks")
  }
#endif
struct CarrierMark: View {
  var reversedStyle: Image.TemplateRenderingMode {
    reversed && code != "GA-CT" ? .template : .original
  }
  let code: String
  var reversed = false
  #if os(iOS)
    @AppStorage("brandNetwork") private var online = true
    @ObservedObject private var cache = BrandCache.shared
  #endif
  var body: some View {
    GeometryReader { geo in
      ZStack {
        #if os(iOS)
          if let image = cache.image(code) {
            Image(uiImage: image).resizable().renderingMode(reversedStyle).scaledToFit().padding(
              1
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity).foregroundStyle(.white)
          } else {
            fallback(geo.size.width)
          }
        #else
          if let image = ProofImages.carriers[code] {
            Image(nsImage: image).resizable().renderingMode(reversedStyle).scaledToFit().padding(
              1
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity).foregroundStyle(.white)
          } else {
            fallback(geo.size.width)
          }
        #endif
      }
    }.accessibilityHidden(true)
      #if os(iOS)
        .onAppear { cache.request(code) }
        .onChange(of: online) { _, enabled in
          if enabled { cache.request(code) }
        }
        .onChange(of: code) { _, updated in cache.request(updated) }
      #endif
  }
  func fallback(_ w: CGFloat) -> some View {
    Text(code).font(.system(size: min(22, w * 0.36), weight: .bold, design: .rounded))
      .foregroundStyle(
        Color(white: reversed ? 1 : 0.17))
  }
}

struct PassStamp: View {
  let t: Traveller
  var color: Color {
    switch t.badge {
    case "oneworld Emerald": return Color(red: 0.0, green: 0.39, blue: 0.31)
    case "oneworld Sapphire": return Color(red: 0.03, green: 0.27, blue: 0.55)
    case "oneworld Ruby", "SKY PRIORITY": return Color(red: 0.75, green: 0.06, blue: 0.15)
    case "Star Alliance Gold": return Color(red: 0.52, green: 0.37, blue: 0.11)
    default: return Color(white: 0.19)
    }
  }
  var body: some View {
    HStack(spacing: 6) {
      if !t.eligibleLevel.isEmpty {
        Insignia(name: t.alliance.rawValue)
      }
      if t.badge == "SKY PRIORITY" {
        Text("SKY PRIORITY").italic().tracking(-0.3)
      } else if t.badge.hasPrefix("oneworld ") {
        Text(String(t.badge.dropFirst(9)).uppercased()).tracking(0.8)
      } else {
        Text(t.badge.uppercased())
      }
    }.font(.system(size: 16, weight: .bold)).foregroundStyle(.white).lineLimit(1)
      .minimumScaleFactor(0.55)
      .padding(.horizontal, 6).frame(maxWidth: .infinity, maxHeight: .infinity).background(
        color, in: RoundedRectangle(cornerRadius: 2))
  }
}
