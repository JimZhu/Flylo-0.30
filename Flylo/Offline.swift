#if os(iOS)
  import SwiftUI
  import Network

  @MainActor final class BrandCache: ObservableObject {
    static let shared = BrandCache()
    private let folder = URL.applicationSupportDirectory.appending(path: "FlyloBrands")
    private let session = LogoSource.session()
    private let monitor = NWPathMonitor()
    private var started = false
    private var wifi = false
    private var reachable = false
    private var priority: [String] = []
    private var lastTry: [String: Date] = [:]
    private var worker: Task<Void, Never>?
    private var memory: [String: UIImage] = [:]
    private var bundle: [String: Data] = [:]
    @Published private(set) var available = Set<String>()
    @Published private(set) var running = false
    @Published private(set) var message = ""
    var bundled: Int { bundle.count }
    var online: Bool { UserDefaults.standard.object(forKey: "brandNetwork") as? Bool ?? true }
    private init() {
      if let path = Bundle.main.url(forResource: "BrandPack", withExtension: "json") {
        // Pack validation runs in Checks. Decode only visible images on cold launch.
        if let data = try? Data(contentsOf: path, options: .mappedIfSafe) {
          bundle = (try? JSONDecoder().decode([String: Data].self, from: data)) ?? [:]
        }
      }
      available = Set(bundle.keys)
      try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
      var dir = folder
      var values = URLResourceValues()
      values.isExcludedFromBackup = true
      try? dir.setResourceValues(values)
      // Keep bundled marks after an update built on a disconnected Mac.
      let bundled = bundle
      let support = folder
      Task.detached(priority: .utility) {
        for (code, data) in bundled {
          let file = support.appending(path: code + ".png")
          if (try? Data(contentsOf: file)) != data { try? data.write(to: file, options: .atomic) }
        }
      }
      // Migrate v0.5 cache before the first screen is drawn, even in airplane mode.
      for (directory, prefix) in [(folder, ""), (URL.cachesDirectory, "flylo-brand-")] {
        for name in (try? FileManager.default.contentsOfDirectory(atPath: directory.path)) ?? []
        where name.hasPrefix(prefix) && name.hasSuffix(".png") {
          let code = String(name.dropFirst(prefix.count).dropLast(4))
          guard LogoSource.valid(code), !available.contains(code),
            let data = try? Data(contentsOf: directory.appending(path: name)),
            LogoSource.verified(data)
          else { continue }
          if prefix.isEmpty { available.insert(code) } else { save(data, code) }
        }
      }
    }
    private func save(_ data: Data, _ code: String) {
      do {
        try data.write(to: folder.appending(path: code + ".png"), options: .atomic)
        available.insert(code)
      } catch { message = "无法保存，请检查可用空间。" }
    }
    func image(_ code: String) -> UIImage? {
      guard LogoSource.valid(code) else { return nil }
      if let found = memory[code] { return found }
      guard available.contains(code) else { return UIImage(named: "Brand-" + code) }
      let result =
        bundle[code].flatMap { UIImage(data: $0) }
        ?? UIImage(contentsOfFile: folder.appending(path: code + ".png").path)
      memory[code] = result
      return result
    }
    private var custom: [String: PassDesign] = {
      guard let data = UserDefaults.standard.data(forKey: "flylo.styles") else { return [:] }
      return (try? PassDesign.parse(data)) ?? [:]
    }()
    func design(_ key: String) -> PassDesign? { custom[key] ?? PassDesign.builtin[key] }
    func purgeDownloaded() {
      for code in available where bundle[code] == nil {
        try? FileManager.default.removeItem(at: folder.appending(path: code + ".png"))
        try? FileManager.default.removeItem(
          at: URL.cachesDirectory.appending(path: "flylo-brand-" + code + ".png"))
      }
      for key in UserDefaults.standard.dictionaryRepresentation().keys
      where key.hasPrefix("flylo.ink.") { UserDefaults.standard.removeObject(forKey: key) }
      tints.removeAll()
      memory.removeAll()
      lastTry.removeAll()
      available = Set(bundle.keys)
    }
    func clearStyles() {
      custom = [:]
      UserDefaults.standard.removeObject(forKey: "flylo.styles")
    }
    func refreshStyles(_ endpoint: String) async throws -> Int {
      guard online, let url = URL(string: endpoint), url.scheme == "https", url.host != nil,
        url.user == nil, url.password == nil, url.query == nil
      else { throw SyncIssue("请使用不带账号及查询参数的 HTTPS 地址。") }
      let (stream, response) = try await session.bytes(from: url)
      guard (response as? HTTPURLResponse)?.statusCode == 200, response.url?.scheme == "https",
        response.expectedContentLength <= 128000
      else { throw SyncIssue("下载失败或票样包过大。") }
      var data = Data()
      for try await byte in stream {
        guard data.count < 128000 else { throw SyncIssue("票样包过大。") }
        data.append(byte)
      }
      let parsed = try PassDesign.parse(data)
      guard online else { throw CancellationError() }
      UserDefaults.standard.set(data, forKey: "flylo.styles")
      custom = parsed
      return parsed.count
    }
    private var tints = [String: String]()
    func tint(_ code: String) -> String? {
      if let color = tints[code] { return color }
      guard let data = bundle[code] ?? image(code)?.pngData(), let value = InkSampler.hex(data)
      else { return nil }
      tints[code] = value
      return value
    }
    func generate(_ code: String) async -> String? {
      guard code.count == 2, LogoSource.valid(code), online else { return tint(code) }
      if let cached = UserDefaults.standard.string(forKey: "flylo.ink." + code) {
        tints[code] = cached
        return cached
      }
      guard let data = await LogoSource.download(code, session: session), !Task.isCancelled, online,
        let value = InkSampler.hex(data)
      else { return tint(code) }
      if !available.contains(code) { save(data, code) }
      UserDefaults.standard.set(value, forKey: "flylo.ink." + code)
      tints[code] = value
      return value
    }
    func start(_ codes: [String]) {
      priority = LogoSource.unique(codes)
      if started {
        begin()
        return
      }
      started = true
      monitor.pathUpdateHandler = { [weak self] path in
        let connected = path.status == .satisfied
        let free =
          connected && !path.isExpensive && !path.isConstrained
          && (path.usesInterfaceType(.wifi) || path.usesInterfaceType(.wiredEthernet))
        Task { @MainActor in
          guard let self else { return }
          if !self.reachable || self.wifi != free { self.lastTry.removeAll() }
          self.wifi = free
          self.reachable = connected
          self.begin()
        }
      }
      monitor.start(queue: DispatchQueue(label: "Flylo.logo.network"))
    }
    func request(_ code: String) {
      guard code.count == 2, !available.contains(code), LogoSource.valid(code), online,
        !priority.contains(code)
      else { return }
      priority.insert(code, at: 0)
      begin()
    }
    func setting(_ enabled: Bool) {
      if enabled {
        lastTry.removeAll()
        begin()
      } else {
        worker?.cancel()
        message = ""
      }
    }
    func begin(manual: Bool = false) {
      guard online, !running else { return }
      guard reachable else {
        message = "当前离线，已保存的标志仍可使用。"
        return
      }
      if manual { lastTry.removeAll() }
      let full = manual || wifi
      let own = Set(priority)
      let list = LogoSource.unique(priority + (full ? LogoSource.codes : []))
      let targets = list.filter {
        $0.count == 2 && !available.contains($0)
          && lastTry[$0, default: .distantPast].timeIntervalSinceNow < -300
      }
      if targets.isEmpty {
        if list.allSatisfy({ available.contains($0) }) { message = "" }
        return
      }
      running = true
      message = ""
      worker = Task {
        defer {
          running = false
          worker = nil
          if online && reachable
            && (priority.contains(where: {
              $0.count == 2 && !available.contains($0) && lastTry[$0] == nil
            })
              || (!full && wifi))
          {
            begin()
          }
        }
        for i in stride(from: 0, to: targets.count, by: 6) {
          guard online, !Task.isCancelled, reachable else { return }
          let slice = Array(targets.dropFirst(i).prefix(6))
          for code in slice { lastTry[code] = Date() }
          let onlyFree = !manual && slice.contains(where: { !own.contains($0) })
          if onlyFree && !wifi {
            for key in slice { lastTry[key] = nil }
            return
          }
          let result = await LogoSource.batch(slice, session: session, unmetered: onlyFree)
          for (code, data) in result { save(data, code) }
        }
        if message.isEmpty && list.contains(where: { !available.contains($0) }) {
          message = "部分标志未获取，可联网后重试。"
        }
      }
    }
  }
  struct OfflineBrands: View {
    let flights: [Flight]
    @ObservedObject private var cache = BrandCache.shared
    @AppStorage("brandNetwork") private var online = true
    var body: some View {
      let own = LogoSource.unique(flights.map(\.airlineCode))
      let all = LogoSource.unique(own + LogoSource.codes)
      let ready = all.filter { cache.available.contains($0) }.count
      let missing = own.filter { !cache.available.contains($0) }
      Section {
        Toggle("在线加载航司标志", isOn: $online)
        NavigationLink("票样设置") { StyleConnection() }
        LabeledContent("我的航司", value: "\(own.count-missing.count) / \(own.count)")
        if !missing.isEmpty {
          Text("待下载  " + missing.joined(separator: " · ")).font(.caption).foregroundStyle(
            .secondary)
        }
        LabeledContent("全部离线标志", value: "\(ready) / \(all.count)")
        ProgressView(value: Double(ready), total: Double(all.count)).tint(.ember)
        if ready < all.count {
          Button {
            cache.begin(manual: true)
          } label: {
            Label(cache.running ? "正在保存到本机…" : "补齐缺失标志（可用蜂窝网络）", systemImage: "arrow.down.circle")
          }.disabled(!online || cache.running)
          if online && !cache.message.isEmpty {
            Text(cache.message).font(.footnote).foregroundStyle(.secondary)
          }
        }
      } header: {
        Text("离线登机牌")
      } footer: {
        Text(
          "安装包内含 \(cache.bundled) 个标志。开启后优先加载收藏中的航司，普通 Wi-Fi 或有线网络下自动补齐其他航司。仅按航司代码请求图片。关闭后仍可使用本机已保存的标志。"
        )
      }
    }
  }
#endif
