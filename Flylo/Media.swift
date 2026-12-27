import ImageIO
import PhotosUI
import SwiftUI

enum TravelMedia {
  static func read(_ item: PhotosPickerItem) async -> Data? {
    guard let bytes = try? await item.loadTransferable(type: Data.self) else { return nil }
    return await Task.detached(priority: .userInitiated) {
      guard let src = CGImageSourceCreateWithData(bytes as CFData, nil),
        let cg = CGImageSourceCreateThumbnailAtIndex(
          src, 0,
          [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: 2200,
          ] as CFDictionary)
      else { return nil }
      let out = NSMutableData()
      let format =
        cg.alphaInfo == .none || cg.alphaInfo == .noneSkipFirst || cg.alphaInfo == .noneSkipLast
        ? "public.jpeg" : "public.png"
      guard let writer = CGImageDestinationCreateWithData(out, format as CFString, 1, nil) else {
        return nil
      }
      CGImageDestinationAddImage(
        writer, cg, [kCGImageDestinationLossyCompressionQuality: 0.91] as CFDictionary)
      return CGImageDestinationFinalize(writer) ? out as Data : nil
    }.value
  }
  static func filename(_ data: Data) -> String {
    UUID().uuidString + (data.first == 137 ? ".png" : ".jpg")
  }
  @MainActor static func save(_ files: [String: Data]) throws {
    try FileManager.default.createDirectory(at: Archive.folder, withIntermediateDirectories: true)
    do {
      for (name, data) in files {
        try data.write(
          to: Archive.folder.appending(path: name), options: [.atomic, .completeFileProtection])
      }
    } catch {
      remove(files)
      throw error
    }
  }
  @MainActor static func remove(_ files: [String: Data]) {
    for k in files.keys {
      try? FileManager.default.removeItem(at: Archive.folder.appending(path: k))
    }
  }
  @MainActor static func image(_ name: String, pending: [String: Data] = [:], maxSize: Int = 900)
    -> UIImage?
  {
    let url =
      name == "Sunset.png"
      ? Bundle.main.url(forResource: "Sunset", withExtension: "png")
      : Archive.folder.appending(path: name)
    guard let cg = Thumbnail.decode(url: url, data: pending[name], maxSize: maxSize) else {
      return nil
    }
    return UIImage(cgImage: cg)
  }
}

struct OriginalPass: View {
  @ObservedObject var store: Archive
  let flight: Flight
  @LocalState private var item: PhotosPickerItem?
  @LocalState private var photo: UIImage?
  @LocalState private var viewing = false
  @LocalState private var remove = false
  @LocalState private var busy = false
  @LocalState private var message = ""
  var body: some View {
    VStack(spacing: 10) {
      if let photo {
        Button {
          viewing = true
        } label: {
          Image(uiImage: photo).resizable().scaledToFit().frame(maxHeight: 180).clipShape(
            RoundedRectangle(cornerRadius: 10))
        }
      }
      HStack {
        PhotosPicker(selection: $item, matching: .images) {
          Label(photo == nil ? "收藏原票照片" : "更换原票", systemImage: "photo")
        }
        if flight.passFile != nil {
          Spacer()
          Button("移除", role: .destructive) { remove = true }
        }
        if busy { ProgressView() }
      }.disabled(busy)
      if flight.passFile != nil {
        Toggle(
          "首页展示原票",
          isOn: Binding(
            get: { flight.showOriginal == true },
            set: { enabled in
              var list = store.flights
              guard let i = list.firstIndex(where: { $0.id == flight.id }) else { return }
              list[i].showOriginal = enabled
              if !store.commit(list, select: flight.id) { message = "设置未保存" }
            })
        ).disabled(busy)
        if flight.showOriginal == true {
          Text("首页可能显示姓名或票码，请注意屏幕隐私。").font(.caption).foregroundStyle(Color.ember)
        }
      }
      Text(message.isEmpty ? "原票仅留在本机，明信片不会附带票面条码。" : message).font(.caption).foregroundStyle(
        .secondary)
    }.padding(14).background(.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 16))
      .task(id: flight.passFile) {
        photo = flight.passFile.flatMap { TravelMedia.image($0, maxSize: 2200) }
      }
      .onChange(of: item) { _, choice in
        guard let choice else { return }
        busy = true
        Task {
          defer {
            busy = false
            item = nil
          }
          guard let data = await TravelMedia.read(choice) else {
            message = "照片读取失败"
            return
          }
          update(data)
        }
      }
      .confirmationDialog("移除本机保存的原票？", isPresented: $remove, titleVisibility: .visible) {
        Button("移除", role: .destructive) { update(nil) }
      }
      .fullScreenCover(isPresented: $viewing) { if let photo { PhotoViewer(image: photo) } }
  }
  func update(_ data: Data?) {
    var list = store.flights
    guard let i = list.firstIndex(where: { $0.id == flight.id }) else { return }
    var files = [String: Data]()
    list[i].passFile = nil
    list[i].showOriginal = nil
    if let data {
      let name = TravelMedia.filename(data)
      files[name] = data
      list[i].passFile = name
      do { try TravelMedia.save(files) } catch {
        message = "照片未保存"
        return
      }
    }
    if !store.commit(list, select: flight.id) {
      TravelMedia.remove(files)
      message = "写入失败"
    } else {
      message = ""
    }
  }
}
struct PhotoViewer: View {
  var image: UIImage
  @Environment(\.dismiss) var dismiss
  @LocalState var zoom = 1.0
  @GestureState var pinch = 1.0
  var body: some View {
    NavigationStack {
      GeometryReader { g in
        let factor = min(6, max(1, zoom * pinch))
        ScrollView([.horizontal, .vertical]) {
          Image(uiImage: image).resizable().scaledToFit().frame(
            width: g.size.width * factor, height: g.size.height * factor
          )
          .onTapGesture(count: 2) { zoom = zoom > 1 ? 1 : 2.5 }
        }.simultaneousGesture(
          MagnifyGesture().updating($pinch) { v, s, _ in s = v.magnification }.onEnded {
            zoom = min(6, max(1, zoom * $0.magnification))
          })
      }.toolbar { Button("完成") { dismiss() } }
    }
  }
}

