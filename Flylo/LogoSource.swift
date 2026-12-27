import Foundation
import ImageIO

enum LogoSource {
  static let china = """
    9D KG VC GL SP JC MU CA CZ HU ZH MF 3U HO FM 9C SC KN G5 GS 8L BK JD PN EU NS QW GJ DR AQ UQ FU TV KY
    OQ DZ GX GT Y8 RY LT GY A6 CN JR 9H CX HX UO HB NX CI BR JX IT AE B7
    """
  static let world = """
    LM ZL QQ FG F2 4Z P4 8B FV YT PW SQ NH EK TG LA JL MM GK BC 7G ZG HD NU 6J KE OZ 7C LJ TW RS BX YP
    MH AK D7 OD FY TR 3K VN VJ QH FD XJ SL DD PG GA QG JT ID QZ PR 5J Z2 BI K6
    AI IX 6E SG QP UK UL PK BG RA WY QR EY FZ SV GF RJ KU ME LY G9 XY J9 TK PC XQ
    LH LX OS SN EN EW 4Y DE AF KL BA VS IB VY UX AY SK DY FI TP AZ A3 LO OK RO JU BT
    OU FB KM CY U2 FR W6 LS HV TO OR WK LG NO V7 D8 SU S7 DP UT U6 HY KC J2
    JS 4B UA AA DL WN AS HA B6 NK F9 G4 SY AC WS PD TS AM Y4 VB CM AV AR AD G3 JA H2
    3L 4N 5N 5T 5Z 8M 9K 9X A2 AH BJ BZ CG EI GZ HM JY KP KX NF QV S4 TM TU WF XK XZ YN
    QF VA JQ NZ FJ TN SB PX ET MS SA AT KQ WB MK DT FA
    """
  static let regional = ["GA-CT", "GA-FL", "GA-HB", "GA-KX"]
  static func valid(_ code: String) -> Bool {
    regional.contains(code)
      || code.utf8.count == 2
        && code.utf8.allSatisfy { (65...90).contains($0) || (48...57).contains($0) }
  }
  static func unique(_ input: [String]) -> [String] {
    var seen = Set<String>()
    return input.filter { valid($0) && seen.insert($0).inserted }
  }
  static let codes =
    unique(
      ("MU SQ CA CZ CX NH EK TG LA " + china + " " + world).split(whereSeparator: {
        $0.isWhitespace
      })
      .map(String.init)) + regional
  static func verified(_ d: Data) -> Bool {
    guard d.count < 300000, d.starts(with: [137, 80, 78, 71, 13, 10, 26, 10]),
      let src = CGImageSourceCreateWithData(d as CFData, nil),
      CGImageSourceGetStatus(src) == .statusComplete,
      let meta = CGImageSourceCopyPropertiesAtIndex(src, 0, nil) as? [CFString: Any],
      let w = meta[kCGImagePropertyPixelWidth] as? Int,
      let h = meta[kCGImagePropertyPixelHeight] as? Int,
      (24...512).contains(w), (8...512).contains(h),
      let image = CGImageSourceCreateImageAtIndex(
        src, 0, [kCGImageSourceShouldCacheImmediately: true] as CFDictionary),
      image.width == w, CGImageSourceGetStatusAtIndex(src, 0) == .statusComplete
    else { return false }
    return true
  }
  static func read(_ url: URL) -> [String: Data] {
    guard let d = try? Data(contentsOf: url),
      let items = try? JSONDecoder().decode([String: Data].self, from: d)
    else { return [:] }
    return items.filter { valid($0.key) && verified($0.value) }
  }
  static func write(_ items: [String: Data], to url: URL) throws {
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.sortedKeys]
    try encoder.encode(items).write(to: url, options: .atomic)
  }
  static func download(_ code: String, session: URLSession, unmetered: Bool = false) async -> Data?
  {
    guard code.count == 2, valid(code) else { return nil }
    for base in [
      "https://www.gstatic.com/flights/airline_logos/70px/", "https://images.kiwi.com/airlines/64/",
      "https://pics.avs.io/100/100/",
    ] {
      guard !Task.isCancelled, let url = URL(string: base + code + ".png") else { return nil }
      var request = URLRequest(url: url, timeoutInterval: 4)
      request.allowsExpensiveNetworkAccess = !unmetered
      request.allowsConstrainedNetworkAccess = !unmetered
      request.allowsCellularAccess = !unmetered
      guard let (data, response) = try? await session.data(for: request),
        (response as? HTTPURLResponse)?.statusCode == 200, verified(data)
      else { continue }
      return data
    }
    return nil
  }
  static func session() -> URLSession {
    let config = URLSessionConfiguration.ephemeral
    config.httpShouldSetCookies = false
    config.timeoutIntervalForResource = 6
    config.httpMaximumConnectionsPerHost = 6
    return URLSession(configuration: config)
  }
  static func batch(_ codes: [String], session: URLSession, unmetered: Bool) async -> [String: Data]
  {
    await withTaskGroup(of: (String, Data?).self) { group in
      for code in codes {
        group.addTask { (code, await download(code, session: session, unmetered: unmetered)) }
      }
      var results: [String: Data] = [:]
      for await (key, value) in group { results[key] = value }
      return results
    }
  }
}
