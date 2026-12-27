import CoreText
import SwiftUI

struct ClubDesign: Identifiable {
  let id: String
  let name: String
  let accent: Int
  let pattern: Int
  let tiers: [String]
  init(_ id: String, _ name: String, _ accent: Int, _ pattern: Int, _ ranks: String) {
    self.id = id
    self.name = name
    self.accent = accent
    self.pattern = pattern
    tiers = ranks.split(separator: "|").map(String.init)
  }
  static let catalog: [ClubDesign] = {
    let cn = "普卡|银卡|金卡|白金卡"
    let base = "Silver|Gold|Platinum"
    let fb = "Explorer|Silver|Gold|Platinum|Ultimate"
    let miles = "Frequent Traveller|Senator|HON Circle"
    let fortune = "普卡|飞行卡|银卡|金卡|白金卡"
    return [
      .init("CX", "国泰会员", 0x00665f, 0, "绿卡|银卡|金卡|钻石卡"),
      .init("MU", "东方万里行", 0x203d85, 1, cn),
      .init("CA", "凤凰知音", 0xa32436, 2, cn),
      .init("CZ", "南航明珠", 0x006c88, 3, "明珠卡|银卡|金卡|铂金卡"),
      .init("HU", "金鹏俱乐部", 0xb53d23, 4, fortune),
      .init("SQ", "KrisFlyer", 0x152e5c, 5, "KrisFlyer|Elite Silver|Elite Gold"),
      .init("EK", "Emirates Skywards", 0x942533, 4, "Blue|" + base),
      .init("AF", "Flying Blue", 0x19346a, 3, fb),
      .init("NH", "ANA Mileage Club", 0x10599e, 1, "Bronze|Platinum|Diamond"),
      .init("JL", "JAL Mileage Bank", 0xa82131, 2, "Crystal|Sapphire|JGC Premier|Diamond"),
      .init("BA", "The British Airways Club", 0x213865, 1, "Blue|Bronze|Silver|Gold"),
      .init(
        "UA", "MileagePlus", 0x174290, 3, "Premier Silver|Premier Gold|Premier Platinum|Premier 1K"),
      .init("FM", "东方万里行", 0x882539, 1, cn),
      .init("ZH", "凤凰知音", 0x9c3223, 2, cn),
      .init("SC", "凤凰知音", 0x15497d, 2, cn),
      .init("MF", "白鹭俱乐部", 0x205c99, 0, cn + "|黑钻卡"),
      .init("NS", "白鹭俱乐部", 0x274777, 0, cn + "|黑钻卡"),
      .init("RY", "白鹭俱乐部", 0x286791, 0, cn + "|黑钻卡"),
      .init("Y8", "金鹏俱乐部", 0xcd481a, 4, fortune),
      .init("3U", "金熊猫俱乐部", 0xb52d33, 4, cn + "|终身白金卡"),
      .init("HO", "如意俱乐部", 0x8c3156, 2, "普卡|金卡|白金卡"),
      .init("GS", "金鹏俱乐部", 0xa52130, 4, fortune),
      .init("JD", "金鹏俱乐部", 0xa32023, 4, fortune),
      .init("8L", "金鹏俱乐部", 0x943a29, 4, fortune),
      .init("BR", "Infinity MileageLands", 0x006752, 0, "Green|Silver|Gold|Diamond"),
      .init("CI", "华夏哩程酬宾计划", 0x464184, 2, "华夏卡|金卡|翡翠卡|晶钻卡"),
      .init("JX", "COSMILE", 0x654c41, 5, "Traveler|Adventurer|Explorer|Insighter"),
      .init("KE", "SKYPASS", 0x326288, 3, "Morning Calm|Morning Calm Premium|Million Miler"),
      .init("TG", "Royal Orchid Plus", 0x5c327e, 2, "Basic|" + base),
      .init("MH", "Enrich", 0x123e73, 1, "Blue|" + base),
      .init("VN", "Lotusmiles", 0x00637a, 2, "Silver|Titanium|Gold|Platinum"),
      .init("GA", "GarudaMiles", 0x125c74, 0, "Blue|" + base),
      .init("AI", "Maharaja Club", 0x862540, 2, "Red|Silver|Gold|Platinum"),
      .init("QR", "Privilege Club", 0x641839, 5, "Burgundy|" + base),
      .init("EY", "Etihad Guest", 0x715839, 4, "Bronze|Silver|Gold|Platinum|Emerald"),
      .init("TK", "Miles&Smiles", 0xab1c2d, 3, "Classic|Classic Plus|Elite|Elite Plus"),
      .init("KL", "Flying Blue", 0x096599, 3, fb),
      .init("LH", "Miles & More", 0x14294a, 5, miles),
      .init("LX", "Miles & More", 0xa62130, 5, miles),
      .init("OS", "Miles & More", 0xae2535, 5, miles),
      .init("SN", "Miles & More", 0x233767, 5, miles),
      .init("LO", "Miles & More", 0x153064, 5, miles),
      .init("AY", "Finnair Plus", 0x162957, 0, "Basic|Silver|Gold|Platinum|Platinum Lumo"),
      .init("IB", "Iberia Club", 0x9a2330, 1, "Clásica|Plata|Oro|Platino"),
      .init("VS", "Flying Club", 0x9e2035, 1, "Red|Silver|Gold"),
      .init("SK", "EuroBonus", 0x24397b, 0, "Member|Silver|Gold|Diamond"),
      .init("A3", "Miles+Bonus", 0x18365b, 0, "Blue|Silver|Gold"),
      .init(
        "DL", "SkyMiles", 0x192d59, 5,
        "Silver Medallion|Gold Medallion|Platinum Medallion|Diamond Medallion"),
      .init("AA", "AAdvantage", 0x245587, 1, "Gold|Platinum|Platinum Pro|Executive Platinum"),
      .init("AC", "Aeroplan", 0x972434, 4, "25K|35K|50K|75K|Super Elite"),
      .init("QF", "Qantas Frequent Flyer", 0xad2229, 4, "Bronze|Silver|Gold|Platinum|Platinum One"),
      .init("NZ", "Airpoints", 0x24303d, 0, "Silver|Gold|Elite"),
      .init("VA", "Velocity Frequent Flyer", 0x9c223f, 1, "Red|Silver|Gold|Platinum"),
      .init("LA", "LATAM Pass", 0x462572, 4, "Gold|Gold Plus|Platinum|Black|Black Signature"),
      .init("AD", "Azul Fidelidade", 0x173e72, 3, "Básico|Topázio|Safira|Diamante"),
      .init("G3", "Smiles", 0xad4f14, 1, "Prata|Ouro|Diamante"),
      .init("CM", "ConnectMiles", 0x164680, 3, "Silver|Gold|Platinum|Presidential"),
      .init("ET", "ShebaMiles", 0x215e47, 4, "Blue|Silver|Gold|Platinum"),
      .init("SA", "Voyager", 0x193e65, 0, "Blue|Silver|Gold|Platinum|Lifetime Platinum"),
      .init("MS", "EgyptAir Plus", 0x243f7a, 5, "Blue|Silver|Gold|Platinum"),
    ]
  }()
  static let index = Dictionary(uniqueKeysWithValues: catalog.map { ($0.id, $0) })
  static let programs = catalog.reduce(into: [String]()) {
    if !$0.contains($1.name) { $0.append($1.name) }
  }
  static func ranks(_ carrier: String, _ program: String) -> [String] {
    if let d = index[carrier], program.isEmpty || program == d.name { return d.tiers }
    return catalog.first { $0.name == program }?.tiers ?? [
      "普卡", "银卡", "金卡", "白金卡", "钻石卡", "Silver", "Gold", "Platinum",
    ]
  }
  static let notice = "仅限收藏展示，不可作为会员身份或等级证明"
  static func color(_ n: Int) -> Color {
    Color(
      red: Double(n >> 16) / 255, green: Double((n >> 8) & 255) / 255, blue: Double(n & 255) / 255)
  }
  func finish(_ rank: String) -> (colors: [Color], ink: Color, foil: Color) {
    let key = rank.uppercased()
    func has(_ words: String...) -> Bool { words.contains { key.contains($0) } }
    let tone = Self.color(accent)
    if has(
      "钻", "DIAM", "HON CIRCLE", "ULTIMATE", "BLACK", "SUPER ELITE", "1K", "PLATINUM ONE", "LUMO",
      "EXECUTIVE")
    {
      return (
        [Color(white: 0.055), tone.opacity(0.4), Color(white: 0.24), Color(white: 0.065)], .white,
        Self.color(0xcde6e6)
      )
    }
    if has("金卡", "GOLD", "ORO", "OURO", "SENATOR", "金色") && !has("白金", "铂金") {
      return ([0xe3c68f, 0xffefc8, 0xe1bf7d, 0xc9a05e].map(Self.color), Self.color(0x38270f), tone)
    }
    if has("PLAT", "白金", "铂金") {
      return (
        [0x35404d, 0x536375, 0x384456, 0x202633].map(Self.color), .white, Self.color(0xe2e8f7)
      )
    }
    if has("银", "SILVER", "PLATA", "PRATA", "FREQUENT TRAVELLER") {
      return ([0xc4cbd0, 0xf6f7f5, 0xc7cfd8, 0xa5b0bc].map(Self.color), Self.color(0x152232), tone)
    }
    if has("BRONZE", "铜") {
      return ([0x713e31, 0x955b45, 0x59312a].map(Self.color), .white, Self.color(0xffdabe))
    }
    return ([tone, tone.opacity(0.72), Color(white: 0.085)], .white, Self.color(0xffe3b3))
  }
}