struct BoardingFields: View {
  @ObservedObject var store: Archive
  let flight: Flight
  @Environment(\.dismiss) var close
  @LocalState var data: [String: String]
  @LocalState var reg: String
  @LocalState var aircraft: String
  @LocalState var seat: String
  @LocalState var issue = false
  init(store: Archive, flight: Flight) {
    self.store = store
    self.flight = flight
    _data = LocalState(initialValue: flight.boarding ?? [:])
    _reg = LocalState(initialValue: flight.registration)
    _aircraft = LocalState(initialValue: flight.aircraft)
    _seat = LocalState(initialValue: flight.seat)
  }
  var body: some View {
    Form {
      Section("按照原票填写，缺失项可留空") {
        AircraftInput(value: $aircraft)
        TextField("飞机注册号（选填）", text: $reg).textInputAutocapitalization(.characters)
          .autocorrectionDisabled()
        field("旅客姓名（仅详情）", "passenger")

        field("登机口", "gate")
        field("登机时间", "time")
        field("登机组别 / 区域", "group")
        field("计划起飞", "departure")
        field("登机口关闭", "closes")
        HStack {
          field("客舱等级", "cabin")
          Menu {
            ForEach(["Economy", "Premium Economy", "Business", "First", "Suites"], id: \.self) {
              cabin in
              Button(cabin) { data["cabin"] = cabin }
            }
          } label: {
            Image(systemName: "chevron.up.chevron.down")
          }.accessibilityLabel("选择客舱等级")
        }
        Picker(
          "票纸样式", selection: Binding(get: { data["stock"] ?? "" }, set: { data["stock"] = $0 })
        ) {
          Text("自动 · 航司与舱等").tag("")
          Text("素白").tag("plain")
          Text("香槟金").tag("gold")
          Text("珍珠银").tag("silver")
          Text("绯红").tag("red")
          Text("雾蓝").tag("blue")
          Text("青绿").tag("green")
        }
        field("订座舱位代码", "class")
        field("登机序号", "seq")
        HStack {
          Text("座位")
          TextField("如 26A", text: $seat).multilineTextAlignment(.trailing)
        }
      }
      if !flight.sample && !store.pilot.cards.isEmpty {
        Section("从个人中心选择") { CardPicker(cards: store.pilot.cards, data: $data, day: flight.day) {} }
      }
      TravellerFields(
        data: $data, number: flight.airlineCode,
        history: store.flights.filter { $0.id != flight.id })
      if issue { Text("保存失败，请检查存储空间。") }
    }.navigationTitle("票面信息").toolbar {
      ToolbarItem(placement: .confirmationAction) {
        Button("保存") {
          var list = store.flights
          if let idx = list.firstIndex(where: { $0.id == flight.id }) {
            list[idx].boarding = data
            list[idx].registration = reg
            list[idx].seat = seat
            list[idx].aircraft = aircraft.trimmingCharacters(in: .whitespacesAndNewlines)
              .uppercased()
            if store.commit(list, select: flight.id) { close() } else { issue = true }
          }
        }
      }
    }
  }
  func field(_ title: String, _ key: String) -> some View {
    HStack {
      Text(title)
      TextField("选填", text: Binding(get: { data[key] ?? "" }, set: { data[key] = $0 }))
        .multilineTextAlignment(.trailing)
    }
  }
}
