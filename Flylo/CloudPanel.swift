import CloudKit
import SwiftUI

struct CloudPanel: View {
  @ObservedObject var store: Archive
  @ObservedObject var sync: SyncSession
  @LocalState var confirm = false
  @LocalState var pause = false
  var body: some View {
    List {
      Section {
        HStack(spacing: 14) {
          Image(systemName: sync.enabled ? "icloud.fill" : "icloud").font(.largeTitle)
            .foregroundStyle(Color.ember)
          VStack(alignment: .leading, spacing: 4) {
            Text(sync.enabled ? "已开启 iCloud" : "尚未开启同步").font(.headline)
            Text("本机个人票夹 · \(store.personalCount) 段").font(.callout).foregroundStyle(.secondary)
          }
        }
        if let last = sync.last {
          LabeledContent("上次成功", value: last.formatted(date: .abbreviated, time: .shortened))
        }
        if sync.busy {
          Text(sync.stepText)
          ProgressView(value: sync.progress)
        }
        if !sync.note.isEmpty { Text(sync.note).font(.callout).foregroundStyle(Color.ember) }
      }
      Section {
        NavigationLink {
          ScrollView { SyncExample().padding().frame(maxWidth: 480) }.navigationTitle("同步演示")
        } label: {
          Label("体验同步和冲突处理", systemImage: "play.circle")
        }
      }
      if store.showcasing {
        Section { Text("演示旅行不参与同步。请在个人中心切换到「我的飞行」后再试。") }
      } else if !CloudBridge.configured {
        Section("本机测试方案") {
          Text("在 Xcode 中选择 Flylo iCloud 方案，沿用原来的 Team 和 Bundle Identifier，配置 CloudKit 容器后覆盖安装。")
          Text("你也可以使用「数据与存储」中的 .flylo 备份，手动存到 iCloud 云盘或在新设备上恢复。")
          NavigationLink("打开数据与存储") { StorageCenter(store: store) }
        }
      } else if !store.readable {
        Text("本机资料暂时无法读取，已暂停同步。")
      } else {
        Section {
          Label("个人航班、登机牌、旅行分组", systemImage: "checkmark.circle")
          Label("FlyLog、照片与明信片", systemImage: "checkmark.circle")
          Toggle(
            "个人资料和会员卡", isOn: Binding(get: { sync.profile }, set: { sync.scope($0, sync.prefs) }))
          Toggle(
            "跳过开场动画的偏好", isOn: Binding(get: { sync.prefs }, set: { sync.scope(sync.profile, $0) }))
        } header: {
          Text("同步范围")
        } footer: {
          Text(
            "保存在当前 iCloud 账户的私有数据库。航班原件与票面可能含姓名、会员号等信息。开启个人资料还会同步完整会员卡。关闭选项将保留此前的云端数据。隐私锁、演示数据和邮箱授权留在本机。单航段上限 48 MB。"
          )
        }
        Section {
          Button {
            Task { await sync.check(store) }
          } label: {
            Label("检查同步差异", systemImage: "arrow.triangle.2.circlepath")
          }
          if sync.enabled {
            Toggle("前台自动同步", isOn: $sync.automatic).disabled(sync.preview != nil)
          }
        } footer: {
          Text("换机时使用同一个账户和容器，先检查差异，再确认下载。自动同步在个人票夹首页运行，可能使用蜂窝数据。离线时可继续编辑。")
        }
        if let preview = sync.preview, !sync.busy {
          Section {
            LabeledContent("云端个人航班", value: "\(preview.count) 段")
            ChangeSummary(
              up: preview.plan.steps.filter { $0.action == .upload }.count,
              down: preview.plan.steps.filter { $0.action == .download }.count,
              review: sync.pending.count)
          } header: {
            Text("同步预览")
          } footer: {
            Text("按记录 ID 合并。独立录入的相同航班可能会重复，可在「记录检查」中核对。")
          }
          ForEach(sync.pending) { step in
            Section {
              Text(step.label).font(.headline)
              if let name = preview.records[step.id]?["caption"] as? String, name != step.label {
                Text("云端 · " + name)
              }
              if let date = preview.records[step.id]?.modificationDate {
                Text("云端修改于 " + date.formatted()).font(.caption).foregroundStyle(.secondary)
              }
              VersionChoice(
                step: step,
                local: Binding(get: { sync.choices[step.id] }, set: { sync.choices[step.id] = $0 }))
            } header: {
              Text(step.action.rawValue)
            }
          }
          Section {
            DisclosureGroup("查看全部变更（\(preview.plan.steps.count)）") {
              ForEach(preview.plan.steps) { step in
                VStack(alignment: .leading) {
                  Text(step.label)
                  Text(step.action.rawValue).font(.caption).foregroundStyle(.secondary)
                }
              }
            }
            Button(sync.enabled ? "确认同步" : "开启并同步") { confirm = true }.disabled(!sync.ready)
            Button("取消本次预览") {
              sync.preview = nil
              sync.note = ""
              sync.choices = [:]
            }
          }
        }
        if sync.enabled { Section { Button("关闭此设备的同步", role: .destructive) { pause = true } } }
      }
    }.navigationTitle("iCloud 同步").navigationBarTitleDisplayMode(.inline)
      .disabled(sync.busy).interactiveDismissDisabled(sync.busy)
      .alert("确认按预览同步？", isPresented: $confirm) {
        Button("取消", role: .cancel) {}
        Button("确认同步") { Task { await sync.confirm(store) } }
      } message: {
        Text("所选版本将覆盖另一端的对应记录，删除会移除关联的独有附件。同步不提供历史版本，建议先保存 .flylo 备份。")
      }
      .alert("仅停止本机同步？", isPresented: $pause) {
        Button("关闭", role: .destructive) { sync.stop() }
        Button("取消", role: .cancel) {}
      }
  }
}
