import SwiftUI

extension Color {
  static let night = Color(red: 0.016, green: 0.052, blue: 0.084)
  static let sea = Color(red: 0.85, green: 0.87, blue: 0.89)
  static let ember = Color(red: 0.965, green: 0.735, blue: 0.29)
}
let rad = Double.pi / 180
struct Vector {
  let x, y, z: Double
  init(_ x: Double, _ y: Double, _ z: Double) {
    self.x = x
    self.y = y
    self.z = z
  }
  init(lat: Double, lon: Double) {
    self.init(cos(lat * rad) * sin(lon * rad), sin(lat * rad), cos(lat * rad) * cos(lon * rad))
  }
  func angle(_ q: Vector) -> Double { acos(max(-1, min(1, x * q.x + y * q.y + z * q.z))) }
  func arc(_ q: Vector, _ t: Double) -> Vector {
    let w = angle(q)
    if w < 0.000001 { return self }
    if w > .pi - 0.000001 {
      let mid = abs(y) < 0.9 ? Vector(0, 1, 0) : Vector(1, 0, 0)
      return t < 0.5 ? arc(mid, t * 2) : mid.arc(q, t * 2 - 1)
    }
    let a = sin((1 - t) * w) / sin(w)
    let b = sin(t * w) / sin(w)
    return Vector(x * a + q.x * b, y * a + q.y * b, z * a + q.z * b)
  }
}
extension Port { var point: Vector { Vector(lat: lat, lon: lon) } }
extension Flight {
  var focus: CGPoint {
    let c = from.point.arc(to.point, 0.5)
    return CGPoint(x: atan2(c.x, c.z) / rad, y: asin(min(1, max(-1, c.y))) / rad)
  }
}
struct Projection {
  let center: CGPoint, radius: Double
  let a, b, c, d: Double
  init(_ size: CGSize, _ lon: Double, _ lat: Double, _ zoom: Double) {
    center = CGPoint(x: size.width / 2, y: size.height / 2)
    radius = min(size.width, size.height) * 0.441 * zoom
    a = cos(lon * rad)
    b = sin(lon * rad)
    c = cos(lat * rad)
    d = sin(lat * rad)
  }
  func project(_ p: Vector, _ scale: Double = 1) -> (CGPoint, Double) {
    let z = p.z * a + p.x * b
    return (
      CGPoint(
        x: center.x + radius * scale * (p.x * a - p.z * b),
        y: center.y - radius * scale * (p.y * c - z * d)), p.y * d + z * c
    )
  }
  func route(_ f: Flight) -> [CGPoint?] {
    let start = f.from.point
    let end = f.to.point
    let h = min(0.13, start.angle(end) * 0.095)
    return (0...64).map { i in
      let t = Double(i) / 64
      let (p, z) = project(start.arc(end, t), 1 + sin(t * .pi) * h)
      return z >= 0 ? p : nil
    }
  }
  func nearest(_ p: CGPoint, _ flights: [Flight]) -> Flight? {
    var best: Flight?
    var delta = 18.0
    for f in flights {
      for pos in route(f).compactMap({ $0 }) {
        let dist = hypot(pos.x - p.x, pos.y - p.y)
        if dist < delta {
          best = f
          delta = dist
        }
      }
    }
    return best
  }
  static let land: [Vector] = {
    guard let url = Bundle.main.url(forResource: "World", withExtension: "json"),
      let bytes = try? Data(contentsOf: url),
      let pairs = try? JSONDecoder().decode([[Double]].self, from: bytes)
    else { return [] }
    return pairs.map { Vector(lat: $0[0], lon: $0[1]) }
  }()
  static let grid: [[Vector]] =
    stride(from: -60, through: 60, by: 30).map { lat in
      stride(from: -180, through: 180, by: 4).map { Vector(lat: Double(lat), lon: Double($0)) }
    }
    + stride(from: 0, to: 360, by: 30).map { lon in
      stride(from: -90, through: 90, by: 3).map { Vector(lat: Double($0), lon: Double(lon)) }
    }
}

