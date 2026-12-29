import CryptoKit
import Foundation
import zlib

struct SharingMask: Equatable {
  var hideName = true, hideNumber = true, hideSeat = true, hideLevel = false, hideDate = false,
    hideGate = true
  static let full = SharingMask(
    hideName: false, hideNumber: false, hideSeat: false, hideLevel: false, hideDate: false,
    hideGate: false)
  static let minimal = SharingMask(hideLevel: true, hideDate: true)
  func copy(_ f: Flight) -> Flight {
    var v = f
    if hideName { v.boarding?["passenger"] = "••••" }
    if hideNumber { v.boarding?["member"] = nil }
    if hideSeat {
      v.seat = ""
      v.boarding?["seat"] = nil
    }
    if hideLevel {
      for key in ["tier", "level", "program"] { v.boarding?[key] = nil }
      v.boarding?["priority"] = "no"
    }
    if hideDate { v.day = "—" }
    if hideGate {
      for k in ["seq", "gate", "group", "time", "departure", "arrival", "closes"] {
        v.boarding?[k] = nil
      }
    }
    return v
  }
}
enum Gap: String, CaseIterable {
  case tail = "飞机注册号"
  case model = "具体机型"
  case time = "实际起降时间"
  case terminal = "出发或到达航站楼"
  case seat = "座位"
  func missing(_ f: Flight) -> Bool {
    switch self {
    case .tail: return f.registration.isEmpty
    case .model: return f.aircraft.isEmpty || FleetType(f.aircraft).subtype == "子型号未注明"
    case .time: return AirTime.calculate(f, log: f.log).minutes == nil
    case .terminal: return f.traveller.departure.isEmpty || f.traveller.arrival.isEmpty
    case .seat: return f.seat.isEmpty
    }
  }
}
struct Audit {
  var gaps: [Gap: [Flight]] = [:]
  var duplicates = [[Flight]]()
  let percent: Int
  static func key(_ f: Flight) -> String {
    [f.day, CarrierIndex.number(f.number), f.from.code.uppercased(), f.to.code.uppercased()].joined(
      separator: "|")
  }
  init(_ list: [Flight]) {
    for g in Gap.allCases { gaps[g] = list.filter(g.missing) }
    let total = list.count * Gap.allCases.count
    percent = total == 0 ? 0 : 100 * (total - gaps.values.reduce(0) { $0 + $1.count }) / total
    duplicates = Dictionary(grouping: list, by: Self.key).values.filter { $0.count > 1 }.sorted {
      $0[0].day > $1[0].day
    }
  }
}

