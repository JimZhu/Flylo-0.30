import CloudKit
import SwiftUI

@MainActor final class SyncSession: ObservableObject {
  @Published private(set) var enabled =
    UserDefaults.standard.bool(forKey: "cloud026.enabled") && CloudBridge.configured
  @Published private(set) var profile = UserDefaults.standard.bool(forKey: "cloud026.profile")
  @Published private(set) var prefs = UserDefaults.standard.bool(forKey: "cloud026.settings")
  @Published var automatic = UserDefaults.standard.bool(forKey: "cloud026.automatic") {
    didSet { UserDefaults.standard.set(automatic, forKey: "cloud026.automatic") }
  }
  @Published private(set) var busy = false
  @Published var note = ""
  @Published var preview: CloudReview?
  @Published var choices = [String: Bool]()
  @Published var last: Date?
  @Published var progress = 0.0
  @Published var stepText = ""
  private var accountGeneration = 0
  func accountChanged() {
    accountGeneration += 1
    stop()
    note = SyncError.setup.localizedDescription
  }
  var pending: [SyncStep] { preview?.plan.steps.filter { $0.review } ?? [] }
  var ready: Bool { preview != nil && pending.allSatisfy { choices[$0.id] != nil } }
  init() { last = (try? CloudLedger.read(Archive.folder))?.last }
  func input(_ store: Archive) -> CloudInputs {
    CloudInputs(
      flights: store.flights, pilot: store.pilot,
      skip: UserDefaults.standard.bool(forKey: "skipIntro"), includeProfile: profile,
      includeSettings: prefs)
  }
  func scope(_ p: Bool, _ s: Bool) {
    guard !busy else { return }
    profile = p
    prefs = s
    UserDefaults.standard.set(p, forKey: "cloud026.profile")
    UserDefaults.standard.set(s, forKey: "cloud026.settings")
    preview = nil
    choices = [:]
    note = "范围已调整，检查差异并确认后生效。"
    if enabled { automatic = false }
  }
  func stop() {
    enabled = false
    automatic = false
    preview = nil
    choices = [:]
    UserDefaults.standard.set(false, forKey: "cloud026.enabled")
    note = "已关闭同步，本机与 iCloud 中已保存的记录均保留。"
  }
  func report(_ error: Error) {
    if error is CancellationError {
      note = "同步中断，下次会重新核对。"
      return
    }
    if let e = error as? SyncError {
      if case .setup = e { stop() }
      note = e.localizedDescription
      return
    }
    if let e = error as? CKError {
      switch e.code {
      case .networkFailure, .networkUnavailable, .serviceUnavailable, .requestRateLimited:
        note = "暂时无法连接 iCloud。记录仍在本机，稍后再试。"
      case .quotaExceeded: note = "iCloud 空间不足，请清理后重试。"
      case .notAuthenticated: note = SyncError.account.localizedDescription
      case .serverRecordChanged, .unknownItem: note = SyncError.changed.localizedDescription
      case .badContainer, .permissionFailure, .missingEntitlement:
        note = "请检查签名团队、iCloud 容器与 CloudKit 权限。"
      default: note = "iCloud 暂未完成同步（\(e.code.rawValue)），请检查配置与网络后重试。"
      }
    } else {
      note = error.localizedDescription
    }
  }
  func check(_ store: Archive, auto: Bool = false) async {
    guard !busy, store.readable, !store.showcasing,
      !auto || (enabled && automatic && preview == nil)
    else { return }
    busy = true
    defer { busy = false }
    preview = nil
    choices = [:]
    progress = 0
    note = ""
    stepText = "正在核对 iCloud…"
    do {
      let generation = accountGeneration
      let model = input(store)
      let result = try await CloudBridge().review(
        input: model, root: store.root, allowNew: !enabled)
      try Task.checkCancellation()
      guard generation == accountGeneration else { throw SyncError.setup }
      guard input(store) == model, !store.showcasing else { throw SyncError.changed }
      preview = result
      if auto && pending.isEmpty {
        try await apply(store, result)
      } else {
        note = pending.isEmpty ? "请核对同步范围，确认前不会传输航班附件。" : "有 \(pending.count) 项需要选择版本，本次同步已暂停。"
      }
    } catch {
      preview = nil
      report(error)
    }
  }
  func confirm(_ store: Archive) async {
    guard let review = preview, ready, !busy else { return }
    busy = true
    defer { busy = false }
    do { try await apply(store, review) } catch {
      preview = nil
      report(error)
    }
  }
  private func apply(_ store: Archive, _ review: CloudReview) async throws {
    let generation = accountGeneration
    let cloud = review.cloud
    let model = review.input
    let root = store.root
    var base = review.ledger
    var files = CloudFiles()
    var rows = model.flights
    var person = model.pilot
    var skip = model.skip
    let actions = review.plan.steps
    var downloaded = 0
    var uploaded = 0
    let previous = base.base
    base.base = previous.filter { !model.allows($0.key) }
    for (key, digest) in review.plan.local { base.base[key] = digest }
    func validate() throws {
      try Task.checkCancellation()
      guard generation == accountGeneration else { throw SyncError.setup }
      guard store.readable, !store.showcasing, input(store) == model else {
        throw SyncError.changed
      }
    }
    do {
      try validate()
      guard try await cloud.owner() == base.owner else { throw SyncError.setup }
      // A manual preview may have stayed open while another phone saved changes.
      if actions.contains(where: { $0.review }) {
        let fresh = try await cloud.review(input: model, root: root, allowNew: !enabled)
        guard fresh.ledger.owner == base.owner, fresh.plan.remote == review.plan.remote else {
          throw SyncError.changed
        }
      }
      for (index, step) in actions.enumerated() {
        try validate()
        let direction: SyncDirection
        if step.review {
          guard let choice = choices[step.id] else { throw SyncError.changed }
          direction = step.choosing(local: choice)
        } else {
          direction = step.action
        }
        progress = Double(index) / Double(actions.count)
        stepText = "\(direction.rawValue) · \(index+1) / \(actions.count)"
        switch direction {
        case .conflict: throw SyncError.changed
        case .upload, .removeThere:
          try await cloud.put(step, from: review, root: root)
          uploaded += 1
        case .removeHere:
          rows.removeAll { $0.id.uuidString == step.id }
          base.base[step.id] = nil
          downloaded += 1
        case .download:
          let stage = try await cloud.get(step, from: review)
          defer { stage.remove() }
          let item = try CloudItem.decode(stage.snapshot, id: step.id)
          switch item {
          case .flight(let f):
            let current = files
            files = try await Task.detached {
              var next = current
              do {
                try next.install(stage, at: root)
                return next
              } catch {
                next.rollback()
                throw error
              }
            }.value
            if let i = rows.firstIndex(where: { $0.id == f.id }) {
              rows[i] = f
            } else {
              rows.append(f)
            }
          case .profile(let p): person = p
          case .preference(let value): skip = value
          }
          base.base[step.id] = step.remote
          downloaded += 1
        }
      }
      guard try await cloud.owner() == base.owner else { throw SyncError.setup }
      try validate()
      if person != model.pilot && !store.update(person) { throw SaveFault.space }
      if rows != model.flights {
        let chosen = store.selected.flatMap { id in rows.contains(where: { $0.id == id }) ? id : nil
        }
        if !store.commit(rows.sorted { $0.day > $1.day }, select: chosen) {
          if person != model.pilot { _ = store.update(model.pilot) }
          throw SaveFault.space
        }
      }
      if skip != model.skip { UserDefaults.standard.set(skip, forKey: "skipIntro") }
    } catch {
      files.rollback()
      throw error
    }
    base.last = Date()
    try base.save(root)
    enabled = true
    UserDefaults.standard.set(true, forKey: "cloud026.enabled")
    last = base.last
    choices = [:]
    preview = nil
    progress = 1
    note = actions.isEmpty ? "两端记录一致。" : "已同步 · 云端更新 \(uploaded) 项，本机更新 \(downloaded) 项。"
  }
}
