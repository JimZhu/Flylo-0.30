import CryptoKit
import Foundation

enum SyncError: LocalizedError {
  case configuration, account, changed, invalid, attachment, missing, limit, space, setup
  var errorDescription: String? {
    switch self {
    case .configuration: return "当前是本机版。请用 Flylo iCloud 方案签名安装，原有记录会保留。"
    case .account: return "iCloud 账户不可用，请在系统设置中检查登录与 iCloud 权限。"
    case .changed: return "本机或云端在预览后发生了变化。请重新检查，已同步项目会自动核对。"
    case .invalid: return "记录格式或附件校验未通过，已停止本次同步。"
    case .attachment: return "存在同名但内容不同的照片，未覆盖原件。请先导出本地备份。"
    case .missing: return "云端缺少上次已同步的记录。请先检查账户和容器，未自动清空本机。"
    case .limit: return "单个航段的备份超过 48 MB，请先导出完整备份，再精简该航段的照片。"
    case .space: return "请先切换到可正常读取的个人票夹。"
    case .setup: return "iCloud 账户或容器已改变。已暂停自动同步，请核对账户后重新开启。"
    }
  }
}
enum CloudItem: Equatable {
  case flight(Flight)
  case profile(Pilot)
  case preference(Bool)
  static let person = "pilot", settings = "skipIntro"
  var id: String {
    switch self {
    case .flight(let f): return f.id.uuidString
    case .profile: return Self.person
    case .preference: return Self.settings
    }
  }
  var label: String {
    switch self {
    case .flight(let f): return "\(f.number)  \(f.from.code) → \(f.to.code) · \(f.day)"
    case .profile(let p): return "个人资料 · \(p.cards.count) 张会员卡"
    case .preference: return "跳过开场动画"
    }
  }
  var snapshot: Snapshot {
    switch self {
    case .flight(let f): return Snapshot(demo: false, list: [f])
    case .profile(let p): return Snapshot(demo: false, list: [], profile: p)
    case .preference(let skip): return Snapshot(demo: false, list: [], cloudSkip: skip)
    }
  }
  static func decode(_ s: Snapshot, id: String) throws -> Self {
    try s.validate()
    guard !s.demo else { throw SyncError.invalid }
    if id == person, let p = s.profile, s.list.isEmpty, s.cloudSkip == nil { return .profile(p) }
    if id == settings, let v = s.cloudSkip, s.list.isEmpty, s.profile == nil {
      return .preference(v)
    }
    guard s.list.count == 1, let f = s.list.first, f.id.uuidString == id, s.profile == nil,
      s.cloudSkip == nil
    else { throw SyncError.invalid }
    return .flight(f)
  }
  func fingerprint() throws -> String {
    var s = snapshot
    try s.validate()
    s.created = Date(timeIntervalSinceReferenceDate: 0)
    let enc = JSONEncoder()
    enc.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
    return Self.hash(try enc.encode(s))
  }
  static func hash(_ data: Data) -> String { Data(SHA256.hash(data: data)).base64EncodedString() }
}
struct CloudInputs: Equatable {
  let flights: [Flight]
  let pilot: Pilot
  let skip: Bool
  let includeProfile: Bool
  let includeSettings: Bool
  func items(base: [String: String]) throws -> [String: CloudItem] {
    var map = [String: CloudItem]()
    for f in flights {
      guard !f.sample, map[f.id.uuidString] == nil else { throw SyncError.invalid }
      map[f.id.uuidString] = .flight(f)
    }
    if includeProfile && (pilot != Pilot() || base[CloudItem.person] != nil) {
      map[CloudItem.person] = .profile(pilot)
    }
    if includeSettings && (skip || base[CloudItem.settings] != nil) {
      map[CloudItem.settings] = .preference(skip)
    }
    return map
  }
  func allows(_ key: String) -> Bool {
    if key == CloudItem.person { return includeProfile }
    if key == CloudItem.settings { return includeSettings }
    return UUID(uuidString: key) != nil
  }
}
enum SyncDirection: String, Codable {
  case upload = "上传本机版本"
  case download = "下载云端版本"
  case conflict = "两端不同"
  case removeHere = "移除本机记录"
  case removeThere = "移除云端记录"
}
struct SyncStep: Identifiable, Equatable {
  let id: String
  let label: String
  let action: SyncDirection
  let local: String?
  let remote: String?
  var review: Bool { action != .upload && action != .download }
  func choosing(local useLocal: Bool) -> SyncDirection {
    if useLocal { return local == nil ? .removeThere : .upload }
    return remote == nil ? .removeHere : .download
  }
}
struct SyncPlan {
  static let deleted = "removed"
  let items: [String: CloudItem]
  let steps: [SyncStep]
  let local: [String: String]
  let remote: [String: String]
  init(
    input: CloudInputs, base: [String: String], server: [String: String], labels: [String: String]
  ) throws {
    let map = try input.items(base: base)
    let hashes = try map.mapValues { try $0.fingerprint() }
    var changes = [SyncStep]()
    let keys = Set(hashes.keys).union(server.keys).union(base.keys).sorted()
    for k in keys where input.allows(k) {
      let l = hashes[k]
      let r = server[k] == Self.deleted ? nil : server[k]
      let b = base[k]
      if l == r { continue }
      let action: SyncDirection
      if b == nil {
        if l == nil {
          action = .download
        } else if server[k] == nil {
          action = .upload
        } else {
          action = .conflict
        }
      } else if server[k] == nil || (l != b && r != b) {
        action = .conflict
      } else if l == nil {
        action = .removeThere
      } else if r == nil {
        action = .removeHere
      } else if k == CloudItem.person
        && (input.pilot == Pilot() || r == (try? CloudItem.profile(Pilot()).fingerprint())
          || labels[k] != map[k]?.label)
      {
        action = .conflict
      } else {
        action = l == b ? .download : .upload
      }
      let title = map[k]?.label ?? labels[k] ?? k
      changes.append(SyncStep(id: k, label: title, action: action, local: l, remote: r))
    }
    items = map
    steps = changes
    local = hashes
    remote = server
  }
}
struct CloudLedger: Codable {
  var owner: String
  var base = [String: String]()
  var last: Date?
  func save(_ dir: URL) throws {
    try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    try JSONEncoder().encode(self).write(to: dir.appending(path: "cloud026.json"), options: .atomic)
  }
  static func read(_ dir: URL) throws -> Self? {
    let u = dir.appending(path: "cloud026.json")
    guard FileManager.default.fileExists(atPath: u.path) else { return nil }
    return try JSONDecoder().decode(Self.self, from: Data(contentsOf: u))
  }
}

// Images are immutable UUID files. Keep names stable across devices, reject collisions.
struct CloudFiles {
  var created = [URL]()
  mutating func install(_ stage: Staged, at root: URL) throws {
    let fm = FileManager.default
    try fm.createDirectory(at: root, withIntermediateDirectories: true)
    for n in stage.snapshot.files {
      let src = stage.folder.appending(path: n)
      let dst = root.appending(path: n)
      if fm.fileExists(atPath: dst.path) {
        guard fm.contentsEqual(atPath: src.path, andPath: dst.path) else {
          throw SyncError.attachment
        }
      } else {
        try fm.copyItem(at: src, to: dst)
        created.append(dst)
      }
    }
  }
  func rollback() { for file in created { try? FileManager.default.removeItem(at: file) } }
}
