import SwiftUI

struct ChangeSummary: View {
  let up, down, review: Int
  var body: some View {
    HStack(spacing: 8) {
      metric("待上传", "arrow.up.circle", up)
      metric("待下载", "arrow.down.circle", down)
      metric("待确认", "arrow.triangle.branch", review)
    }
  }
  func metric(_ label: String, _ icon: String, _ n: Int) -> some View {
    VStack(spacing: 7) {
      Image(systemName: icon).font(.title3).foregroundStyle(Color.ember)
      Text("\(n)").font(.system(size: 25, weight: .semibold, design: .rounded))
      Text(label).font(.caption).foregroundStyle(.secondary)
    }.frame(maxWidth: .infinity).padding(.vertical, 12).background(
      Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 15))
  }
}
struct VersionChoice: View {
  let step: SyncStep
  @Binding var local: Bool?
  var body: some View {
    VStack(alignment: .leading, spacing: 10) {
      ForEach([true, false], id: \.self) { source in
        let action = step.choosing(local: source)
        let destructive = action == .removeHere || action == .removeThere
        Button {
          local = source
        } label: {
          HStack(spacing: 10) {
            Image(systemName: local == source ? "checkmark.circle.fill" : "circle").foregroundStyle(
              local == source ? Color.ember : Color.secondary)
            Text(title(action)).font(.subheadline).foregroundStyle(
              destructive ? Color.red : Color.primary)
            Spacer()
          }.padding(.vertical, 11).padding(.horizontal, 12).background(
            local == source ? Color.ember.opacity(0.13) : Color.primary.opacity(0.045),
            in: RoundedRectangle(cornerRadius: 12))
        }.buttonStyle(.plain)
      }
    }
  }
  func title(_ action: SyncDirection) -> String {
    switch action {
    case .removeHere: return "跟随云端删除本机记录"
    case .removeThere: return "跟随本机删除云端记录"
    case .upload: return "保留本机版，写入云端"
    default: return "保留云端版，写入本机"
    }
  }
}
struct SyncExample: View {
  @LocalState var selected: Bool?
  @LocalState var applied = false
  var body: some View {
    let step = SyncStep(
      id: "demo", label: "CX101    HKG → SYD", action: .conflict, local: "A", remote: "B")
    VStack(alignment: .leading, spacing: 17) {
      Label("离线演示", systemImage: "airplane").font(.headline).foregroundStyle(Color.ember)
      Text("练习选择同一航班的两个版本。不会连接 iCloud，也不会改动任何记录。").font(.callout).foregroundStyle(.secondary)
        .fixedSize(horizontal: false, vertical: true)
      ChangeSummary(up: applied ? 0 : 2, down: applied ? 0 : 3, review: applied ? 0 : 1)
      VStack(alignment: .leading, spacing: 13) {
        Text(step.label).font(.title3.bold())
        Text("本机修改了座位，另一台设备更新了 FlyLog。选择一个完整航段版本。").font(.callout).foregroundStyle(.secondary)
          .fixedSize(horizontal: false, vertical: true)
        if applied {
          Label(
            selected == true ? "演示完成 · 已选本机版" : "演示完成 · 已选云端版", systemImage: "checkmark.circle.fill"
          ).foregroundStyle(Color.ember)
        } else {
          VersionChoice(step: step, local: $selected)
        }
      }.padding(16).background(.primary.opacity(0.055), in: RoundedRectangle(cornerRadius: 18))
      Button {
        if applied {
          selected = nil
          applied = false
        } else {
          applied = true
        }
      } label: {
        Text(applied ? "重新演示" : "模拟同步").font(.headline).frame(maxWidth: .infinity).padding(12)
          .foregroundStyle(.black).background(Color.ember, in: Capsule())
      }.buttonStyle(.plain).disabled(selected == nil).opacity(selected == nil ? 0.5 : 1)
    }
  }
}