struct Snapshot: Codable {
  var version = 1
  var created = Date()
  var demo: Bool
  var list: [Flight]
  var profile: Pilot?
  var cloudSkip: Bool?
  var files: [String] { Set(list.flatMap(\.files)).subtracting(["Sunset.png"]).sorted() }
  func validate() throws {
    guard version == 1, list.count <= 100000, Set(list.map(\.id)).count == list.count,
      Set(profile?.cards.map(\.id) ?? []).count == (profile?.cards.count ?? 0),
      !demo || profile == nil
    else { throw SaveFault.invalid }
    for f in list {
      guard f.sample == demo, abs(f.from.lat) <= 90, abs(f.to.lat) <= 90, abs(f.from.lon) <= 180,
        abs(f.to.lon) <= 180,
        f.from.code.count <= 12, f.to.code.count <= 12, f.day.count <= 20
      else { throw SaveFault.invalid }
      if let b = f.log.memory {
        guard b.layers.allSatisfy({ $0.kind != .photo || b.photos.contains($0.value) }),
          abs(b.panX ?? 0) < 100000, abs(b.panY ?? 0) < 100000, (0...100).contains(b.zoom ?? 1),
          (0...5).contains(b.theme), b.layers.count <= 2000,
          Set(b.layers.map(\.id)).count == b.layers.count,
          b.layers.allSatisfy({
            abs($0.x) < 10000 && abs($0.y) < 10000 && (0...100).contains($0.size)
              && abs($0.angle) < 100000
          })
        else { throw SaveFault.invalid }
      }
    }
    for n in files {
      guard n.utf8.count < 180,
        n.range(
          of: "^[a-zA-Z0-9_-]+[.](jpg|jpeg|png|heic)$",
          options: [.regularExpression, .caseInsensitive]) != nil
      else { throw SaveFault.invalid }
    }
  }
}
enum SaveFault: LocalizedError {
  case invalid, space, missing, wrong
  var errorDescription: String? {
    switch self {
    case .invalid: return "备份不完整、格式不兼容或校验未通过。"
    case .space: return "写入失败，请检查设备容量。"
    case .missing: return "有附件无法读取，请检查原件后重试。"
    case .wrong: return "请切换到与备份相同的收藏空间。"
    }
  }
}
struct Staged {
  let snapshot: Snapshot
  let folder: URL
  func remove() { try? FileManager.default.removeItem(at: folder) }
  func merge(existing: [Flight], selected: Set<UUID>) -> [Flight] {
    var ids = Set(existing.map(\.id))
    var seen = Set(existing.map(Audit.key))
    return snapshot.list.filter { f in
      selected.contains(f.id) && !ids.contains(f.id) && !seen.contains(Audit.key(f))
        && ids.insert(f.id).inserted && seen.insert(Audit.key(f)).inserted
    }
  }
  func materialize(_ flights: [Flight], in root: URL) throws -> ([Flight], [URL]) {
    var lookup = [String: String]()
    var created = [URL]()
    let fm = FileManager.default
    try fm.createDirectory(at: root, withIntermediateDirectories: true)
    do {
      for name in Set(flights.flatMap(\.files)) where name != "Sunset.png" {
        let fresh = UUID().uuidString + "." + (name as NSString).pathExtension
        let target = root.appending(path: fresh)
        try fm.copyItem(at: folder.appending(path: name), to: target)
        created.append(target)
        lookup[name] = fresh
      }
      let result = flights.map { old -> Flight in
        var f = old.normalizedPorts()
        func ref(_ n: String) -> String { lookup[n] ?? n }
        f.tripCover = f.tripCover.map(ref)
        f.passFile = f.passFile.map(ref)
        f.log.photo = f.log.photo.map(ref)
        if var j = f.log.memory {
          j.photos = j.photos.map(ref)
          j.cover = j.cover.map(ref)
          for i in j.layers.indices where j.layers[i].kind == .photo {
            j.layers[i].value = ref(j.layers[i].value)
          }
          f.log.memory = j
        }
        return f
      }
      return (result, created)
    } catch {
      for u in created { try? fm.removeItem(at: u) }
      throw error
    }
  }
}
enum Pack {
  static let magic = Data("FLYLO025".utf8)
  static func temp() -> URL {
    FileManager.default.temporaryDirectory.appendingPathComponent(
      "Flylo-" + UUID().uuidString, isDirectory: true)
  }
  static func create(_ url: URL) throws -> FileHandle {
    guard
      FileManager.default.createFile(
        atPath: url.path, contents: nil, attributes: [.protectionKey: FileProtectionType.complete])
    else { throw SaveFault.space }
    return try FileHandle(forWritingTo: url)
  }
  static func write(_ s: Snapshot, root: URL, url: URL) throws {
    try s.validate()
    let h = try create(url)
    defer { try? h.close() }
    var digest = SHA256()
    func put(_ d: Data) throws {
      digest.update(data: d)
      try h.write(contentsOf: d)
    }
    func length(_ n: UInt64) throws { try put(withUnsafeBytes(of: n.bigEndian) { Data($0) }) }
    let header = try JSONEncoder().encode(s)
    guard header.count <= 64 * 1024 * 1024 else { throw SaveFault.space }
    try put(magic)
    try length(UInt64(header.count))
    try put(header)
    for n in s.files {
      try Task.checkCancellation()
      guard let input = try? FileHandle(forReadingFrom: root.appending(path: n)) else {
        throw SaveFault.missing
      }
      defer { try? input.close() }
      let size = try input.seekToEnd()
      guard size > 0 && size <= 128 * 1024 * 1024 else { throw SaveFault.missing }
      try input.seek(toOffset: 0)
      try length(size)
      var count = 0
      while let data = try input.read(upToCount: 1024 * 1024), !data.isEmpty {
        try put(data)
        count += data.count
      }
      guard UInt64(count) == size else { throw SaveFault.missing }
    }
    try h.write(contentsOf: Data(digest.finalize()))
    try h.synchronize()
  }
  static func read(_ url: URL) throws -> Staged {
    let h = try FileHandle(forReadingFrom: url)
    defer { try? h.close() }
    var digest = SHA256()
    func get(_ count: Int) throws -> Data {
      guard let d = try h.read(upToCount: count), d.count == count else { throw SaveFault.invalid }
      digest.update(data: d)
      return d
    }
    func size(_ limit: Int) throws -> Int {
      let n = try get(8).reduce(UInt64(0)) { $0 << 8 | UInt64($1) }
      guard n > 0, n <= UInt64(limit) else { throw SaveFault.invalid }
      return Int(n)
    }
    guard try get(magic.count) == magic else { throw SaveFault.invalid }
    let s = try JSONDecoder().decode(Snapshot.self, from: get(size(64 * 1024 * 1024)))
    try s.validate()
    let folder = temp()
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    do {
      for file in s.files {
        try Task.checkCancellation()
        var remaining = try size(128 * 1024 * 1024)
        let out = try create(folder.appending(path: file))
        defer { try? out.close() }
        while remaining > 0 {
          let chunk = min(remaining, 1024 * 1024)
          try out.write(contentsOf: get(chunk))
          remaining -= chunk
        }
      }
      guard try h.read(upToCount: 33) == Data(digest.finalize()) else { throw SaveFault.invalid }
      return Staged(snapshot: s, folder: folder)
    } catch {
      try? FileManager.default.removeItem(at: folder)
      throw error
    }
  }
}
enum FlightTable {
  static func rows(_ list: [Flight]) -> [[String]] {
    var data = [
      [
        "date", "flight", "from", "to", "airline", "aircraft", "seat", "departure_terminal",
        "arrival_terminal", "registration", "trip", "takeoff", "landing", "clock_basis",
        "takeoff_day_offset", "landing_day_offset", "airborne_minutes", "distance_km", "cabin",
        "gate",
      ]
    ]
    for f in list {
      data.append([
        f.day, f.number, f.from.code, f.to.code, f.airline, f.aircraft, f.seat,
        f.traveller.departure, f.traveller.arrival, f.registration, f.trip ?? "",
        f.log.values["TAKEOFF"] ?? "", f.log.values["LANDING"] ?? "", f.log.basis,
        String(f.log.day(.takeoff)), String(f.log.day(.landing)),
        AirTime.calculate(f, log: f.log).minutes.map(String.init) ?? "", String(f.distance),
        f.boarding?["cabin"] ?? "", f.boarding?["gate"] ?? "",
      ])
    }
    return data
  }
  static func csv(_ list: [Flight]) -> Data {
    csvRows(rows(list))
  }
  static func csvRows(_ table: [[String]]) -> Data {
    let body = table.map { row in
      row.map { v -> String in
        let clean = v.components(separatedBy: .newlines).joined(separator: " ").trimmingCharacters(
          in: .whitespaces)
        let q = clean.first.map { "=+-@".contains($0) } == true ? "'" + clean : clean
        return "\"" + q.replacingOccurrences(of: "\"", with: "\"\"") + "\""
      }.joined(separator: ",")
    }.joined(separator: "\r\n")
    return Data(("\u{feff}" + body).utf8)
  }
  static func xlsx(_ list: [Flight]) -> Data {
    let ns = "http://schemas.openxmlformats.org"
    let rel = ns + "/officeDocument/2006/relationships"
    func links(_ kind: String, _ part: String) -> String {
      "<Relationships xmlns='\(ns)/package/2006/relationships'><Relationship Id='rId1' Type='\(rel)/\(kind)' Target='\(part)'/></Relationships>"
    }
    var xml = "<worksheet xmlns='\(ns)/spreadsheetml/2006/main'><sheetData>"
    for (i, row) in rows(list).enumerated() {
      xml += "<row r='\(i+1)'>"
      for (j, val) in row.enumerated() {
        let text = val.components(separatedBy: .controlCharacters).joined(separator: " ")
          .replacingOccurrences(of: "&", with: "&amp;").replacingOccurrences(of: "<", with: "&lt;")
          .replacingOccurrences(of: ">", with: "&gt;")
        let address = String(UnicodeScalar(65 + j)!) + String(i + 1)
        xml += "<c r='\(address)' t='inlineStr'><is><t>\(text)</t></is></c>"
      }
      xml += "</row>"
    }
    xml += "</sheetData></worksheet>"
    let prefix = "application/vnd.openxmlformats-officedocument.spreadsheetml."
    let types =
      "<Types xmlns='\(ns)/package/2006/content-types'><Default Extension='rels' ContentType='application/vnd.openxmlformats-package.relationships+xml'/><Default Extension='xml' ContentType='application/xml'/><Override PartName='/xl/workbook.xml' ContentType='\(prefix)sheet.main+xml'/><Override PartName='/xl/worksheets/sheet1.xml' ContentType='\(prefix)worksheet+xml'/></Types>"
    let book =
      "<workbook xmlns='\(ns)/spreadsheetml/2006/main' xmlns:r='\(rel)'><sheets><sheet name='Flylo' sheetId='1' r:id='rId1'/></sheets></workbook>"
    let entries = [
      ("[Content_Types].xml", types), ("_rels/.rels", links("officeDocument", "xl/workbook.xml")),
      ("xl/workbook.xml", book),
      ("xl/_rels/workbook.xml.rels", links("worksheet", "worksheets/sheet1.xml")),
      ("xl/worksheets/sheet1.xml", xml),
    ]
    func little(_ n: Int, _ length: Int = 2) -> Data {
      Data((0..<length).map { UInt8(truncatingIfNeeded: n >> ($0 * 8)) })
    }
    var zip = Data()
    var directory = Data()
    for (file, content) in entries {
      let data = Data(content.utf8)
      let name = Data(file.utf8)
      let offset = zip.count
      let checksum = data.withUnsafeBytes {
        Int(crc32(0, $0.bindMemory(to: UInt8.self).baseAddress, UInt32(data.count)))
      }
      var header = little(20) + Data(count: 6) + little(33)
      header += little(checksum, 4)
      header += little(data.count, 4)
      header += little(data.count, 4)
      header += little(name.count)
      header += little(0)
      zip += little(0x0403_4b50, 4) + header + name + data
      directory += little(0x0201_4b50, 4) + little(20) + header
      directory += Data(count: 10) + little(offset, 4) + name
    }
    let start = zip.count
    zip += directory
    zip += little(0x0605_4b50, 4) + Data(count: 4)
    zip +=
      little(entries.count) + little(entries.count) + little(directory.count, 4) + little(start, 4)
      + little(0)
    return zip
  }
}