struct Starfield: View {
  var body: some View {
    Canvas { ctx, s in
      for i in 1...240 {
        let w = Double(i % 4) * 0.37 + 0.38
        let p = CGRect(
          x: abs(sin(Double(i) * 771.8) * 435.45).truncatingRemainder(dividingBy: 1) * s.width,
          y: abs(cos(Double(i) * 914.3) * 97.3).truncatingRemainder(dividingBy: 1) * s.height,
          width: w, height: w)
        ctx.fill(Path(ellipseIn: p), with: .color(.white.opacity(i % 5 == 0 ? 0.42 : 0.16)))
      }
    }.background(
      RadialGradient(
        colors: [Color(red: 0.045, green: 0.15, blue: 0.20), .night],
        center: .init(x: 0.38, y: 0.36), startRadius: 0, endRadius: 450))
  }
}
struct Orb: View, Animatable {
  var lon, lat, zoom, progress: Double
  var flights: [Flight]
  var active: UUID?
  var highlightGroup = false
  var replay = false
  var animatableData: AnimatablePair<AnimatablePair<Double, Double>, AnimatablePair<Double, Double>>
  {
    get { .init(.init(lon, lat), .init(zoom, progress)) }
    set {
      lon = newValue.first.first
      lat = newValue.first.second
      zoom = newValue.second.first
      progress = newValue.second.second
    }
  }
  var body: some View {
    Canvas { ctx, size in
      let m = Projection(size, lon, lat, zoom)
      let r = m.radius
      let o = m.center
      guard r > 1 else { return }
      func circle(_ p: CGPoint, _ d: Double) -> Path {
        Path(ellipseIn: CGRect(x: p.x - d, y: p.y - d, width: 2 * d, height: 2 * d))
      }
      let sphere = circle(o, r)
      ctx.fill(
        circle(o, r * 1.2),
        with: .radialGradient(
          Gradient(colors: [Color.sea.opacity(0.21), .clear]), center: o, startRadius: r * 0.96,
          endRadius: r * 1.19))
      ctx.fill(
        sphere,
        with: .radialGradient(
          Gradient(colors: [
            Color(red: 0.09, green: 0.29, blue: 0.36), Color(red: 0.025, green: 0.12, blue: 0.18),
            .night,
          ]), center: CGPoint(x: o.x - r * 0.42, y: o.y - r * 0.59), startRadius: 0,
          endRadius: r * 1.54))
      ctx.fill(
        sphere,
        with: .radialGradient(
          Gradient(colors: [.clear, .sea.opacity(0.14)]), center: o, startRadius: r * 0.86,
          endRadius: r))
      ctx.stroke(sphere, with: .color(.sea.opacity(0.56)), lineWidth: 0.9)
      func path(_ points: [CGPoint?]) -> Path {
        var line = Path()
        var drawing = false
        for point in points {
          if let p = point {
            if drawing { line.addLine(to: p) } else { line.move(to: p) }
            drawing = true
          } else {
            drawing = false
          }
        }
        return line
      }
      for grid in Projection.grid {
        ctx.stroke(
          path(
            grid.map {
              let (p, z) = m.project($0)
              return z > 0 ? p : nil
            }), with: .color(.sea.opacity(0.13)), lineWidth: 0.55)
      }
      var dots = [Path](repeating: Path(), count: 5)
      for point in Projection.land {
        let (p, z) = m.project(point)
        if z > 0 {
          let slope = Double(p.x - o.x + p.y - o.y) / r
          let light = min(4, max(0, Int(2.5 + z * 1.3 - slope * 1.6)))
          dots[light].addPath(circle(p, max(0.6, r * 0.0068) * (0.54 + 0.46 * z)))
        }
      }
      for i in dots.indices {
        ctx.fill(dots[i], with: .color(.sea.opacity(0.2 + 0.14 * Double(i))))
      }
      for f in flights where f.id != active {
        let pts = m.route(f)
        ctx.stroke(
          path(pts), with: .color(highlightGroup ? .ember : .white.opacity(0.43)),
          lineWidth: highlightGroup ? 1.9 : 1.05)
        for p in [pts[0], pts[64]].compactMap({ $0 }) {
          ctx.fill(circle(p, 2.4), with: .color(.white))
        }
      }
      guard let f = flights.first(where: { $0.id == active }) else { return }
      let pts = m.route(f)
      let line = path(pts)
      let fraction = min(1, max(0, progress))
      ctx.stroke(
        line, with: .color(.ember.opacity(0.26)), style: StrokeStyle(lineWidth: 1, dash: [3, 3]))
      let trail = line.trimmedPath(from: 0, to: fraction)
      ctx.stroke(trail, with: .color(.ember.opacity(0.16)), lineWidth: 7)
      ctx.stroke(trail, with: .color(.ember), lineWidth: 2.5)
      let step = (replay ? 64 : 36) * fraction
      let idx = min(63, Int(step))
      if fraction > 0, let q = pts[idx], let next = pts[idx + 1], replay || f.distance > 2500 {
        let u = step - Double(idx)
        let p = CGPoint(x: q.x + (next.x - q.x) * u, y: q.y + (next.y - q.y) * u)
        var plane = ctx
        plane.translateBy(x: p.x, y: p.y)
        plane.rotate(by: .radians(atan2(next.y - q.y, next.x - q.x)))
        plane.fill(circle(.zero, 10), with: .color(.night))
        plane.draw(
          Text(Image(systemName: "airplane")).font(.system(size: 16)).foregroundColor(.ember),
          at: .zero)
      }
      for (i, code) in [(0, f.from.code), (64, f.to.code)] {
        guard let p = pts[i] else { continue }
        ctx.fill(circle(p, 8), with: .color(.ember.opacity(0.26)))
        ctx.fill(circle(p, 4), with: .color(.ember))
        ctx.fill(circle(p, 1.8), with: .color(.white))
        let sign: Double = (pts[0]?.y ?? 0) <= (pts[64]?.y ?? 0) ? -1 : 1
        let y = p.y + (i == 0 ? sign : -sign) * 20
        let dest = CGPoint(
          x: min(size.width - 22, max(22, p.x)), y: min(size.height - 12, max(12, y)))
        ctx.fill(
          Path(
            roundedRect: CGRect(x: dest.x - 20, y: dest.y - 10, width: 40, height: 20),
            cornerRadius: 6), with: .color(.night.opacity(0.92)))
        ctx.draw(
          Text(code).font(.system(size: 12, weight: .bold, design: .monospaced)).foregroundColor(
            .white), at: dest)
      }
    }.clipped()
  }
}
