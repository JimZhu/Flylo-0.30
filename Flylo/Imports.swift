import AVFoundation
import PhotosUI
import SwiftUI
import UniformTypeIdentifiers

struct ChooseBrand: View {
  let action: (String) -> Void
  @Environment(\.dismiss) var dismiss
  @LocalState var query = ""
  var body: some View {
    List {
      ForEach(DirectoryItem.find(query, in: DirectoryItem.companies)) { entry in
        let key = entry.code
        Button {
          action(key)
          dismiss()
        } label: {
          HStack(spacing: 13) {
            if entry.priority == 0 {
              CarrierMark(code: key).frame(width: 63, height: 29).padding(5).background(
                .white, in: RoundedRectangle(cornerRadius: 7))
            } else {
              Image(systemName: "airplane").foregroundStyle(.secondary).frame(width: 73, height: 39)
            }
            VStack(alignment: .leading, spacing: 3) {
              Text(entry.title).foregroundStyle(.primary)
              if !entry.subtitle.isEmpty {
                Text(entry.subtitle).font(.caption).foregroundStyle(.secondary)
              }
            }
            Spacer()
            Text(key).foregroundStyle(.secondary).font(.caption.monospaced())
          }
        }.buttonStyle(.plain)
      }
    }.navigationTitle("选择航司").searchable(text: $query, prompt: "名称、简称或代码")
  }
}

