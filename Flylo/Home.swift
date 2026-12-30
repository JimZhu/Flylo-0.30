import SwiftUI

typealias LocalState<Value> = SwiftUI.State<Value>

struct Panels {
  static func topTools(_ size: CGSize, side: Bool) -> Bool {
    !side && size.width >= 580 && size.height > size.width
  }
  var earth, wallet: CGRect
  var wide: Bool
  init(_ size: CGSize, division: CGRect? = nil) {
    let w = size.width
    let h = size.height
    let vertical = division.flatMap {
      $0.height > $0.width && $0.midX > 260 && w - $0.midX > 260 ? $0 : nil
    }
    let horizontal = division.flatMap {
      $0.width > $0.height && $0.midY > 160 && h - $0.midY > 200 ? $0 : nil
    }
    wide = vertical != nil || (horizontal == nil && (w >= 580 || (w >= 460 && h < 390)))
    if wide {
      let split = vertical?.midX ?? w - min(405, max(250, w * 0.47))
      let gap = max(9, (vertical?.width ?? 0) / 2 + 6)
      earth = CGRect(x: 0, y: 0, width: max(0, split - gap), height: h)
      wallet = CGRect(x: split + gap, y: 0, width: max(0, w - split - gap), height: h)
    } else {
      let split = horizontal?.midY ?? max(100, h - min(267, max(196, h * 0.45)))
      let gap = horizontal.map { $0.height * 0.5 + 6 } ?? 0
      earth = CGRect(x: 0, y: 0, width: w, height: max(0, split - gap))
      wallet = CGRect(x: 0, y: split + gap, width: w, height: max(0, h - split - gap))
    }
  }
}
extension View {
  func placed(_ r: CGRect) -> some View {
    frame(width: r.width, height: r.height).position(x: r.midX, y: r.midY)
  }
}
enum Screen: String, Identifiable {
  case list, add, log, ticket, stats, route, search, profile, table, mail, scan
  var id: String { rawValue }
}
struct RoundAction: View {
  let icon, title: String
  let action: () -> Void
  init(_ icon: String, _ title: String, action: @escaping () -> Void) {
    self.icon = icon
    self.title = title
    self.action = action
  }
  var body: some View {
    Button(action: action) {
      Image(systemName: icon).font(.system(size: 17, weight: .medium))
        .frame(width: 42, height: 42).background(.white.opacity(0.08), in: Circle())
        .overlay(Circle().stroke(.white.opacity(0.09)))
    }.buttonStyle(.plain).accessibilityLabel(title)
  }
}
struct Home: View {
  @ObservedObject var store: Archive
  @Binding var screen: Screen?
  @Environment(\.accessibilityReduceMotion) var reduce
  @LocalState private var lon: Double
  @LocalState private var lat: Double
  @LocalState private var zoom = 1.0
  @LocalState private var progress = 1.0
  @GestureState private var offset = CGSize.zero
  @GestureState private var pinch = 1.0
  @LocalState private var byDate = true
  @LocalState private var pulse = 0
  let phone: Bool
  @LocalState private var focusWallet = false
  @LocalState private var dividerDrag: CGFloat = 0
  var isVisible = true
  let verticalTools: Bool
  let topTools: Bool
  let bend: Double
  init(
    store: Archive, screen: Binding<Screen?>, verticalTools: Bool = false, topTools: Bool = false,
    bend: Double = 0,
    isVisible: Bool = true, phone: Bool = false
  ) {
    self.phone = phone
    self.isVisible = isVisible
    _progress = State(initialValue: isVisible ? 1 : 0)
    self.verticalTools = verticalTools
    self.topTools = topTools
    self.bend = bend
    self.store = store
    _screen = screen
    let center = store.current?.focus ?? CGPoint(x: 115, y: 25)
    _lon = State(initialValue: center.x)
    _lat = State(initialValue: center.y)
  }
  func center(_ f: Flight) {
    var delta = (f.focus.x - lon).truncatingRemainder(dividingBy: 360)
    if delta > 180 { delta -= 360 }
    if delta < -180 { delta += 360 }
    withAnimation(reduce ? nil : .smooth(duration: 0.83)) {
      lon += delta
      lat = f.focus.y
      zoom = 1
    }
    pulse += 1
    replay()
  }
  func replay() {
    guard !reduce else {
      progress = 1
      return
    }
    let token = pulse
    progress = 0
    Task { @MainActor in
      try? await Task.sleep(for: .milliseconds(120))
      guard token == pulse else { return }
      withAnimation(.easeInOut(duration: 0.92)) { progress = 1 }
    }
  }
  func select(_ f: Flight) {
    if store.current?.id == f.id { center(f) } else { store.selected = f.id }
  }
  var body: some View {
    GeometryReader { geo in
      if phone {
        let p = PhoneLayout(geo.size, focus: focusWallet, translation: dividerDrag)
        ZStack {
          sky(p.earth.size).placed(p.earth)
          if !p.landscape {
            LinearGradient(
              colors: [.clear, Color.night.opacity(0.30), .clear], startPoint: .top,
              endPoint: .bottom
            )
            .frame(height: 36).position(x: p.wallet.midX, y: p.wallet.minY).allowsHitTesting(false)
          }
          PhoneWallet(
            store: store, screen: $screen, byDate: $byDate, focus: $focusWallet, drag: $dividerDrag,
            landscape: p.landscape, select: select
          ).placed(p.wallet)
          PhoneDock(store: store, screen: $screen, landscape: p.landscape).placed(p.dock)
        }.onChange(of: p.landscape) { _, _ in dividerDrag = 0 }
      } else {
        let layout = Panels(geo.size, division: divide(geo))
        ZStack {
          sky(layout.earth.size).placed(layout.earth)
          Wallet(
            store: store, screen: $screen, byDate: $byDate,
            wide: layout.wide
              && (layout.wallet.height >= 440 || verticalTools || divide(geo) != nil),
            height: layout.wallet.height, select: select
          )
          .rotation3DEffect(
            .degrees(-4 * bend), axis: (0, 1, 0), anchor: .leading, perspective: 0.28
          )
          .shadow(color: Color.ember.opacity(0.13 * bend), radius: 22)
          .placed(layout.wallet)
        }
        .animation(reduce ? nil : .spring(duration: 0.53, bounce: 0.09), value: layout.wide)
      }
    }
    .foregroundStyle(.white)

    .onChange(of: isVisible, initial: true) { _, visible in if visible { replay() } }
    .onChange(of: store.selected) { _, _ in if let f = store.current { center(f) } }
    #if os(iOS)
      .sensoryFeedback(.selection, trigger: pulse)
    #endif
  }
  func divide(_ geo: GeometryProxy) -> CGRect? {
    #if os(iOS)
      if #available(iOS 27.1, *) {
        return geo.reservedRegions(kind: .division).first(where: { $0.isActive })?.frame
      }
    #endif
    return nil
  }
  func sky(_ size: CGSize) -> some View {
    let compact = size.height < 350
    let scale = 145 / max(140, min(size.width, size.height))
    let x = lon - offset.width * scale
    let y = max(-89, min(89, lat + offset.height * scale))
    let z = max(0.78, min(3.2, zoom * pinch))
    return VStack(spacing: 0) {
      if !topTools {
        HStack(spacing: 6) {
          if size.width > 240 || verticalTools { BadgeIcon() }
          if phone || size.width > 354 || (verticalTools && size.width > 165) {
            Text("Flylo").font(.system(size: 24, weight: .semibold, design: .rounded)).tracking(
              -0.7)
          }
          Spacer(minLength: 1)
          if phone && store.showcasing {
            Button {
              store.switchSpace(false)
            } label: {
              Label("退出演示", systemImage: "arrow.uturn.left")
                .font(.system(size: 12, weight: .semibold)).fixedSize()
                .foregroundStyle(Color.ember).padding(.horizontal, 9).frame(height: 32)
                .background(Color.ember.opacity(0.12), in: Capsule())
                .frame(height: 44).contentShape(Rectangle())
            }.buttonStyle(.plain).accessibilityLabel("退出演示，返回我的飞行")
          }
          SearchLaunch(
            full: size.width
              >= (phone && store.showcasing ? 338 : (verticalTools || phone ? 285 : 482))
          ) {
            screen = .search
          }
          if !verticalTools && !phone {
            RoundAction("chart.bar", "统计") { screen = .stats }
            RoundAction("rectangle.stack", "收藏夹") { screen = .list }
            RoundAction("plus", "添加航班") { screen = .add }
            RoundAction("person.crop.circle", "个人中心") { screen = .profile }
          }
        }.padding(.horizontal, 3).frame(height: 50)
      }

      if store.showcasing && !phone {
        Button {
          store.switchSpace(false)
        } label: {
          Label("示例旅行  ·  返回我的飞行", systemImage: "arrow.uturn.left").font(.caption.bold())
            .foregroundStyle(Color.ember).padding(.horizontal, 12).frame(minHeight: 36).background(
              Color.ember.opacity(0.12), in: Capsule())
        }
      } else if !compact && !store.showcasing {
        HStack {
          Text(
            "\(store.flights.count) 次飞行   /   \(store.flights.reduce(0){ $0+$1.distance }.formatted()) km"
          )
          .font(.system(size: 12, weight: .medium, design: .monospaced)).foregroundStyle(.secondary)
          Spacer()
        }.padding(.leading, 8).padding(.top, 4)
      }
      GeometryReader { g in
        Orb(
          lon: x, lat: y, zoom: z, progress: progress, flights: store.flights,
          active: store.current?.id
        )
        .contentShape(Rectangle())
        .gesture(
          DragGesture(minimumDistance: 5).updating($offset) { v, s, _ in s = v.translation }.onEnded
          { v in
            lon -= v.translation.width * scale
            lat = max(-89, min(89, lat + v.translation.height * scale))
          }
        )
        .simultaneousGesture(
          MagnifyGesture().updating($pinch) { v, s, _ in s = v.magnification }.onEnded { v in
            zoom = max(0.78, min(3.2, zoom * v.magnification))
          }
        )
        .onTapGesture { p in
          if let f = Projection(g.size, x, y, z).nearest(p, store.flights) {
            if store.current?.id == f.id { center(f) }
            store.locate(f)
            if store.flights.filter({
              Set([$0.from.code, $0.to.code]) == Set([f.from.code, f.to.code])
            }).count > 1 {
              screen = .route
            }
          }
        }
        .accessibilityLabel("飞行地球，点选航线或从收藏夹选择航班")
        VStack {
          Spacer()
          HStack {
            Spacer()
            RoundAction("scope", "回到当前航线") {
              if let f = store.current {
                center(f)
              } else {
                lon = 115
                lat = 25
                zoom = 1
              }
            }
          }
        }.padding(4)
      }
      if size.height >= 230, let f = store.current {
        RouteCaption(f: f).frame(height: 34).padding(.horizontal, 4).padding(
          .bottom, size.height > 450 ? 10 : 3)
      }
    }
  }
}
struct SearchLaunch: View {
  let full: Bool
  let action: () -> Void
  var body: some View {
    Button(action: action) {
      HStack(spacing: 6) {
        Image(systemName: "magnifyingglass").font(.system(size: 16, weight: .medium))
        if full {
          Text("搜索航班").font(.system(size: 14)).lineLimit(1)
          Spacer(minLength: 0)
        }
      }.foregroundStyle(.white.opacity(0.83)).padding(.horizontal, full ? 13 : 0)
        .frame(minWidth: 42, maxWidth: full ? 194 : 42).frame(height: full ? 36 : 42)
        .background(.white.opacity(0.09), in: Capsule()).overlay(
          Capsule().stroke(.white.opacity(0.11))
        )
        .frame(height: 44).contentShape(Rectangle())
    }.buttonStyle(.plain).accessibilityLabel("搜索航司、机场、机型或舱位")
  }
}
struct FlyloTitle: View {
  var body: some View {
    HStack(spacing: 9) {
      BadgeIcon(side: 28).frame(width: 28, height: 28)
      Text("Flylo").font(.system(size: 20, weight: .semibold, design: .rounded)).lineLimit(1)
        .fixedSize()
    }.fixedSize().frame(height: 34).accessibilityElement(children: .combine)
  }
}
struct WalletState {
  private(set) var expanded: UUID?
  mutating func reveal(_ id: UUID) { expanded = id }
  mutating func toggle(_ id: UUID) { expanded = expanded == id ? nil : id }
  func canOpen(_ id: UUID) -> Bool { expanded == id }
}
struct PassStack: View {
  let items: [Flight]
  let current: UUID
  let revealRequest: Int
  let choose, open: (Flight) -> Void
  @LocalState private var state = WalletState()
  @Environment(\.accessibilityReduceMotion) var reduce
  var motion: Animation? { reduce ? nil : .smooth(duration: 0.28) }
  var body: some View {
    GeometryReader { geo in
      ScrollViewReader { proxy in
        ScrollView(.vertical) {
          LazyVStack(spacing: 0) {
            ForEach(items) { f in
              let shown = state.canOpen(f.id)
              VStack(spacing: 0) {
                Button {
                  withAnimation(motion) { state.toggle(f.id) }
                  if state.canOpen(f.id) { choose(f) }
                } label: {
                  DeckCard(f: f, pitch: 54, paper: 0)
                    .overlay(alignment: .leading) { if shown { Color.ember.frame(width: 3) } }
                    .contentShape(Rectangle())
                }.zIndex(1).accessibilityLabel(
                  f.airline + " " + f.number + " " + f.from.airportName + "至" + f.to.airportName
                )
                .accessibilityHint(shown ? "收起登机牌" : "展开登机牌并高亮航线")
                .accessibilityAddTraits(shown ? .isSelected : [])
                if shown {
                  Button {
                    guard state.canOpen(f.id) else { return }
                    open(f)
                  } label: {
                    DisplayPass(f: f).frame(
                      width: geo.size.width, height: min(163, geo.size.width * 318 / 840)
                    )
                    .background(Color(white: 0.98)).contentShape(Rectangle())
                  }.accessibilityLabel("查看" + f.number + "登机牌详情")
                    .transition(.move(edge: .top).combined(with: .opacity))
                }
              }.clipped().id(f.id)
            }
          }
        }.scrollIndicators(.hidden).buttonStyle(.plain)
          .onChange(of: state.expanded) { _, id in
            if let id { withAnimation(motion) { proxy.scrollTo(id, anchor: .center) } }
          }
          .onChange(of: revealRequest) { _, _ in
            if state.canOpen(current) {
              withAnimation(motion) { proxy.scrollTo(current, anchor: .center) }
            } else {
              withAnimation(motion) { state.reveal(current) }
            }
          }
          .onChange(of: items.map(\.id)) { _, ids in
            if let id = state.expanded, !ids.contains(id) { state = WalletState() }
          }
      }
    }.clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
  }
}
struct DeckCard: View {
  let f: Flight
  let pitch, paper: CGFloat
  var body: some View {
    VStack(spacing: 0) {
      GeometryReader { g in
        let small = g.size.width < 306
        HStack(spacing: small ? 7 : 11) {
          CarrierMark(code: f.airlineCode, reversed: true).frame(width: small ? 40 : 55, height: 28)
          VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 7) {
              Text(f.number).bold()
              Text(f.from.code + " → " + f.to.code)
            }.font(.system(size: small ? 13 : 15, weight: .semibold, design: .monospaced))
            Text(f.airline).font(.system(size: small ? 11 : 12, weight: .medium)).opacity(0.94)
          }.layoutPriority(1)
          Spacer(minLength: 0)
          VStack(alignment: .trailing, spacing: 3) {
            Text(small ? String(f.day.suffix(5)) : f.day).font(
              .system(size: 11, design: .monospaced))
            if f.log.exists { Image(systemName: "pencil.line").font(.caption2) }
          }.opacity(0.85)
        }.foregroundStyle(.white).lineLimit(1).minimumScaleFactor(0.66).padding(
          .horizontal, small ? 9 : 13
        ).frame(width: g.size.width, height: pitch)
      }.frame(height: pitch).clipped()
      if paper > 0 {
        DisplayPass(f: f).frame(maxWidth: .infinity).frame(height: paper).background(
          Color(white: 0.98))
      }
    }.background(PaperStock(f: f, privateFields: false).base)
      .overlay(alignment: .top) { Color.white.opacity(0.18).frame(height: 0.5) }
  }
}
struct Wallet: View {
  @ObservedObject var store: Archive
  @Binding var screen: Screen?
  @Binding var byDate: Bool
  @Environment(\.accessibilityReduceMotion) var reduce
  var wide: Bool
  var height: Double
  let select: (Flight) -> Void
  var body: some View {
    let items = byDate ? store.recent : store.flights
    let id = store.current?.id
    VStack(spacing: 4) {
      if let index = items.firstIndex(where: { $0.id == id }) {
        HStack(spacing: 2) {
          Button {
            byDate.toggle()
          } label: {
            HStack(spacing: 5) {
              Text(byDate ? "最近乘坐" : "最近添加").font(.system(size: 14, weight: .semibold))
              Image(systemName: "arrow.up.arrow.down").font(.caption2)
            }.frame(height: 40)
          }
          Spacer(minLength: 0)
          Text(String(format: "%02d / %02d", index + 1, items.count)).font(
            .system(size: 12, design: .monospaced)
          ).foregroundStyle(.secondary).lineLimit(1).minimumScaleFactor(0.6)
          if !wide {
            ForEach([-1, 1], id: \.self) { step in
              let target = index + step
              Button {
                if items.indices.contains(target) { select(items[target]) }
              } label: {
                Image(systemName: step < 0 ? "chevron.left" : "chevron.right").frame(
                  width: 42, height: 40
                ).contentShape(Rectangle())
              }.disabled(!items.indices.contains(target)).opacity(
                items.indices.contains(target) ? 1 : 0.28
              )
              .accessibilityLabel(step < 0 ? "上一张" : "下一张")
            }
          }
        }.padding(.horizontal, 4)
        GeometryReader { geo in
          if wide {
            PassStack(
              items: items, current: items[index].id, revealRequest: store.revealRequest,
              choose: select,
              open: { f in
                if store.current?.id != f.id { select(f) }
                screen = .ticket
              })
          } else {
            #if os(iOS)
              NativeDeck(
                items: items, index: index, reduce: reduce, choose: select,
                open: { f in
                  select(f)
                  screen = .ticket
                })
            #else
              DisplayPass(f: items[index]).frame(width: geo.size.width, height: geo.size.height)
            #endif
          }
        }
        if !wide && height > 190 {
          Button {
            screen = .log
          } label: {
            HStack {
              Image(systemName: "pencil.line").foregroundStyle(Color.ember)
              Text("FlyLog").font(.headline)
              Spacer()
              Text(items[index].log.exists ? "查看飞行日志" : "添加飞行日志").font(.footnote).foregroundStyle(
                .secondary)
              Image(systemName: "chevron.right").font(.caption)
            }.padding(.horizontal, 14).frame(height: 44).background(
              .white.opacity(0.07), in: RoundedRectangle(cornerRadius: 15))
          }
        }
      } else {
        Spacer()
        Button("＋  添加第一次飞行") { screen = .add }.padding().background(
          .white.opacity(0.1), in: Capsule())
        Spacer()
      }
    }.buttonStyle(.plain).padding(.horizontal, wide ? 8 : 6).padding(
      .top, wide && height > 360 ? 12 : 0
    )
    .padding(.bottom, wide ? 5 : 0)
    .background(.white.opacity(wide ? 0.04 : 0), in: RoundedRectangle(cornerRadius: 18))
  }
}
struct FlightRow: View {
  let f: Flight
  var body: some View {
    HStack(spacing: 10) {
      RoundedRectangle(cornerRadius: 3).fill(f.style.0).frame(width: 5, height: 32)
      VStack(alignment: .leading, spacing: 4) {
        Text(
          f.traveller.location(f.from.code) + " → " + f.traveller.location(f.to.code, arrival: true)
        ).font(
          .system(size: 16, weight: .bold, design: .rounded))
        Text("\(f.airline)  ·  \(f.number)").font(.system(size: 11)).foregroundStyle(.secondary)
      }
      Spacer(minLength: 0)
      if f.log.exists { Image(systemName: "pencil.tip").foregroundStyle(Color.ember) }
      Text(f.day).font(.system(size: 11, design: .monospaced)).foregroundStyle(.secondary)
      Image(systemName: "chevron.right").font(.caption2).foregroundStyle(.secondary)
    }.lineLimit(1).minimumScaleFactor(0.6).padding(.vertical, 10).contentShape(Rectangle())
  }
}

