import SwiftUI

enum Stationery {
  static let themes = ["暖白邮局", "深夜航线", "樱桃汽水", "航空邮简", "复古邮政", "海岸相纸"]
  static let papers = [
    Color(red: 0.99, green: 0.97, blue: 0.91), Color(red: 0.06, green: 0.13, blue: 0.20),
    Color(red: 1, green: 0.92, blue: 0.9), rgb(0xFFFCF3), rgb(0xEEE2C7), rgb(0xE2F2EF),
  ]
  static func ink(_ i: Int) -> Color { i == 1 ? .white : Color(red: 0.15, green: 0.18, blue: 0.23) }
  static func accent(_ i: Int) -> Color {
    if i == 3 { return rgb(0x254982) }
    if i == 4 { return rgb(0x85472B) }
    if i == 5 { return rgb(0x116A71) }
    return i == 1
      ? .ember
      : i == 2
        ? Color(red: 0.70, green: 0.13, blue: 0.24) : Color(red: 0.76, green: 0.29, blue: 0.11)
  }
}
struct Letterhead: View {
  let flight: Flight
  var headline: String
  let theme: Int
  var body: some View {
    HStack {
      VStack(alignment: .leading, spacing: 4) {
        Text("\(flight.number)   /   \(flight.day)").font(
          .system(size: 10, weight: .semibold, design: .monospaced)
        ).tracking(1)
        Text(headline.isEmpty ? flight.from.city + " → " + flight.to.city : headline)
          .font(.system(size: 25, weight: .bold, design: .serif)).lineLimit(1).minimumScaleFactor(
            0.4)
      }
      Spacer()
      RouteSeal(flight: flight).scaleEffect(0.55).frame(width: 52, height: 52).foregroundStyle(
        Stationery.accent(theme))
    }.foregroundStyle(Stationery.ink(theme))
  }
}
struct CardPaper: View {
  let flight: Flight
  let journal: Journey
  var body: some View {
    let t = journal.theme
    ZStack {
      Stationery.papers[Stationery.papers.indices.contains(t) ? t : 0]
      if t < 3 {
        Canvas { c, s in
          for i in 0..<21 {
            for j in 0..<20 {
              c.fill(
                Path(
                  ellipseIn: CGRect(
                    x: Double(20 + i * 16), y: Double(78 + j * 16), width: 1.2, height: 1.2)),
                with: .color(Stationery.ink(t).opacity(0.14)))
            }
          }
        }
      } else {
        PostalPaper(t: t, flight: flight)
      }
      if journal.layers.isEmpty && t < 3 {
        VStack(spacing: 12) {
          Image(systemName: "airplane.departure").font(.system(size: 51, weight: .light))
          Text(flight.from.code + "   /   " + flight.to.code).font(
            .system(size: 32, weight: .light, design: .serif))
          Text("A I R    M A I L").font(.system(size: 10, weight: .bold))
        }.foregroundStyle(Stationery.accent(t))
      }
      VStack {
        Letterhead(flight: flight, headline: journal.headline, theme: t)
        Spacer()
        Rectangle().frame(height: 1).opacity(0.35)
        HStack {
          Text(
            flight.from.code + " → " + flight.to.code + "   ·   " + String(flight.distance) + " km")
          Spacer()
          Text(flight.sample ? "FLYLO   /   SAMPLE" : "FLYLO   /   AIR MAIL")
        }.font(.system(size: 10, weight: .bold, design: .monospaced))
      }.padding(18).foregroundStyle(Stationery.ink(t))
    }.frame(width: 360, height: 450)
  }
}
struct ScrapView: View {
  let flight: Flight
  let item: Scrap
  let picture: Image?
  var body: some View {
    Group {
      switch item.kind {
      case .lettering:
        Text(item.value.isEmpty ? " " : item.value)
          .font(item.letterFont).bold(item.bold == true).italic(item.italic == true)
          .underline(item.underline == true).strikethrough(item.strike == true)
          .foregroundStyle(item.letterInk).lineSpacing(3)
          .multilineTextAlignment(.leading).frame(maxWidth: 235, alignment: .leading).fixedSize(
            horizontal: false, vertical: true)
      case .pass:
        Ticket(f: flight).frame(width: 325, height: 163).scaleEffect(0.62).frame(
          width: 202, height: 102)
      case .globe:
        Orb(
          lon: flight.focus.x, lat: flight.focus.y, zoom: 1, progress: 1, flights: [flight],
          active: flight.id
        )
        .frame(width: 230, height: 230).background(Color.night).clipShape(Circle())
        .overlay(Circle().stroke(.white, lineWidth: 6)).scaleEffect(0.52).frame(
          width: 120, height: 120)
      case .photo:
        if let picture {
          picture.resizable().scaledToFill().frame(width: 152, height: 108).clipped()
            .padding(5).padding(.bottom, 8).background(.white)
        } else {
          Image(systemName: "photo").foregroundStyle(.gray).frame(width: 152, height: 108)
            .background(.white)
        }
      case .cutout:
        picture?.resizable().scaledToFit().frame(width: 125, height: 125)
      case .bubble:
        VStack(alignment: .leading, spacing: -1) {
          Text(item.value.isEmpty ? "…" : item.value).font(.system(size: 15, weight: .semibold))
            .foregroundStyle(Color.black).multilineTextAlignment(.center).frame(maxWidth: 155)
            .fixedSize(horizontal: false, vertical: true)
            .padding(10).background(.white, in: RoundedRectangle(cornerRadius: 15))
          Path { p in
            p.move(to: .zero)
            p.addLine(to: CGPoint(x: 14, y: 0))
            p.addLine(to: CGPoint(x: 0, y: 11))
            p.closeSubpath()
          }.fill(.white).frame(width: 14, height: 11).padding(.leading, 21)
        }.frame(width: 175)
      case .sticker:
        if item.value == "AIR MAIL" || item.value == "WINDOW SEAT" {
          Text(item.value).tracking(1.8).font(
            .system(size: 13, weight: .black, design: .monospaced)
          )
          .foregroundStyle(.white).padding(8).background(Color(red: 0.83, green: 0.24, blue: 0.14))
          .padding(3).background(.white)
        } else {
          Text(item.value).font(.system(size: 54))
        }
      }
    }.shadow(color: .black.opacity(item.kind == .lettering ? 0 : 0.18), radius: 3, y: 2)
  }
}
struct Postcard: View {
  let flight: Flight
  let journal: Journey
  let pictures: [String: Image]
  var selection: UUID?
  var edit: ((Scrap) -> Void)?
  var pick: ((UUID?) -> Void)?
  var finished: (() -> Void)?
  @GestureState private var origin: CGPoint?
  @LocalState private var turnStart: Double?
  func tilt(_ layer: Scrap, _ radians: Double) {
    pick?(layer.id)
    let start = turnStart ?? layer.angle
    if turnStart == nil { turnStart = start }
    var next = layer
    next.angle = Scrap.wrapped(start + radians * 180 / Double.pi)
    edit?(next)
  }
  var body: some View {
    ZStack(alignment: .topLeading) {
      CardPaper(flight: flight, journal: journal).onTapGesture { pick?(nil) }
      ForEach(journal.layers) { layer in
        ScrapView(flight: flight, item: layer, picture: pictures[layer.value])
          .overlay {
            if selection == layer.id {
              RoundedRectangle(cornerRadius: 5).stroke(
                Color.ember, style: StrokeStyle(lineWidth: 2, dash: [4, 2])
              ).padding(-3)
            }
          }
          .contentShape(Rectangle()).scaleEffect(layer.size).rotationEffect(.degrees(layer.angle))
          .position(x: layer.x, y: layer.y)
          .onTapGesture { pick?(layer.id) }
          .gesture(
            DragGesture(minimumDistance: 3, coordinateSpace: .named("paper")).updating($origin) {
              _, start, _ in
              if start == nil { start = CGPoint(x: layer.x, y: layer.y) }
            }.onChanged { value in
              guard turnStart == nil else { return }
              pick?(layer.id)
              var next = layer
              next.move(
                CGPoint(
                  x: (origin?.x ?? CGFloat(layer.x)) + value.translation.width,
                  y: (origin?.y ?? CGFloat(layer.y)) + value.translation.height))
              edit?(next)
            }.onEnded { _ in finished?() }
          )
          .simultaneousGesture(
            RotationGesture().onChanged { v in tilt(layer, v.radians) }.onEnded { _ in
              turnStart = nil
              finished?()
            })
      }
      if let selection, let item = journal.layers.first(where: { $0.id == selection }), edit != nil
      {
        let a = item.angle * Double.pi / 180
        let radius = min(110, max(48, 68 * item.size))
        Image(systemName: "arrow.triangle.2.circlepath").font(.system(size: 15, weight: .bold))
          .foregroundStyle(.black).frame(width: 30, height: 30).background(
            Color.ember, in: Circle()
          )
          .frame(width: 44, height: 44).contentShape(Circle()).accessibilityLabel("拖动旋转")
          .position(
            x: min(338, max(22, item.x + radius * cos(a))),
            y: min(428, max(22, item.y + radius * sin(a)))
          )
          .gesture(
            DragGesture(minimumDistance: 1, coordinateSpace: .named("paper")).onChanged { v in
              let start = atan2(v.startLocation.y - item.y, v.startLocation.x - item.x)
              let end = atan2(v.location.y - item.y, v.location.x - item.x)
              tilt(item, end - start)
            }.onEnded { _ in
              turnStart = nil
              finished?()
            })
      }
    }.frame(width: 360, height: 450).coordinateSpace(name: "paper").clipped()
      .environment(\.colorScheme, .light).environment(\.dynamicTypeSize, .medium)
  }
}
struct Letterback: View {
  let f: Flight
  let log: Logbook
  var t: Int { log.memory?.theme ?? 0 }
  var body: some View {
    VStack(alignment: .leading, spacing: 14) {
      Letterhead(flight: f, headline: "\(f.from.code)  →  \(f.to.code)", theme: t)
      Text([f.airline, f.aircraft, f.seat].filter { !$0.isEmpty }.joined(separator: "   /   "))
        .font(.system(size: 13, weight: .medium))
      if let minutes = AirTime.calculate(f, log: log).minutes {
        Text("空中时长   " + AirTime.format(minutes)).font(.system(size: 14, weight: .semibold))
          .foregroundStyle(Stationery.accent(t))
      }
      if let story = log.values["NOTE"], !story.isEmpty {
        Text(story).font(.system(size: 15, design: .serif)).lineSpacing(5).fixedSize(
          horizontal: false, vertical: true)
      }
      ForEach(Logbook.groups.indices, id: \.self) { i in
        let group = Logbook.groups[i]
        let filled = group.1.filter { !(log.values[$0] ?? "").isEmpty }
        if !filled.isEmpty {
          VStack(alignment: .leading, spacing: 5) {
            Text(group.1.contains("TAKEOFF") ? "实际飞行时间 · " + log.basis : group.0).font(
              .system(size: 12, weight: .bold)
            ).foregroundStyle(
              Stationery.accent(t))
            Rectangle().frame(height: 0.6).opacity(0.3)
            ForEach(filled, id: \.self) { key in
              HStack(alignment: .top) {
                Text((Logbook.labels[key] ?? key) + "   " + key).font(.system(size: 11)).frame(
                  width: 169, alignment: .leading)
                Spacer(minLength: 5)
                Text(LogMoment(rawValue: key).map { log.displayTime($0) } ?? log.values[key] ?? "")
                  .font(
                    .system(size: 12, weight: .bold, design: .monospaced)
                  )
                  .multilineTextAlignment(.trailing).fixedSize(horizontal: false, vertical: true)
              }
            }
          }
        }
      }
      Spacer(minLength: 2)
      Text(
        f.sample
          ? (f.boarding?["historical"] == "1"
            ? "FLYLO   /   FLIGHT LOG     ·     历史示例" : "FLYLO   /   FLIGHT LOG     ·     含模拟数据")
          : "FLYLO   /   FLIGHT LOG"
      ).font(
        .system(size: 10, weight: .bold, design: .monospaced)
      ).tracking(1)
    }.padding(20).frame(width: 360).frame(minHeight: 450, alignment: .topLeading)
      .foregroundStyle(Stationery.ink(t)).background(
        Stationery.papers[Stationery.papers.indices.contains(t) ? t : 0]
      )
      .environment(\.colorScheme, .light).environment(\.dynamicTypeSize, .medium)
  }
}

