import Foundation

@main struct Prepare {
  static func alliances(_ folder: URL) async {
    guard ProcessInfo.processInfo.environment["FLYLO_OFFLINE"] != "1" else { return }
    let path = folder.appendingPathComponent("AllianceMarks.json")
    var entries =
      (try? JSONDecoder().decode([String: Data].self, from: Data(contentsOf: path))) ?? [:]
    let session = LogoSource.session()
    defer { session.invalidateAndCancel() }
    let count = entries.count
    await withTaskGroup(of: (String, Data?).self) { group in
      let makers = [
        "Embraer": "commons/thumb/5/54/Embraer_logo.svg/330px-Embraer_logo.svg.png",
        "ATR": "commons/thumb/7/74/ATR_logo_2015.svg/330px-ATR_logo_2015.svg.png",
        "Sukhoi": "commons/thumb/3/35/Sukhoi_logo.svg/330px-Sukhoi_logo.svg.png",
        "COMAC":
          "en/thumb/c/c1/Commercial_Aircraft_Corporation_of_China_logo.svg/330px-Commercial_Aircraft_Corporation_of_China_logo.svg.png",
      ]
      for (key, path) in makers where entries[key] == nil {
        group.addTask {
          guard let url = URL(string: "https://thumb.wikimedia.org/wikipedia/" + path),
            let (bytes, response) = try? await session.data(
              for: URLRequest(url: url, timeoutInterval: 5)),
            (response as? HTTPURLResponse)?.statusCode == 200, LogoSource.verified(bytes)
          else { return (key, nil) }
          return (key, bytes)
        }
      }
      for key in ["star-alliance", "skyteam", "oneworld"] where entries[key] == nil {
        group.addTask {
          let kind = key == "oneworld" ? "icon" : "icon-dark"
          guard
            let url = URL(
              string: "https://soaringsymbols.org/api/alliances/\(key)/\(kind).png?size=192"),
            let (bytes, response) = try? await session.data(
              for: URLRequest(url: url, timeoutInterval: 4)),
            (response as? HTTPURLResponse)?.statusCode == 200, LogoSource.verified(bytes)
          else { return (key, nil) }
          return (key, bytes)
        }
      }
      for await (key, data) in group { entries[key] = data }
    }
    if count != entries.count { try? LogoSource.write(entries, to: path) }
  }
  static func main() async throws {
    let folder = URL(fileURLWithPath: CommandLine.arguments[1])
    async let prepareAlliances: Void = alliances(folder)
    let destination = folder.appendingPathComponent("BrandPack.json")
    var pack = LogoSource.read(destination)
    let original = pack.count
    for code in LogoSource.codes {
      if let file = try? Data(contentsOf: folder.appendingPathComponent("Brand-" + code + ".png")),
        LogoSource.verified(file)
      {
        pack[code] = file
      }
    }
    let missing = LogoSource.codes.filter { pack[$0] == nil }
    if ProcessInfo.processInfo.environment["FLYLO_OFFLINE"] != "1" {
      let until = Date().addingTimeInterval(24)
      let session = LogoSource.session()
      defer { session.invalidateAndCancel() }
      for i in stride(from: 0, to: missing.count, by: 8) {
        if Date() >= until { break }
        let result = await LogoSource.batch(
          Array(missing.dropFirst(i).prefix(8)), session: session, unmetered: false)
        if i == 0 && result.isEmpty { break }
        pack.merge(result) { old, _ in old }
      }
    }
    if pack.count != original || pack != LogoSource.read(destination) {
      try LogoSource.write(pack, to: destination)
    }
    await prepareAlliances
    print(
      "Flylo: \(pack.count)/\(LogoSource.codes.count) airline images in bundle. Remaining images can download in the app."
    )
  }
}
