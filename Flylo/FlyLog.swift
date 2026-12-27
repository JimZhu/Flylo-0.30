import AVFoundation
import PhotosUI
import SwiftUI
import Vision

struct LogEditor: View {
  @ObservedObject var store: Archive
  let flight: Flight
  @Environment(\.dismiss) var close
  @LocalState private var timeSheet: LogMoment?
  @LocalState private var editingCard = false
  @LocalState private var draft: Logbook
  @LocalState private var image: UIImage?
  @LocalState private var picker: PhotosPickerItem?
  @LocalState private var camera = false
  @LocalState var detail = false
  @LocalState var busy = false
  @LocalState var discard = false
  @LocalState private var note = ""
  @LocalState var raw = ""
  @LocalState private var suggestions = [String: String]()
  @LocalState var attachments = [String: Data]()
  @LocalState private var pending: Data?
  @LocalState private var scale: CGFloat = 1
  init(store: Archive, flight: Flight) {
    self.store = store
    self.flight = flight
    _draft = LocalState(initialValue: flight.log)
  }
  var dirty: Bool { draft != flight.log || pending != nil }
  var body: some View {
    Form {
      Section {
        FlightRow(f: flight)
        if flight.sample {
          Text(
            flight.boarding?["historical"] == "1"
              ? "历史航班示例 · 时间来自公开航班记录。清除示例也会移除这份日志。" : "示例航班 · 含模拟飞行数据，仅供界面测试。清除示例时也会删除这份日志。"
          ).font(.caption).foregroundStyle(Color.ember)
        }
      }
      Section {
        FlightTimes(f: flight, log: draft, edit: { timeSheet = $0 })
      } header: {
        Text("实际飞行时间 · " + draft.basis)
      } footer: {
        Text("空中时长从离地算到触地，自动考虑两地时差和夏令时。跨日请选择日期，停靠机位时间另填实际到达。")
      }
      Section {
        if let image {
          Button {
            detail = true
          } label: {
            Image(uiImage: image).resizable().scaledToFit().frame(
              maxWidth: .infinity, maxHeight: 200
            ).clipShape(RoundedRectangle(cornerRadius: 9))
          }.buttonStyle(.plain)
        }
        HStack {
          Button {
            openCamera()
          } label: {
            Label("拍照", systemImage: "camera")
          }
          Spacer()
          PhotosPicker(selection: $picker, matching: .images) {
            Label("从相册导入", systemImage: "photo")
          }
        }.buttonStyle(.borderless).disabled(busy)
        if image != nil {
          Button("识别原件中的数据") {
            if let data = image?.jpegData(compressionQuality: 0.95) { recognize(data) }
          }.disabled(busy)
          Button("移除照片", role: .destructive) {
            image = nil
            draft.photo = nil
            pending = nil
            raw = ""
            suggestions = [:]
            note = ""
          }.disabled(busy)
        }
        if busy { ProgressView("本机处理中…") }
        if !note.isEmpty { Text(note).font(.footnote).foregroundStyle(Color.ember) }
      } header: {
        Text("机组手写原件")
      } footer: {
        Text("可以只保存照片。点照片后捏合放大，核对手写数字及单位。")
      }
      if !suggestions.isEmpty {
        Section("候选值 · 单项确认后填入") {
          ForEach(suggestions.keys.sorted(), id: \.self) { k in
            if let value = suggestions[k] {
              HStack {
                Text((LogMoment(rawValue: k)?.title ?? k) + "   " + value).monospacedDigit()
                Spacer()
                Button("采用") {
                  if let moment = LogMoment(rawValue: k) {
                    draft.setTime(
                      moment, text: value, offset: draft.day(moment),
                      basis: draft.hasTimes ? draft.basis : "原表时区")
                  } else {
                    draft.values[k] = value
                  }
                  suggestions[k] = nil
                }
              }
            }
          }
        }
      }
      if !raw.isEmpty {
        DisclosureGroup("识别文本") { Text(raw).textSelection(.enabled).font(.caption) }
      }
      ForEach(
        Logbook.groups.indices.filter { !Logbook.groups[$0].1.contains("TAKEOFF") }, id: \.self
      ) { i in
        Section(Logbook.groups[i].0) {
          ForEach(Logbook.groups[i].1, id: \.self) { k in
            HStack {
              VStack(alignment: .leading) {
                Text(k).font(.subheadline.monospaced().bold())
                Text(Logbook.labels[k] ?? "").font(.caption).foregroundStyle(.secondary)
              }
              Spacer()
              TextField(
                "未填写", text: Binding(get: { draft.values[k] ?? "" }, set: { draft.values[k] = $0 })
              ).multilineTextAlignment(.trailing)
                .frame(maxWidth: 170).textInputAutocapitalization(.characters)
            }
          }
        }
      }
      Section("Flightradar24") { RadarLinks(f: flight, reg: draft.values["REG"] ?? "") }
      MemorySection(
        log: $draft, pending: $attachments, busy: $busy, editing: $editingCard)
    }
    .scrollDismissesKeyboard(.interactively).navigationTitle("FlyLog · " + flight.number)
    .navigationBarTitleDisplayMode(.inline)
    .navigationDestination(isPresented: $editingCard) {
      Studio(flight: flight, log: $draft, pending: attachments, manuscript: image)
    }
    .interactiveDismissDisabled(dirty || busy || editingCard)
    .navigationBarBackButtonHidden(true)
    .toolbar {
      ToolbarItem(placement: .cancellationAction) {
        Button("取消") { if dirty { discard = true } else { close() } }
      }
      ToolbarItem(placement: .confirmationAction) { Button("保存") { save() }.disabled(busy) }
    }
    .confirmationDialog("放弃未保存的日志？", isPresented: $discard, titleVisibility: .visible) {
      Button("放弃更改", role: .destructive) { close() }
    }
    .onAppear {
      if let file = draft.photo, image == nil {
        image = UIImage(contentsOfFile: Archive.folder.appending(path: file).path)
      }
    }
    .onChange(of: picker) { _, p in
      guard let p else { return }
      busy = true
      Task {
        if let data = try? await p.loadTransferable(type: Data.self),
          let photo = UIImage(data: data)
        {
          use(photo)
        } else {
          note = "未能读取照片，请重新选择。"
          busy = false
        }
        picker = nil
      }
    }
    .sheet(item: $timeSheet) { moment in
      TimeEntry(moment: moment, flight: flight, log: $draft)
    }
    .fullScreenCover(isPresented: $camera) {
      Camera { photo in
        camera = false
        if let photo { use(photo) }
      }.ignoresSafeArea()
    }
    .fullScreenCover(isPresented: $detail) {
      NavigationStack {
        GeometryReader { g in
          ScrollView([.horizontal, .vertical]) {
            if let image {
              Image(uiImage: image).resizable().scaledToFit().frame(
                width: g.size.width * scale, height: g.size.height * scale)
            }
          }.simultaneousGesture(
            MagnifyGesture().onChanged { scale = min(5, max(1, $0.magnification)) })
        }.toolbar {
          ToolbarItem(placement: .confirmationAction) {
            Button("完成") {
              scale = 1
              detail = false
            }
          }
        }
      }
    }
  }
  func openCamera() {
    guard UIImagePickerController.isSourceTypeAvailable(.camera) else {
      note = "当前设备没有可用相机，请从相册导入。"
      return
    }
    Task {
      if await AVCaptureDevice.requestAccess(for: .video) {
        camera = true
      } else {
        note = "请在系统设置中允许相机访问，或从相册导入。"
      }
    }
  }
  func use(_ photo: UIImage) {
    let size = photo.size
    let factor = min(1, 3200 / max(size.width, size.height))
    let format = UIGraphicsImageRendererFormat()
    format.scale = 1
    let rect = CGRect(
      origin: .zero, size: CGSize(width: size.width * factor, height: size.height * factor))
    let clean = UIGraphicsImageRenderer(size: rect.size, format: format).image { _ in
      photo.draw(in: rect)
    }
    guard let data = clean.jpegData(compressionQuality: 0.94) else {
      busy = false
      note = "照片转换失败"
      return
    }
    image = clean
    pending = data
    recognize(data)
  }
  func recognize(_ data: Data) {
    busy = true
    note = ""
    raw = ""
    suggestions = [:]
    Task {
      let result = await Scan.read(data)
      raw = result
      suggestions = LogParser.parse(result)
      busy = false
      note = suggestions.isEmpty ? "没有可靠的匹配项。可以手动填写或只保存照片。" : "请对照原图确认数值和单位。未采用的识别结果不会写入。"
    }
  }
  func save() {
    guard let index = store.flights.firstIndex(where: { $0.id == flight.id }) else { return }
    var list = store.flights
    var log = draft
    log.values["REG"] = Flight.cleanReg(draft.values["REG"] ?? "")
    log.values = log.values.filter {
      !$0.value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    if let pending {
      let name = UUID().uuidString + ".jpg"
      do {
        try FileManager.default.createDirectory(
          at: Archive.folder, withIntermediateDirectories: true)
        try pending.write(
          to: Archive.folder.appending(path: name), options: [.atomic, .completeFileProtection])
        log.photo = name
      } catch {
        note = "照片未保存，请检查存储空间。"
        return
      }
    }
    do { try TravelMedia.save(attachments) } catch {
      if let file = log.photo, file != flight.log.photo {
        try? FileManager.default.removeItem(at: Archive.folder.appending(path: file))
      }
      note = "旅行照片未保存，请检查存储空间。"
      return
    }
    list[index].log = log
    if store.commit(list, select: flight.id) {
      close()
    } else {
      if let file = log.photo, file != flight.log.photo {
        try? FileManager.default.removeItem(at: Archive.folder.appending(path: file))
      }
      TravelMedia.remove(attachments)
      note = "存储失败，请重试。"
    }
  }
}
struct Camera: UIViewControllerRepresentable {
  var finish: (UIImage?) -> Void
  func makeCoordinator() -> Delegate { Delegate(finish: finish) }
  func makeUIViewController(context: Context) -> UIImagePickerController {
    let c = UIImagePickerController()
    c.sourceType = .camera
    c.delegate = context.coordinator
    return c
  }
  func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}
  final class Delegate: NSObject, UINavigationControllerDelegate, UIImagePickerControllerDelegate {
    let finish: (UIImage?) -> Void
    init(finish: @escaping (UIImage?) -> Void) { self.finish = finish }
    func imagePickerControllerDidCancel(_ picker: UIImagePickerController) { finish(nil) }
    func imagePickerController(
      _ picker: UIImagePickerController,
      didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
    ) { finish(info[.originalImage] as? UIImage) }
  }
}

