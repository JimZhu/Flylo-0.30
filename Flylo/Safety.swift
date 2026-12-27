import LocalAuthentication
import Photos
import SwiftUI

enum DeviceCheck {
  static func ask(_ reason: String) async -> Bool {
    let context = LAContext()
    guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: nil) else { return false }
    return (try? await context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason))
      == true
  }
}
@MainActor final class Curtain: ObservableObject {
  private var window: UIWindow?
  private var left: Date?
  private var pending = false
  private var initialized = false
  @Published private(set) var locked = false
  private var mode = 0
  private var current: ScenePhase = .inactive
  func connect(_ scene: UIWindowScene) {
    if window?.windowScene === scene { return }
    window = UIWindow(windowScene: scene)
    window?.windowLevel = UIWindow.Level.alert + 1
    window?.backgroundColor = .black
    locked = mode > 0
    draw()
  }
  func update(_ phase: ScenePhase, mode: Int) {
    if !initialized {
      locked = mode > 0
      initialized = true
    }
    self.mode = mode
    if mode <= 0 { locked = false }
    current = phase
    if phase == .background && left == nil { left = Date() }
    if phase == .active, let last = left {
      if mode > 0 && Date().timeIntervalSince(last) >= Double(mode - 1) { locked = true }
      left = nil
    }
    draw()
  }
  func draw() {
    guard let window else { return }
    let show = locked || current != .active
    if !show {
      window.isHidden = true
      window.rootViewController = nil
      return
    }
    window.rootViewController = UIHostingController(
      rootView:
        ZStack {
          Color.night.ignoresSafeArea()
          VStack(spacing: 20) {
            BadgeIcon(side: 66)
            Text("Flylo").font(.largeTitle.bold())
            if locked && current == .active {
              Button { [weak self] in
                self?.unlock()
              } label: {
                Label("解锁 Flylo", systemImage: "lock.open").padding(10)
              }.buttonStyle(.borderedProminent).tint(Color.ember).foregroundStyle(Color.black)
            }
          }.foregroundStyle(.white)
        }.preferredColorScheme(.dark))
    window.isHidden = false
  }
  func unlock() {
    guard !pending else { return }
    pending = true
    Task {
      let ok = await DeviceCheck.ask("解锁你的飞行收藏")
      pending = false
      if ok && current != .background { locked = false }
      draw()
    }
  }
}
struct SceneProbe: UIViewRepresentable {
  let layer: Curtain
  class Probe: UIView {
    weak var layerOwner: Curtain?
    override func didMoveToWindow() {
      super.didMoveToWindow()
      if let scene = window?.windowScene { layerOwner?.connect(scene) }
    }
  }
  func makeUIView(context: Context) -> Probe {
    let view = Probe()
    view.layerOwner = layer
    return view
  }
  func updateUIView(_ v: Probe, context: Context) {}
}
struct ProtectedArea<Content: View>: View {
  @AppStorage("lock025") var mode = 0
  @LocalState var granted = false
  @LocalState var failed = false
  @Environment(\.scenePhase) var phase
  @ViewBuilder let content: () -> Content
  var body: some View {
    Group {
      if mode != -1 || granted {
        content()
      } else {
        VStack(spacing: 18) {
          Image(systemName: "lock.shield").font(.largeTitle)
          Text(failed ? "验证未完成，请重试" : "此处包含会员资料")
          Button("验证身份") {
            Task {
              granted = await DeviceCheck.ask("访问会员资料")
              failed = !granted
            }
          }.buttonStyle(.bordered)
        }
      }
    }.onChange(of: phase) { _, p in if p == .background { granted = false } }
  }
}
struct SafetySettings: View {
  @AppStorage("lock025") var mode = 0
  @LocalState var busy = false
  @LocalState var issue = false
  var body: some View {
    List {
      Section {
        ForEach([1, 61, 301, -1, 0], id: \.self) { n in
          Button {
            guard mode != n else { return }
            busy = true
            Task {
              if await DeviceCheck.ask("确认修改 Flylo 隐私锁") { mode = n } else { issue = true }
              busy = false
            }
          } label: {
            HStack {
              Text([1: "每次进入", 61: "离开 1 分钟后", 301: "离开 5 分钟后", -1: "仅会员卡及数据管理", 0: "关闭"][n] ?? "")
                .foregroundStyle(.primary)
              Spacer()
              if n == mode { Image(systemName: "checkmark") }
            }
          }.disabled(busy)
        }
      } footer: {
        Text(
          "使用 Face ID、Touch ID 或设备密码。启用应用锁后，冷启动需要解锁，后台返回按所选时长判断。仅锁会员卡时，已保存的票面与自动填写资料仍可见。切换应用时自动遮挡预览。"
        )
      }
    }.navigationTitle("隐私锁").alert("验证未完成，请检查设备密码或重试", isPresented: $issue) { Button("好") {} }
  }
}
struct PrivateExport: View {
  let f: Flight
  @LocalState var mask = SharingMask()
  @LocalState var busy = false
  @LocalState var message = ""
  @Environment(\.dismiss) var close
  var body: some View {
    NavigationStack {
      Form {
        Section {
          Ticket(f: mask.copy(f), privateFields: true).listRowInsets(EdgeInsets())
            .listRowBackground(Color.clear)
        }
        Section("导出样式") {
          ForEach(["完整收藏", "社交分享", "极简纪念"], id: \.self) { title in
            let option: SharingMask =
              title == "完整收藏" ? .full : title == "极简纪念" ? .minimal : SharingMask()
            Button {
              mask = option
            } label: {
              HStack {
                Text(title)
                Spacer()
                if option == mask { Image(systemName: "checkmark") }
              }
            }
          }
        }
        Section {
          Toggle("隐藏姓名", isOn: $mask.hideName)
          Toggle("隐藏会员号码", isOn: $mask.hideNumber)
          Toggle("隐藏座位", isOn: $mask.hideSeat)
          Toggle("隐藏会员权益标识", isOn: $mask.hideLevel)
          Toggle("隐藏日期", isOn: $mask.hideDate)
          Toggle("隐藏登机口、组别、序号及时间", isOn: $mask.hideGate)
        } header: {
          Text("自定义遮挡")
        } footer: {
          Text("仅导出上方纪念票，不含原件或 FlyLog。分享前请检查航线和航班号等可见信息。")
        }
      }.navigationTitle("导出登机牌").navigationBarTitleDisplayMode(.inline)
        .toolbar {
          ToolbarItem(placement: .cancellationAction) { Button("关闭") { close() } }
          ToolbarItem(placement: .confirmationAction) {
            Button("保存照片") { Task { await save() } }.disabled(busy)
          }
        }.disabled(busy).alert(
          message, isPresented: Binding(get: { !message.isEmpty }, set: { if !$0 { message = "" } })
        ) { Button("好") {} }
    }
  }
  @MainActor func save() async {
    busy = true
    defer { busy = false }
    let image = mask.copy(f).ticketImage(full: true)?.pngData()
    let status = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
    guard let image, status == .authorized || status == .limited else {
      message = "照片未保存，请检查照片权限"
      return
    }
    do {
      try await PHPhotoLibrary.shared().performChanges {
        PHAssetCreationRequest.forAsset().addResource(with: .photo, data: image, options: nil)
      }
      message = "已保存到照片 · 2520 × 954"
    } catch { message = error.localizedDescription }
  }
}
