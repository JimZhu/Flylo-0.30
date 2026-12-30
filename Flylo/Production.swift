import SwiftUI
import UniformTypeIdentifiers

extension Flight {
  var production: String { boarding?["project031"] ?? "" }
  var fareText: String { boarding?["fare031"] ?? "" }
  var costCurrency: String { boarding?["currency031"] ?? "CNY" }
  var claimState: String { boarding?["claim031"] ?? "待整理" }
  var purpose: String { boarding?["purpose031"] ?? "拍摄" }
  func assigning(_ project: String) -> Flight {
    if project == production { return self }
    return revised([
      "project031": project, "fare031": "", "currency031": "", "claim031": "", "purpose031": "",
    ])
  }
}

struct ProductionReport {
  let rows: [Flight]
  let hours: AirTotals
  let km: Int
  let totals: [String: Decimal]
  let pending: [String: Decimal]
  let missing: Int
  static func amount(_ raw: String) -> Decimal? {
    let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
    guard text.range(of: #"^[0-9]{1,10}([.,][0-9]{1,2})?$"#, options: .regularExpression) != nil
    else { return nil }
    return Decimal(
      string: text.replacingOccurrences(of: ",", with: "."),
      locale: Locale(identifier: "en_US_POSIX"))
  }
  static func display(_ amount: Decimal) -> String {
    let f = NumberFormatter()
    f.locale = Locale(identifier: "en_US_POSIX")
    f.numberStyle = .decimal
    f.minimumFractionDigits = 2
    f.maximumFractionDigits = 2
    return f.string(from: NSDecimalNumber(decimal: amount)) ?? "\(amount)"
  }
  init(_ list: [Flight]) {
    rows = list.sorted { ($0.day, $0.number) < ($1.day, $1.number) }
    hours = AirTotals(rows)
    km = rows.reduce(0) { $0 + $1.distance }
    var values = [String: Decimal]()
    var due = [String: Decimal]()
    var empty = 0
    for f in rows {
      guard let n = Self.amount(f.fareText) else {
        empty += 1
        continue
      }
      values[f.costCurrency, default: 0] += n
      if ["待整理", "待报销", "已提交"].contains(f.claimState) { due[f.costCurrency, default: 0] += n }
    }
    totals = values
    pending = due
    missing = empty
  }
  func filtered(status: String, currency: String) -> ProductionReport {
    ProductionReport(
      rows.filter { f in
        guard currency.isEmpty || f.costCurrency == currency else { return false }
        switch status {
        case "": return true
        case "待结清": return ["待整理", "待报销", "已提交"].contains(f.claimState)
        case "未填金额": return Self.amount(f.fareText) == nil
        default: return f.claimState == status
        }
      })
  }
  var csv: Data {
    var table = [["项目", "日期", "航班号", "出发", "到达", "用途", "里程 km", "飞行分钟", "币种", "机票金额", "报销状态"]]
    for f in rows {
      let minutes = AirTime.calculate(f, log: f.log).minutes.map(String.init) ?? ""
      let value = Self.amount(f.fareText).map { NSDecimalNumber(decimal: $0).stringValue } ?? ""
      table.append([
        f.production, f.day, f.number, f.from.code, f.to.code, f.purpose, String(f.distance),
        minutes, value.isEmpty ? "" : f.costCurrency, value, f.claimState,
      ])
    }
    return FlightTable.csvRows(table)
  }
}
#if os(iOS)
  private struct ProductionCSV: FileDocument {
    static var readableContentTypes: [UTType] { [.commaSeparatedText] }
    let data: Data
    init(_ data: Data) { self.data = data }
    init(configuration: ReadConfiguration) throws {
      data = configuration.file.regularFileContents ?? Data()
    }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
      FileWrapper(regularFileWithContents: data)
    }
  }
  struct ProductionCenter: View {
    @ObservedObject var store: Archive
    @LocalState private var query = ""
    var body: some View {
      let groups = Dictionary(
        grouping: store.recent.filter { !$0.production.isEmpty }, by: \.production)
      List {
        NavigationLink {
          ProductionPicker(store: store, name: "")
        } label: {
          Label("新建项目", systemImage: "plus.circle")
        }.disabled(!store.flights.contains { $0.production.isEmpty })
        if groups.isEmpty {
          ContentUnavailableView(
            "按拍摄项目归档", systemImage: "film.stack",
            description: Text(
              store.flights.isEmpty ? "先添加航班，再把往返和转机航段归入一个项目。" : "把勘景、拍摄与返程归到同一个项目，分别记录机票费用和报销进度。"))
        }
        ForEach(
          groups.keys.sorted().filter {
            query.isEmpty || $0.localizedCaseInsensitiveContains(query)
          }, id: \.self
        ) { name in
          if let rows = groups[name] {
            NavigationLink {
              ProductionDetail(store: store, name: name)
            } label: {
              VStack(alignment: .leading, spacing: 6) {
                Text(name).font(.headline)
                Text("\(rows.last?.day ?? "") — \(rows.first?.day ?? "")").font(
                  .caption.monospacedDigit())
                Text(
                  "\(rows.count) 段  ·  \(rows.filter{!["已报销","无需报销"].contains($0.claimState)}.count) 段待结清"
                ).font(.subheadline).foregroundStyle(.secondary)
              }
            }
          }
        }
        Section {
          Text("每个航段可关联一个项目，不影响旅行分组。已归档的航段需先从原项目移除，才能分配到其他项目。").font(.footnote).foregroundStyle(
            .secondary)
        }
      }.searchable(text: $query, prompt: "搜索项目名称").navigationTitle(
        store.showcasing ? "项目差旅 · 演示" : "项目差旅")
    }
  }
  private struct ProductionPicker: View {
    @ObservedObject var store: Archive
    let name: String
    @Environment(\.dismiss) private var dismiss
    @LocalState private var title = ""
    @LocalState private var query = ""
    @LocalState private var selected = Set<UUID>()
    @LocalState private var initialized = false
    @LocalState private var confirm = false
    var clean: String { title.trimmingCharacters(in: .whitespacesAndNewlines) }
    var duplicate: Bool {
      store.flights.contains {
        !$0.production.isEmpty && $0.production != name
          && $0.production.localizedCaseInsensitiveCompare(clean) == .orderedSame
      }
    }
    var removed: [Flight] {
      store.flights.filter { !name.isEmpty && $0.production == name && !selected.contains($0.id) }
    }
    var body: some View {
      List {
        Section {
          TextField("例如 · 纪录片外景拍摄", text: $title)
          if duplicate { Text("已有同名项目，请换个名称。").foregroundStyle(.red) }
          TextField("按航班号、城市或机场代码筛选", text: $query)
        }
        Section("已选 \(selected.count) 段") {
          ForEach(
            store.recent.filter { f in
              (f.production.isEmpty || f.production == name)
                && (query.isEmpty
                  || [f.day, f.number, f.from.code, f.to.code, f.from.mapName, f.to.mapName].joined(
                    separator: " "
                  ).localizedCaseInsensitiveContains(query))
            }
          ) { f in
            Button {
              if !selected.insert(f.id).inserted { selected.remove(f.id) }
            } label: {
              HStack {
                Image(systemName: selected.contains(f.id) ? "checkmark.circle.fill" : "circle")
                  .foregroundStyle(Color.ember)
                FlightLine(f: f)
              }
            }.buttonStyle(.plain)
          }
        }
      }.navigationTitle(name.isEmpty ? "新建项目" : "管理航段").navigationBarTitleDisplayMode(.inline)
        .onAppear {
          if !initialized {
            title = name
            if !name.isEmpty {
              selected = Set(store.flights.filter { $0.production == name }.map(\.id))
            }
            initialized = true
          }
        }
        .toolbar {
          Button("保存") { if removed.isEmpty { save() } else { confirm = true } }.disabled(
            clean.isEmpty || clean.count > 80 || duplicate || (name.isEmpty && selected.isEmpty))
        }
        .confirmationDialog(
          "移除 \(removed.count) 段将清除这些航段的项目费用、用途和报销记录。航班和旅行分组会保留。", isPresented: $confirm,
          titleVisibility: .visible
        ) {
          Button(selected.isEmpty ? "解散项目" : "确认移除", role: .destructive) { save() }
        }
    }
    func save() {
      let list = store.flights.map { f -> Flight in
        if selected.contains(f.id) && (f.production == name || f.production.isEmpty) {
          return f.production.isEmpty ? f.assigning(clean) : f.revised(["project031": clean])
        }
        if !name.isEmpty && f.production == name { return f.assigning("") }
        return f
      }
      if store.commit(list, select: store.selected) { dismiss() }
    }
  }
  private struct ProductionDetail: View {
    @ObservedObject var store: Archive
    let name: String
    @LocalState private var exporting = false
    @LocalState private var issue = ""
    @LocalState private var status = ""
    @LocalState private var currency = ""
    @LocalState private var exportData = Data()
    var body: some View {
      let all = ProductionReport(store.flights.filter { $0.production == name })
      let report = all.filtered(status: status, currency: currency)
      let filtered = !status.isEmpty || !currency.isEmpty
      List {
        if let first = all.rows.first {
          Section {
            AlbumGlobe(list: all.rows, focus: first.focus)
            LabeledContent("航段", value: "\(all.rows.count) 段 · \(all.km.formatted()) km")
            LabeledContent(
              "飞行时长", value: all.hours.valid > 0 ? AirTime.format(all.hours.minutes) : "待补时刻")
            if all.hours.valid < all.rows.count {
              Text("未计入 \(all.rows.count-all.hours.valid) 段缺少完整时刻的航班").font(.caption)
            }
            NavigationLink("管理航段与项目名称") { ProductionPicker(store: store, name: name) }
          }
          Section {
            Picker("报销进度", selection: $status) {
              Text("全部").tag("")
              ForEach(["待结清", "未填金额", "待整理", "待报销", "已提交", "已报销", "无需报销"], id: \.self) { Text($0) }
            }
            Picker("币种", selection: $currency) {
              Text("全部币种").tag("")
              ForEach(
                Set(all.rows.map(\.costCurrency)).union([currency]).subtracting([""]).sorted(),
                id: \.self
              ) { Text($0) }
            }
            if filtered {
              Button("清除筛选") {
                status = ""
                currency = ""
              }
            }
            LabeledContent("符合条件", value: "\(report.rows.count) / \(all.rows.count) 段")
            ForEach(report.totals.keys.sorted(), id: \.self) { currency in
              LabeledContent(
                currency, value: ProductionReport.display(report.totals[currency] ?? 0))
              LabeledContent(
                "待结清",
                value: currency + " " + ProductionReport.display(report.pending[currency] ?? 0)
              ).font(.footnote).foregroundStyle(.secondary)
            }
            if report.missing > 0 {
              Text("还有 \(report.missing) 段未填写金额").foregroundStyle(.secondary)
            }
            Button {
              issue = ""
              exportData = report.csv
              exporting = true
            } label: {
              Label(
                filtered ? "导出筛选结果 · CSV" : "导出全部航段明细 · CSV", systemImage: "square.and.arrow.up")
            }
            .disabled(report.rows.isEmpty)
            if !issue.isEmpty { Text(issue).foregroundStyle(.red) }
          } header: {
            Text("机票费用")
          } footer: {
            Text(
              "筛选仅影响费用、下方列表与导出，地图仍显示整个项目。各币种分别汇总。待结清包含待整理、待报销和已提交。导出包含项目名称、行程和费用，不含乘客姓名、会员号或私人笔记。")
          }
          Section("航段费用") {
            if report.rows.isEmpty { Text("没有符合条件的航段").foregroundStyle(.secondary) }
            ForEach(report.rows) { f in
              NavigationLink {
                ProductionFare(store: store, flight: f)
              } label: {
                VStack(alignment: .leading, spacing: 6) {
                  FlightLine(f: f)
                  Text(
                    "\(f.purpose) · \(f.claimState) · "
                      + (f.fareText.isEmpty ? "待录入" : f.costCurrency + " " + f.fareText)
                  ).font(.caption).foregroundStyle(Color.ember)
                }
              }
            }
          }
        } else {
          Text("项目已更名或解散，请返回项目列表。")
        }
      }.navigationTitle(name).navigationBarTitleDisplayMode(.inline)
        .fileExporter(
          isPresented: $exporting, document: ProductionCSV(exportData),
          contentType: .commaSeparatedText, defaultFilename: "Flylo-Project"
        ) { result in if case .failure(let error) = result { issue = error.localizedDescription } }
    }
  }
  private struct ProductionFare: View {
    @ObservedObject var store: Archive
    let flight: Flight
    @Environment(\.dismiss) private var dismiss
    @LocalState private var amount = ""
    @LocalState private var currency = "CNY"
    @LocalState private var status = "待整理"
    @LocalState private var purpose = "拍摄"
    @LocalState private var initialized = false
    var body: some View {
      Form {
        Section {
          FlightLine(f: flight)
          Picker("出差用途", selection: $purpose) {
            ForEach(["勘景", "拍摄", "采访", "转场", "返程", "会议", "其他"], id: \.self) { Text($0) }
          }
        }
        Section {
          Picker("币种", selection: $currency) {
            ForEach(
              "CNY HKD USD EUR GBP JPY THB BRL SGD AUD CAD KRW TWD AED MYR PHP IDR VND NZD CHF"
                .split(separator: " ").map(String.init), id: \.self
            ) { Text($0) }
          }
          TextField("该航段机票金额", text: $amount).keyboardType(.decimalPad)
          if !amount.isEmpty && ProductionReport.amount(amount) == nil {
            Text("请输入非负金额，最多两位小数，不含千位分隔符。").foregroundStyle(.red)
          }
          Picker("报销状态", selection: $status) {
            ForEach(["待整理", "待报销", "已提交", "已报销", "无需报销"], id: \.self) { Text($0) }
          }
        } footer: {
          Text("联程票请分摊到各段，或只在一个航段填写整张票的费用，避免重复统计。")
        }
      }.navigationTitle("航段费用").navigationBarTitleDisplayMode(.inline)
        .onAppear {
          if !initialized {
            amount = flight.fareText
            currency = flight.costCurrency
            status = flight.claimState
            purpose = flight.purpose
            initialized = true
          }
        }
        .toolbar {
          Button("保存") {
            var list = store.flights
            guard
              let i = list.firstIndex(where: {
                $0.id == flight.id && $0.production == flight.production
              })
            else { return }
            let price =
              ProductionReport.amount(amount).map { NSDecimalNumber(decimal: $0).stringValue } ?? ""
            list[i] = list[i].revised([
              "fare031": price, "currency031": currency, "claim031": status, "purpose031": purpose,
            ])
            if store.commit(list, select: store.selected) { dismiss() }
          }.disabled(!amount.isEmpty && ProductionReport.amount(amount) == nil)
        }
    }
  }
#endif