struct ConnectionImport: View {
  @ObservedObject var store: Archive
  let gmail: Bool
  let done: () -> Void
  @LocalState var file = false
  @LocalState var progress = ""
  @LocalState var issue = ""
  @LocalState var batch: ConnectionBatch?
  @LocalState var selected = Set<UUID>()
  @LocalState var client: GmailLogin?
  @LocalState var task: Task<Void, Never>?
  @LocalState var query =
    "{subject:机票 subject:行程单 subject:航旅纵横 subject:航班 subject:itinerary subject:e-ticket subject:\"flight confirmation\"}"
  @LocalState var pasted = ""
  @LocalState var pictures = [PhotosPickerItem]()
  @LocalState var camera = false
  @LocalState var edit: IntakeDraft?
  @LocalState var exercise = false
  @LocalState var attach = false
  @LocalState var images = [UUID: Data]()
  @LocalState var search = ""
  @LocalState var batchID = UUID()
  @ViewBuilder var tools: some View {
    Section("智能录入") {
      PhotosPicker(selection: $pictures, maxSelectionCount: 20, matching: .images) {
        Label("批量识别登机牌 · 最多 20 张", systemImage: "photo.stack")
      }
      Button {
        openCamera()
      } label: {
        Label("拍摄纸质登机牌", systemImage: "camera")
      }
      Button {
        file = true
      } label: {
        Label("选择行程表或 PDF", systemImage: "doc")
      }
      Text("支持航旅纵横 XLSX、UTF-8 CSV 和最多 25 页的 PDF。本机识别，每次新识别将替换未保存的预览。").font(.caption)
        .foregroundStyle(.secondary)
      Link(
        "航旅纵横行程导出",
        destination: URL(string: "https://www.umetrip.com/webStatic/about/increment.html")!)
    }.disabled(task != nil)
  }
  func openCamera() {
    guard UIImagePickerController.isSourceTypeAvailable(.camera) else {
      issue = "设备相机不可用，请从相册选择。"
      return
    }
    Task {
      if await AVCaptureDevice.requestAccess(for: .video) {
        camera = true
      } else {
        issue = "请在系统设置中允许相机权限。"
      }
    }
  }
  func photos(_ list: [PhotosPickerItem], captured: Data? = nil) {
    begin("在本机识别…")
    let id = batchID
    task = Task {
      var b = ConnectionBatch(store.flights)
      var saved = [UUID: Data]()
      let total = captured == nil ? list.count : 1
      for i in 0..<total {
        guard !Task.isCancelled && batchID == id else { return }
        progress = "识别登机牌 \(i+1) / \(total)"
        let data: Data?
        if let captured { data = captured } else { data = await TravelMedia.read(list[i]) }
        guard let data else {
          b.skipped += 1
          continue
        }
        let draft = await Capture.photo(data, source: "照片 \(i+1)")
        let n = b.rows.count + b.pending.count
        b.accept(draft)
        if b.rows.count + b.pending.count > n { saved[draft.id] = data }
      }
      if !Task.isCancelled && batchID == id {
        images = saved
        show(b)
      }
    }
  }
  func fix(_ d: IntakeDraft) -> Bool {
    guard var b = batch, let f = d.flight,
      exercise || !store.flights.contains(where: { ImportBatch.key($0) == ImportBatch.key(f) }),
      !b.rows.contains(where: { $0.id != f.id && ImportBatch.key($0) == ImportBatch.key(f) })
    else { return false }
    if let i = b.rows.firstIndex(where: { $0.id == f.id }) {
      b.rows[i] = f
    } else {
      b.pending.removeAll { $0.id == d.id }
      b.skipped = max(0, b.skipped - 1)
      b.rows.append(f)
    }
    b.labels[f.id] = d.source
    batch = b
    selected.insert(f.id)
    search = ""
    return true
  }
  func paste(sample: String? = nil) {
    let body = String((sample ?? pasted).prefix(60000))
    let existing = sample == nil ? store.flights : []
    begin("正在拆分行程…")
    exercise = sample != nil
    task = Task {
      let b = await Task.detached {
        var result = ConnectionBatch(existing)
        result.source = "粘贴"
        result.message(body)
        return result
      }.value
      if !Task.isCancelled { show(b) }
    }
  }
  @ViewBuilder func review(_ b: ConnectionBatch) -> some View {
    let rows =
      search.isEmpty
      ? b.rows
      : b.rows.filter { f in
        [
          f.from.code, f.to.code, f.number, f.day, f.from.mapName, f.to.mapName, f.airline,
          f.aircraft,
        ].contains { $0.localizedCaseInsensitiveContains(search) }
      }
    Section(exercise ? "示例预览 · 不写入个人票夹" : "核对后加入个人票夹") {
      IntakeSummary(
        ready: b.rows.count, pending: b.pending.count, duplicates: b.duplicates,
        skipped: max(0, b.skipped - b.pending.count))
      Text("请核对出发日期、航向及是否实际乘机。点铅笔编辑和预览登机牌。只保存勾选的航段。").font(.caption).foregroundStyle(.secondary)
      if !images.isEmpty {
        Toggle("同时保存所选航段的票面照片", isOn: $attach)
        Text("照片可能包含姓名和条码。保存后会随航班参与备份及已开启的 iCloud 同步。").font(.caption).foregroundStyle(.secondary)
      }
      if b.rows.count > 5 { TextField("按机场、航班、日期或机型筛选", text: $search) }
      if !rows.isEmpty {
        let ids = Set(rows.map(\.id))
        Button(ids.isSubset(of: selected) ? "取消选择当前结果" : "全选当前结果") {
          if ids.isSubset(of: selected) { selected.subtract(ids) } else { selected.formUnion(ids) }
        }
      }
      if exercise {
        Button("结束练习") {
          batch = nil
          exercise = false
          selected = []
        }
      } else if !b.rows.isEmpty {
        Button("加入票夹（\(selected.count)）") { commit(b) }.disabled(selected.isEmpty)
      }
      if b.rows.isEmpty && b.pending.isEmpty { Text("未找到新航段，请核对输入内容、重复项或取消通知。").font(.callout) }
    }
    if !b.pending.isEmpty {
      Section("待补充 · 不会自动保存") {
        ForEach(b.pending) { d in
          Button {
            edit = d
          } label: {
            VStack(alignment: .leading, spacing: 5) {
              Text([d.source, d.number, d.day].filter { !$0.isEmpty }.joined(separator: " · "))
                .font(.subheadline)
              Text(d.reason).font(.caption).foregroundStyle(.secondary)
            }
          }
        }
      }
    }
    Section {
      ForEach(rows) { f in
        let src = b.labels[f.id] ?? "行程"
        HStack {
          Button {
            if !selected.insert(f.id).inserted { selected.remove(f.id) }
          } label: {
            IntakeLine(row: f, source: src, selected: selected.contains(f.id))
          }.buttonStyle(.plain)
          Button {
            edit = IntakeDraft(f, source: src)
          } label: {
            Image(systemName: "pencil.circle").font(.title2).frame(width: 40, height: 44)
          }.buttonStyle(.borderless).accessibilityLabel("核对 " + f.number)
        }
      }
    }
  }
  var body: some View {
    List {
      if gmail {
        Section("Google 只读授权") {
          Text(
            "仅本次读取。授权范围覆盖整个邮箱，Flylo 按下方条件搜索最近匹配的 100 封邮件，读取正文及 XLSX、CSV、PDF 附件。在本机处理，不保存邮件正文或授权令牌。"
          )
          .font(.footnote)
          TextField("Gmail 搜索条件", text: $query, axis: .vertical).autocorrectionDisabled()
            .textInputAutocapitalization(.never)
          if GmailLogin.id == nil {
            Text("此构建未配置 Google iOS 客户端。可先粘贴行程邮件试用，配置方法见工程内的 Connections.md。").font(.footnote)
              .foregroundStyle(Color.ember)
          } else {
            Button("授权并查找航班") { connect() }.disabled(
              task != nil || query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
          }
        }
      } else {
        tools
      }
      Section("多段行程邮件或文字") {
        TextField("粘贴行程，每段一行，含航班号、完整日期和起降机场", text: $pasted, axis: .vertical).lineLimit(3...8)
        Button("识别粘贴内容") { paste() }.disabled(task != nil || pasted.isEmpty)
        Button("试用示例行程") {
          paste(
            sample:
              "MU523 2026-09-15 PVG T1 → NRT T2 SEAT 03A 公务舱\nCX101 2026-10-18 HKG → SYD SEAT 24A\nCX101 2026-10-18 HKG → SYD SEAT 24A\nCA123 PEK → ICN"
          )
        }.disabled(task != nil)
      }
      if task != nil {
        Section {
          ProgressView(progress)
          Button("停止") { stop() }
        }
      }
      if !issue.isEmpty { Text(issue).font(.footnote).foregroundStyle(Color.ember) }
      if let batch { review(batch) }
    }.navigationTitle(gmail ? "Gmail" : "智能录入").navigationBarTitleDisplayMode(.inline)
      .onDisappear { if !camera && edit == nil { stop() } }
      .sheet(item: $edit) { item in IntakeEdit(draft: item, original: images[item.id], apply: fix) }
      .fullScreenCover(isPresented: $camera) {
        Camera { image in
          camera = false
          guard let image else { return }
          let scale = min(1, 2300 / max(1, max(image.size.width, image.size.height)))
          let rect = CGRect(
            origin: .zero,
            size: CGSize(width: image.size.width * scale, height: image.size.height * scale))
          let format = UIGraphicsImageRendererFormat()
          format.scale = 1
          let resized = UIGraphicsImageRenderer(size: rect.size, format: format).image { _ in
            image.draw(in: rect)
          }
          if let data = resized.jpegData(compressionQuality: 0.92) { photos([], captured: data) }
        }.ignoresSafeArea()
      }
      .onChange(of: pictures) { _, items in
        if !items.isEmpty {
          pictures = []
          photos(items)
        }
      }
      .fileImporter(
        isPresented: $file,
        allowedContentTypes: [
          UTType(filenameExtension: "xlsx") ?? .data, .commaSeparatedText, .plainText, .pdf,
        ]
      ) { result in
        guard case .success(let url) = result else { return }
        let existing = store.flights
        begin("在手机上读取行程…")
        task = Task {
          do {
            let result = try await Task.detached(priority: .userInitiated) {
              let scope = url.startAccessingSecurityScopedResource()
              defer { if scope { url.stopAccessingSecurityScopedResource() } }
              guard (try url.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0) <= 12_000_000
              else { throw SheetReader.broken }
              if url.pathExtension.lowercased() == "pdf" {
                return try await Capture.pdf(
                  Data(contentsOf: url), source: "PDF", existing: existing)
              }
              var batch = ConnectionBatch(existing)
              batch.source = "表格"
              let rows = try SheetReader().read(
                Data(contentsOf: url), excel: url.pathExtension.lowercased() == "xlsx")
              try batch.table(rows)
              return batch
            }.value
            if !Task.isCancelled { show(result) }
          } catch { if !Task.isCancelled { fail(error) } }
        }
      }
  }
  func begin(_ label: String) {
    batchID = UUID()
    exercise = false
    images = [:]
    attach = false
    search = ""
    progress = label
    issue = ""
    batch = nil
    selected = []
  }
  func stop() {
    task?.cancel()
    client?.cancel()
    client = nil
    task = nil
  }
  func show(_ input: ConnectionBatch) {
    var result = input
    if !exercise { result.completeModels(using: store.flights) }
    for i in result.rows.indices.prefix(25) {
      let k = result.rows[i].airlineCode
      result.rows[i].boarding?["design022"] = BrandCache.shared.design(k)?.packed
      result.rows[i].boarding?["brandTint"] = BrandCache.shared.tint(k)
    }
    task = nil
    client = nil
    issue = ""
    batch = result
    selected = []
  }
  func fail(_ error: Error) {
    task = nil
    client = nil
    issue = (error as? SyncIssue)?.text ?? "读取失败，请检查网络或文件格式。"
  }
  func connect() {
    guard
      let window = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first(
        where: { $0.activationState == .foregroundActive })?.keyWindow
    else { return }
    let login = GmailLogin(window: window)
    client = login
    begin("等待 Google 授权…")
    let q = query
    task = Task {
      do {
        let token = try await login.login()
        progress = "查找行程邮件…"
        let results = try await GmailScan.fetch(token: token, existing: store.flights, query: q) {
          n in progress = "已检查 " + String(n) + " 封邮件"
        }
        if !Task.isCancelled { show(results) }
      } catch { if !Task.isCancelled { fail(error) } }
    }
  }
  func commit(_ b: ConnectionBatch) {
    guard !exercise else { return }
    var current = ConnectionBatch(store.flights)
    for var row in b.rows where selected.contains(row.id) {
      let carrier = row.airlineCode
      row.boarding?["design022"] = BrandCache.shared.design(carrier)?.packed
      if let hex = BrandCache.shared.tint(row.airlineCode) { row.boarding?["brandTint"] = hex }
      current.add(row)
    }
    guard !store.showcasing else {
      issue = "请先切换至我的飞行"
      return
    }
    var files = [String: Data]()
    if attach {
      for i in current.rows.indices {
        if let bytes = images[current.rows[i].id] {
          let name = TravelMedia.filename(bytes)
          files[name] = bytes
          current.rows[i].passFile = name
        }
      }
    }
    do { try TravelMedia.save(files) } catch {
      issue = "照片未保存，请检查可用空间"
      return
    }
    if let first = current.rows.first, store.commit(current.rows + store.flights, select: first.id)
    {
      done()
    } else {
      TravelMedia.remove(files)
      issue = "未加入新航班，请检查重复项或存储空间。"
    }
  }
}

struct StyleConnection: View {
  @AppStorage("flylo.pack.url") var endpoint = ""
  @AppStorage("brandNetwork") var online = true
  @LocalState var status = ""
  @LocalState var busy = false
  var body: some View {
    Form {
      Section("联网制票") {
        Toggle("联网匹配航司素材", isOn: $online)
        Text("已有专属样式时直接使用。其他航司可通过在线标志提取配色，离线使用上次结果或内置样式。").font(.footnote)
      }
      Section("自定义票样库 · 可选") {
        TextField("HTTPS 票样包地址", text: $endpoint).keyboardType(.URL).textInputAutocapitalization(
          .never
        ).autocorrectionDisabled()
        Button("下载并验证票样包") {
          busy = true
          Task {
            defer { busy = false }
            do {
              let count = try await BrandCache.shared.refreshStyles(endpoint)
              status = "已更新 " + String(count) + " 个票样。新收藏将使用更新后的样式。"
            } catch { status = (error as? SyncIssue)?.text ?? "无法更新，已保留原有票样。" }
          }
        }.disabled(!online || busy || endpoint.isEmpty)
        Button("恢复内置票样") {
          BrandCache.shared.clearStyles()
          endpoint = ""
          status = "已恢复。已收藏的票面不变。"
        }.disabled(busy)
        if !status.isEmpty { Text(status).font(.footnote) }
        Text("只填写你信任的公开 HTTPS 地址，勿填写密码或密钥。这里下载整份样式表，不向该地址发送行程。").font(.caption).foregroundStyle(
          .secondary)
      }
    }.navigationTitle("票样设置")
  }
}
