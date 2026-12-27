import ImageIO
import SwiftUI

enum InkSampler {
  static func hex(_ data: Data) -> String? {
    guard LogoSource.verified(data), let source = CGImageSourceCreateWithData(data as CFData, nil),
      let image = CGImageSourceCreateImageAtIndex(source, 0, nil)
    else { return nil }
    var pixels = [UInt8](repeating: 0, count: 64 * 64 * 4)
    pixels.withUnsafeMutableBytes { p in
      guard
        let ctx = CGContext(
          data: p.baseAddress, width: 64, height: 64, bitsPerComponent: 8, bytesPerRow: 256,
          space: CGColorSpaceCreateDeviceRGB(),
          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
      else { return }
      ctx.draw(image, in: CGRect(x: 0, y: 0, width: 64, height: 64))
    }
    var bins = [Int: Int]()
    for i in stride(from: 0, to: pixels.count, by: 4) where pixels[i + 3] > 220 {
      let r = Int(pixels[i])
      let g = Int(pixels[i + 1])
      let b = Int(pixels[i + 2])
      let saturation = max(r, g, b) - min(r, g, b)
      guard saturation > 32 else { continue }
      bins[(r / 16) * 256 + (g / 16) * 16 + b / 16, default: 0] += saturation
    }
    guard let top = bins.max(by: { $0.value == $1.value ? $0.key < $1.key : $0.value < $1.value }),
      top.value > 1000
    else { return nil }
    let rgb = [top.key / 256 * 16 + 8, top.key / 16 % 16 * 16 + 8, top.key % 16 * 16 + 8]
    let scale = min(1, 108.0 / Double((rgb[0] * 30 + rgb[1] * 59 + rgb[2] * 11) / 100))
    return rgb.map { String(format: "%02X", Int(Double($0) * scale)) }.joined()
  }
}

// Versioned, data-only templates. Remote data cannot supply executable code, text or external images.
struct PassDesign: Codable, Equatable {
  let layout: String
  let ink: String
  let stripe: String
  var accent: Int { Int(stripe, radix: 16) ?? 0 }
  var main: Int { Int(ink, radix: 16) ?? 0 }
  static func parse(_ data: Data) throws -> [String: PassDesign] {
    struct Pack: Decodable {
      let version: Int
      let styles: [String: PassDesign]
    }
    let invalid = SyncIssue("票样包不兼容，已保留上次版本。")
    guard data.count <= 128000, let p = try? JSONDecoder().decode(Pack.self, from: data),
      p.version == 1, !p.styles.isEmpty, p.styles.count <= 500
    else { throw invalid }
    for (key, value) in p.styles {
      guard LogoSource.valid(key), ["route", "classic", "compact"].contains(value.layout) else {
        throw invalid
      }
      for s in [value.ink, value.stripe] {
        guard s.range(of: "^[0-9A-Fa-f]{6}$", options: .regularExpression) != nil else {
          throw invalid
        }
      }
      let color = value.main
      guard ((color >> 16) * 30 + ((color >> 8) & 255) * 59 + (color & 255) * 11) < 15500 else {
        throw invalid
      }
    }
    return p.styles
  }
  static let builtin: [String: PassDesign] = [
    "CZ": PassDesign(layout: "route", ink: "00657E", stripe: "C62840"),
    "ZH": PassDesign(layout: "compact", ink: "AC1C27", stripe: "D8B063"),
    "MF": PassDesign(layout: "route", ink: "174777", stripe: "28A9C8"),
    "9D": PassDesign(layout: "route", ink: "173552", stripe: "C3974E"),
    "BR": PassDesign(layout: "route", ink: "006B4B", stripe: "EA7628"),
    "JL": PassDesign(layout: "compact", ink: "A2192D", stripe: "C51231"),
    "AC": PassDesign(layout: "compact", ink: "262930", stripe: "BD2335"),
  ]
  static func unpack(_ raw: String?) -> PassDesign? {
    guard let s = raw, let value = try? JSONDecoder().decode(PassDesign.self, from: Data(s.utf8))
    else { return nil }
    return value
  }
  var packed: String? {
    (try? JSONEncoder().encode(self)).flatMap { String(data: $0, encoding: .utf8) }
  }
}
