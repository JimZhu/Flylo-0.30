import AVFoundation
import ImageIO
import SwiftUI

struct StoryData {
  let rows: [Flight]
  let title: String
  let km, airports, airlines: Int
  let time: AirTotals
  init(_ list: [Flight], year: String) {
    title = year.isEmpty ? "全部年份" : year
    rows = list.filter { year.isEmpty || $0.day.hasPrefix(year + "-") }.sorted {
      ($0.day, $0.number) < ($1.day, $1.number)
    }
    km = rows.reduce(0) { $0 + $1.distance }
    airports = Set(rows.flatMap { [$0.from.code, $0.to.code] }).count
    airlines = Set(rows.map(\.airlineCode)).subtracting([""]).count
    time = AirTotals(rows)
  }
}
struct StoryFrame: View {
  let data: StoryData
  let flight: Flight
  var progress = 1.0
  var report = false
  var body: some View {
    VStack(spacing: 0) {
      HStack {
        Text("Flylo").font(.system(size: 24, weight: .bold, design: .rounded))
        Spacer()
        Text(flight.sample ? "DEMO   /   " + data.title : data.title).font(
          .system(size: 14, weight: .semibold, design: .monospaced)
        ).foregroundStyle(Color.ember)
      }
      Spacer()
      Text(report ? "\(data.km.formatted()) km" : flight.from.code + " → " + flight.to.code).font(
        .system(size: 40, weight: .bold, design: .rounded)
      ).lineLimit(1).minimumScaleFactor(0.55)
      Text(
        report ? "飞行足迹   /   FLIGHT JOURNAL" : flight.from.mapName + "   →   " + flight.to.mapName
      ).font(.system(size: 15)).foregroundStyle(.white.opacity(0.78)).lineLimit(1)
        .minimumScaleFactor(0.55)
      Orb(
        lon: flight.focus.x, lat: flight.focus.y, zoom: 1, progress: progress,
        flights: report ? data.rows : [flight], active: flight.id, replay: true
      ).frame(width: 338, height: 338)
      if report {
        HStack {
          metric("航段", data.rows.count)
          metric("机场", data.airports)
          metric("航司", data.airlines)
        }
        Divider().overlay(.white.opacity(0.2)).padding(.vertical, 16)
        Text(
          data.time.valid == 0
            ? "暂无完整飞行时刻" : AirTime.format(data.time.minutes) + "  ·  已记录 \(data.time.valid) 段"
        )
        .font(.system(size: 14, weight: .medium))
      } else {
        Text(flight.number + "    /    " + flight.day).font(
          .system(size: 19, weight: .bold, design: .monospaced))
        Text([flight.airline, flight.aircraft].filter { !$0.isEmpty }.joined(separator: "   ·   "))
          .font(.system(size: 15)).lineLimit(1).minimumScaleFactor(0.6).padding(.vertical, 12)
        ProgressView(value: progress).tint(Color.ember)
        Text("\(flight.distance.formatted()) km   ·   大圆航线示意").font(.system(size: 12))
          .foregroundStyle(.secondary).padding(.top, 14)
      }
      Spacer()
    }.padding(24).frame(width: 360, height: 640).foregroundStyle(.white)
      .background(
        LinearGradient(
          colors: [Color(red: 0.04, green: 0.15, blue: 0.19), Color.night], startPoint: .topLeading,
          endPoint: .bottomTrailing)
      )
      .environment(\.colorScheme, .dark).environment(\.dynamicTypeSize, .medium)
  }
  func metric(_ label: String, _ n: Int) -> some View {
    VStack {
      Text("\(n)").font(.system(size: 25, weight: .semibold, design: .rounded))
      Text(label).font(.system(size: 13)).foregroundStyle(.secondary)
    }.frame(maxWidth: .infinity)
  }
}

