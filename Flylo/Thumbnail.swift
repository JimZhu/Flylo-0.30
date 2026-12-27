import Foundation
import ImageIO

enum Thumbnail {
  nonisolated static func decode(url: URL?, data: Data?, maxSize: Int) -> CGImage? {
    let src: CGImageSource?
    let options = [kCGImageSourceShouldCache: false] as CFDictionary
    if let data {
      src = CGImageSourceCreateWithData(data as CFData, options)
    } else if let url {
      src = CGImageSourceCreateWithURL(url as CFURL, options)
    } else {
      return nil
    }
    guard let src, CGImageSourceGetCount(src) > 0 else { return nil }
    return CGImageSourceCreateThumbnailAtIndex(
      src, 0,
      [
        kCGImageSourceCreateThumbnailFromImageAlways: true,
        kCGImageSourceCreateThumbnailWithTransform: true,
        kCGImageSourceShouldCacheImmediately: true,
        kCGImageSourceThumbnailMaxPixelSize: maxSize,
      ] as CFDictionary)
  }
}
