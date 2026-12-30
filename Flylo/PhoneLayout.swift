import SwiftUI

// Work in safe-area points. Never infer a particular phone model from its pixels.
struct PhoneLayout {
  let earth, wallet, dock: CGRect
  let landscape: Bool
  init(_ size: CGSize, focus: Bool = false, translation: CGFloat = 0) {
    let w = max(0, size.width)
    let h = max(0, size.height)
    landscape = w > h && w >= 500
    let dockHeight = min(h, landscape ? 48 : 62)
    let content = h - dockHeight
    dock = CGRect(x: 0, y: content, width: w, height: dockHeight)
    if landscape {
      let split = round(w * 0.49)
      earth = CGRect(x: 0, y: 0, width: split - 5, height: content)
      wallet = CGRect(x: split + 5, y: 0, width: w - split - 5, height: content)
    } else {
      let minGlobe = min(content * 0.40, 250)
      let minWallet = min(content * 0.48, 54 + 54 + min(163, (w - 16) * 318 / 840) + 12)
      let maxGlobe = max(minGlobe, content - minWallet)
      let base = min(maxGlobe, max(minGlobe, min(w + 76, content * 0.56)))
      let y = min(maxGlobe, max(minGlobe, ((focus ? minGlobe : base) + translation).rounded()))
      earth = CGRect(x: 0, y: 0, width: w, height: y)
      wallet = CGRect(x: 0, y: y, width: w, height: content - y)
    }
  }
  static func prefersOriginal(
    phone: Bool, hinge: Bool, side: Bool, division: Bool, viewport: CGSize
  ) -> Bool {
    !phone || hinge || side || division || min(viewport.width, viewport.height) >= 540
  }
}

struct PhoneDock: View {
  @ObservedObject var store: Archive
  @Binding var screen: Screen?
  let landscape: Bool
  var body: some View {
    HStack(spacing: 0) {
      item("rectangle.stack", "收藏夹", .list)
      item("chart.bar", "统计", .stats)
      item("plus", "添加航班", .add)
      item("pencil.line", "FlyLog", .log)
      item("person.crop.circle", "我的", .profile)
    }.padding(.horizontal, 4).frame(maxWidth: landscape ? 530 : 480)
      .frame(height: landscape ? 46 : 56)
      .background(.white.opacity(0.075), in: Capsule())
      .overlay(Capsule().stroke(.white.opacity(0.12), lineWidth: 0.6))
  }
  func item(_ icon: String, _ title: String, _ target: Screen) -> some View {
    Button {
      screen = target
    } label: {
      VStack(spacing: 3) {
        if target == .add {
          Image(systemName: icon).font(.system(size: 21, weight: .semibold)).foregroundStyle(
            Color.night
          ).frame(width: 40, height: 40).background(Color.ember, in: Circle())
        } else {
          Image(systemName: icon).font(.system(size: 18, weight: .medium))
          if !landscape { Text(title).font(.system(size: 10.5, weight: .medium)).lineLimit(1) }
        }
      }.frame(maxWidth: .infinity, minHeight: 44).contentShape(Rectangle())
    }.accessibilityLabel(title).buttonStyle(.plain).disabled(target == .log && store.current == nil)
  }
}

