import SwiftUI

struct GuidePage: View {
  let page: Int
  var flights: [Flight] { Flight.samples }
  var body: some View {
    VStack(spacing: 14) {
      ZStack {
        switch page {
        case 0:
          ForEach(0..<3, id: \.self) { i in
            Ticket(f: flights[[1, 3, 0][i]]).frame(width: 258).clipShape(
              RoundedRectangle(cornerRadius: 5)
            ).shadow(color: .black.opacity(0.4), radius: 12, y: 7).rotationEffect(
              .degrees(Double(i - 1) * 8)
            ).offset(y: CGFloat(i - 1) * 48)
          }
        case 1:
          Orb(lon: 114, lat: 28, zoom: 1, progress: 1, flights: flights, active: flights.first?.id)
            .frame(width: 286, height: 286)
        default:
          MailSide(flight: flights[0], book: Journey(message: "把今天的云，寄给未来的自己。", recipient: "未来的我"))
            .scaleEffect(0.46).frame(width: 276, height: 184).rotationEffect(.degrees(-7)).shadow(
              radius: 10)
          Ticket(f: flights[0]).frame(width: 193).rotationEffect(.degrees(9)).offset(x: 38, y: 79)
        }
      }.frame(width: 300, height: 290).clipped().accessibilityHidden(true)
      Text(["01    /    WALLET", "02    /    GLOBE", "03    /    FLYLOG"][page]).font(
        .caption.monospaced().bold()
      ).tracking(2).foregroundStyle(Color.ember)
      Text(["收藏每一次飞行", "在地球上重温旅程", "给回忆盖个邮戳"][page]).font(
        .system(size: 27, weight: .bold, design: .rounded))
      Text(
        [
          "扫描登机牌，或从行程表导入。\n选择航司，收藏专属纪念票。", "轻点航线找到那张登机牌。\n切换票夹，看看一路飞过的地方。",
          "在 FlyLog 写下机组寄语和旅途见闻。\n用照片和航班邮戳制作明信片。",
        ][page]
      ).multilineTextAlignment(.center).font(.subheadline).lineSpacing(6).foregroundStyle(
        .secondary)
    }.foregroundStyle(.white)
  }
}
#if os(iOS)
  struct FirstJourney: View {
    let finish: (Screen?, Bool) -> Void
    @LocalState var page = 0
    @Environment(\.accessibilityReduceMotion) var reduce
    @LocalState var switching = false
    @LocalState var dim = false
    func go(_ n: Int) {
      guard !switching, (0...3).contains(n) else { return }
      if reduce {
        page = n
        return
      }
      switching = true
      withAnimation(.easeOut(duration: 0.12), completionCriteria: .logicallyComplete) {
        dim = true
      } completion: {
        page = n
        withAnimation(.easeIn(duration: 0.17), completionCriteria: .logicallyComplete) {
          dim = false
        } completion: {
          switching = false
        }
      }
    }
    func option(_ title: String, _ icon: String, _ route: Screen?, demo: Bool = false) -> some View
    {
      Button {
        finish(route, demo)
      } label: {
        HStack(spacing: 12) {
          Image(systemName: icon).frame(width: 26).foregroundStyle(Color.ember)
          Text(title).foregroundStyle(.white)
          Spacer()
          Image(systemName: "chevron.right").foregroundStyle(.secondary).font(.caption)
        }.padding(16).background(.white.opacity(0.075), in: RoundedRectangle(cornerRadius: 16))
      }
    }
    var body: some View {
      VStack(spacing: 10) {
        HStack {
          FlyloTitle()
          Spacer()
          Button(page == 3 ? "进入个人票夹" : "跳过") { if page == 3 { finish(nil, false) } else { go(3) } }
        }.padding(.vertical, 8)
        ScrollView(showsIndicators: false) {
          if page < 3 {
            GuidePage(page: page).id(page).transition(.identity).frame(maxWidth: .infinity).padding(
              .vertical, 16)
          } else {
            VStack(alignment: .leading, spacing: 12) {
              Text("从哪里开始？").font(.largeTitle.bold()).padding(.top, 24)
              Text("个人行程保存在本机，随时可以在个人中心切换到示例旅行。").foregroundStyle(.secondary).padding(.bottom)
              option("扫描登机牌", "text.viewfinder", .scan)
              option("手动添加航班", "plus.circle", .add)
              option("导入航旅纵横行程表", "tablecells", .table)
              option("查找 Gmail 行程邮件", "envelope", .mail)
              option("先体验示例旅行", "binoculars", nil, demo: true)
            }
          }
        }.opacity(dim ? 0 : 1).id(page)
        if page < 3 {
          HStack {
            ForEach(0..<3, id: \.self) { i in
              Capsule().fill(i == page ? Color.ember : .white.opacity(0.22)).frame(
                width: i == page ? 21 : 6, height: 6)
            }
          }.padding(.bottom, 8)
          Button {
            go(page + 1)
          } label: {
            Text(page == 2 ? "开始收藏" : "下一步").bold().frame(maxWidth: .infinity).padding(16)
              .background(Color.ember, in: Capsule()).foregroundStyle(.black)
          }
        }
        if page > 0 { Button("上一步") { go(page - 1) }.padding(8) }
      }.allowsHitTesting(!switching).padding(.horizontal, 22).padding(.vertical, 8).frame(
        maxWidth: 490
      ).frame(
        maxWidth: .infinity, maxHeight: .infinity
      ).background(Starfield().ignoresSafeArea()).background(.black)
    }
  }
#endif
