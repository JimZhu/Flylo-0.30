import SwiftUI

struct Medal: Identifiable {
  let id, icon: String
  let count, target: Int
  let unit: String
  var earned: Bool { count >= target }
  init(_ title: String, _ icon: String, _ count: Int, _ target: Int, _ unit: String) {
    id = title
    self.icon = icon
    self.count = count
    self.target = target
    self.unit = unit
  }
}
struct CollectionData {
  let planes, models, regions: [String: [Flight]]
  let medals: [Medal]
  static func country(_ p: Port) -> String {
    if ["A41", "A61"].contains(p.code) { return "CN" }
    return Atlas.fields[p.code]?.region ?? ""
  }
  static func type(_ f: Flight) -> String {
    let t = FleetType(f.aircraft)
    if f.aircraft.isEmpty { return "" }
    return t.subtype.isEmpty || t.subtype == "子型号未注明" ? t.model : t.subtype
  }
  init(_ list: [Flight]) {
    let ordered = list.sorted { $0.day > $1.day }
    planes = Dictionary(
      grouping: ordered, by: { $0.registration.trimmingCharacters(in: .whitespaces).uppercased() }
    ).filter { !$0.key.isEmpty }
    models = Dictionary(grouping: ordered, by: Self.type).filter { !$0.key.isEmpty }
    var visits = [String: [Flight]]()
    for f in ordered {
      for key in Set([Self.country(f.from), Self.country(f.to)]) where !key.isEmpty {
        visits[key, default: []].append(f)
      }
    }
    regions = visits
    let km = list.reduce(0) { $0 + $1.distance }
    medals = [
      Medal("首次启航", "airplane.departure", list.count, 1, "段"),
      Medal("机型猎人", "airplane", models.count, 10, "款"),
      Medal("环球印记", "globe.asia.australia.fill", visits.count, 20, "地"),
      Medal("重逢老友", "arrow.triangle.2.circlepath", planes.values.map(\.count).max() ?? 0, 2, "次同机"),
      Medal("云端百小时", "clock.fill", AirTotals(list).minutes / 60, 100, "小时"),
      Medal("绕地一周", "globe", km, 40075, "km"),
      Medal(
        "飞行作家", "book.closed.fill", list.filter { $0.log.memory?.hasContent == true }.count, 5, "篇"),
      Medal("航司巡礼", "ticket", Set(list.map(\.airlineCode)).subtracting([""]).count, 15, "家"),
      Medal(
        "机场漫游", "mappin.and.ellipse", Set(list.flatMap { [$0.from.code, $0.to.code] }).count, 30,
        "座"),
      Medal("跨越赤道", "globe", list.filter { $0.from.lat * $0.to.lat < 0 }.count, 1, "次"),
      Medal("钢铁图鉴", "airplane.circle", planes.count, 20, "架"),
      Medal("百次起飞", "paperplane.fill", list.count, 100, "段"),
    ]
  }
}
struct MedalTile: View {
  let m: Medal
  var body: some View {
    VStack(spacing: 8) {
      ZStack {
        Circle().stroke(.secondary.opacity(0.16), lineWidth: 5)
        Circle().trim(from: 0, to: min(1, Double(m.count) / Double(m.target))).stroke(
          Color.ember, style: StrokeStyle(lineWidth: 5, lineCap: .round)
        ).rotationEffect(.degrees(-90))
        Image(systemName: m.icon).font(.title2).foregroundStyle(
          m.earned ? Color.ember : Color.secondary)
      }.frame(width: 62, height: 62)
      Text(m.id).font(.headline)
      Text("\(m.count) / \(m.target) \(m.unit)").font(.caption.monospacedDigit()).foregroundStyle(
        .secondary
      ).lineLimit(1).minimumScaleFactor(0.65)
    }.padding(.vertical, 16).frame(maxWidth: .infinity).background(
      .primary.opacity(0.055), in: RoundedRectangle(cornerRadius: 20))
  }
}
struct StampTile: View {
  let code: String
  let flights: [Flight]
  var body: some View {
    VStack(spacing: 4) {
      HStack {
        Text(code).font(.title2.bold())
        Spacer()
        Image(systemName: "airplane").rotationEffect(.degrees(-26))
      }
      Text(Atlas.regions[code] ?? code).font(.headline).lineLimit(1).minimumScaleFactor(0.65)
      Divider().overlay(Color.primary.opacity(0.55))
      Text(flights.last?.day ?? "").font(.caption.monospaced())
      Text("涉及 \(flights.count) 个航段").font(.caption2)
    }.padding(13).overlay(
      RoundedRectangle(cornerRadius: 14).stroke(style: StrokeStyle(lineWidth: 1.8, dash: [5, 2]))
    ).padding(4).overlay(RoundedRectangle(cornerRadius: 18).stroke(lineWidth: 1)).foregroundStyle(
      Color.ember
    ).padding(3)
  }
}
