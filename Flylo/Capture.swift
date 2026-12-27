import AVFoundation
import PDFKit
import PhotosUI
import SwiftUI
import Vision

enum Capture {
  static func code(_ data: Data) async -> PassCode? {
    await Task.detached(priority: .userInitiated) {
      let request = VNDetectBarcodesRequest()
      request.symbologies = [.pdf417, .aztec, .qr, .dataMatrix]
      do { try VNImageRequestHandler(data: data, options: [:]).perform([request]) } catch {
        return nil as PassCode?
      }
      let codes = request.results?.compactMap { $0.payloadStringValue.flatMap(PassCode.init) } ?? []
      return codes.count == 1 ? codes.first : nil
    }.value
  }
  static func photo(_ data: Data, source: String) async -> IntakeDraft {
    let text = await Scan.read(data)
    let code = await code(data)
    return await Task.detached { IntakeDraft.extract(text, source: source, barcode: code) }.value
  }
  static func pdf(_ data: Data, source: String, existing: [Flight]) async throws -> ConnectionBatch
  {
    guard let pdf = PDFDocument(data: data), !pdf.isLocked, (1...25).contains(pdf.pageCount) else {
      throw SyncIssue("请选择未加密、最多 25 页的 PDF。")
    }
    var result = ConnectionBatch(existing)
    for i in 0..<pdf.pageCount {
      try Task.checkCancellation()
      guard let page = pdf.page(at: i) else {
        result.skipped += 1
        continue
      }
      result.source = "\(source) · 第 \(i+1) 页"
      let text = page.string ?? ""
      if text.trimmingCharacters(in: .whitespacesAndNewlines).count >= 16
        && !TicketHints(text: SmartText.clean(text)).number.isEmpty
      {
        result.message(text)
      } else if let jpeg = autoreleasepool(invoking: { () -> Data? in
        let b = page.bounds(for: .mediaBox)
        let scale = 1700 / max(1, max(b.width, b.height))
        return page.thumbnail(
          of: CGSize(width: b.width * scale, height: b.height * scale), for: .mediaBox
        ).jpegData(compressionQuality: 0.9)
      }) {
        result.accept(await photo(jpeg, source: result.source))
      } else {
        result.skipped += 1
      }
    }
    return result
  }
}
struct IntakeEdit: View {
  @LocalState var draft: IntakeDraft
  let original: Data?
  let apply: (IntakeDraft) -> Bool
  @LocalState var issue = ""
  @Environment(\.dismiss) var dismiss
  func extra(_ name: String) -> Binding<String> {
    Binding(get: { draft.fields[name] ?? "" }, set: { draft.fields[name] = $0 })
  }
  var body: some View {
    NavigationStack {
      Form {
        if let original, let picture = UIImage(data: original) {
          Image(uiImage: picture).resizable().scaledToFit().frame(maxHeight: 230)
        }
        if !draft.reason.isEmpty { Text(draft.reason).foregroundStyle(Color.ember) }
        Section("航段") {
          TextField("航班号，如 MU523", text: $draft.number).textInputAutocapitalization(.characters)
            .onChange(of: draft.number) { old, new in
              if CarrierIndex.code(for: old) != CarrierIndex.code(for: new) {
                draft.company = ""
                draft.fields["design022"] = nil
                draft.fields["brandTint"] = nil
              }
            }
          TextField("航司 · 可按航班号识别", text: $draft.company)
          TextField("日期 YYYY-MM-DD", text: $draft.day)
          DatePicker(
            "选择日期",
            selection: Binding(
              get: { Self.format.date(from: draft.day) ?? Date() },
              set: { draft.day = Self.format.string(from: $0) }), displayedComponents: .date)
          airport("出发", $draft.origin)
          Button("交换起降机场", systemImage: "arrow.up.arrow.down") {
            let tmp = draft.origin
            draft.origin = draft.destination
            draft.destination = tmp
            let term = draft.fields["terminal"]
            draft.fields["terminal"] = draft.fields["arrivalTerminal"]
            draft.fields["arrivalTerminal"] = term
          }
          airport("到达", $draft.destination)
        }
        Section("票面与飞机") {
          TextField("出发航站楼", text: extra("terminal"))
          TextField("到达航站楼", text: extra("arrivalTerminal"))
          TextField("登机口", text: extra("gate"))
          TextField("座位", text: $draft.seat)
          TextField("舱等", text: extra("cabin"))
          AircraftInput(value: $draft.model)
          TextField("飞机注册号", text: $draft.reg)
        }
        if let row = draft.flight {
          Section("纪念票预览") {
            Ticket(f: row).listRowInsets(EdgeInsets())
            Text(row.from.mapName + " → " + row.to.mapName)
          }
        } else {
          Text("请填写有效日期、航班号与两座不同的机场。未识别的航司请手动填写名称。").font(.footnote)
        }
        if !issue.isEmpty { Text(issue).foregroundStyle(Color.ember) }
      }.autocorrectionDisabled().navigationTitle("核对航段").navigationBarTitleDisplayMode(.inline)
        .toolbar {
          ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
          ToolbarItem(placement: .confirmationAction) {
            Button("确认") { if apply(draft) { dismiss() } else { issue = "与现有航段重复，请检查日期和航向。" } }
              .disabled(draft.flight == nil)
          }
        }
        .alert(
          "未能加入", isPresented: Binding(get: { !issue.isEmpty }, set: { if !$0 { issue = "" } })
        ) {
          Button("好") {}
        } message: {
          Text(issue)
        }
    }
  }
  static let format: DateFormatter = {
    let f = DateFormatter()
    f.locale = Locale(identifier: "en_US_POSIX")
    f.dateFormat = "yyyy-MM-dd"
    f.isLenient = false
    return f
  }()
  func airport(_ label: String, _ code: Binding<String>) -> some View {
    HStack {
      TextField(label + "机场代码", text: code).textInputAutocapitalization(.characters)
      NavigationLink {
        AtlasList(kind: .airport) { code.wrappedValue = $0 }
      } label: {
        Text(Atlas.identify(code.wrappedValue)?.mapName ?? "查找机场").font(.footnote)
      }
    }
  }
}