struct PhoneWallet: View {
  @ObservedObject var store: Archive
  @Binding var screen: Screen?
  @Binding var byDate: Bool
  @Binding var focus: Bool
  @Binding var drag: CGFloat
  let landscape: Bool
  let select: (Flight) -> Void
  @Environment(\.accessibilityReduceMotion) var reduce
  @LocalState private var state = WalletState()
  var motion: Animation? { reduce ? nil : .smooth(duration: 0.32) }
  func settle(_ to: Bool) {
    withAnimation(motion) {
      focus = to
      drag = 0
    }
  }
  var body: some View {
    let rows = byDate ? store.recent : store.flights
    VStack(spacing: 0) {
      HStack(spacing: 3) {
        Button {
          byDate.toggle()
        } label: {
          HStack(spacing: 5) {
            Text(byDate ? "最近乘坐" : "最近添加")
            Image(systemName: "arrow.up.arrow.down").font(.caption)
          }
          .font(.system(size: 13, weight: .medium)).frame(minHeight: 44)
        }
        Spacer(minLength: 0)
        if !landscape {
          Button {
            settle(!focus)
          } label: {
            VStack(spacing: 4) {
              Capsule().fill(.white.opacity(0.46)).frame(width: 38, height: 4)
              Text("票夹").font(.system(size: 12, weight: .semibold))
            }.frame(width: 76, height: 44).contentShape(Rectangle())
          }.accessibilityLabel(focus ? "恢复地球高度" : "展开票夹")
            .simultaneousGesture(
              DragGesture(minimumDistance: 6, coordinateSpace: .global).onChanged { v in
                drag = v.translation.height
              }.onEnded { v in
                let delta = v.predictedEndTranslation.height
                settle(abs(delta) > 24 ? delta < 0 : focus)
              })
        }
        Spacer(minLength: 0)
        Text("\(rows.count) 张").font(.system(size: 12, design: .monospaced)).foregroundStyle(
          .secondary
        ).frame(width: 88, alignment: .trailing)
      }.lineLimit(1).minimumScaleFactor(0.78).buttonStyle(.plain).padding(.horizontal, 9).frame(
        height: 44)
      if rows.isEmpty {
        Button {
          screen = .add
        } label: {
          Label("添加第一次飞行", systemImage: "plus.circle").frame(
            maxWidth: .infinity, maxHeight: .infinity)
        }.buttonStyle(.plain).foregroundStyle(Color.ember)
      } else {
        GeometryReader { geo in
          let paper = min(163, max(0, geo.size.width * 318 / 840))
          #if os(iOS)
            ScrollViewReader { proxy in
              ScrollView {
                LazyVStack(spacing: 0) {
                  ForEach(rows) { f in row(f, paper: paper).id(f.id) }
                }
              }.scrollIndicators(.hidden)
                .onChange(of: state.expanded) { _, id in
                  if let id { withAnimation(motion) { proxy.scrollTo(id, anchor: .top) } }
                }
                .onChange(of: store.revealRequest) { _, _ in
                  if let id = store.current?.id {
                    withAnimation(motion) {
                      state.reveal(id)
                      proxy.scrollTo(id, anchor: .top)
                    }
                  }
                }
                .onChange(of: rows.map(\.id)) { _, ids in
                  if let id = state.expanded, !ids.contains(id) { state = WalletState() }
                }
                .onChange(of: byDate) { _, _ in
                  if let id = state.expanded ?? store.current?.id {
                    proxy.scrollTo(id, anchor: .top)
                  }
                }
                .onChange(of: landscape) { _, _ in
                  if let id = state.expanded { proxy.scrollTo(id, anchor: .top) }
                }
            }
          #else
            // ImageRenderer cannot capture a native scroll view. Render the visible rows for previews.
            VStack(spacing: 0) { ForEach(Array(rows.prefix(12))) { f in row(f, paper: paper) } }
              .frame(width: geo.size.width, height: geo.size.height, alignment: .top)
          #endif
        }.clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
      }
    }.padding(.horizontal, 8).padding(.bottom, 6)
      .background(
        LinearGradient(
          colors: [.white.opacity(0.10), .white.opacity(0.035)], startPoint: .top, endPoint: .bottom
        ), in: RoundedRectangle(cornerRadius: 22, style: .continuous)
      )
      .overlay(alignment: .top) {
        Capsule().fill(
          LinearGradient(
            colors: [.clear, .white.opacity(0.25), .clear], startPoint: .leading,
            endPoint: .trailing)
        ).frame(height: 1)
      }
      .buttonStyle(.plain)
  }
  func row(_ f: Flight, paper: CGFloat) -> some View {
    let shown = state.canOpen(f.id)
    return VStack(spacing: 0) {
      Button {
        withAnimation(motion) { state.toggle(f.id) }
        if state.canOpen(f.id) { select(f) }
      } label: {
        DeckCard(f: f, pitch: 54, paper: 0).overlay(alignment: .leading) {
          if shown { Rectangle().fill(Color.ember).frame(width: 4) }
        }.contentShape(Rectangle())
      }.accessibilityLabel("\(f.number) \(f.from.code) 至 \(f.to.code)").accessibilityHint(
        shown ? "收起登机牌" : "展开并定位航线"
      ).accessibilityAddTraits(shown ? .isSelected : [])
      if shown {
        Button {
          if store.current?.id != f.id { select(f) }
          screen = .ticket
        } label: {
          DisplayPass(f: f).frame(maxWidth: .infinity).frame(height: paper).background(
            Color(white: 0.98)
          ).contentShape(Rectangle())
        }.accessibilityLabel("查看 \(f.number) 详情").transition(
          reduce ? .identity : .opacity.combined(with: .move(edge: .top)))
      }
    }.clipped()
  }
}

#if os(iOS)
  @available(iOS 27.1, *)
  struct AdaptiveHost: View {
    @ObservedObject var store: Archive
    @Binding var screen: Screen?
    let entering: Bool
    @Environment(\.toolbarVerticalEdge) var edge
    @LocalState private var hingeSeen = false
    var body: some View {
      GeometryReader { g in
        let division = g.reservedRegions(kind: .division).contains { $0.isActive }
        if PhoneLayout.prefersOriginal(
          phone: UIDevice.current.userInterfaceIdiom == .phone, hinge: hingeSeen, side: edge != nil,
          division: division, viewport: g.size)
        {
          DuoHost(store: store, screen: $screen, entering: entering)
        } else {
          Home(store: store, screen: $screen, isVisible: !entering, phone: true).padding(
            .horizontal, 12
          ).padding(.vertical, 6)
        }
      }.onHingeChange { _, context in if context.hinge != nil { hingeSeen = true } }
    }
  }
#endif
