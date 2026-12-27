import Foundation

struct LoyaltyCard: Codable, Identifiable, Equatable {
  var id = UUID()
  var carrier = "", program = "", member = "", tier = "", level = "", expiry = ""
  var fields: [String: String] {
    ["program": program, "member": member, "tier": tier, "level": level]
  }
  var masked: String {
    "•••• " + (member.count > 4 ? String(member.suffix(4)) : String(member.suffix(1)))
  }
  var traveller: Traveller { Traveller(data: fields, code: carrier) }
  static func date(_ date: Date) -> String {
    let f = DateFormatter()
    f.locale = Locale(identifier: "en_US_POSIX")
    f.calendar = Calendar(identifier: .gregorian)
    f.dateFormat = "yyyy-MM-dd"
    return f.string(from: date)
  }
  func valid(on day: String) -> Bool { expiry.isEmpty || expiry >= day }
}
struct Pilot: Codable, Equatable {
  var nickname = "", passenger = "", city = "", home = "", seat = "无偏好", avatar = "airplane",
    autoFill = true
  var cards: [LoyaltyCard] = []
  func match(_ carrier: String, on day: String) -> LoyaltyCard? {
    guard autoFill, !carrier.isEmpty else { return nil }
    let eligible = cards.filter { $0.carrier == carrier && $0.valid(on: day) }
    return eligible.count == 1 ? eligible.first : nil
  }
  func write(to file: URL) throws {
    try FileManager.default.createDirectory(
      at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
    #if os(macOS)
      try JSONEncoder().encode(self).write(to: file, options: .atomic)
    #else
      try JSONEncoder().encode(self).write(to: file, options: [.atomic, .completeFileProtection])
    #endif
  }
}