enum StoryMovie {
  enum Failure: Error { case unavailable }
  @MainActor static func gif(_ data: StoryData, rows: [Flight], book: MemoryBook? = nil, tick: (Double) -> Void) async throws
    -> URL
  {
    guard !rows.isEmpty else { throw Failure.unavailable }
    let url = FileManager.default.temporaryDirectory.appendingPathComponent(
      "Flylo-" + UUID().uuidString + ".gif")
    var done = false
    defer { if !done { try? FileManager.default.removeItem(at: url) } }
    let count = book == nil ? rows.count * 20 : Chapter.duration * 10
    guard
      let dest = CGImageDestinationCreateWithURL(
        url as CFURL, "com.compuserve.gif" as CFString, count, nil)
    else { throw Failure.unavailable }
    CGImageDestinationSetProperties(
      dest, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]] as CFDictionary)
    for i in 0..<count {
      try Task.checkCancellation()
      try autoreleasepool {
        let content: AnyView
        if let book {
          let step = Chapter.seconds * 10
          content = AnyView(MemoryFrame(book: book, chapter: Chapter.at(Double(i) / 10),
            phase: Double(i % step) / Double(step - 1)))
        } else {
          content = AnyView(StoryFrame(
            data: data, flight: rows[i / 20], progress: min(1, Double(i % 20) / 17)))
        }
        let renderer = ImageRenderer(content: content)
        renderer.scale = 1
        guard let img = renderer.cgImage else { throw Failure.unavailable }
        CGImageDestinationAddImage(
          dest, img,
          [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFDelayTime: 0.1]] as CFDictionary)
      }
      tick(Double(i + 1) / Double(count))
      try await Task.sleep(nanoseconds: 1_000_000)
    }
    guard CGImageDestinationFinalize(dest) else { throw Failure.unavailable }
    done = true
    return url
  }
  @MainActor static func write(_ data: StoryData, rows: [Flight], book: MemoryBook? = nil, tick: (Double) -> Void)
    async throws -> URL
  {
    guard !rows.isEmpty else { throw Failure.unavailable }
    let url = FileManager.default.temporaryDirectory.appendingPathComponent(
      "Flylo-" + UUID().uuidString + ".mp4")
    let writer = try AVAssetWriter(outputURL: url, fileType: .mp4)
    var done = false
    defer {
      if !done {
        if writer.status == .writing { writer.cancelWriting() }
        try? FileManager.default.removeItem(at: url)
      }
    }
    let w = 720
    let h = 1280
    let input = AVAssetWriterInput(
      mediaType: .video,
      outputSettings: [
        AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: w, AVVideoHeightKey: h,
      ])
    let adapter = AVAssetWriterInputPixelBufferAdaptor(
      assetWriterInput: input,
      sourcePixelBufferAttributes: [
        kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
        kCVPixelBufferWidthKey as String: w, kCVPixelBufferHeightKey as String: h,
        kCVPixelBufferCGImageCompatibilityKey as String: true,
        kCVPixelBufferCGBitmapContextCompatibilityKey as String: true,
      ])
    guard writer.canAdd(input) else { throw Failure.unavailable }
    writer.add(input)
    guard writer.startWriting() else { throw writer.error ?? Failure.unavailable }
    writer.startSession(atSourceTime: .zero)
    guard let pool = adapter.pixelBufferPool else { throw Failure.unavailable }
    let total = book == nil ? rows.count * 48 : Chapter.duration * 24
    for i in 0..<total {
      try Task.checkCancellation()
      var tries = 0
      while !input.isReadyForMoreMediaData {
        guard writer.status == .writing, tries < 1500 else {
          throw writer.error ?? Failure.unavailable
        }
        tries += 1
        try await Task.sleep(nanoseconds: 10_000_000)
      }
      try autoreleasepool {
        var ref: CVPixelBuffer?
        guard CVPixelBufferPoolCreatePixelBuffer(nil, pool, &ref) == kCVReturnSuccess,
          let pixel = ref
        else { throw Failure.unavailable }
        let content: AnyView
        if let book {
          let step = Chapter.seconds * 24
          content = AnyView(MemoryFrame(book: book, chapter: Chapter.at(Double(i) / 24),
            phase: Double(i % step) / Double(step - 1)))
        } else {
          content = AnyView(StoryFrame(
            data: data, flight: rows[i / 48], progress: min(1, Double(i % 48) / 42)))
        }
        let renderer = ImageRenderer(content: content)
        renderer.scale = 2
        guard let img = renderer.cgImage else { throw Failure.unavailable }
        guard CVPixelBufferLockBaseAddress(pixel, []) == kCVReturnSuccess else {
          throw Failure.unavailable
        }
        do {
          defer { CVPixelBufferUnlockBaseAddress(pixel, []) }
          guard
            let ctx = CGContext(
              data: CVPixelBufferGetBaseAddress(pixel), width: w, height: h, bitsPerComponent: 8,
              bytesPerRow: CVPixelBufferGetBytesPerRow(pixel), space: CGColorSpaceCreateDeviceRGB(),
              bitmapInfo: CGBitmapInfo.byteOrder32Little.rawValue
                | CGImageAlphaInfo.premultipliedFirst.rawValue)
          else { throw Failure.unavailable }
          ctx.draw(img, in: CGRect(x: 0, y: 0, width: w, height: h))
        }
        guard adapter.append(pixel, withPresentationTime: CMTime(value: Int64(i), timescale: 24))
        else { throw writer.error ?? Failure.unavailable }
      }
      if i % 4 == 0 { tick(Double(i + 1) / Double(total)) }
      try await Task.sleep(nanoseconds: 1_000_000)
    }
    input.markAsFinished()
    writer.endSession(atSourceTime: CMTime(value: Int64(total), timescale: 24))
    await writer.finishWriting()
    guard writer.status == .completed else { throw writer.error ?? Failure.unavailable }
    try Task.checkCancellation()
    done = true
    return url
  }
}
#if os(iOS)
  struct StoryLink: View {
    @ObservedObject var store: Archive
    var body: some View {
      NavigationLink {
        Yearbook(store: store)
      } label: {
        Label("飞行回忆 · 年报与航线回放", systemImage: "play.rectangle")
      }
    }
  }
  struct Yearbook: View {
    @ObservedObject var store: Archive
    @LocalState var year = ""
    @LocalState private var showMemory = false
    var body: some View {
      let data = StoryData(store.flights, year: year)
      List {
        Picker("年份", selection: $year) {
          Text("全部年份").tag("")
          ForEach(Set(store.flights.map { String($0.day.prefix(4)) }).sorted(by: >), id: \.self) {
            Text($0).tag($0)
          }
        }
        if let f = data.rows.max(by: { $0.distance < $1.distance }) {
          if let book = MemoryBook(data) {
            Section {
              Button { showMemory = true } label: {
                HStack(spacing: 14) {
                  Image(systemName: "play.circle.fill").font(.largeTitle).foregroundStyle(Color.ember)
                  VStack(alignment: .leading, spacing: 5) {
                    Text("播放飞行回忆").font(.headline)
                    Text(data.title + " · 7 页 · 28 秒").font(.caption).foregroundStyle(.secondary)
                  }
                  Spacer()
                  Image(systemName: "chevron.right")
                }.padding(.vertical, 8)
              }.fullScreenCover(isPresented: $showMemory) { MemoryPlayer(book: book) }
            } footer: {
              Text("轻点左右翻页，末页可生成海报。视频含日期、航班号及航线，分享前请核对。")
            }
            StoryPlayer(data: data, hero: f, book: book).id(year)
          }
          Section("年度档案") {
            LabeledContent("最长航段", value: "\(f.from.code) → \(f.to.code) · \(f.distance) km")
            LabeledContent("缺少完整时刻", value: "\(data.rows.count-data.time.valid) 段")
            LabeledContent("星标登机牌", value: "\(data.rows.filter{$0.starred}.count) 张")
          }
          Section("按月回看") {
            let months = Dictionary(grouping: data.rows) { String($0.day.prefix(7)) }
            ForEach(months.keys.sorted(by: >), id: \.self) { k in
              let rows = months[k] ?? []
              NavigationLink {
                AlbumReview(store, k, rows)
              } label: {
                LabeledContent(k, value: "\(rows.count) 段")
              }
            }
          }
        } else {
          ContentUnavailableView("还没有飞行记录", systemImage: "airplane")
        }
      }.navigationTitle("飞行回忆").navigationBarTitleDisplayMode(.inline)
    }
  }
  struct StoryPlayer: View {
    let data: StoryData
    let hero: Flight
    let book: MemoryBook
    @LocalState var t = 0.0
    @LocalState var progress = 0.0
    @LocalState var playing = false
    @LocalState var report = true
    @LocalState var start = Date()
    @LocalState var poster: UIImage?
    @LocalState var url: URL?
    @LocalState var job: Task<Void, Never>?
    @LocalState var error = ""
    var duration: Double { Double(data.rows.count) * 2 }
    var index: Int { min(data.rows.count - 1, Int(t / 2)) }
    var body: some View {
      Section {
        Picker("模式", selection: $report) {
          Text("年报").tag(true)
          Text("航线回放").tag(false)
        }.pickerStyle(.segmented).onChange(of: report) { playing = false }
        GeometryReader { g in
          let scale = min(g.size.width / 360, g.size.height / 640)
          Group {
            if report {
              MemoryFrame(book: book, chapter: .poster)
            } else {
              StoryFrame(data: data, flight: data.rows[index],
                         progress: min(1, (t - Double(index) * 2) * 24 / 42))
            }
          }
          .clipShape(RoundedRectangle(cornerRadius: 22)).scaleEffect(scale).position(
            x: g.size.width / 2, y: g.size.height / 2)
        }.frame(height: 414).listRowBackground(Color.clear)
        if report {
          if let poster {
            ShareLink(
              item: Image(uiImage: poster),
              preview: SharePreview("Flylo · 飞行年报", image: Image(uiImage: poster))
            ) { Label("分享年报", systemImage: "square.and.arrow.up") }
          } else {
            Button("生成年报海报") {
              let r = ImageRenderer(content: MemoryFrame(book: book, chapter: .poster))
              r.scale = 3
              poster = r.uiImage
              if poster == nil { error = "年报生成失败" }
            }
          }
        } else {
          VStack {
            Slider(value: $t, in: 0...duration, onEditingChanged: { _ in playing = false })
            HStack {
              Button {
                playing = false
                t = Double(max(0, index - 1)) * 2
              } label: {
                Image(systemName: "backward.end.fill")
              }
              Spacer()
              Button {
                if t >= duration { t = 0 }
                start = Date().addingTimeInterval(-t)
                playing.toggle()
              } label: {
                Image(systemName: playing ? "pause.fill" : "play.fill")
              }
              Spacer()
              Button {
                playing = false
                t = Double(min(index + 1, data.rows.count - 1)) * 2
              } label: {
                Image(systemName: "forward.end.fill")
              }
              Spacer()
              Text("\(index+1) / \(data.rows.count)").monospacedDigit()
            }.buttonStyle(.borderless)
          }.disabled(job != nil)
          if job != nil {
            ProgressView(value: progress)
            Button("取消导出") { job?.cancel() }
          } else if let url {
            ShareLink(item: url) {
              Label("分享 " + url.pathExtension.uppercased(), systemImage: "square.and.arrow.up")
            }
            Button("重新选择格式") {
              try? FileManager.default.removeItem(at: url)
              self.url = nil
            }
          } else {
            Button("生成回放视频 · \(min(12,data.rows.count)*2) 秒") { export() }
            Button("导出 GIF 动图") { export(gif: true) }
          }
        }
        if !error.isEmpty { Text(error).foregroundStyle(.red) }
      } footer: {
        Text(
          report
            ? "距离按机场间大圆距离估算，时长只累计有完整记录的航段。" : "可回放全部所选航段。视频和动图仅导出所选范围最后 12 段，含日期、航班与航线，不含旅客姓名和会员号。")
      }
      .task(id: playing) {
        guard playing else { return }
        while !Task.isCancelled && playing {
          t = min(duration, max(0, Date().timeIntervalSince(start)))
          if t >= duration {
            playing = false
            return
          }
          try? await Task.sleep(nanoseconds: 33_000_000)
        }
      }
      .onDisappear {
        playing = false
        job?.cancel()
      }
    }
    func export(gif: Bool = false) {
      playing = false
      progress = 0
      error = ""
      job = Task { @MainActor in
        defer { job = nil }
        do {
          let slice = Array(data.rows.suffix(12))
          if gif {
            url = try await StoryMovie.gif(data, rows: slice) { progress = $0 }
          } else {
            url = try await StoryMovie.write(data, rows: slice) { progress = $0 }
          }
        } catch is CancellationError {} catch {
          self.error = "导出失败，可尝试另一种格式。\(error.localizedDescription)"
        }
      }
    }
  }
#endif