extension Scrap {
  static let fonts = ["简约", "衬线", "圆体", "等宽", "经典斜体"]
  static func wrapped(_ angle: Double) -> Double {
    let r = angle.truncatingRemainder(dividingBy: 360)
    return r > 180 ? r - 360 : r < -180 ? r + 360 : r
  }
  var letterFont: Font {
    switch fontIndex {
    case 1: return .system(size: 18, design: .serif)
    case 2: return .system(size: 18, design: .rounded)
    case 3: return .system(size: 18, design: .monospaced)
    case 4: return .custom("Georgia-Italic", size: 19)
    default: return .system(size: 18)
    }
  }
  var letterInk: Color { rgb(Int(textColor ?? "", radix: 16) ?? 0x1A3046) }
}
struct PostalPaper: View {
  let t: Int
  let flight: Flight
  var body: some View {
    let ink = Stationery.accent(t)
    ZStack {
      Canvas { c, s in
        if t == 3 {
          for i in 0..<4 {
            var cc = c
            cc.translateBy(x: i == 1 || i == 2 ? 360 : 0, y: i >= 2 ? 450 : 0)
            cc.rotate(by: .degrees(Double(i) * 90))
            let w: CGFloat = i % 2 == 0 ? 360 : 450
            cc.clip(to: Path(CGRect(x: 0, y: 0, width: w, height: 7)))
            for j in -1...24 {
              var line = Path()
              let x = CGFloat(j * 20)
              line.move(to: CGPoint(x: x, y: -3))
              line.addLine(to: CGPoint(x: x + 10, y: 10))
              cc.stroke(line, with: .color(j % 2 == 0 ? ink : rgb(0xC54037)), lineWidth: 8)
            }
          }
        }
        if t == 4 {
          for i in [8, 11] {
            c.stroke(
              Path(CGRect(x: i, y: i, width: 360 - 2 * i, height: 450 - 2 * i)),
              with: .color(ink.opacity(0.55)), lineWidth: 0.7)
          }
          for n in 0..<1600 {
            c.fill(
              Path(CGRect(x: (n * 733) % 357, y: (n * 1177) % 449, width: 1, height: 1)),
              with: .color(ink.opacity(0.09)))
          }
        }
        if t == 5 {
          for i in 0..<32 {
            let y = CGFloat(288 + i * 4)
            var p = Path()
            p.move(to: CGPoint(x: 0, y: y))
            p.addCurve(
              to: CGPoint(x: 360, y: y - 25), control1: CGPoint(x: 145, y: y - 130),
              control2: CGPoint(x: 230, y: y + 80))
            c.stroke(p, with: .color(ink.opacity(0.24)), lineWidth: 1)
          }
          c.fill(
            Path(ellipseIn: CGRect(x: 223, y: 103, width: 97, height: 97)),
            with: .color(rgb(0xF4AE79)))
        } else {
          let lines = t == 3 ? 5 : 7
          for j in 0..<lines {
            c.fill(
              Path(
                CGRect(
                  x: t == 3 ? 191 : 30, y: CGFloat(376 - j * 31), width: t == 3 ? 137 : 300,
                  height: 0.6)), with: .color(ink.opacity(0.30)))
          }
          if t == 3 {
            c.fill(
              Path(CGRect(x: 174, y: 105, width: 0.6, height: 282)), with: .color(ink.opacity(0.38))
            )
          }
        }
      }
      if t == 3 {
        VStack(spacing: 4) {
          Image(systemName: "airplane").font(.title2)
          Text(flight.to.code).font(.system(size: 10, weight: .heavy, design: .monospaced))
        }
        .foregroundStyle(.white).frame(width: 52, height: 60).background(ink)
        .overlay(Rectangle().stroke(.white, style: StrokeStyle(lineWidth: 5, dash: [2, 3])))
        .rotationEffect(.degrees(4)).position(x: 299, y: 129)
        RouteSeal(flight: flight).scaleEffect(0.56).frame(width: 52, height: 52).foregroundStyle(
          ink.opacity(0.7)
        ).position(x: 259, y: 156)
      }
      Text(["PAR AVION", "POST CARD", "POSTALES"][t - 3]).tracking(2.2).font(
        .system(size: t == 4 ? 19 : 10, weight: .bold, design: .serif)
      )
      .foregroundStyle(ink).position(x: t == 4 ? 180 : 87, y: t == 4 ? 120 : 103)
    }.frame(width: 360, height: 450)
  }
}
private func rgb(_ n: Int) -> Color {
  Color(
    red: Double(n >> 16 & 255) / 255, green: Double(n >> 8 & 255) / 255, blue: Double(n & 255) / 255
  )
}

