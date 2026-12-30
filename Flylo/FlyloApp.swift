import CloudKit
import Photos
import PhotosUI
import SwiftUI
import UniformTypeIdentifiers

@main struct FlyloApp: App {
  var body: some Scene { WindowGroup { RootView().preferredColorScheme(.dark).tint(.ember) } }
}
struct RootView: View {
  @StateObject private var store = Archive()
  @StateObject private var sync = SyncSession()
  private var canSync: Bool {
    sync.enabled && sync.automatic && phase == .active && screen == nil && !store.showcasing
      && !welcome && guided && !shield.locked
  }
  @AppStorage("lock025") var lock = 0
  @StateObject private var shield = Curtain()
  @AppStorage("guided023") private var guided = false
  @LocalState private var nextScreen: Screen?
  private var guide: Bool { !guided && (!welcome || skip) }
  @LocalState private var screen: Screen?
  @AppStorage("brandNetwork") private var useLogos = true
  @Environment(\.scenePhase) private var phase
  @LocalState private var welcome = true
  @Environment(\.accessibilityReduceMotion) var reduce
  @AppStorage("skipIntro") var skip = false
  @LocalState private var start = Date()
  @LocalState private var departure: Date?
  @LocalState private var revealed = false
  private func enter() {
    guard departure == nil else { return }
    if reduce {
      withAnimation(.easeOut(duration: 0.18)) { welcome = false }
    } else {
      departure = Date()
      withAnimation(.easeInOut(duration: 0.63).delay(0.56)) { revealed = true }
    }
  }
  var body: some View {
    ZStack {
      Starfield().ignoresSafeArea()
      Group {
        if #available(iOS 27.1, *) {
          AdaptiveHost(store: store, screen: $screen, entering: welcome && !skip)
        } else {
          Home(store: store, screen: $screen, isVisible: !welcome || skip, phone: UIDevice.current.userInterfaceIdiom == .phone)
            .padding(.horizontal, 12).padding(.vertical, 6)
        }
      }
      .id(store.showcasing)
      .disabled(guide).accessibilityHidden(guide)
      .scaleEffect(welcome && !skip && !reduce && !revealed ? 0.82 : 1)
      .opacity(!guided || (welcome && !skip && !revealed) ? 0 : 1)
      .allowsHitTesting(!welcome || skip)
      .accessibilityHidden(welcome && !skip)
      if welcome && !skip {
        let papers = Array((store.flights.isEmpty ? Flight.samples : store.flights).prefix(6))
        GeometryReader { viewport in
          let edges = viewport.safeAreaInsets
          TimelineView(
            .animation(minimumInterval: 1.0 / 60, paused: reduce || phase != .active)
          ) { timeline in
            Intro(
              flights: papers,
              phase: reduce ? 0 : timeline.date.timeIntervalSince(start) * 0.83,
              elapsed: departure.map { max(0, timeline.date.timeIntervalSince($0)) } ?? 0,
              insets: viewport.safeAreaInsets, start: enter)
          }.frame(
            width: viewport.size.width + edges.leading + edges.trailing,
            height: viewport.size.height + edges.top + edges.bottom
          )
          .offset(x: -edges.leading, y: -edges.top)
        }.allowsHitTesting(departure == nil).transition(.opacity)
      }
      if guide {
        FirstJourney { route, demo in
          store.switchSpace(demo)
          guided = true
          screen = route
        }
      }
    }
    .background(SceneProbe(layer: shield).frame(width: 0, height: 0))
    .onReceive(NotificationCenter.default.publisher(for: .CKAccountChanged)) { _ in
      if sync.enabled || sync.busy || sync.preview != nil { sync.accountChanged() }
    }
    .task(id: canSync) {
      guard canSync else { return }
      while !Task.isCancelled {
        do { try await Task.sleep(for: .seconds(2)) } catch { return }
        await sync.check(store, auto: true)
        do { try await Task.sleep(for: .seconds(178)) } catch { return }
      }
    }
    .onChange(of: phase, initial: true) { _, p in shield.update(p, mode: lock) }
    .onChange(of: lock) { _, value in shield.update(phase, mode: value) }
    .task(id: departure) {
      guard departure != nil else { return }
      do { try await Task.sleep(for: .seconds(LaunchPath.duration)) } catch { return }
      withAnimation(reduce ? nil : .easeInOut(duration: 0.22)) { welcome = false }
    }
    .onChange(of: store.flights.map(\.airlineCode), initial: true) { _, codes in
      BrandCache.shared.start(codes)
    }
    .onChange(of: useLogos) { _, enabled in BrandCache.shared.setting(enabled) }
    .onChange(of: phase) { _, p in if p == .active { BrandCache.shared.begin() } }
    .onAppear { if skip { welcome = false } }
    .sheet(
      item: $screen,
      onDismiss: {
        if let next = nextScreen {
          nextScreen = nil
          screen = next
        }
      }
    ) { destination in
      NavigationStack {
        switch destination {
        case .search: LibraryView(store: store, routeOnly: false, focusSearch: true)
        case .list, .route: LibraryView(store: store, routeOnly: destination == .route)
        case .add, .scan:
          if store.showcasing {
            ContentUnavailableView {
              Label("当前在示例旅行", systemImage: "binoculars")
            } description: {
              Text("新航班将保存到你的个人票夹。")
            } actions: {
              Button("切回并添加") {
                store.switchSpace(false)
                nextScreen = .add
                screen = nil
              }
              Button("取消") { screen = nil }
            }
          } else {
            AddFlight(store: store, openScanner: destination == .scan)
          }
        case .profile:
          ProfileCenter(sync: sync, store: store) { next in
            nextScreen = next
            screen = nil
          }
        case .table, .mail:
          ConnectionImport(store: store, gmail: destination == .mail) { screen = nil }.toolbar {
            ToolbarItem(placement: .cancellationAction) { Button("关闭") { screen = nil } }
          }
        case .stats: Statistics(store: store)
        case .ticket: if let f = store.current { PassDetail(store: store, f: f, screen: $screen) }
        case .log: if let f = store.current { LogEditor(store: store, flight: f) }
        }
      }.preferredColorScheme(.dark).tint(.ember)
    }
    .alert(
      "本地收藏",
      isPresented: Binding(get: { store.error != nil }, set: { if !$0 { store.error = nil } })
    ) {
      Button("好") { store.error = nil }
    } message: {
      Text(store.error ?? "")
    }
  }
}
struct LibraryView: View {
  @ObservedObject var store: Archive
  let routeOnly: Bool
  var focusSearch = false
  @LocalState private var searchActive = false
  @LocalState private var index: [FlightSearch] = []
  @Environment(\.dismiss) var close
  @LocalState var query = ""
  @LocalState var logs = false
  var matches: [Flight] {
    FlightSearch.results(index, query).filter { f in
      if logs && !f.log.exists { return false }
      if routeOnly, let s = store.current,
        Set([s.from.code, s.to.code]) != Set([f.from.code, f.to.code])
      {
        return false
      }
      return true
    }
  }
  var body: some View {
    let results = matches
    List {
      Picker("筛选", selection: $logs) {
        Text("全部登机牌").tag(false)
        Text("FlyLog").tag(true)
      }.pickerStyle(.segmented)
      if results.isEmpty { Text("没有符合条件的航班").foregroundStyle(.secondary) }
      ForEach(results) { f in
        Button {
          store.locate(f)
          close()
        } label: {
          VStack(alignment: .leading, spacing: 0) {
            FlightRow(f: f)
            Text(
              [f.from.airportName + " → " + f.to.airportName, f.aircraft, f.cabinLabel].filter {
                !$0.isEmpty
              }.joined(separator: "  ·  ")
            ).font(.caption).foregroundStyle(.secondary)
          }.contentShape(Rectangle())
        }.buttonStyle(.plain)
          .swipeActions {
            Button("删除", role: .destructive) { pending = f }
          }
      }
      Text("用空格组合关键词，如「海航 公务舱」。轻点结果定位到票夹，左滑可删除记录。").font(.footnote).foregroundStyle(.secondary)
    }.searchable(
      text: $query, isPresented: $searchActive,
      placement: .navigationBarDrawer(displayMode: .always), prompt: "航司、机场、机型、舱位"
    )
    .onChange(of: store.flights, initial: true) { _, _ in
      index = store.recent.map(FlightSearch.init)
    }
    .onAppear { if focusSearch { searchActive = true } }
    .navigationTitle(routeOnly ? "这条航线" : focusSearch ? "搜索航班" : "我的收藏")
    .toolbar { ToolbarItem(placement: .cancellationAction) { Button("关闭") { close() } } }
    .confirmationDialog(
      "删除航班及关联的 FlyLog？",
      isPresented: Binding(get: { pending != nil }, set: { if !$0 { pending = nil } }),
      titleVisibility: .visible, presenting: pending
    ) { f in
      Button("删除", role: .destructive) {
        let remaining = store.flights.filter { $0.id != f.id }
        store.commit(remaining, select: store.selected == f.id ? nil : store.selected)
      }
    }
  }
  @LocalState var pending: Flight?
}
struct PassDetail: View {
  @ObservedObject var store: Archive
  let f: Flight
  @Binding var screen: Screen?
  @Environment(\.dismiss) var close
  var item: Flight { store.flights.first { $0.id == f.id } ?? f }
  var body: some View {
    ScrollView {
      VStack(spacing: 20) {
        EnlargedTicket(flight: item)
        EditionActions(store:store,f:item)
        NavigationLink {
          BoardingFields(store: store, flight: item)
        } label: {
          Label("编辑票面信息", systemImage: "pencil")
        }
        OriginalPass(store: store, flight: item)
        VStack(spacing: 15) {
          LabeledContent("航空公司", value: f.airline)
          LabeledContent("航空联盟", value: Alliance.lookup(item.airlineCode).rawValue)
          LabeledContent("机型", value: item.aircraft.isEmpty ? "未记录" : item.aircraft)
          LabeledContent("出发", value: item.from.detailName(item.traveller.departure))
          LabeledContent("抵达", value: item.to.detailName(item.traveller.arrival))
          if item.traveller.hasMembership {
            LabeledContent("常旅客", value: item.traveller.memberLine(full: false))
            if !item.traveller.level.isEmpty { LabeledContent("联盟等级", value: item.traveller.level) }
            if !item.traveller.badge.isEmpty { LabeledContent("票面标识", value: item.traveller.badge) }
          }
          LabeledContent("球面距离", value: "\(f.distance.formatted()) km")
          LabeledContent("飞机注册号", value: item.registration.isEmpty ? "未记录" : item.registration)
          RadarLinks(f: item, reg: item.registration)
        }.padding().background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 18))
        NavigationLink {
          LogEditor(store: store, flight: item)
        } label: {
          Label(item.log.exists ? "查看或编辑 FlyLog" : "添加 FlyLog", systemImage: "pencil.line").frame(
            maxWidth: .infinity
          ).padding()
        }.background(Color.ember.opacity(0.12), in: Capsule())
        if item.log.hasTimes {
          VStack(alignment: .leading, spacing: 10) {
            Text("实际飞行时间 · " + item.log.basis).font(.caption).foregroundStyle(.secondary)
            FlightTimes(f: item, log: item.log)
          }.padding().background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 18))
        }
        if ["V1", "VR", "V2"].contains(where: { item.log.values[$0] != nil }) {
          Metrics(log: item.log)
        }
        if store.flights.count > 1 {
          Button {
            screen = .list
          } label: {
            HStack {
              Text("更多航班")
              Spacer()
              Image(systemName: "chevron.right")
            }.padding()
          }
        }
        Text("纪念票面，不能用于登机。\(f.sample ? "此航班及数据为演示内容。":"")").font(.footnote).foregroundStyle(
          .secondary)
      }.padding().frame(maxWidth: 540).frame(maxWidth: .infinity)
    }.navigationTitle("登机牌").navigationBarTitleDisplayMode(.inline)
      .toolbar { ToolbarItem(placement: .cancellationAction) { Button("返回票夹") { close() } } }
  }
}
struct Statistics: View {
  @ObservedObject var store: Archive
  @Environment(\.dismiss) var close
  var body: some View {
    let flights = store.flights
    List {
      Section {
        HoursPanel(flights: flights)
      } footer: {
        Text("按离地至触地计算。不含滑行、缺少时刻或时区未确认的航段。")
      }
      NavigationLink {
        CollectionsCenter(store: store)
      } label: {
        Label("飞行收藏", systemImage: "medal")
      }
      StoryLink(store:store)
      Section("飞行档案") {
        LabeledContent("航班", value: "\(flights.count) 次")
        LabeledContent("累计球面距离", value: "\(flights.reduce(0){ $0+$1.distance }.formatted()) km")
        LabeledContent("到访机场", value: "\(Set(flights.flatMap{[$0.from.code,$0.to.code]}).count) 座")
        LabeledContent("航空公司", value: "\(Set(flights.map(\.airline)).count) 家")
        LabeledContent("FlyLog", value: "\(flights.filter{$0.log.exists}.count) 份")
        if let longest = flights.max(by: { $0.distance < $1.distance }) {
          LabeledContent("最远航段", value: "\(longest.from.code) → \(longest.to.code)")
        }
      }
      let counts = Breakdown(flights)
      Section {
        ForEach(Alliance.allCases, id: \.self) { alliance in
          CountLine(
            title: alliance.rawValue, count: counts.alliances[alliance] ?? 0, total: flights.count,
            tint: alliance.tint, logo: true)
        }
      } header: {
        Text("航空联盟")
      } footer: {
        Text("按航班号中的航司代码及内置成员表统计，不追溯历史变动。其他包含非成员及未识别航司。")
      }
      Section {
        if flights.isEmpty { Text("添加航班后可查看机型分布").foregroundStyle(.secondary) }
        ForEach(counts.makers, id: \.self) { name in
          FleetGroup(name: name, data: counts, total: flights.count)
        }
      } header: {
        Text("制造商与机型")
      } footer: {
        Text("每个航段计一次。横条表示占全部航段的比例，系列下列出具体型号。只记录系列的航班可在登机牌详情里补填子型号。")
      }
      OfflineBrands(flights: flights)
      if store.showcasing {
        Section("示例旅行") {
          Text("仅统计当前示例，个人收藏不会受到影响。")
          Button("补齐缺少的示例") {
            store.commit(
              flights + Flight.missingExamples(Flight.samples, in: flights), select: store.selected)
          }
        }
      }
      Section {
        HStack(spacing: 12) {
          BadgeIcon(side: 52)
          VStack(alignment: .leading, spacing: 4) {
            Text("Flylo").font(.title2.bold())
            Text("Every flight, remembered.").font(.caption).foregroundStyle(.secondary)
          }
        }
        LabeledContent("作者", value: "Jim Zhu")
        LabeledContent(
          "版本",
          value: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
            ?? "0.25")
        Text("记录和原件保存在本机。航线为大圆示意，非实际航迹。地理数据来自 Natural Earth。").font(.footnote)
          .foregroundStyle(.secondary)
      }
    }.navigationTitle(store.showcasing ? "示例统计" : "飞行统计")
      .toolbar { ToolbarItem(placement: .cancellationAction) { Button("关闭") { close() } } }
  }
}
struct AddFlight: View {
  @ObservedObject var store: Archive
  var openScanner = false
  @LocalState var initialized = false
  @LocalState var showScanner = false
  @LocalState var matched: LoyaltyCard?
  var candidate: LoyaltyCard? { store.pilot.match(brand, on: LoyaltyCard.date(day)) }
  func fillCard() {
    if let last = matched {
      for key in last.fields.keys { boarding.removeValue(forKey: key) }
      matched = nil
    }
    if let card = candidate,
      ["member", "tier", "level", "program"].allSatisfy({ boarding[$0, default: ""].isEmpty })
    {
      boarding.merge(card.fields) { _, new in new }
      matched = card
    }
  }
  @Environment(\.dismiss) var close
  @LocalState var start = ""
  @LocalState var end = ""
  @LocalState var boarding: [String: String] = [:]
  @LocalState var carrier = ""
  @LocalState var number = ""
  @LocalState var reg = ""
  @LocalState var type = ""
  @LocalState var seat = ""
  @LocalState var day = Date()
  @LocalState var places = [String: String]()
  @LocalState var warning = ""
  @LocalState var picked: PhotosPickerItem?
  @LocalState var scanning = false
  @LocalState var textRead = ""
  @LocalState var scanHint = ""
  @LocalState var checkDate = false
  @LocalState var confirmDate = false
  @LocalState var chosenBrand = ""
  @LocalState var ink: String?
  @LocalState var inkID = ""
  @LocalState var loadingStyle = false
  @AppStorage("brandNetwork") private var brandNetwork = true
  var brand: String {
    if !chosenBrand.isEmpty { return chosenBrand }
    if !carrier.isEmpty, let k = CarrierIndex.identify(carrier) { return k }
    let n = CarrierIndex.number(number)
    guard n.range(of: "^[A-Z0-9]{2}[0-9]{1,4}[A-Z]?$", options: .regularExpression) != nil else {
      return ""
    }
    return String(n.prefix(2))
  }
  func selectBrand(_ key: String) {
    chosenBrand = key
    carrier = CarrierIndex.names[key] ?? key
    if number.count <= 2 && key.count == 2 { number = key }
  }
  var boardingData: [String: String] {
    var copy = boarding
    copy["design022"] = BrandCache.shared.design(brand)?.packed
    if inkID == brand { copy["brandTint"] = ink }
    if !brand.isEmpty && brand != String(CarrierIndex.number(number).prefix(2)) {
      copy["operatorCode"] = brand
    }
    return copy
  }
  var mock: Flight {
    let empty = Port(code: "—", city: "—", lat: 0, lon: 0)
    let fmt = DateFormatter()
    fmt.locale = Locale(identifier: "en_US_POSIX")
    fmt.dateFormat = "yyyy-MM-dd"
    var info = boardingData
    info["operatorCode"] = brand
    return Flight(
      from: port(start) ?? empty, to: port(end) ?? empty, airline: carrier,
      number: number.isEmpty ? brand : CarrierIndex.number(number), day: fmt.string(from: day),
      seat: code(seat), aircraft: type, boarding: info)
  }
  var brandSection: some View {
    Section {
      NavigationLink {
        ChooseBrand(action: selectBrand)
      } label: {
        HStack {
          Image(systemName: "airplane.circle")
          Text(brand.isEmpty ? "选择航司" : (CarrierIndex.names[brand] ?? brand))
          Spacer()
          Text(brand).foregroundStyle(.secondary)
        }
      }
      if !brand.isEmpty {
        Ticket(f: mock).listRowInsets(EdgeInsets(top: 6, leading: 8, bottom: 6, trailing: 8))
        HStack {
          if loadingStyle { ProgressView().controlSize(.small) }
          Text(loadingStyle ? "正在匹配航司配色…" : "纪念票预览 · 随舱位和票面信息更新").font(.caption)
          Spacer()
          if !chosenBrand.isEmpty {
            Button("自动") {
              chosenBrand = ""
              carrier = CarrierIndex.names[String(CarrierIndex.number(number).prefix(2))] ?? ""
            }
          }
        }
        if !chosenBrand.isEmpty && CarrierIndex.number(number).count > 2
          && !CarrierIndex.number(number).hasPrefix(brand) && brand.count == 2
        {
          Text("所选航司和航班号不同，将按所选承运航司制票。请核对是否为共享航班。").font(.caption).foregroundStyle(Color.ember)
        }
      }
    } header: {
      Text("自动制票")
    } footer: {
      Text("优先使用内置票样。其他航司可根据标志配色生成纪念票。联网时仅按航司代码请求素材，可在飞行统计中关闭。")
    }
    .task(id: brand + String(brandNetwork)) {
      let key = brand
      inkID = key
      ink = BrandCache.shared.tint(key)
      loadingStyle = false
      guard !key.isEmpty, brandNetwork, PaperStock(f: mock, privateFields: false).usesAdaptiveInk
      else { return }
      loadingStyle = true
      try? await Task.sleep(nanoseconds: 350_000_000)
      guard !Task.isCancelled else { return }
      let result = await BrandCache.shared.generate(key)
      guard !Task.isCancelled else { return }
      ink = result
      loadingStyle = false
    }
  }
  func code(_ s: String) -> String {
    s.uppercased().trimmingCharacters(in: .whitespacesAndNewlines)
  }
  func airportKey(_ input: String) -> String {
    let id = Port.normalized(code(input))
    if !id.isEmpty && id.contains(where: { !$0.isASCII }) { return Atlas.identify(id)?.code ?? id }
    return id
  }
  func port(_ s: String) -> Port? {
    let id = airportKey(s)
    if id == "HET" { return Port.onDate(id, LoyaltyCard.date(day)) }
    if let airport = Port.all[id] { return airport }
    guard id.range(of: "^[A-Z]{3}$", options: .regularExpression) != nil else { return nil }
    if let p = known(id) { return p }
    guard let lat = Double(places[id + "lat"] ?? ""), let lon = Double(places[id + "lon"] ?? ""),
      abs(lat) <= 90, abs(lon) <= 180
    else { return nil }
    let name = places[id + "city"] ?? ""
    return Port(code: id, city: name.isEmpty ? id : name, lat: lat, lon: lon)
  }
  func known(_ id: String) -> Port? {
    if id == "HET" { return Port.onDate(id, LoyaltyCard.date(day)) }
    return Port.all[id] ?? store.flights.flatMap { [$0.to, $0.from] }.first { $0.code == id }
  }
  func airport(_ title: String, _ s: Binding<String>) -> some View {
    let id = airportKey(s.wrappedValue)
    return Section(title) {
      HStack {
        TextField("机场名称或代码", text: s).textInputAutocapitalization(.characters)
        if let p = known(id) {
          Text(p.airportName + " · " + p.code).font(.subheadline).foregroundStyle(Color.ember)
            .lineLimit(2).minimumScaleFactor(0.7)
        }
      }
      NavigationLink {
        AtlasList(kind: .airport, pick: { s.wrappedValue = $0 }, query: known(id) == nil ? id : "")
      } label: {
        HStack {
          Label("查找机场", systemImage: "magnifyingglass")
          Spacer()
          if let zone = known(id)?.zone {
            Text(zone.identifier).font(.caption).foregroundStyle(.secondary)
          }
        }
      }
      if id.count == 3 && id.allSatisfy({ $0.isASCII && $0.isLetter }) && known(id) == nil {
        Text("未收录的机场，请补充十进制度坐标。南纬、西经为负值。").font(.caption)
        TextField(
          "城市", text: Binding(get: { places[id + "city"] ?? "" }, set: { places[id + "city"] = $0 })
        )
        TextField(
          "纬度", text: Binding(get: { places[id + "lat"] ?? "" }, set: { places[id + "lat"] = $0 })
        ).keyboardType(.numbersAndPunctuation)
        TextField(
          "经度", text: Binding(get: { places[id + "lon"] ?? "" }, set: { places[id + "lon"] = $0 })
        ).keyboardType(.numbersAndPunctuation)
      }
    }
  }
  var body: some View {
    Form {
      Section {
        PhotosPicker(selection: $picked, matching: .images) {
          Label("识别单张登机牌或截图", systemImage: "text.viewfinder")
        }.disabled(scanning)
        if scanning { ProgressView("本机识别中…") }
        if !scanHint.isEmpty { Text(scanHint).font(.footnote).foregroundStyle(Color.ember) }
        if !textRead.isEmpty {
          DisclosureGroup("查看识别文本") { Text(textRead).font(.caption).textSelection(.enabled) }
        }
        NavigationLink {
          ConnectionImport(store: store, gmail: false) { close() }
        } label: {
          Label("智能录入 · 相机、批量照片、PDF 与行程表", systemImage: "wand.and.stars")
        }
        NavigationLink {
          ConnectionImport(store: store, gmail: true) { close() }
        } label: {
          Label("Gmail · 查找行程邮件", systemImage: "envelope")
        }
        NavigationLink("从 CSV 批量导入历史航班") { HistoryImporter(store: store) { close() } }
      }
      brandSection
      airport("出发 · 例如 PVG", $start)
      airport("到达 · 例如 NRT", $end)
      Section("航班信息") {
        DatePicker("出发日期", selection: $day, displayedComponents: .date)
        TextField("航班号，例如 MU523", text: $number).textInputAutocapitalization(.characters)
        TextField(
          "航空公司",
          text: Binding(
            get: { carrier },
            set: { v in
              carrier = v
              chosenBrand = ""
            }))
        AircraftInput(value: $type)
        TextField("飞机注册号（选填）", text: $reg).textInputAutocapitalization(.characters)
          .autocorrectionDisabled()
        TextField("座位（选填）", text: $seat)
        Picker(
          "客舱等级",
          selection: Binding(get: { boarding["cabin"] ?? "" }, set: { boarding["cabin"] = $0 })
        ) {
          Text("未记录").tag("")
          Text("经济舱").tag("Economy")
          Text("超级经济舱").tag("Premium Economy")
          Text("公务舱").tag("Business")
          Text("头等舱").tag("First")
        }
      }
      Section("旅客") {
        TextField(
          "英文姓名（选填）",
          text: Binding(get: { boarding["passenger"] ?? "" }, set: { boarding["passenger"] = $0 })
        ).textInputAutocapitalization(.characters)
        if let card = matched {
          Text("自动匹配 · " + card.program + " " + card.masked).foregroundStyle(Color.ember).font(
            .footnote)
        }
        CardPicker(cards: store.pilot.cards, data: $boarding, day: LoyaltyCard.date(day)) {
          matched = nil
        }
      }
      TravellerFields(
        data: Binding(
          get: { boarding },
          set: { values in
            if let card = matched, card.fields.keys.contains(where: { boarding[$0] != values[$0] })
            {
              matched = nil
            }
            boarding = values
          }), number: brand.isEmpty ? number : brand, history: store.flights)
      if !warning.isEmpty { Text(warning).foregroundStyle(Color.ember) }
    }.onAppear {
      if !initialized {
        initialized = true
        if store.pilot.autoFill {
          if !openScanner { start = store.pilot.home }
          boarding["passenger"] = store.pilot.passenger
        }
        showScanner = openScanner
      }
    }.photosPicker(isPresented: $showScanner, selection: $picked, matching: .images)
      .onChange(of: candidate) { _, _ in fillCard() }
      .onChange(of: picked) { _, item in
        guard let item else { return }
        scanning = true
        textRead = ""
        scanHint = ""
        Task {
          defer {
            scanning = false
            picked = nil
          }
          guard let data = try? await item.loadTransferable(type: Data.self),
            let img = UIImage(data: data)
          else {
            scanHint = "读取失败，可手动填写。"
            return
          }
          let size = img.size
          let factor = min(1, 2800 / max(size.width, size.height))
          let rect = CGRect(
            origin: .zero, size: CGSize(width: size.width * factor, height: size.height * factor))
          let format = UIGraphicsImageRendererFormat()
          format.scale = 1
          let upright = UIGraphicsImageRenderer(size: rect.size, format: format).image { _ in
            img.draw(in: rect)
          }
          guard let normalized = upright.jpegData(compressionQuality: 0.94) else {
            scanHint = "图片转换失败。"
            return
          }
          textRead = await Scan.read(normalized)
          let barcode = await Capture.code(normalized)
          let info = IntakeDraft.extract(textRead, source: "单张登机牌", barcode: barcode)
          var hints = TicketHints(text: SmartText.clean(textRead))
          if !info.reason.isEmpty && (hints.multiple || barcode != nil) {
            scanHint = info.reason + "。请通过智能录入核对，或手动填写。"
            return
          }
          hints.number = info.number
          if !info.origin.isEmpty { hints.ports = [info.origin, info.destination] }
          if !info.seat.isEmpty { hints.seat = info.seat }
          if !info.airline.isEmpty { hints.carrier = info.airline }
          hints.day = IntakeEdit.format.date(from: info.day)
          if type.isEmpty { type = info.model }
          if reg.isEmpty { reg = info.reg }
          for key in ["gate", "time"] where boarding[key, default: ""].isEmpty {
            boarding[key] = info.fields[key]
          }
          if hints.ports.count == 2 {
            if start.isEmpty || start == store.pilot.home { start = hints.ports[0] }
            if end.isEmpty { end = hints.ports[1] }
          }
          if number.isEmpty || (number.count == 2 && !hints.number.isEmpty) {
            number = hints.number
          }
          if (boarding["cabin"] ?? "").isEmpty {
            boarding["cabin"] = ConnectionBatch.cabin(textRead)
          }
          if carrier.isEmpty { carrier = hints.carrier }
          if !hints.number.isEmpty && !chosenBrand.isEmpty && hints.number.hasPrefix(chosenBrand) {
            number = hints.number
          }
          if seat.isEmpty { seat = hints.seat }
          if hints.ports.count != 2
            || (code(start) == hints.ports[0] && code(end) == hints.ports[1])
          {
            if reg.isEmpty, let registration = LogParser.parse(textRead)["REG"] {
              reg = registration
            }
            if boarding["terminal", default: ""].isEmpty {
              boarding["terminal"] = hints.departureTerminal
            }
            if boarding["arrivalTerminal", default: ""].isEmpty {
              boarding["arrivalTerminal"] = hints.arrivalTerminal
            }
          }
          checkDate = hints.day == nil
          if let date = hints.day { day = date }
          scanHint =
            hints.day == nil ? "未识别到完整日期，请设置出发日期，并核对机场方向和航站楼及航班号。" : "请核对日期、航站楼、机场方向及航班号再保存。"
        }
      }.onChange(of: number) { before, after in
        let prefix = String(CarrierIndex.number(after).prefix(2))
        if chosenBrand.isEmpty
          && (carrier.isEmpty
            || CarrierIndex.names[String(CarrierIndex.number(before).prefix(2))] == carrier)
        {
          carrier = CarrierIndex.names[prefix] ?? ""
        }
      }.autocorrectionDisabled().navigationTitle("添加航班").navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) { Button("取消") { close() } }
        ToolbarItem(placement: .confirmationAction) {
          Button("保存") { if checkDate { confirmDate = true } else { save() } }.disabled(scanning)
        }
      }
      .alert("请确认票面未识别出的出发日期", isPresented: $confirmDate) {
        Button("返回核对", role: .cancel) {}
        Button("按 " + LoyaltyCard.date(day) + " 保存") { save() }
      }
  }
  func save() {
    guard let a = port(start), let b = port(end), a.code != b.code,
      CarrierIndex.number(number).count >= 3,
      !code(carrier).isEmpty
    else {
      warning = "请核对两个不同的机场、坐标、航班号和航空公司。"
      return
    }
    let fmt = DateFormatter()
    fmt.locale = Locale(identifier: "en_US_POSIX")
    fmt.dateFormat = "yyyy-MM-dd"
    var f = Flight(
      from: a, to: b, airline: carrier, number: CarrierIndex.number(number),
      day: fmt.string(from: day),
      seat: code(seat), aircraft: code(type), boarding: boardingData)
    f.registration = reg
    f.fillKnownRegistration()
    if store.flights.contains(where: {
      !$0.sample && ImportBatch.key($0) == ImportBatch.key(f)
    }) {
      warning = "这个航段已经在收藏夹中。"
      return
    }
    if store.commit([f] + store.flights, select: f.id) {
      close()
    } else {
      warning = "存储失败，请检查设备空间。"
    }
  }
}