private struct Engraving: View {
  let style: Int
  let foil: Color
  var body: some View {
    Canvas { ctx, size in
      ctx.scaleBy(x: size.width / 360, y: size.height / 180)
      func draw(_ p: Path, _ alpha: Double, _ width: CGFloat = 0.7) {
        ctx.stroke(p, with: .color(foil.opacity(alpha)), lineWidth: width)
      }
      func oval(_ x: Double, _ y: Double, _ w: Double, _ h: Double) -> Path {
        Path(ellipseIn: CGRect(x: x - w / 2, y: y - h / 2, width: w, height: h))
      }
      for i in 0..<36 {
        let u = Double(i) / 35
        var p = Path()
        switch style {
        case 0:
          p.move(to: CGPoint(x: 52, y: 199 + 70 * u))
          p.addCurve(
            to: CGPoint(x: 396, y: -18 + 195 * u), control1: CGPoint(x: 210, y: 74 - 70 * u),
            control2: CGPoint(x: 315, y: 176 - 223 * u))
        case 1:
          p.move(to: CGPoint(x: -25, y: 80 + u * 130))
          p.addCurve(
            to: CGPoint(x: 386, y: 25 + u * 70), control1: CGPoint(x: 218, y: 220 - 90 * u),
            control2: CGPoint(x: 295, y: -26 + 200 * u))
        case 2:
          p = oval(288, 99, 47, 190).applying(
            CGAffineTransform(translationX: 288, y: 99).rotated(by: u * Double.pi).translatedBy(
              x: -288, y: -99))
        case 3:
          if i > 17 {
            p = oval(295, 108, 195, 195 * (u - 0.5) * 2)
          } else {
            p = oval(295, 108, 195 * u * 2, 195)
          }
          p = p.applying(
            CGAffineTransform(translationX: 295, y: 108).rotated(by: 0.43).translatedBy(
              x: -295, y: -108))
        case 4:
          p.move(to: CGPoint(x: -10, y: 130 + u * 64))
          p.addCurve(
            to: CGPoint(x: 385, y: 105 - 120 * u), control1: CGPoint(x: 180, y: 200 - u * 210),
            control2: CGPoint(x: 210, y: 20 + u * 160))
        default:
          p.move(to: CGPoint(x: 90 + u * 108, y: 200))
          p.addLine(to: CGPoint(x: 280 + 120 * u, y: -15))
          p.addLine(to: CGPoint(x: 169 + u * 170, y: 202))
        }
        draw(p, i % 6 == 0 ? 0.44 : 0.245, i % 6 == 0 ? 0.95 : 0.55)
      }
    }.mask(
      LinearGradient(
        colors: [.clear, .black.opacity(0.16), .black], startPoint: .leading, endPoint: .trailing)
    ).accessibilityHidden(true)
  }
}

