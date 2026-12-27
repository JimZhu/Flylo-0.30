import SwiftUI

/// Use the system's vertical toolbar on Duo. Keep a single Home subtree
/// when the system relocates the toolbar during a split or a fold.
@available(iOS 27.1, *)
struct DuoHost: View {
  @ObservedObject var store: Archive
  @Binding var screen: Screen?
  @Environment(\.toolbarVerticalEdge) var edge
  @Environment(\.accessibilityReduceMotion) var reduce
  @LocalState private var bend = 0.0
  var entering: Bool
  var body: some View {
    GeometryReader { viewport in
      let top = Panels.topTools(viewport.size, side: edge != nil)
      let system = top || edge != nil
      NavigationStack {
        Home(
          store: store, screen: $screen, verticalTools: system, topTools: top, bend: bend,
          isVisible: !entering
        )
        .padding(.horizontal, 12).padding(.top, top ? 0 : 6)
        .background(Starfield().ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
          if top && !entering {
            ToolbarItem(placement: .principal) {
              HStack(spacing: 14) {
                FlyloTitle()
                SearchLaunch(full: viewport.size.width >= 690) { screen = .search }.frame(
                  width: viewport.size.width >= 690 ? 130 : 44)
              }.fixedSize()
            }
          }
          if system && !entering {
            ToolbarItemGroup(placement: .primaryAction) {
              Button("添加航班", systemImage: "plus") { screen = .add }
              Button("收藏夹", systemImage: "rectangle.stack") { screen = .list }
              Button("统计", systemImage: "chart.bar") { screen = .stats }
              Button("个人中心", systemImage: "person.crop.circle") { screen = .profile }
            }
          }
        }
        .toolbar(!system || entering ? .hidden : .visible, for: .navigationBar)
        .onHingeChange(isEnabled: !reduce && !entering) { _, context in
          if let hinge = context.hinge, hinge.status == .partiallyOpen {
            let next = max(0, min(1, sin(hinge.angle.radians)))
            if abs(next - bend) > 0.02 { bend = next }
          } else if bend != 0 {
            withAnimation(.smooth(duration: 0.25)) { bend = 0 }
          }
        }
        .onChange(of: reduce) { _, v in if v { bend = 0 } }
      }
    }
  }
}