struct HistoryImporter: View {
  @ObservedObject var store: Archive
  let done: () -> Void
  @LocalState var choose = false
  @LocalState var batch: ImportBatch?
  @LocalState var issue = ""
  var body: some View {
    List {
      Section {
        Button("选择 CSV 文件") { choose = true }
        Text("请使用 UTF-8，按下列顺序填写表头和数据。机型和座位可以留空。")
        Text(
          "date,flight,from,to,airline,aircraft,seat,departure_terminal,arrival_terminal,registration\n2026-02-18,MU523,PVG,NRT,中国东方航空,A330,32A,T1,T2,"
        )
        .font(.caption.monospaced()).textSelection(.enabled)
        if !issue.isEmpty { Text(issue).foregroundStyle(Color.ember) }
      }
      if let batch {
        Section("导入前核对") {
          Text(
            "可导入 \(batch.records.count) 条  ·  重复 \(batch.duplicates) 条  ·  跳过 \(batch.skipped.count) 条"
          )
          if !batch.skipped.isEmpty {
            Text(
              "请检查日期、机场代码或列数。跳过的行号（最多显示 20 个）\n"
                + batch.skipped.prefix(20).map(String.init).joined(separator: "、")
            ).foregroundStyle(Color.ember)
          }
          if let error = batch.error { Text(error).foregroundStyle(Color.ember) }
          if let first = batch.records.first {
            Button("确认导入 \(batch.records.count) 个航段") {
              if store.commit(batch.records + store.flights, select: first.id) {
                done()
              } else {
                issue = "保存失败，请重试。"
              }
            }
          }
        }
        ForEach(batch.records) { f in FlightRow(f: f) }
      }
    }.navigationTitle("导入历史航班")
      .fileImporter(isPresented: $choose, allowedContentTypes: [.commaSeparatedText, .plainText]) {
        result in
        batch = nil
        issue = ""
        do {
          let url = try result.get()
          let scoped = url.startAccessingSecurityScopedResource()
          defer { if scoped { url.stopAccessingSecurityScopedResource() } }
          guard (try url.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0) < 2_000_000 else {
            issue = "文件过大，请分批导入。"
            return
          }
          batch = ImportBatch(
            text: try String(contentsOf: url, encoding: .utf8), existing: store.flights)
        } catch { issue = "读取失败，请选择 UTF-8 编码的 CSV 文件。" }
      }
  }
}