// Set the mark by its ink bounds so narrow pairs (CI) and wide pairs (MU)
// share a baseline. The strokes stay inside the decorative layer.
struct CarrierEtching: View {
  let code: String
  let foil: Color
  static func letters(_ s: String) -> CGPath {
    let font = CTFontCreateWithName("HelveticaNeue-Bold" as CFString, 100, nil)
    let chars = Array(s.utf16)
    var glyphs = [CGGlyph](repeating: 0, count: chars.count)
    let path = CGMutablePath()
    guard !chars.isEmpty, CTFontGetGlyphsForCharacters(font, chars, &glyphs, chars.count) else {
      return path
    }
    var x: CGFloat = 0
    for glyph in glyphs {
      guard let part = CTFontCreatePathForGlyph(font, glyph, nil) else { continue }
      let b = part.boundingBoxOfPath
      path.addPath(
        part, transform: CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: x - b.minX, ty: 0))
      x += b.width + 4
    }
    return path
  }
  static let outlines = Dictionary(
    uniqueKeysWithValues: ClubDesign.catalog.map { ($0.id, letters($0.id)) })
  static func rect(_ size: CGSize, _ b: CGRect) -> CGRect {
    let scale = min(
      min(82, size.height * 0.46) / max(1, b.height), size.width * 0.395 / max(1, b.width))
    let w = scale * b.width
    let h = scale * b.height
    return CGRect(x: size.width - 17 - w, y: 58 - h / 2, width: w, height: h)
  }
  var body: some View {
    Canvas { ctx, size in
      let outline = Self.outlines[code] ?? Self.letters(code)
      let b = outline.boundingBoxOfPath
      guard b.width > 0, b.height > 0 else { return }
      let r = Self.rect(size, b)
      let k = r.width / b.width
      let mark = Path(outline).applying(
        CGAffineTransform(a: k, b: 0, c: 0, d: k, tx: r.minX - k * b.minX, ty: r.minY - k * b.minY))
      let start = CGPoint(x: r.minX, y: r.minY)
      let end = CGPoint(x: r.maxX, y: r.maxY)
      ctx.fill(
        mark,
        with: .linearGradient(
          Gradient(colors: [foil.opacity(0.24), foil.opacity(0.065), foil.opacity(0.19)]),
          startPoint: start, endPoint: end))
      ctx.stroke(
        mark,
        with: .linearGradient(
          Gradient(colors: [foil.opacity(0.72), foil.opacity(0.31), foil.opacity(0.60)]),
          startPoint: start, endPoint: end), lineWidth: 0.9)
    }.accessibilityHidden(true)
  }
}
struct ClubFace: View {
  let card: LoyaltyCard
  var body: some View {
    let d = ClubDesign.index[card.carrier] ?? ClubDesign(card.carrier, "常旅客计划", 0x324b61, 3, "")
    let f = d.finish(card.tier)
    let title = card.program.isEmpty ? d.name : card.program
    let airline = CarrierIndex.names[card.carrier] ?? card.carrier
    let level = card.traveller.level
    let shape = RoundedRectangle(cornerRadius: 19, style: .continuous)
    VStack(spacing: 0) {
      VStack(alignment: .leading, spacing: 0) {
        GeometryReader { area in
          VStack(alignment: .leading, spacing: 3) {
            Text(title).font(
              .system(
                size: 22, weight: .semibold,
                design: d.pattern == 4 || d.pattern == 5 ? .serif : .default)
            )
            .lineLimit(2).minimumScaleFactor(0.6).allowsTightening(true)
            Text(airline.isEmpty ? "请选择航司" : airline).font(.system(size: 12, weight: .medium))
              .opacity(0.84).lineLimit(1).minimumScaleFactor(0.65)
          }.frame(
            width: max(1, (area.size.width + 38) * 0.605 - 44), height: 52, alignment: .topLeading)
        }.frame(height: 52).accessibilityElement(children: .combine).accessibilityValue(
          card.carrier)
        Spacer(minLength: 10)
        Text(card.tier.isEmpty ? "会员等级待填写" : card.tier).font(
          .system(size: 19, weight: .medium, design: .rounded)
        ).lineLimit(1).minimumScaleFactor(0.6)
        HStack(spacing: 5) {
          Text(card.member.isEmpty ? "••••  ••••" : card.masked).font(
            .system(size: 15, weight: .medium, design: .monospaced)
          ).tracking(1.5).fixedSize()
          Spacer(minLength: 2)
          if !level.isEmpty {
            Text(level).font(.system(size: 11, weight: .medium)).lineLimit(1).minimumScaleFactor(
              0.7)
          }
        }.padding(.top, 5)
        HStack {
          Text("FLYLO   /   SOUVENIR").tracking(1.2)
          Spacer()
          if !card.expiry.isEmpty {
            Text(card.valid(on: LoyaltyCard.date(Date())) ? card.expiry : "已过期").monospacedDigit()
          }
        }.font(.system(size: 10, weight: .semibold)).opacity(0.83).padding(.top, 12)
      }.foregroundStyle(f.ink).padding(.horizontal, 19).padding(.vertical, 16).frame(
        maxWidth: .infinity, minHeight: 178
      )
      .background {
        ZStack {
          Color.black
          LinearGradient(colors: f.colors, startPoint: .topLeading, endPoint: .bottomTrailing)
          Engraving(style: d.pattern, foil: f.foil)
          CarrierEtching(
            code: card.carrier.isEmpty ? "FL" : card.carrier.uppercased(), foil: f.foil)
        }.clipped()
      }
      Text(ClubDesign.notice).font(.system(size: 13, weight: .semibold)).multilineTextAlignment(
        .center
      ).fixedSize(horizontal: false, vertical: true)
        .foregroundStyle(Color.white).padding(.horizontal, 9).padding(.vertical, 9).frame(
          maxWidth: .infinity
        ).background(Color(white: 0.085))
    }.clipShape(shape).overlay(shape.strokeBorder(.white.opacity(0.23), lineWidth: 0.8))
      .accessibilityElement(children: .combine)
  }
}
