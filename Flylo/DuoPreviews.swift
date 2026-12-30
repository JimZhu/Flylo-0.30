#if DEBUG
  import SwiftUI

  /// Fast content-only checks. Use Device Hub to test real system chrome and safe areas.
  struct DuoPreviews: PreviewProvider {
    static var previews: some View {
      Group {
        if #available(iOS 27.1, *) {
          DuoHost(store: Archive(demo: true), screen: .constant(nil), entering: false)
            .preferredColorScheme(.dark).previewLayout(.fixed(width: 622, height: 868))
            .previewDisplayName("内屏竖向导航栏")
        }
        standardPhone(375, 734).previewDisplayName("12 mini · 可用区域")
        standardPhone(390, 763).previewDisplayName("12 / 12 Pro · 可用区域")
        standardPhone(428, 845).previewDisplayName("12 Pro Max · 可用区域")
        standardPhone(440, 860).previewDisplayName("大屏 · 可用区域")
        standardPhone(730, 354).previewDisplayName("普通横屏 · 可用区域")
        preview(392, 622).previewDisplayName("外屏内容")
        preview(868, 622).previewDisplayName("内屏内容")
        preview(300, 520).previewDisplayName("窄分屏")
        Intro(flights: Flight.samples, phase: 0, start: {}).background(Starfield()).previewLayout(
          .fixed(width: 392, height: 622)
        ).previewDisplayName("开场")
      }
    }
    static func standardPhone(_ w: CGFloat, _ h: CGFloat) -> some View {
      Home(store: Archive(demo: true), screen: .constant(nil), phone: true)
        .padding(.horizontal, 12).padding(.vertical, 6)
        .background(Starfield()).preferredColorScheme(.dark)
        .previewLayout(.fixed(width: w, height: h))
    }
    static func preview(_ w: CGFloat, _ h: CGFloat) -> some View {
      Home(store: Archive(demo: true), screen: .constant(nil), verticalTools: true)
        .background(Starfield()).preferredColorScheme(.dark)
        .previewLayout(.fixed(width: w, height: h))
    }
  }
#endif