struct EnlargedTicket: View {
  let flight: Flight
  @LocalState private var zoom = false
  @LocalState private var options = false
  var body: some View {
    Button {
      zoom = true
    } label: {
      VStack(spacing: 8) {
        Ticket(f: flight, privateFields: true)
        Label("放大查看票面", systemImage: "plus.magnifyingglass").font(.footnote)
      }
    }.buttonStyle(.plain).fullScreenCover(isPresented: $zoom) {
      NavigationStack {
        GeometryReader { g in
          let width = max(g.size.width, 840)
          ScrollView([.horizontal, .vertical]) {
            Ticket(f: flight, privateFields: true).frame(width: width)
              .frame(minHeight: g.size.height)
          }
        }.background(Color.night.ignoresSafeArea()).navigationTitle("纸质纪念票")
          .navigationBarTitleDisplayMode(.inline)
          .toolbar {
            ToolbarItem(placement: .topBarLeading) {
              Button {
                options = true
              } label: {
                Label("导出照片", systemImage: "square.and.arrow.up")
              }.sheet(isPresented: $options) { PrivateExport(f: flight) }
            }
            ToolbarItem(placement: .confirmationAction) {
              Button("完成") { zoom = false }
            }
          }
      }
    }
  }
}

extension Flight {
  @MainActor func ticketImage(full: Bool) -> UIImage? {
    let r = ImageRenderer(
      content: Ticket(f: self, privateFields: full).frame(width: 840, height: 318).background(
        .white))
    r.scale = 3
    return r.uiImage
  }
}
struct RadarLinks: View {
  let f: Flight
  let reg: String
  var body: some View {
    VStack(alignment: .leading, spacing: 12) {
      if let url = f.radarFlight {
        Link(destination: url) {
          Label("Flightradar24 · " + f.number, systemImage: "arrow.up.right.square")
        }
      }
      if let url = f.radarPlayback {
        Link(destination: url) { Label("航班回放 · " + f.day, systemImage: "play.circle") }
      }
      if let url = Flight.radarAircraft(reg) {
        Link(destination: url) { Label("查看飞机 · " + Flight.cleanReg(reg), systemImage: "airplane") }
      }
      Text("航班号链接打开航班历史，请核对出发日期。历史回放取决于对方的数据和账户权限。").font(.caption).foregroundStyle(.secondary)
    }.frame(maxWidth: .infinity, alignment: .leading)
  }
}
