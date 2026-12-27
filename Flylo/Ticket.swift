import SwiftUI

struct PassShape: Shape {
  func path(in rect: CGRect) -> Path {
    let body = Path(roundedRect: rect, cornerRadius: 18)
    let y = rect.height - 43
    return body.subtracting(Path(ellipseIn: CGRect(x: -7, y: y - 7, width: 14, height: 14)))
      .subtracting(Path(ellipseIn: CGRect(x: rect.width - 7, y: y - 7, width: 14, height: 14)))
  }
}
struct PlainTicket: View {
  let f: Flight
  var body: some View {
    VStack(spacing: 0) {
      HStack(spacing: 6) {
        Image(systemName: "airplane.departure").font(.system(size: 16))
        Text(f.style.1).font(.system(size: 13, weight: .heavy)).italic()
        Spacer(minLength: 4)
        if f.log.exists { Image(systemName: "pencil.tip").foregroundStyle(.yellow) }
        Text(f.number).font(.system(size: 14, weight: .bold, design: .monospaced))
      }.foregroundStyle(.white).padding(.horizontal, 16).frame(height: 36).background(f.style.0)
      HStack(spacing: 4) {
        airport(f.from, .leading)
        VStack(spacing: 3) {
          Text(f.day.replacingOccurrences(of: "-", with: ".")).font(
            .system(size: 11, weight: .semibold, design: .monospaced))
          HStack(spacing: 3) {
            Rectangle().frame(height: 1).opacity(0.25)
            Image(systemName: "airplane").font(.system(size: 16))
            Rectangle().frame(height: 1).opacity(0.25)
          }
          Text("\(f.distance.formatted()) km").font(.system(size: 11, weight: .medium))
        }.foregroundStyle(f.style.0).frame(maxWidth: 114)
        airport(f.to, .trailing)
      }.padding(.horizontal, 17).frame(height: 84)
      Canvas { ctx, s in
        var p = Path()
        p.move(to: .zero)
        p.addLine(to: .init(x: s.width, y: 0))
        ctx.stroke(
          p, with: .color(.black.opacity(0.4)), style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
      }.frame(height: 1).padding(.horizontal, 12)
      HStack(spacing: 14) {
        stub("AIRCRAFT", f.aircraft)
        stub("SEAT", f.seat)
        Spacer(minLength: 1)
        VStack(spacing: 2) {
          Canvas { ctx, s in
            var x = 0.0
            while x < s.width - 3 {
              let w = abs(sin(x * 5.7)) * 2.4 + 0.5
              ctx.fill(Path(CGRect(x: x, y: 0, width: w, height: s.height)), with: .color(.black))
              x += w + 1.35
            }
          }.frame(height: 13)
          Text(f.sample ? "SAMPLE • 示例" : "SOUVENIR • 纪念").font(
            .system(size: 8, weight: .medium, design: .monospaced))
        }.frame(maxWidth: 84)
      }.padding(.horizontal, 17).frame(height: 42)
    }.lineLimit(1).minimumScaleFactor(0.55)
      .foregroundStyle(Color(red: 0.05, green: 0.11, blue: 0.15))
      .background(Color(red: 0.97, green: 0.965, blue: 0.92))
      .clipShape(PassShape()).compositingGroup().shadow(
        color: .black.opacity(0.2), radius: 10, y: 6
      )
      .accessibilityElement(children: .combine)
  }
  func airport(_ p: Port, _ align: HorizontalAlignment) -> some View {
    VStack(alignment: align, spacing: 0) {
      Text(p.code).font(.system(size: 36, weight: .bold, design: .rounded)).tracking(-1.3)
      Text(p.city).font(.system(size: 12, weight: .medium)).opacity(0.72)
    }.frame(maxWidth: .infinity, alignment: align == .leading ? .leading : .trailing)
  }
  func stub(_ key: String, _ value: String) -> some View {
    VStack(alignment: .leading, spacing: 1) {
      Text(key).font(.system(size: 9, weight: .medium, design: .monospaced)).opacity(0.6)
      Text(value.isEmpty ? "—" : value).font(.system(size: 13, weight: .bold, design: .monospaced))
    }
  }
}
struct BadgeIcon: View {
  var side: CGFloat = 36
  var body: some View {
    Group {
      #if os(macOS)
        Image(
          nsImage: NSImage(contentsOfFile: "FlyloMark.png")
            ?? NSImage(size: CGSize(width: side, height: side))
        ).renderingMode(.original).resizable().scaledToFit()
      #else
        Image("FlyloMark").renderingMode(.original).resizable().scaledToFit()
      #endif
    }.frame(width: side, height: side)
      .clipShape(RoundedRectangle(cornerRadius: side * 0.225, style: .continuous))
      .accessibilityHidden(true)
  }
}
struct LaunchPath {
  static let duration = 1.28
  let size: CGSize
  let t: Double
  var wide: Bool { size.width > size.height }
  var paperCount: Int { wide && size.height >= 470 ? 6 : 4 }
  var flightRecord: Flight? = nil
  var panels: Panels {
    Panels(CGSize(width: max(0, size.width - 24), height: max(0, size.height - 12)))
  }
  var origin: CGPoint {
    CGPoint(x: size.width / 2 + 77, y: wide ? size.height * 0.78 : size.height - 43)
  }
  var destination: CGPoint {
    let earth = panels.earth
    guard let record = flightRecord else { return CGPoint(x: earth.midX + 12, y: earth.midY + 20) }
    let top: CGFloat = earth.height < 350 ? 50 : 69
    let bottom: CGFloat = earth.height > 450 ? 44 : (earth.height >= 230 ? 37 : 0)
    let area = CGSize(width: earth.width, height: max(0, earth.height - top - bottom))
    let target = Projection(area, record.focus.x, record.focus.y, 1).project(record.from.point).0
    return CGPoint(x: target.x + 12, y: target.y + top + 6)
  }
  var dock: CGPoint { CGPoint(x: panels.wallet.midX + 12, y: panels.wallet.midY + 6) }
  func ease(_ a: Double, _ b: Double) -> Double {
    let u = min(1, max(0, (t - a) / (b - a)))
    return u * u * (3 - 2 * u)
  }
  var flight: Double { ease(0.04, 1.07) }
  func point(_ u: Double, target: CGPoint? = nil) -> CGPoint {
    let p = origin
    let q = target ?? destination
    let bend = min(size.width * 0.32, size.height * 0.23)
    let c = CGPoint(x: max(p.x, q.x) + bend, y: q.y - size.height * (wide ? 0.36 : 0.04))
    let v = 1 - u
    return CGPoint(
      x: v * v * p.x + 2 * v * u * c.x + u * u * q.x, y: v * v * p.y + 2 * v * u * c.y + u * u * q.y
    )
  }
}
struct LaunchTrail: View {
  let path: LaunchPath
  var body: some View {
    let u = path.flight
    let target = path.destination
    let here = path.point(u, target: target)
    let next = path.point(u + 0.001, target: target)
    let fade = path.ease(0, 0.17) * (1 - path.ease(0.93, 1.22))
    let ring = path.ease(0.73, 1.28)
    ZStack {
      Canvas { ctx, _ in
        for i in 1...48 {
          let a = Double(i - 1) / 48
          let b = Double(i) / 48
          let from = max(0, u - 0.44)
          var line = Path()
          line.move(to: path.point(from + (u - from) * a, target: target))
          line.addLine(to: path.point(from + (u - from) * b, target: target))
          ctx.stroke(
            line, with: .color(Color.ember.opacity(b * b * fade)),
            style: StrokeStyle(lineWidth: 1.8, lineCap: .round))
        }
      }
      Circle().stroke(Color.ember.opacity(0.7 * (1 - ring)), lineWidth: 1.4)
        .frame(width: 12 + ring * 105, height: 12 + ring * 105).opacity(path.ease(0.74, 0.96))
        .position(path.destination)
      Image(systemName: "airplane").font(.system(size: 22, weight: .semibold))
        .foregroundStyle(Color.ember).shadow(color: Color.ember.opacity(0.65), radius: 9)
        .rotationEffect(.radians(atan2(next.y - here.y, next.x - here.x)))
        .scaleEffect(0.7 + 0.45 * sin(u * Double.pi)).position(here).opacity(fade)
    }.allowsHitTesting(false).accessibilityHidden(true)
  }
}
struct IntroBounds {
  let size: CGSize
  let insets: EdgeInsets
  var safe: CGSize {
    CGSize(
      width: max(1, size.width - insets.leading - insets.trailing),
      height: max(1, size.height - insets.top - insets.bottom))
  }
  var center: CGPoint {
    CGPoint(x: insets.leading + safe.width / 2, y: insets.top + safe.height / 2)
  }
}
struct Intro: View {
  let flights: [Flight]
  var phase: Double
  var elapsed: Double = 0
  var insets = EdgeInsets()
  var start: () -> Void
  var body: some View {
    GeometryReader { g in
      let bounds = IntroBounds(size: g.size, insets: insets)
      let p = LaunchPath(size: bounds.safe, t: elapsed, flightRecord: flights.first)
      let w = bounds.safe.width
      let h = bounds.safe.height
      let brand = 1 - p.ease(0.04, 0.38)
      let button = 1 - p.ease(0, 0.21)
      ZStack {
        ZStack {
          ForEach(0..<(flights.isEmpty ? 0 : p.paperCount), id: \.self) { i in
            floating(i, p).zIndex(Double(i))
          }
        }.frame(width: w, height: h).position(bounds.center)
          .accessibilityHidden(true).allowsHitTesting(false)
        // Only the moving paper runs under system chrome. Gradients stay attached to physical edges.
        ZStack {
          LinearGradient(
            colors: [Color.night.opacity(0.88), Color.night.opacity(0.58), .clear],
            startPoint: .top, endPoint: .bottom
          )
          .frame(height: insets.top + 46).frame(maxHeight: .infinity, alignment: .top)
          LinearGradient(
            colors: [Color.night.opacity(0.65), .clear], startPoint: .bottom, endPoint: .top
          )
          .frame(height: insets.bottom + 36).frame(maxHeight: .infinity, alignment: .bottom)
          if insets.trailing > 0 {
            LinearGradient(
              colors: [Color.night.opacity(0.72), .clear], startPoint: .trailing, endPoint: .leading
            )
            .frame(width: insets.trailing + 36).frame(maxWidth: .infinity, alignment: .trailing)
          }
          if insets.leading > 0 {
            LinearGradient(
              colors: [Color.night.opacity(0.72), .clear], startPoint: .leading, endPoint: .trailing
            )
            .frame(width: insets.leading + 36).frame(maxWidth: .infinity, alignment: .leading)
          }
        }.allowsHitTesting(false).opacity(1 - p.ease(0.24, 0.88))
        ZStack {
          VStack(spacing: 9) {
            BadgeIcon(side: h < 500 ? 42 : 62)
            Text("Flylo").font(
              .system(size: h < 450 ? 44 : 60, weight: .semibold, design: .rounded)
            )
            .tracking(-2)
            Text("收藏每一次飞行").font(.system(size: 14, weight: .medium)).foregroundStyle(Color.ember)
          }.scaleEffect(0.88 + 0.12 * brand).opacity(brand).position(
            x: w / 2, y: h * 0.448 - 20 * (1 - brand))
          Button(action: start) {
            HStack(spacing: 20) {
              Text("进入我的飞行世界").font(.system(size: 16, weight: .semibold))
              Image(systemName: "airplane").font(.system(size: 17, weight: .semibold))
                .rotationEffect(
                  .degrees(-24))
            }.padding(.horizontal, 26).frame(height: 54).foregroundStyle(Color.night).background(
              Color.ember, in: Capsule())
          }.buttonStyle(.plain).shadow(color: Color.ember.opacity(0.14), radius: 16, y: 5)
            .scaleEffect(0.92 + button * 0.08).opacity(button).position(x: w / 2, y: p.origin.y)
          if elapsed > 0 { LaunchTrail(path: p).opacity(p.ease(0.12, 0.34)) }
        }.frame(width: w, height: h).position(bounds.center)
      }.frame(width: g.size.width, height: g.size.height).foregroundStyle(.white)
    }
  }
  func floating(_ i: Int, _ p: LaunchPath) -> some View {
    let pose = PaperPose(i, p, phase)
    return LaunchPaper(f: flights[i % flights.count]).equatable()
      .scaleEffect(pose.width / 320)
      .rotationEffect(.degrees(pose.angle))
      .position(pose.center)
      .opacity(pose.opacity)
  }
}
struct LaunchPaper: View, Equatable {
  let f: Flight
  static func == (a: Self, b: Self) -> Bool { a.f.id == b.f.id }
  var body: some View {
    Ticket(f: f).frame(width: 320, height: 320 * 318 / 840).compositingGroup()
  }
}
struct PaperPose {
  let center: CGPoint
  let angle, width, opacity: Double
  init(_ i: Int, _ p: LaunchPath, _ phase: Double) {
    let w = p.size.width
    let h = p.size.height
    let side: Double = i.isMultiple(of: 2) ? -1 : 1
    let row = i / 2
    let t = phase + Double(i) * 1.7
    let offset = Double(i) * 0.025
    let u = p.ease(offset, 0.78 + offset)
    let wide = p.wide
    let band = wide ? h : max(100, h - 75)
    let cy =
      wide
      ? band * (p.paperCount == 6 ? [0.16, 0.49, 0.82][row] : [0.22, 0.70][row])
      : band * (row == 0 ? 0.17 : 0.83)
    let cx = w * (wide ? 0.5 + side * 0.347 : 0.5 + side * 0.274)
    let drift = min(w, h) * 0.012
    let base = min(
      318, min(w * (wide ? 0.298 : 0.47), h * (wide ? (p.paperCount == 6 ? 0.435 : 0.47) : 0.266)))
    let dx = side * (base * 0.40 * u + drift * cos(t))
    let dy = sin(t) * drift + (row == 0 ? -1.0 : 1.0) * u * base * 0.13
    center = CGPoint(x: cx + dx, y: cy + dy)
    width = base * (1 - 0.18 * u)
    angle = side * (8 + 3 * sin(t * 0.83) + u * 4)
    opacity = (1 - p.ease(0.09 + offset, 0.62 + offset)) * 0.98

  }
}
struct Metrics: View {
  let log: Logbook
  var body: some View {
    HStack {
      ForEach(["V1", "VR", "V2"], id: \.self) { k in
        VStack(spacing: 4) {
          Text(k).font(.system(size: 11, weight: .semibold, design: .monospaced)).foregroundStyle(
            .secondary)
          HStack(alignment: .lastTextBaseline, spacing: 3) {
            Text(log.values[k]?.isEmpty == false ? log.values[k]! : "—").font(
              .system(size: 21, weight: .medium, design: .monospaced))
            Text("kt").font(.system(size: 10)).foregroundStyle(.secondary)
          }
        }.frame(maxWidth: .infinity)
      }
    }.lineLimit(1).minimumScaleFactor(0.6)
  }
}