struct DisplayPass: View {
  let f: Flight
  #if os(iOS)
    @LocalState var image: UIImage?
  #endif
  var body: some View {
    #if os(iOS)
      Group {
        if f.showOriginal == true, let image {
          Image(uiImage: image).resizable().scaledToFit().frame(maxWidth: .infinity, maxHeight: 163)
            .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 12)).contentShape(
              Rectangle())
        } else {
          Ticket(f: f)
        }
      }.task(id: f.showOriginal == true ? f.passFile : nil) {
        guard f.showOriginal == true, let name = f.passFile else {
          image = nil
          return
        }
        let url = Archive.folder.appending(path: name)
        let thumb = await Task.detached(priority: .userInitiated) {
          Thumbnail.decode(url: url, data: nil, maxSize: 1150)
        }.value
        if !Task.isCancelled, let thumb { image = UIImage(cgImage: thumb) }
      }
    #else
      Ticket(f: f)
    #endif
  }
}

extension Flight {
  var cabinLabel: String {
    let cabin = traveller.value("cabin").uppercased()
    if ["SUITE", "SUITES", "套房"].contains(cabin) { return "套房" }
    if traveller.cabinMark == "FIRST" { return "头等舱" }
    if traveller.cabinMark == "BUSINESS" { return "公务舱" }
    if ["PREMIUM ECONOMY", "超级经济舱", "高端经济舱", "豪华经济舱", "超经"].contains(cabin) { return "超级经济舱" }
    if ["ECONOMY", "ECONOMY CLASS", "经济舱", "Y"].contains(cabin)
      || (cabin.isEmpty && traveller.value("class").uppercased() == "Y")
    {
      return "经济舱"
    }
    return traveller.value("cabin")
  }
}
struct FlightSearch {
  static let alias = [
    "HU": "海航 Hainan Airlines", "MU": "东航 China Eastern", "CA": "国航 Air China",
    "CZ": "南航 China Southern", "SQ": "新航 Singapore Airlines", "CX": "国泰 Cathay Pacific",
    "NH": "ANA", "JL": "日航 JAL", "HO": "吉祥 Juneyao", "EK": "阿航 Emirates", "TG": "泰航 Thai Airways",
    "AD": "Azul", "GA-CT": "楚天通用航空 大棕熊", "GA-HB": "河北中航通用航空", "GA-FL": "飞龙通航 运12 哈飞",
    "GA-KX": "江西快线", "9D": "Genghis Khan Airlines ARJ21",
    "KG": "Denver Air Connection Fairchild Dornier J328", "JS": "Air Koryo", "GL": "Air Greenland",
    "VC": "Aleutian Airways", "SP": "SATA Air Acores", "JC": "Japan Air Commuter JAC",
    "IB": "Iberia 西班牙国家航空", "KL": "KLM 荷航 Cityhopper", "LO": "LOT Polish 波航", "B6": "JetBlue 蓝捷",
    "TS": "Air Transat 加拿大越洋", "FZ": "flydubai", "UA": "United 美联航", "BI": "Royal Brunei",
    "AC": "Air Canada Jazz 加航", "AI": "Air India 印航",
  ]
  static func clean(_ s: String) -> String {
    s.folding(
      options: [.widthInsensitive, .diacriticInsensitive], locale: Locale(identifier: "en_US_POSIX")
    ).uppercased().filter { $0.isLetter || $0.isNumber }
  }
  let f: Flight
  let fields: [String]
  init(_ flight: Flight) {
    f = flight
    let p = FleetType(flight.aircraft)
    let t = flight.traveller
    var parts = [
      flight.number, flight.airline, flight.airlineCode, flight.day, flight.registration,
      flight.aircraft, p.maker, p.model, p.subtype, flight.from.code + flight.to.code,
      flight.cabinLabel, t.value("class"), t.value("cabin"),
      Alliance.lookup(flight.airlineCode).rawValue,
    ]
    for port in [flight.from, flight.to] { parts += [port.city, port.airportName, port.code] }
    parts += [
      t.departure, t.arrival, flight.from.airportName + t.departure,
      flight.to.airportName + t.arrival, Self.alias[flight.airlineCode] ?? "",
    ]
    for k in [flight.from.code, flight.to.code] {
      if let a = Atlas.fields[k] { parts += [a.name, a.icao, a.city, a.localName] }
    }
    if let op = Atlas.operators[flight.airlineCode] { parts += op }
    if flight.airlineCode.hasPrefix("GA-") { parts.append("通航 短途运输") }
    if p.model == "A350" { parts.append("空客350") }
    if p.model == "King Air 350" { parts.append("空中国王350 B350") }
    if p.model == "Y-12" { parts.append("运12E") }
    if p.model == "Kodiak 100" { parts.append("大棕熊100") }
    if flight.cabinLabel == "公务舱" { parts += ["商务舱", "Business"] }
    if flight.cabinLabel == "超级经济舱" { parts += ["高端经济舱", "豪华经济舱", "超经"] }
    fields = parts.map(Self.clean).filter { !$0.isEmpty }
  }
  static func results(_ index: [Self], _ query: String) -> [Flight] {
    let words = query.split { $0.isWhitespace || "，,、/→".contains($0) }.map { clean(String($0)) }
      .filter { !$0.isEmpty }
    if words.isEmpty { return index.map(\.f) }
    var hits: [(Int, Int, Flight)] = []
    for (i, row) in index.enumerated() {
      var score = 0
      for word in words {
        if word == "350" && row.fields.contains("A350") {
          score += 10
        } else if row.fields.contains(word) {
          score += 8
        } else if row.fields.contains(where: { $0.hasPrefix(word) }) {
          score += 4
        } else if row.fields.contains(where: { $0.contains(word) }) {
          score += 1
        } else {
          score = -1
          break
        }
      }
      if score > 0 { hits.append((score, i, row.f)) }
    }
    return hits.sorted { $0.0 == $1.0 ? $0.1 < $1.1 : $0.0 > $1.0 }.map { $0.2 }
  }
}
