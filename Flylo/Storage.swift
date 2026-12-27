import SwiftUI
import UniformTypeIdentifiers

private struct SaveFile: UIViewControllerRepresentable {
  let url: URL
  func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
    UIDocumentPickerViewController(forExporting: [url], asCopy: true)
  }
  func updateUIViewController(_ v: UIDocumentPickerViewController, context: Context) {}
}
private final class Outgoing: Identifiable {
  let url: URL
  init(_ url: URL) { self.url = url }
  deinit { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
}
private final class Incoming: Identifiable {
  let value: Staged
  init(_ value: Staged) { self.value = value }
  deinit { value.remove() }
}
struct StorageCenter: View {
  @ObservedObject var store: Archive
  @LocalState private var busy = false
  @LocalState private var reading = false
  @LocalState private var erase = false
  @LocalState private var message = ""
  @LocalState private var file: Outgoing?
  @LocalState private var stage: Incoming?
  @LocalState private var usage = ""
  var snapshot: Snapshot {
    Snapshot(
      demo: store.showcasing, list: store.flights, profile: store.showcasing ? nil : store.pilot)
  }
  var body: some View {
    List {
      Section(store.showcasing ? "示例旅行" : "个人票夹") {
        LabeledContent("航班", value: "\(store.flights.count) 段")
        LabeledContent("附件占用", value: usage)
        if busy { ProgressView("正在处理文件…") }
        if !message.isEmpty { Text(message).font(.callout).foregroundStyle(Color.ember) }
      }
      Section {
        Button("保存完整备份 · .flylo") { send("flylo") }
        Button("从文件恢复") { reading = true }
      } header: {
        Text("本地备份")
      } footer: {
        Text("仅包含当前空间的记录、原票、FlyLog、照片、旅行与明信片。个人备份另含个人资料和会员卡。备份和表格未经单独加密，请保存在私密位置。")
      }
      Section("导出航班清单 · 含座位与注册号") {
        Button("Excel 表格") { send("xlsx") }
        Button("CSV 表格") { send("csv") }
      }
      Section {
        Button("清理下载的航司图标") {
          BrandCache.shared.purgeDownloaded()
          message = "已清理下载缓存，内置图标仍可离线使用。"
        }
        if !store.showcasing { Button("清空个人航班、资料和会员卡", role: .destructive) { erase = true } }
      }
    }.navigationTitle("数据与存储").disabled(busy || !store.readable).interactiveDismissDisabled(busy)
      .task(id: store.flights) {
        let names = snapshot.files
        let root = store.root
        usage = await Task.detached {
          let bytes = names.reduce(Int64(0)) { s, n in
            s
              + Int64(
                (try? root.appending(path: n).resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
              )
          }
          return "\(names.count) 份 · "
            + ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file)
        }.value
      }
      .sheet(item: $file) { export in
        SaveFile(url: export.url).ignoresSafeArea()
      }
      .fileImporter(isPresented: $reading, allowedContentTypes: [.data]) { result in
        if case .success(let url) = result {
          load(url)
        } else if case .failure(let e) = result {
          message = e.localizedDescription
        }
      }
      .sheet(item: $stage) { preview in
        NavigationStack { RestorePanel(store: store, stage: preview.value, message: $message) }
      }
      .alert("永久清空个人数据？", isPresented: $erase) {
        Button("取消", role: .cancel) {}
        Button("清空", role: .destructive) {
          guard !store.showcasing else { return }
          let old = store.pilot
          if store.update(Pilot()) {
            if store.commit([], select: nil) {
              message = "已清空个人票夹与资料。"
            } else {
              _ = store.update(old)
              message = "清空失败，请检查存储空间。"
            }
          } else {
            message = "资料未清空。"
          }
        }
      } message: {
        Text("个人航班、照片、旅行、明信片和会员卡将从本机移除。此操作无法撤销。建议先导出备份。")
      }
  }
  func send(_ ext: String) {
    busy = true
    message = ""
    let snap = snapshot
    let root = store.root
    Task {
      do {
        let result = try await Task.detached {
          let dir = Pack.temp()
          try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
          let url = dir.appending(path: (snap.demo ? "Flylo-Demo." : "Flylo-Personal.") + ext)
          do {
            if ext == "flylo" {
              try Pack.write(snap, root: root, url: url)
            } else {
              let data = ext == "csv" ? FlightTable.csv(snap.list) : FlightTable.xlsx(snap.list)
              try data.write(to: url, options: [.atomic, .completeFileProtection])
            }
            return url
          } catch {
            try? FileManager.default.removeItem(at: dir)
            throw error
          }
        }.value
        file = Outgoing(result)
      } catch { message = error.localizedDescription }
      busy = false
    }
  }
  func load(_ url: URL) {
    busy = true
    message = ""
    Task {
      do {
        let result = try await Task.detached {
          let scoped = url.startAccessingSecurityScopedResource()
          defer { if scoped { url.stopAccessingSecurityScopedResource() } }
          return try Pack.read(url)
        }.value
        guard result.snapshot.demo == store.showcasing else {
          result.remove()
          throw SaveFault.wrong
        }
        stage = Incoming(result)
      } catch { message = error.localizedDescription }
      busy = false
    }
  }
}
struct RestorePanel: View {
  @ObservedObject var store: Archive
  let stage: Staged
  @Binding var message: String
  @Environment(\.dismiss) var dismiss
  @LocalState private var selected = Set<UUID>()
  @LocalState private var profile = false
  @LocalState private var replace = false
  @LocalState private var busy = false
  @LocalState private var ask = false
  @LocalState private var problem = ""
  var snap: Snapshot { stage.snapshot }
  var all: Set<UUID> { Set(snap.list.map(\.id)) }
  var rows: [Flight] {
    replace ? snap.list : stage.merge(existing: store.flights, selected: selected)
  }
  var body: some View {
    List {
      Section {
        Text(snap.created.formatted())
        Text("\(snap.list.count) 个航段 · \(snap.files.count) 份附件")
        Toggle("替换当前空间的全部航班", isOn: $replace)
        if snap.profile != nil { Toggle("覆盖个人资料及会员卡", isOn: $profile) }
        if busy { ProgressView() }
        if !problem.isEmpty { Text(problem).foregroundStyle(.red) }
      } footer: {
        Text(replace ? "将移除当前空间所有旧航班与独有附件。" : "合并会保留本机记录，跳过编号相同或同日、同航班号、同起降机场的记录。")
      }
      if !replace {
        Section {
          Button(selected == all ? "取消全选" : "全选") { selected = selected == all ? [] : all }
          ForEach(snap.list) { f in
            Button {
              if !selected.insert(f.id).inserted { selected.remove(f.id) }
            } label: {
              HStack {
                Image(systemName: selected.contains(f.id) ? "checkmark.circle.fill" : "circle")
                FlightLine(f: f)
              }
            }
          }
        }
      }
    }.navigationTitle("恢复预览").navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() }.disabled(busy) }
        ToolbarItem(placement: .confirmationAction) {
          Button("恢复 \(rows.count) 段") { ask = true }.disabled(
            busy || (rows.isEmpty && !profile && !replace))
        }
      }.interactiveDismissDisabled(busy).disabled(busy)
      .onAppear { selected = all }
      .alert("确认恢复？", isPresented: $ask) {
        Button("取消", role: .cancel) {}
        Button("确认", role: replace || profile ? .destructive : nil) { restore() }
      } message: {
        Text(
          (replace ? "替换全部航班" : "新增 \(rows.count) 段，跳过 \(selected.count-rows.count) 段")
            + (profile ? "。个人资料和会员卡将被覆盖。" : "。保留当前资料。"))
      }
  }
  func restore() {
    busy = true
    let subset = rows
    let root = store.root
    let original = store.flights
    let pilot = store.pilot
    let s = stage
    Task {
      do {
        let (fresh, urls) = try await Task.detached { try s.materialize(subset, in: root) }.value
        do {
          guard store.showcasing == snap.demo, store.flights == original, store.pilot == pilot
          else { throw SaveFault.wrong }
          if profile, let p = snap.profile, !store.update(p) { throw SaveFault.space }
          guard
            store.commit(
              replace ? fresh : original + fresh,
              select: fresh.first?.id ?? (replace ? nil : store.selected))
          else {
            if profile { _ = store.update(pilot) }
            throw SaveFault.space
          }
        } catch {
          for u in urls { try? FileManager.default.removeItem(at: u) }
          throw error
        }
        message = "已恢复 \(fresh.count) 个航段。"
        dismiss()
      } catch { problem = error.localizedDescription }
      busy = false
    }
  }
}