enum Scan {
  static func read(_ data: Data) async -> String {
    await Task.detached(priority: .userInitiated) { () -> String in
      let request = VNRecognizeTextRequest()
      request.recognitionLevel = .accurate
      request.recognitionLanguages = ["en-US", "zh-Hans"]
      request.usesLanguageCorrection = false
      let handler = VNImageRequestHandler(data: data, options: [:])
      do { try handler.perform([request]) } catch { return "" }
      return request.results?.compactMap { $0.topCandidates(1).first?.string }.joined(
        separator: "\n") ?? ""
    }.value
  }
}

private struct TimeEntry: View {
  let moment: LogMoment
  let flight: Flight
  @Binding var log: Logbook
  @Environment(\.dismiss) private var dismiss
  @LocalState private var hour: Int
  @LocalState private var minute: Int
  @LocalState private var offset: Int
  @LocalState private var basis: String
  init(moment: LogMoment, flight: Flight, log: Binding<Logbook>) {
    self.moment = moment
    self.flight = flight
    _log = log
    let source = log.wrappedValue
    let pair = LogMoment.parse(source.values[moment.rawValue] ?? "")
    _hour = LocalState(initialValue: pair?.0 ?? 12)
    _minute = LocalState(initialValue: pair?.1 ?? 0)
    _offset = LocalState(initialValue: source.day(moment))
    _basis = LocalState(initialValue: source.basis)
  }
  var body: some View {
    NavigationStack {
      Form {
        Section {
          HStack(spacing: 0) {
            Picker("时", selection: $hour) {
              ForEach(0..<24, id: \.self) { h in
                Text(String(format: "%02d", h)).monospacedDigit().tag(h)
              }
            }.pickerStyle(.wheel).frame(maxWidth: .infinity).clipped()
            Text("∶").font(.title.bold())
            Picker("分", selection: $minute) {
              ForEach(0..<60, id: \.self) { m in
                Text(String(format: "%02d", m)).monospacedDigit().tag(m)
              }
            }.pickerStyle(.wheel).frame(maxWidth: .infinity).clipped()
          }
          Picker("相对航班日期", selection: $offset) {
            ForEach(-1...2, id: \.self) { n in Text(LogMoment.dayName(n)).tag(n) }
          }.pickerStyle(.segmented)
          Picker("本次航班的时间基准", selection: $basis) {
            ForEach(["机场当地时间", "UTC", "原表时区"], id: \.self) { b in Text(b).tag(b) }
          }
        } header: {
          Text(
            (moment.inbound ? flight.to.airportName : flight.from.airportName) + " · " + flight.day)
        } footer: {
          Text("以航班日期为当日，使用 24 小时制。时间基准适用于本次日志中的所有时刻，切换时不会自动换算。")
        }
        if let previous = log.values[moment.rawValue], !previous.isEmpty {
          Section {
            LabeledContent("原记录", value: log.displayTime(moment))
            Button("清除此时间", role: .destructive) {
              log.setTime(moment, text: "", offset: 0, basis: basis)
              dismiss()
            }
          }
        }
      }.navigationTitle(moment.title).navigationBarTitleDisplayMode(.inline)
        .toolbar {
          ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
          ToolbarItem(placement: .confirmationAction) {
            Button("完成") {
              log.setTime(
                moment, text: String(format: "%02d:%02d", hour, minute), offset: offset,
                basis: basis)
              dismiss()
            }
          }
        }
    }.preferredColorScheme(.dark).tint(.ember)
  }
}
