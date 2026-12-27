import CloudKit
import SwiftUI

struct CloudReview {
  let input: CloudInputs
  let plan: SyncPlan
  let records: [String: CKRecord]
  let ledger: CloudLedger
  let cloud: CloudBridge
  var count: Int {
    records.values.filter {
      UUID(uuidString: $0.recordID.recordName) != nil
        && $0["fingerprint"] as? String != SyncPlan.deleted
    }.count
  }
}
struct CloudBridge {
  #if FLYLO_CLOUD
    static let configured = true
  #else
    static let configured = false
  #endif
  let container: CKContainer
  let zone = CKRecordZone(zoneName: "FlyloPersonal026")
  var db: CKDatabase { container.privateCloudDatabase }
  init() throws {
    guard Self.configured, let bundle = Bundle.main.bundleIdentifier else {
      throw SyncError.configuration
    }
    container = CKContainer(identifier: "iCloud." + bundle)
  }
  func owner() async throws -> String {
    guard try await container.accountStatus() == .available else { throw SyncError.account }
    let user = try await container.userRecordID()
    return CloudItem.hash(
      Data(((container.containerIdentifier ?? "") + "|" + user.recordName).utf8))
  }
  func review(input: CloudInputs, root: URL, allowNew: Bool) async throws -> CloudReview {
    let who = try await owner()
    let previous = try CloudLedger.read(root)
    if !allowNew && previous?.owner != who { throw SyncError.setup }
    let ledger = previous?.owner == who ? previous! : CloudLedger(owner: who)
    do { _ = try await db.recordZone(for: zone.zoneID) } catch let e as CKError
      where e.code == .zoneNotFound || e.code == .userDeletedZone
    {
      if !allowNew { throw SyncError.setup }
      _ = try await db.save(zone)
    }
    var token: CKServerChangeToken?
    var records = [String: CKRecord]()
    repeat {
      try Task.checkCancellation()
      let page = try await db.recordZoneChanges(
        inZoneWith: zone.zoneID, since: token, desiredKeys: ["fingerprint", "caption"],
        resultsLimit: 200)
      for (id, result) in page.modificationResultsByID {
        let record = try result.get().record
        guard record.recordType == "FlyloEntry", record["fingerprint"] as? String != nil else {
          throw SyncError.invalid
        }
        records[id.recordName] = record
      }
      for removed in page.deletions { records[removed.recordID.recordName] = nil }
      token = page.changeToken
      if !page.moreComing { break }
    } while true
    let plan = try SyncPlan(
      input: input, base: ledger.base,
      server: records.mapValues { $0["fingerprint"] as? String ?? "" },
      labels: records.mapValues { $0["caption"] as? String ?? "航班" })
    return CloudReview(input: input, plan: plan, records: records, ledger: ledger, cloud: self)
  }
  func put(_ step: SyncStep, from review: CloudReview, root: URL) async throws {
    let record =
      review.records[step.id]
      ?? CKRecord(
        recordType: "FlyloEntry", recordID: CKRecord.ID(recordName: step.id, zoneID: zone.zoneID))
    let temp = Pack.temp()
    defer { try? FileManager.default.removeItem(at: temp) }
    if let item = review.plan.items[step.id] {
      try FileManager.default.createDirectory(at: temp, withIntermediateDirectories: true)
      let file = temp.appending(path: "record.flylo")
      let files = item.snapshot.files
      let bytes = try files.reduce(0) { acc, n in
        acc + (try root.appending(path: n).resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0)
      }
      guard bytes <= 48 * 1024 * 1024 else { throw SyncError.limit }
      try Pack.write(item.snapshot, root: root, url: file)
      guard (try file.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0) <= 48 * 1024 * 1024
      else { throw SyncError.limit }
      record["payload"] = CKAsset(fileURL: file)
      record["caption"] = item.label as NSString
      record["fingerprint"] = review.plan.local[step.id] as NSString?
    } else {
      record["payload"] = nil
      record["caption"] = nil
      record["fingerprint"] = SyncPlan.deleted as NSString
    }
    try Task.checkCancellation()
    let result = try await db.modifyRecords(
      saving: [record], deleting: [], savePolicy: .ifServerRecordUnchanged, atomically: true)
    guard let saved = result.saveResults[record.recordID] else { throw SyncError.changed }
    _ = try saved.get()
  }
  func get(_ step: SyncStep, from review: CloudReview) async throws -> Staged {
    guard let header = review.records[step.id] else { throw SyncError.changed }
    let record = try await db.record(for: header.recordID)
    guard record.recordChangeTag == header.recordChangeTag,
      let asset = record["payload"] as? CKAsset, let url = asset.fileURL
    else { throw SyncError.changed }
    let stage = try Pack.read(url)
    do {
      let item = try CloudItem.decode(stage.snapshot, id: step.id)
      guard try item.fingerprint() == step.remote else { throw SyncError.invalid }
      return stage
    } catch {
      stage.remove()
      throw error
    }
  }
}
