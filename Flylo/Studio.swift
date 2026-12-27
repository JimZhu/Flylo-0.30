import PhotosUI
import SwiftUI

struct MemorySection: View {
  @Binding var log: Logbook
  @Binding var pending: [String: Data]
  @Binding var busy: Bool
  @LocalState var thumbs = [String: UIImage]()
  @LocalState var picks = [PhotosPickerItem]()
  @Binding var editing: Bool
  @LocalState var viewing: String?
  @LocalState var issue = ""
  var book: Journey { log.memory ?? Journey() }
  var body: some View {
    Section {
      TextField(
        "写下机组寄语或这次旅行的故事…",
        text: Binding(get: { log.values["NOTE"] ?? "" }, set: { log.values["NOTE"] = $0 }),
        axis: .vertical
      ).lineLimit(3...12)
      if !book.photos.isEmpty {
        ScrollView(.horizontal, showsIndicators: false) {
          HStack(spacing: 10) {
            ForEach(book.photos, id: \.self) { name in
              if let img = thumbs[name] {
                Image(uiImage: img).resizable().scaledToFill().frame(width: 90, height: 103)
                  .clipShape(RoundedRectangle(cornerRadius: 10))
                  .onTapGesture { viewing = name }
                  .contextMenu { Button("从这次旅行移除", role: .destructive) { remove(name) } }
              }
            }
          }
        }
      }
      if book.photos.count < 24 {
        PhotosPicker(
          selection: $picks, maxSelectionCount: 24 - book.photos.count, selectionBehavior: .ordered,
          matching: .images
        ) {
          Label("添加旅行照片  ·  \(book.photos.count)/24", systemImage: "photo.badge.plus")
        }.disabled(busy)
      }
      if !issue.isEmpty { Text(issue).font(.footnote).foregroundStyle(Color.ember) }
      Button {
        editing = true
      } label: {
        Label(
          book.layers.isEmpty && !book.wide ? "制作明信片" : "继续编辑明信片",
          systemImage: "rectangle.on.rectangle.angled")
      }.disabled(busy)
    } header: {
      Text("机组寄语与旅行记忆")
    } footer: {
      Text("点照片放大，长按移除。编辑完成后请点 FlyLog 右上角的保存。")
    }
    .task(id: book.photos) {
      let names = book.photos
      thumbs = thumbs.filter { names.contains($0.key) }
      for name in names where thumbs[name] == nil {
        if Task.isCancelled { return }
        thumbs[name] = TravelMedia.image(name, pending: pending, maxSize: 250)
        await Task.yield()
      }
    }
    .onChange(of: picks) { _, items in
      guard !items.isEmpty else { return }
      busy = true
      issue = ""
      Task {
        var b = book
        let auto = b.layers.isEmpty
        for item in items {
          if let data = await TravelMedia.read(item) {
            let name = TravelMedia.filename(data)
            pending[name] = data
            b.photos.append(name)
          } else {
            issue = "部分照片读取失败，请重试。"
          }
        }
        if auto { b.arrange(0) }
        log.memory = b
        picks = []
        busy = false
      }
    }
    .fullScreenCover(
      isPresented: Binding(get: { viewing != nil }, set: { if !$0 { viewing = nil } })
    ) {
      if let name = viewing, let photo = TravelMedia.image(name, pending: pending, maxSize: 2200) {
        PhotoViewer(image: photo)
      }
    }
  }
  func remove(_ name: String) {
    var b = book
    if b.coverFile == name {
      b.cover = nil
      b.zoom = 1
      b.panX = 0
      b.panY = 0
    }
    b.photos.removeAll { $0 == name }
    b.layers.removeAll { ($0.kind == .photo || $0.kind == .cutout) && $0.value == name }
    pending[name] = nil
    log.memory = b.hasContent ? b : nil
  }
}
struct Studio: View {
  var flight: Flight
  @Binding var log: Logbook
  let pending: [String: Data]
  let manuscript: UIImage?
  @Environment(\.dismiss) var dismiss
  @LocalState var design: Journey
  @LocalState var photos = [String: Image]()
  @LocalState var previews = [String: Image]()
  @LocalState var chosen: UUID?
  @LocalState var text = ""
  @LocalState var back = false
  @LocalState var aspect = [String: CGFloat]()
  @LocalState var panOrigin: CGPoint?
  @LocalState var includeScan = false
  @LocalState var issue = ""
  @LocalState var share: SharePayload?
  @LocalState var history = [Journey]()
  @LocalState var dragging = false
  init(flight: Flight, log: Binding<Logbook>, pending: [String: Data], manuscript: UIImage?) {
    self.flight = flight
    self._log = log
    self.pending = pending
    self.manuscript = manuscript
    _design = LocalState(initialValue: (log.wrappedValue.memory ?? Journey()).preparedForEditing())
  }
  var fullLog: Logbook {
    var output = log
    output.memory = design
    return output
  }
  var selectedLayer: Scrap? { design.layers.first { $0.id == chosen } }
  var body: some View {
    GeometryReader { g in
      let wide = g.size.width >= 620
      let layout =
        wide ? AnyLayout(HStackLayout(spacing: 12)) : AnyLayout(VStackLayout(spacing: 8))
      let room = wide ? g.size.width - min(341, g.size.width * 0.43) - 24 : g.size.width - 24
      let w: CGFloat = design.wide ? 600 : 360
      let h: CGFloat = design.wide ? 400 : 450
      let ratio = max(0.1, min(room / w, g.size.height * (wide ? 0.96 : 0.55) / h))
      layout {
        Group {
          if design.wide {
            mailCanvas.scaleEffect(ratio)
          } else if back {
            ScrollView {
              VStack(spacing: 6) {
                Letterback(f: flight, log: fullLog)
                if includeScan, let manuscript {
                  Image(uiImage: manuscript).resizable().scaledToFit().frame(width: 360)
                }
              }.frame(width: 360).frame(maxWidth: .infinity)
            }.frame(width: 360, height: 450).scaleEffect(ratio)
          } else {
            Postcard(
              flight: flight, journal: design, pictures: photos, selection: chosen,
              edit: { layer in
                if let i = design.layers.firstIndex(where: { $0.id == layer.id }) {
                  if !dragging {
                    remember()
                    dragging = true
                  }
                  design.layers[i] = layer
                }
              }, pick: { chosen = $0 }, finished: { dragging = false }
            ).scaleEffect(ratio)
              .simultaneousGesture(
                DragGesture(minimumDistance: 1).onEnded { _ in dragging = false })
          }
        }.frame(width: w * ratio, height: h * ratio).clipped().frame(maxWidth: .infinity)
        ScrollView {
          VStack(alignment: .leading, spacing: 14) {
            Picker(
              "版式",
              selection: Binding(
                get: { design.wide },
                set: { value in
                  design.landscape = value
                  back = false
                  chosen = nil
                  issue = ""
                })
            ) {
              Text("竖版拼贴").tag(false)
              Text("横版明信片").tag(true)
            }.pickerStyle(.segmented)
            Picker("明信片", selection: $back) {
              Text(design.wide ? "正面 · 照片" : "正面 · 拼贴").tag(false)
              Text(design.wide ? "背面 · 寄语" : "背面 · FlyLog").tag(true)
            }.pickerStyle(.segmented)
            if design.wide {
              mailTools
            } else if back {
              Text("背面包含机组信息、所有已填飞行数据和日记。导出前请核对隐私信息。").font(.footnote)
              if manuscript != nil { Toggle("附上手写原件（可能含签名）", isOn: $includeScan) }
            } else {
              AnyView(tools)
            }
            if !issue.isEmpty { Text(issue).foregroundStyle(Color.ember) }
            if !design.wide {
              Text("导出包含画面上的照片、气泡和文字。完整长图还包含全部已填日志与寄语。").font(.caption).foregroundStyle(.secondary)
            }
          }.padding(12)
        }.scrollDismissesKeyboard(.interactively).frame(
          width: wide ? min(341, g.size.width * 0.43) : nil)
      }.frame(width: g.size.width, height: g.size.height)
    }
    .navigationBarBackButtonHidden(true)
    .background(Color.night.ignoresSafeArea()).navigationTitle("旅行明信片")
    .navigationBarTitleDisplayMode(.inline)
    .toolbar {
      ToolbarItem(placement: .cancellationAction) {
        Button("完成") {
          log.memory = design.hasContent || design.theme != 0 ? design : nil
          dismiss()
        }
      }
      ToolbarItem(placement: .primaryAction) {
        Menu {
          if design.wide {
            Button("正面照片 · 1800 × 1200") { renderMail(0) }.disabled(design.coverFile == nil)
            Button("背面寄语 · 1800 × 1200") { renderMail(1) }
            Button("正反面合图 · 带留白") { renderMail(2) }.disabled(design.coverFile == nil)
          } else {
            Button("完整长图 · 含飞行数据和日记") { render(true) }
            Button("仅正面拼贴") { render(false) }
          }
        } label: {
          Label("导出", systemImage: "square.and.arrow.up")
        }
      }
    }
    .task(id: design.previewNames) {
      // Only canvas layers need larger images. Yield between decodes and cancel on navigation.
      let active = design.previewNames
      photos = photos.filter { active.contains($0.key) }
      for name in active where photos[name] == nil {
        if Task.isCancelled { return }
        if let photo = await thumbnail(name, maxSize: 720) {
          guard !Task.isCancelled else { return }
          photos[name] = photo
        } else if !Task.isCancelled {
          issue = "部分照片无法读取，可在图层菜单移除后重新添加。"
        }
      }
    }
    .task {
      for name in design.photos {
        guard !Task.isCancelled else { return }
        if let preview = await thumbnail(name, maxSize: 160), !Task.isCancelled {
          previews[name] = preview
        }
      }
    }
    .interactiveDismissDisabled()
    .sheet(item: $share) { payload in ShareImage(image: payload.image) }
  }
  @MainActor private func thumbnail(_ name: String, maxSize: Int) async -> Image? {
    let bytes = pending[name]
    let url =
      name == "Sunset.png"
      ? Bundle.main.url(forResource: "Sunset", withExtension: "png")
      : Archive.folder.appending(path: name)
    let work = Task.detached(priority: .utility) { () -> CGImage? in
      guard !Task.isCancelled else { return nil }
      return autoreleasepool { Thumbnail.decode(url: url, data: bytes, maxSize: maxSize) }
    }
    let result = await withTaskCancellationHandler(
      operation: { await work.value }, onCancel: { work.cancel() })
    guard !Task.isCancelled, let result else { return nil }
    if maxSize > 160 { aspect[name] = CGFloat(result.width) / CGFloat(result.height) }
    return Image(uiImage: UIImage(cgImage: result))
  }
  @ViewBuilder var mailCanvas: some View {
    if back {
      MailSide(flight: flight, book: design)
    } else if let name = design.coverFile, let img = photos[name] {
      let face = WidePhoto(book: design, image: img, aspect: aspect[name] ?? 1.5)
      face.contentShape(Rectangle()).gesture(
        DragGesture(coordinateSpace: .local).onChanged { v in
          if panOrigin == nil { panOrigin = CGPoint(x: design.panX ?? 0, y: design.panY ?? 0) }
          let size = face.dimensions
          design.panX = min(
            1, max(-1, (panOrigin?.x ?? 0) + 2 * v.translation.width / max(1, size.width - 600)))
          design.panY = min(
            1, max(-1, (panOrigin?.y ?? 0) + 2 * v.translation.height / max(1, size.height - 400)))
        }.onEnded { _ in panOrigin = nil })
    } else {
      ZStack {
        Color(white: 0.14)
        Label(design.coverFile == nil ? "请先在旅行记忆中添加照片" : "正在读取照片", systemImage: "photo").font(
          .title)
      }
      .frame(width: 600, height: 400)
    }
  }
  func field(_ path: WritableKeyPath<Journey, String?>, _ limit: Int, _ lines: Int) -> Binding<
    String
  > {
    Binding(
      get: { design[keyPath: path] ?? "" },
      set: { s in
        design[keyPath: path] = String(
          s.components(separatedBy: "\n").prefix(lines).joined(separator: "\n").prefix(limit))
      })
  }
  @ViewBuilder var mailTools: some View {
    if back {
      VStack(alignment: .leading, spacing: 12) {
        TextField("写下寄语", text: field(\.message, 140, 7), axis: .vertical).lineLimit(3...7)
        Text("寄语 " + String(design.message?.count ?? 0) + " / 140").font(.caption).foregroundStyle(
          .secondary)
        TextField("收件人", text: field(\.recipient, 26, 1))
        TextField("地址及国家或地区", text: field(\.address, 72, 3), axis: .vertical).lineLimit(2...3)
        TextField("邮政编码", text: field(\.postal, 16, 1))
        Text("邮戳随航班日期和起降机场自动更新。导出背面或合图将包含收件信息。").font(.caption).foregroundStyle(.secondary)
      }.textFieldStyle(.roundedBorder)
    } else {
      Text("选择一张照片铺满正面。拖动调整取景，滑杆缩放。").font(.footnote)
      if design.photos.isEmpty {
        Text("请先点完成，回到 FlyLog 添加旅行照片。").foregroundStyle(Color.ember)
      } else {
        ScrollView(.horizontal, showsIndicators: false) {
          HStack {
            ForEach(design.photos, id: \.self) { name in
              if let pic = previews[name] {
                Button {
                  design.cover = name
                  resetCrop()
                  issue = ""
                } label: {
                  pic.resizable().scaledToFill().frame(width: 87, height: 58).clipped()
                    .overlay(
                      Rectangle().stroke(
                        design.coverFile == name ? Color.ember : Color.clear, lineWidth: 3))
                }.buttonStyle(.plain)
              }
            }
          }
        }
        HStack {
          Image(systemName: "magnifyingglass")
          Slider(value: Binding(get: { design.zoom ?? 1 }, set: { design.zoom = $0 }), in: 1...3)
          Button("复位") { resetCrop() }
        }
      }
      Text("横版与竖版分别保留编辑内容，横版照片不叠加文字。").font(.caption).foregroundStyle(.secondary)
    }
  }
  func resetCrop() {
    design.zoom = 1
    design.panX = 0
    design.panY = 0
  }
  @MainActor func renderMail(_ side: Int) {
    let reverse = MailSide(flight: flight, book: design)
    func output<V: View>(_ view: V) {
      let renderer = ImageRenderer(content: view)
      renderer.scale = 3
      renderer.isOpaque = true
      if let result = renderer.uiImage {
        issue = ""
        share = SharePayload(image: result)
      } else {
        issue = "图片生成失败，请重新尝试。"
      }
    }
    if side == 1 {
      output(reverse)
      return
    }
    guard let file = design.coverFile,
      let image = TravelMedia.image(file, pending: pending, maxSize: 2200)
    else {
      issue = "请选择可读取的旅行照片。"
      return
    }
    let front = WidePhoto(
      book: design, image: Image(uiImage: image), aspect: image.size.width / image.size.height)
    if side == 0 { output(front) } else { output(MailPair(photo: front, reverse: reverse)) }
  }
  @ViewBuilder var tools: some View {
    TextField("自定义标题", text: $design.headline).textFieldStyle(.roundedBorder)
    HStack {
      Menu {
        ForEach(Stationery.themes.indices, id: \.self) { i in
          Button {
            remember()
            design.theme = i
          } label: {
            if design.theme == i {
              Label(Stationery.themes[i], systemImage: "checkmark")
            } else {
              Text(Stationery.themes[i])
            }
          }
        }
      } label: {
        Label(Stationery.themes[design.theme], systemImage: "envelope.open")
      }
      Spacer()
      Button {
        add(.lettering, "写下此刻")
      } label: {
        Label("添加文字", systemImage: "textformat")
      }
    }
    Text("单指拖动定位，双指旋转，或拖动选中图层的黄色旋钮。").font(.caption).foregroundStyle(.secondary)
    HStack {
      Menu("照片排版") {
        ForEach(0..<3, id: \.self) { i in
          Button(["错落三张", "单张特写", "六格相册"][i]) {
            remember()
            chosen = nil
            design.arrange(i)
          }
        }
      }.disabled(design.photos.isEmpty)
      Spacer()
      Menu("图层") {
        ForEach(design.layers.reversed()) { layer in
          Button(
            layer.kind == .photo || layer.kind == .cutout
              ? "照片 \(1+(design.photos.firstIndex(of:layer.value) ?? 0))" : layer.value
          ) { chosen = layer.id }
        }
      }.disabled(design.layers.isEmpty)
      Spacer()
      Button("撤销") {
        if let previous = history.popLast() {
          design = previous
          chosen = nil
        }
      }.disabled(history.isEmpty)
    }
    if let layer = selectedLayer {
      VStack(spacing: 6) {
        if layer.kind == .lettering { letteringTools(layer) }
        if layer.kind == .bubble {
          TextField(
            "气泡内容",
            text: Binding(
              get: { layer.value },
              set: { v in change(layer.id) { $0.value = String(v.prefix(60)) } })
          ).textFieldStyle(.roundedBorder)
        }
        HStack {
          Text("大小")
          Slider(
            value: Binding(get: { layer.size }, set: { v in change(layer.id) { $0.size = v } }),
            in: 0.25...2.8, onEditingChanged: { if $0 { remember() } })
        }
        HStack {
          Text("旋转")
          Slider(
            value: Binding(get: { layer.angle }, set: { v in change(layer.id) { $0.angle = v } }),
            in: -180...180, onEditingChanged: { if $0 { remember() } })
        }
        HStack {
          Button("置顶") {
            remember()
            design.layers.removeAll { $0.id == layer.id }
            design.layers.append(layer)
          }
          Spacer()
          Button("置底") {
            remember()
            design.layers.removeAll { $0.id == layer.id }
            design.layers.insert(layer, at: 0)
          }
          Spacer()
          Button("移除", role: .destructive) {
            remember()
            design.layers.removeAll { $0.id == layer.id }
            chosen = nil
          }
        }
      }.padding(10).background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 12))
    }
    Text(design.photos.isEmpty ? "返回 FlyLog 添加照片，也可以先排文字贴纸。" : "点照片加入画布，长按可作为原比例贴纸。拖动图层即可定位。").font(
      .caption
    ).foregroundStyle(.secondary)
    ScrollView(.horizontal, showsIndicators: false) {
      HStack {
        ForEach(design.photos, id: \.self) { name in
          if let img = previews[name] {
            img.resizable().scaledToFill().frame(width: 58, height: 60).clipShape(
              RoundedRectangle(cornerRadius: 7)
            ).onTapGesture { add(.photo, name) }
              .contextMenu { Button("作为贴纸添加") { add(.cutout, name) } }
          }
        }
      }
    }
    HStack {
      Button {
        add(.pass, "纪念票")
      } label: {
        Label("纪念票", systemImage: "ticket")
      }
      Spacer()
      Button {
        add(.globe, "航线地球")
      } label: {
        Label("航线地球", systemImage: "globe.asia.australia")
      }
    }
    ScrollView(.horizontal, showsIndicators: false) {
      HStack {
        ForEach(
          ["✈️", "☁️", "📍", "☀️", "🌙", "🧳", "📸", "🥥", "🌊", "❤️", "AIR MAIL", "WINDOW SEAT"], id: \.self
        ) { s in
          Button(s) { add(.sticker, s) }.font(s.count > 3 ? .caption : .title2).frame(minHeight: 40)
        }
      }
    }
    HStack {
      TextField("写一句气泡文字", text: $text).textFieldStyle(.roundedBorder)
      Button("添加") {
        add(.bubble, String(text.prefix(60)))
        text = ""
      }.disabled(text.isEmpty)
    }
  }
  func letteringTools(_ layer: Scrap) -> some View {
    VStack(alignment: .leading, spacing: 10) {
      TextField(
        "输入文字，可换行",
        text: Binding(
          get: { layer.value }, set: { v in change(layer.id) { $0.value = String(v.prefix(280)) } }),
        axis: .vertical
      )
      .lineLimit(2...5).textFieldStyle(.roundedBorder)
      HStack {
        Menu(
          Scrap.fonts.indices.contains(layer.fontIndex ?? 0)
            ? Scrap.fonts[layer.fontIndex ?? 0] : "字体"
        ) {
          ForEach(Scrap.fonts.indices, id: \.self) { i in
            Button(Scrap.fonts[i]) {
              remember()
              change(layer.id) { $0.fontIndex = i }
            }
          }
        }
        Spacer()
        formatToggle(layer, \.bold, "bold", "粗体")
        formatToggle(layer, \.italic, "italic", "斜体")
        formatToggle(layer, \.underline, "underline", "下划线")
        formatToggle(layer, \.strike, "strikethrough", "删除线")
      }
      ScrollView(.horizontal, showsIndicators: false) {
        HStack(spacing: 9) {
          ForEach(
            ["19334A", "FFFFFF", "BD3932", "157969", "294CAC", "E69A22", "794381"], id: \.self
          ) { hex in
            Button {
              remember()
              change(layer.id) { $0.textColor = hex }
            } label: {
              Circle().fill(Scrap(kind: .lettering, value: "", textColor: hex).letterInk)
                .frame(width: 22, height: 22).overlay(
                  Circle().stroke(.white, lineWidth: layer.textColor == hex ? 2 : 0.3))
            }.accessibilityLabel("文字颜色 " + hex)
          }
          ColorPicker(
            "自选颜色",
            selection: Binding(
              get: { layer.letterInk },
              set: { color in
                var r: CGFloat = 0
                var g: CGFloat = 0
                var b: CGFloat = 0
                var a: CGFloat = 0
                if UIColor(color).getRed(&r, green: &g, blue: &b, alpha: &a) {
                  change(layer.id) {
                    $0.textColor = String(
                      format: "%02X%02X%02X", Int(r * 255), Int(g * 255), Int(b * 255))
                  }
                }
              }), supportsOpacity: false
          ).labelsHidden()
        }
      }
    }
  }
  func formatToggle(
    _ layer: Scrap, _ path: WritableKeyPath<Scrap, Bool?>, _ icon: String, _ title: String
  ) -> some View {
    Button {
      remember()
      change(layer.id) { $0[keyPath: path] = !(layer[keyPath: path] ?? false) }
    } label: {
      Image(systemName: icon).frame(width: 31, height: 34)
        .background(
          layer[keyPath: path] == true ? Color.ember.opacity(0.25) : Color.clear,
          in: RoundedRectangle(cornerRadius: 6))
    }.accessibilityLabel(title)
  }
  func remember() {
    if history.count >= 40 { history.removeFirst() }
    history.append(design)
  }
  func add(_ kind: Scrap.Kind, _ value: String) {
    remember()
    var layer = Scrap(kind: kind, value: value)
    if kind == .lettering {
      layer.textColor = design.theme == 1 ? "FFFFFF" : "19334A"
      layer.y = 255
    }
    design.layers.append(layer)
    chosen = layer.id
  }
  func change(_ id: UUID, _ update: (inout Scrap) -> Void) {
    if let i = design.layers.firstIndex(where: { $0.id == id }) { update(&design.layers[i]) }
  }
  @MainActor func render(_ full: Bool) {
    var images = [String: Image]()
    for layer in design.layers where layer.kind == .photo || layer.kind == .cutout {
      if images[layer.value] != nil { continue }
      guard let image = TravelMedia.image(layer.value, pending: pending, maxSize: 1240) else {
        issue = "照片读取失败，请移除丢失的照片后重试。"
        return
      }
      images[layer.value] = Image(uiImage: image)
    }
    let output = VStack(spacing: 0) {
      Postcard(flight: flight, journal: design, pictures: images)
      if full {
        Rectangle().fill(Stationery.accent(design.theme)).frame(width: 360, height: 2)
        Letterback(f: flight, log: fullLog).fixedSize(horizontal: false, vertical: true)
        if includeScan, let manuscript {
          Image(uiImage: manuscript).resizable().scaledToFit().frame(width: 360)
        }
      }
    }.frame(width: 360).fixedSize()
    let renderer = ImageRenderer(content: output)
    var height = 0.0
    renderer.render { size, _ in height = size.height }
    guard height > 0 && height < 14000 else {
      issue = "日记过长，请缩短后再导出。"
      return
    }
    renderer.scale = min(4, 14000 / height)
    if let image = renderer.uiImage {
      issue = ""
      share = SharePayload(image: image)
    } else {
      issue = "导出失败，请减少图层或缩短日记。"
    }
  }
}
struct SharePayload: Identifiable {
  let id = UUID()
  let image: UIImage
}
struct ShareImage: UIViewControllerRepresentable {
  let image: UIImage
  func makeUIViewController(context: Context) -> UIActivityViewController {
    UIActivityViewController(activityItems: [image], applicationActivities: nil)
  }
  func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}