// 6 × 4 inches at 300 pixels per inch. Preview and export use the same layout.
struct WidePhoto: View {
  let book: Journey
  let image: Image
  let aspect: CGFloat
  var dimensions: CGSize {
    let a = max(0.01, aspect)
    let zoom = min(3, max(1, book.zoom ?? 1))
    return CGSize(width: max(600, 400 * a) * zoom, height: max(400, 600 / a) * zoom)
  }
  var body: some View {
    let size = dimensions
    image.resizable().frame(width: size.width, height: size.height)
      .offset(
        x: (size.width - 600) * min(1, max(-1, book.panX ?? 0)) / 2,
        y: (size.height - 400) * min(1, max(-1, book.panY ?? 0)) / 2
      )
      .frame(width: 600, height: 400).clipped()
  }
}
struct RouteSeal: View {
  let flight: Flight
  var date: String { flight.day.replacingOccurrences(of: "-", with: ".") }
  var body: some View {
    ZStack {
      Circle().stroke(lineWidth: 1.5)
      Circle().inset(by: 4).stroke(style: StrokeStyle(lineWidth: 0.8, dash: [1, 1.6]))
      VStack(spacing: 4) {
        Text(flight.from.code).font(.system(size: 17, weight: .black, design: .rounded)).tracking(2)
        Text(date).font(.system(size: 11, weight: .bold, design: .monospaced)).padding(.vertical, 3)
          .overlay(alignment: .top) { Rectangle().frame(height: 0.9) }
          .overlay(alignment: .bottom) { Rectangle().frame(height: 0.9) }
        Text(flight.to.code).font(.system(size: 17, weight: .black, design: .rounded)).tracking(2)
      }.frame(width: 78).lineLimit(1).minimumScaleFactor(0.55)
    }.frame(width: 94, height: 94).rotationEffect(.degrees(-13))
  }
}
struct MailSide: View {
  let flight: Flight
  let book: Journey
  let ink = rgb(0x203E51)
  let red = rgb(0xAD4734)
  var stamp: some View {
    ZStack {
      Rectangle().fill(rgb(0x2C6672))
      Canvas { ctx, _ in
        ctx.fill(
          Path(ellipseIn: CGRect(x: 39, y: 13, width: 22, height: 22)), with: .color(rgb(0xFFA976)))
        for i in 0..<3 {
          let y = CGFloat(55 + i * 9)
          var p = Path()
          p.move(to: CGPoint(x: 0, y: y))
          p.addQuadCurve(
            to: CGPoint(x: 72, y: y - 8), control: CGPoint(x: 25, y: y - 29 + CGFloat(i * 10)))
          p.addLine(to: CGPoint(x: 72, y: 94))
          p.addLine(to: CGPoint(x: 0, y: 94))
          p.closeSubpath()
          ctx.fill(p, with: .color([rgb(0x8CB9B2), rgb(0x4B8888), ink][i]))
        }
      }
      Rectangle().stroke(.white.opacity(0.7), lineWidth: 0.7).padding(5)
      Image(systemName: "airplane").font(.system(size: 23)).rotationEffect(.degrees(-22)).offset(
        x: -9, y: -14)
      Text("AIR  MAIL").font(.system(size: 8, weight: .black, design: .serif)).tracking(1.1).offset(
        y: 32)
    }.foregroundStyle(.white).frame(width: 72, height: 94)
      .overlay(Rectangle().stroke(rgb(0xFCF8ED), style: StrokeStyle(lineWidth: 5, dash: [2, 3])))
  }
  var body: some View {
    ZStack(alignment: .topLeading) {
      rgb(0xFCF8ED)
      Canvas { c, _ in
        for i in 0..<60 {
          let x = CGFloat(i * 10)
          for y: CGFloat in [0, 394] {
            var p = Path()
            p.move(to: CGPoint(x: x, y: y + 7))
            p.addLine(to: CGPoint(x: x + 6, y: y - 1))
            c.stroke(p, with: .color(i % 2 == 0 ? red : ink), lineWidth: 4.3)
          }
        }
        c.fill(
          Path(CGRect(x: 313, y: 86, width: 0.65, height: 269)), with: .color(ink.opacity(0.4)))
        for i in 0..<4 {
          var path = Path()
          let y = CGFloat(88 + i * 6)
          path.move(to: CGPoint(x: 367, y: y))
          path.addCurve(
            to: CGPoint(x: 455, y: y), control1: CGPoint(x: 400, y: y - 13),
            control2: CGPoint(x: 421, y: y + 12))
          c.stroke(path, with: .color(ink.opacity(0.65)), lineWidth: 1.2)
        }
        for y: CGFloat in [205, 245, 285, 325, 365] {
          if !(book.address ?? "").isEmpty && (y == 245 || y == 285) { continue }
          c.fill(
            Path(CGRect(x: 341, y: y, width: 230, height: 0.6)), with: .color(ink.opacity(0.42)))
        }
      }
      VStack(alignment: .leading, spacing: 8) {
        Text("POST CARD").font(.system(size: 28, weight: .bold, design: .serif)).tracking(4)
        Text("PAR AVION   /   " + flight.number).font(
          .system(size: 10, weight: .bold, design: .monospaced)
        ).tracking(1.6).foregroundStyle(red)
      }.offset(x: 29, y: 30)
      Text(book.message ?? "").font(.system(size: 18, design: .serif)).lineSpacing(5)
        .minimumScaleFactor(0.55).frame(width: 255, height: 225, alignment: .topLeading).offset(
          x: 30, y: 106)
      HStack(spacing: 8) {
        Text(flight.from.city)
        Image(systemName: "airplane").font(.system(size: 11)).foregroundStyle(red)
        Text(flight.to.city)
      }.font(.system(size: 13, weight: .medium)).lineLimit(1).minimumScaleFactor(0.5)
        .frame(width: 255, alignment: .leading).offset(x: 30, y: 349)
      stamp.rotationEffect(.degrees(4)).offset(x: 497, y: 30)
      RouteSeal(flight: flight).opacity(0.85).offset(x: 417, y: 51)
      Text("TO    /    收件人").font(.system(size: 10, weight: .bold)).tracking(1.3).foregroundStyle(
        red
      ).offset(x: 341, y: 153)
      Text(book.recipient ?? "").font(.system(size: 18, weight: .medium, design: .serif)).lineLimit(
        1
      ).minimumScaleFactor(0.42).frame(width: 230, alignment: .leading).offset(x: 341, y: 177)
      Text(book.address ?? "").font(.system(size: 16, design: .serif)).lineSpacing(5)
        .minimumScaleFactor(0.52)
        .frame(width: 230, height: 104, alignment: .topLeading).offset(x: 341, y: 218)
      Text(book.postal ?? "").font(.system(size: 15, design: .monospaced)).tracking(1.8).lineLimit(
        1
      ).minimumScaleFactor(0.5).frame(width: 230, alignment: .leading).offset(x: 341, y: 340)
    }.frame(width: 600, height: 400).foregroundStyle(ink).clipped()
      .environment(\.colorScheme, .light).environment(\.dynamicTypeSize, .medium)
  }
}
struct MailPair: View {
  let photo: WidePhoto
  let reverse: MailSide
  var body: some View {
    VStack(spacing: 18) {
      photo
      reverse
    }.padding(18).background(rgb(0xECEAE4))
  }
}
