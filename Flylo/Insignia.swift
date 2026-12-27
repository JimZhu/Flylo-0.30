import SwiftUI

struct Insignia: View {
  let name: String
  static let names = [
    "星空联盟": "star-alliance", "天合联盟": "skyteam", "寰宇一家": "oneworld", "空客": "AirbusBadge",
    "波音": "BoeingBadge", "巴西航空工业": "Embraer", "塞斯纳": "Cessna", "庞巴迪": "Bombardier", "中国商飞": "COMAC",
    "布里顿·诺曼": "BN", "加拿大德哈维兰": "DHC", "萨博": "Saab", "福克": "Fokker", "比奇": "Beech",
    "哈尔滨飞机工业": "Harbin", "奎斯特": "Quest", "安东诺夫": "Antonov", "费尔柴尔德·多尼尔": "Dornier",
    "ATR": "ATR", "苏霍伊": "Sukhoi", "麦道": "McDonnell", "皮拉图斯": "Pilatus", "图波列夫": "Tupolev",
  ]
  #if os(iOS)
    static let icons: [String: UIImage] = {
      guard let file = Bundle.main.url(forResource: "AllianceMarks", withExtension: "json"),
        let bytes = try? Data(contentsOf: file),
        let entries = try? JSONDecoder().decode([String: Data].self, from: bytes)
      else { return [:] }
      return entries.compactMapValues { UIImage(data: $0) }
    }()
  #endif
  func artwork(_ key: String) -> Image? {
    #if os(iOS)
      return Self.icons[key].map { Image(uiImage: $0) }
    #else
      return ProofImages.marks[key].map { Image(nsImage: $0) }
    #endif
  }
  var body: some View {
    if let key = Self.names[name] {
      let alliance = ["skyteam", "star-alliance", "oneworld"].contains(key)
      Group {
        if key == "BN", let image = artwork(key) {
          Color.white.frame(width: 76, height: 26)
            .mask(image.resizable().frame(width: 100, height: 50).contrast(2.8).luminanceToAlpha())
            .clipped().padding(.horizontal, 5)
        } else if key == "Saab", let image = artwork(key) {
          image.resizable().renderingMode(.template).foregroundStyle(.white)
            .frame(width: 88, height: 28).frame(width: 57, height: 28, alignment: .trailing)
            .clipped().padding(.horizontal, 6)
        } else if key == "Fokker", let image = artwork(key) {
          image.resizable().renderingMode(.original).scaledToFit().frame(width: 30, height: 30)
            .padding(.horizontal, 6)
        } else if let image = artwork(key) {
          image.resizable().renderingMode(.template).scaledToFit()
            .foregroundStyle(.white)
            .padding(.vertical, 3).padding(.horizontal, 5)
            .frame(
              width: alliance
                ? (key == "oneworld" ? 58 : 36)
                : (["ATR", "Cessna", "COMAC"].contains(key) ? 52 : 86),
              height: alliance ? 32 : 28
            )

        } else if key.hasSuffix("Badge") {
          maker(key).frame(width: 64, height: 20)
        } else if alliance {
          EmptyView()
        } else if ["McDonnell", "Pilatus", "Tupolev"].contains(key) {
          Text(name).font(.caption)
        } else {
          MakerMark(key: key)
        }
      }.fixedSize().accessibilityHidden(true)
    }
  }
  @ViewBuilder func maker(_ key: String) -> some View {
    #if os(iOS)
      Image(key).resizable().renderingMode(.template).scaledToFit().foregroundStyle(Color.white)
    #else
      if let icon = NSImage(contentsOfFile: key + ".svg") {
        Image(nsImage: icon).resizable().scaledToFit()
      }
    #endif
  }
}

/// Small offline wordmarks for offline builds without external artwork.
struct MakerMark: View {
  let key: String
  var body: some View {
    HStack(spacing: 3) {
      if key == "Embraer" {
        Canvas { ctx, _ in
          var p = Path()
          p.move(to: CGPoint(x: 0, y: 0))
          p.addLine(to: CGPoint(x: 5, y: 6))
          p.addLine(to: CGPoint(x: 19, y: 7))
          p.addLine(to: CGPoint(x: 6, y: 9))
          p.addLine(to: CGPoint(x: 1, y: 14))
          p.addLine(to: CGPoint(x: 3, y: 7))
          p.closeSubpath()
          ctx.fill(p, with: .color(.white))
        }.frame(width: 19, height: 14)
        Text("EMBRAER").font(.system(size: 11, weight: .heavy)).tracking(-0.4)
      } else if key == "COMAC" {
        ZStack {
          Circle().stroke(.white, lineWidth: 1.2).frame(width: 15, height: 15)
          Image(systemName: "paperplane.fill").font(.system(size: 13)).rotationEffect(.degrees(6))
        }
        Text("COMAC").font(.system(size: 12, weight: .black)).italic().tracking(-0.5)
      } else if key == "ATR" {
        Text("ATR").font(.system(size: 18, weight: .black)).italic().tracking(-1)
        VStack(spacing: 1.7) {
          ForEach(0..<3, id: \.self) { i in Capsule().frame(width: CGFloat(19 - i * 5), height: 1.5)
          }
        }.rotationEffect(.degrees(-18))
      } else {
        ZStack {
          Circle().stroke(.white, lineWidth: 1).frame(width: 16, height: 16)
          Image(systemName: "location.north.fill").font(.system(size: 13)).offset(y: -1)
        }
        Text("SUKHOI").font(.system(size: 11, weight: .heavy)).italic()
      }
    }.foregroundStyle(.white).accessibilityHidden(true)
  }
}
