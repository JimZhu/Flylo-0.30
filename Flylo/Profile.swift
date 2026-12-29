import SwiftUI

#if os(iOS)
  struct ProfileCenter: View {
    @ObservedObject var sync: SyncSession
    @ObservedObject var store: Archive
    let action: (Screen?) -> Void
    @Environment(\.dismiss) var dismiss
    @AppStorage("skipIntro") var skip = false
    @AppStorage("guided023") var guided = false
    var body: some View {
      let p = store.pilot
      List {
        Section {
          NavigationLink {
            EditPilot(store: store, draft: p)
          } label: {
            HStack(spacing: 15) {
              Image(systemName: p.avatar).font(.title2).foregroundStyle(.black).frame(
                width: 60, height: 60
              ).background(Color.ember, in: Circle())
              VStack(alignment: .leading, spacing: 6) {
                Text(p.nickname.isEmpty ? "旅行者" : p.nickname).font(.title2.bold())
                Text(
                  [p.city, p.home, "个人航班 \(store.personalCount) 次"].filter { !$0.isEmpty }.joined(
                    separator: "  ·  ")
                ).font(.caption).foregroundStyle(.secondary)
              }
            }.padding(.vertical, 7)
          }
          NavigationLink {
            ProtectedArea { Cards(store: store) }
          } label: {
            Label("常旅客会员卡", systemImage: "creditcard").badge(p.cards.count)
          }
        }
        Section {
          ForEach([false, true], id: \.self) { sample in
            Button {
              store.switchSpace(sample)
              action(nil)
            } label: {
              HStack {
                Label(
                  sample ? "示例旅行" : "我的飞行",
                  systemImage: sample ? "binoculars" : "person.crop.circle")
                Spacer()
                Text("\(sample ? store.exampleCount:store.personalCount) 段").foregroundStyle(
                  .secondary)
                if sample == store.showcasing {
                  Image(systemName: "checkmark.circle.fill").foregroundStyle(Color.ember)
                }
              }
            }.foregroundStyle(.primary)
          }
          Button {
            store.switchSpace(false)
            action(.add)
          } label: {
            Label("添加或导入个人行程", systemImage: "plus.circle")
          }
        } header: {
          Text("收藏空间")
        } footer: {
          Text("两个空间独立保存。示例旅行不计入个人统计，下次启动会回到上次选择的空间。")
        }
        Section {
          NavigationLink {
            OfflineDirectory()
          } label: {
            Label("离线航空资料库", systemImage: "books.vertical")
          }
        }
        Section(store.showcasing ? "示例旅行" : "我的收藏") {
          NavigationLink {
            CollectionsCenter(store: store)
          } label: {
            Label("飞行收藏", systemImage: "medal")
          }
          StoryLink(store:store)
          NavigationLink { ProductionCenter(store: store) } label: {
            Label("项目差旅", systemImage: "film.stack")
          }
          NavigationLink {
            TripsCenter(store: store)
          } label: {
            Label("旅行分组", systemImage: "suitcase")
          }
          NavigationLink {
            CheckCenter(store: store)
          } label: {
            Label("记录检查", systemImage: "checklist")
          }
        }
        Section("偏好设置") {
          NavigationLink {
            ProtectedArea { CloudPanel(store: store, sync: sync) }
          } label: {
            HStack {
              Label("iCloud 同步", systemImage: "icloud")
              Spacer()
              Text(
                sync.busy ? "同步中" : (sync.preview != nil ? "待确认" : (sync.enabled ? "已开启" : "关闭"))
              ).font(.caption).foregroundStyle(.secondary)
            }
          }
          NavigationLink {
            ProtectedArea { StorageCenter(store: store) }
          } label: {
            Label("数据与存储", systemImage: "externaldrive")
          }
          NavigationLink {
            SafetySettings()
          } label: {
            Label("隐私锁", systemImage: "faceid")
          }
          Toggle("跳过开场动画", isOn: $skip)
          Toggle(
            "自动填写个人资料和会员卡",
            isOn: Binding(
              get: { store.pilot.autoFill },
              set: { v in
                var q = store.pilot
                q.autoFill = v
                if !store.update(q) {
                  store.error = "设置未保存"
                  dismiss()
                }
              }))
          NavigationLink("联网制票") { StyleConnection() }
          Button("重新查看使用引导") {
            guided = false
            action(nil)
          }
        }
        Section {
          LabeledContent("Flylo", value: "0.31")
          LabeledContent("作者", value: "Jim Zhu")
          Text("资料默认保存在本机，可选择同步到个人 iCloud。会员权益仅作纪念，不用于值机或登机。").font(.footnote).foregroundStyle(
            .secondary)
        }
      }.navigationTitle("个人中心").toolbar {
        ToolbarItem(placement: .cancellationAction) { Button("关闭") { dismiss() } }
      }
    }
  }
  struct EditPilot: View {
    @ObservedObject var store: Archive
    @LocalState var draft: Pilot
    @Environment(\.dismiss) var dismiss
    @LocalState var failed = false
    var body: some View {
      Form {
        Section("头像") {
          HStack {
            ForEach(
              [
                "airplane", "paperplane.fill", "globe.asia.australia", "camera.fill",
                "suitcase.fill",
              ], id: \.self
            ) { s in
              Button {
                draft.avatar = s
              } label: {
                Image(systemName: s).frame(maxWidth: .infinity, minHeight: 44).background(
                  draft.avatar == s ? Color.ember.opacity(0.22) : .clear, in: Capsule())
              }.buttonStyle(.plain)
            }
          }
        }
        Section("个人资料") {
          TextField("姓名或昵称", text: $draft.nickname)
          TextField("登机牌英文姓名，如 ZHU/JIM", text: $draft.passenger).textInputAutocapitalization(
            .characters)
          TextField("常住城市", text: $draft.city)
          TextField("常用出发机场代码，如 HGH", text: $draft.home).textInputAutocapitalization(.characters)
            .autocorrectionDisabled()
          NavigationLink("从全球机场选择") { AtlasList(kind: .airport) { draft.home = $0 } }
          if !draft.home.isEmpty {
            Text(Port.all[Port.normalized(draft.home)]?.airportName ?? "请输入已收录的机场代码").font(.caption)
              .foregroundStyle(.secondary)
          }
          Picker("座位偏好", selection: $draft.seat) {
            ForEach(["无偏好", "靠窗", "靠过道", "中间"], id: \.self) { Text($0) }
          }
        }
        Text("开启自动填写后，手动添加时会预填英文姓名和出发机场。座位偏好仅用于记录。")
      }.navigationTitle("编辑个人资料").toolbar {
        ToolbarItem(placement: .confirmationAction) {
          Button("保存") {
            draft.home = Port.normalized(draft.home)
            draft.passenger = draft.passenger.uppercased()
            if store.update(draft) { dismiss() } else { failed = true }
          }.disabled(!draft.home.isEmpty && Port.all[Port.normalized(draft.home)] == nil)
        }
      }.alert("资料未能保存，请检查本机存储空间", isPresented: $failed) { Button("好") {} }
    }
  }
  struct ClubGallery: View {
    @ObservedObject var store: Archive
    @LocalState var query = ""
    var body: some View {
      let matches = ClubDesign.catalog.filter { d in
        query.isEmpty
          || ([d.id, d.name, CarrierIndex.names[d.id] ?? ""] + (CarrierIndex.aliases[d.id] ?? []))
            .contains(where: { $0.localizedCaseInsensitiveContains(query) })
      }
      ScrollView {
        LazyVStack(spacing: 20) {
          Text("Flylo 原创纪念卡 · 以下为样式预览，未经过航司认证。等级选项仅供记录，可手动填写。").font(.footnote).foregroundStyle(
            .secondary)
          ForEach(matches) { d in GalleryEntry(store: store, d: d) }
          if matches.isEmpty { Text("未找到样式，可返回手动添加自定义会员卡。") }
        }.padding().frame(maxWidth: 520)
      }.navigationTitle("收藏卡样式").searchable(text: $query, prompt: "航司、代码或会员计划")
    }
  }
  struct GalleryEntry: View {
    @ObservedObject var store: Archive
    let d: ClubDesign
    @LocalState var rank: String?
    var body: some View {
      let selected =
        rank ?? d.tiers.first(where: { $0 == "金卡" || $0 == "Gold" || $0 == "Elite Gold" }) ?? d
        .tiers.last ?? ""
      let sample = LoyaltyCard(carrier: d.id, program: d.name, tier: selected)
      VStack(spacing: 9) {
        ClubFace(card: sample)
        HStack {
          Picker("等级", selection: Binding(get: { selected }, set: { rank = $0 })) {
            ForEach(d.tiers, id: \.self) { v in Text(v).tag(v) }
          }.pickerStyle(.menu)
          Spacer()
          NavigationLink {
            EditCard(store: store, card: sample)
          } label: {
            Label("添加此卡", systemImage: "plus.circle")
          }.fixedSize()
        }
      }
    }
  }
  struct Cards: View {
    @ObservedObject var store: Archive
    var body: some View {
      ScrollView {
        LazyVStack(spacing: 16) {
          NavigationLink {
            ClubGallery(store: store)
          } label: {
            Label("浏览收藏卡样式", systemImage: "rectangle.stack").frame(maxWidth: .infinity).padding(8)
          }.buttonStyle(.bordered)
          if store.pilot.cards.isEmpty {
            ContentUnavailableView(
              "还没有会员卡", systemImage: "creditcard", description: Text("添加后，创建同一航司的登机牌时可自动填入会员信息。"))
          }
          ForEach(store.pilot.cards) { card in
            NavigationLink {
              EditCard(store: store, card: card)
            } label: {
              ClubFace(card: card)
            }.buttonStyle(.plain)
          }
          NavigationLink {
            EditCard(store: store, card: LoyaltyCard())
          } label: {
            Label("添加会员卡", systemImage: "plus").frame(maxWidth: .infinity).padding(8)
          }.buttonStyle(.bordered)
          Text("卡片由 Flylo 根据个人记录生成，未经航司认证，不可用于值机、登机或享受会员权益。点卡片可查看完整号码、编辑或删除。修改卡片不会改写已有票面。").font(
            .footnote
          ).foregroundStyle(.secondary)
        }.padding().frame(maxWidth: 520)
      }.navigationTitle("常旅客会员卡")
    }
  }
  struct EditCard: View {
    @ObservedObject var store: Archive
    @LocalState var card: LoyaltyCard
    @Environment(\.dismiss) var dismiss
    @LocalState var remove = false
    @LocalState var issue = ""
    func save(_ delete: Bool) {
      var p = store.pilot
      card.member = card.member.uppercased().filter { !$0.isWhitespace }
      card.program = card.program.trimmingCharacters(in: .whitespacesAndNewlines)
      p.cards.removeAll { $0.id == card.id }
      if !delete {
        guard !card.program.isEmpty && !card.member.isEmpty else {
          issue = "请填写计划和会员号"
          return
        }
        guard !p.cards.contains(where: { $0.carrier == card.carrier && $0.member == card.member })
        else {
          issue = "此航司的会员号已存在"
          return
        }
        p.cards.insert(card, at: 0)
      }
      if store.update(p) { dismiss() } else { issue = "保存失败，请检查存储空间" }
    }
    var body: some View {
      let editing = store.pilot.cards.contains { $0.id == card.id }
      Form {
        Section { ClubFace(card: card).listRowInsets(EdgeInsets()).listRowBackground(Color.clear) }
        Section("会员资料") {
          NavigationLink {
            ChooseBrand { code in
              if card.carrier != code {
                card.carrier = code
                card.program = ClubDesign.index[code]?.name ?? ""
                card.level = ""
                card.tier = ""
              }
            }
          } label: {
            LabeledContent("所属航司", value: CarrierIndex.names[card.carrier] ?? "请选择")
          }
          HStack {
            TextField("会员计划，可自定义", text: $card.program)
            Menu("选择") {
              ForEach(Traveller.programs, id: \.self) { v in Button(v) { card.program = v } }
            }
          }
          TextField("会员号，保留前导零", text: $card.member).textInputAutocapitalization(.characters)
          HStack {
            TextField("会员等级，可自定义", text: $card.tier)
            Menu("选择") {
              ForEach(ClubDesign.ranks(card.carrier, card.program), id: \.self) {
                s in Button(s) { card.tier = s }
              }
            }
          }
          Picker("联盟等级", selection: $card.level) {
            Text("自动").tag("")
            Text("不显示").tag("none")
            ForEach(Traveller.levels, id: \.self) { Text($0).tag($0) }
          }
        }
        Section {
          Toggle(
            "设置有效期",
            isOn: Binding(
              get: { !card.expiry.isEmpty },
              set: { card.expiry = $0 ? LoyaltyCard.date(Date()) : "" }))
          if !card.expiry.isEmpty {
            DatePicker(
              "有效至",
              selection: Binding(
                get: {
                  let f = DateFormatter()
                  f.locale = Locale(identifier: "en_US_POSIX")
                  f.dateFormat = "yyyy-MM-dd"
                  return f.date(from: card.expiry) ?? Date()
                }, set: { card.expiry = LoyaltyCard.date($0) }), displayedComponents: .date)
          }
        } footer: {
          Text("按航班出发日期判断有效期。同航司有多张有效卡时，请在添加页手选。")
        }
        if editing { Button("删除会员卡", role: .destructive) { remove = true } }
      }.autocorrectionDisabled().navigationTitle(editing ? "编辑会员卡" : "添加会员卡")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
          ToolbarItem(placement: .confirmationAction) {
            Button("保存") { save(false) }.disabled(
              card.carrier.isEmpty || card.member.isEmpty || card.program.isEmpty)
          }
        }
        .confirmationDialog("删除这张会员卡？已有票面保持不变。", isPresented: $remove, titleVisibility: .visible) {
          Button("删除会员卡", role: .destructive) { save(true) }
        }
        .alert(
          "无法保存", isPresented: Binding(get: { !issue.isEmpty }, set: { if !$0 { issue = "" } })
        ) {
          Button("好") {}
        } message: {
          Text(issue)
        }
    }
  }
#endif
#if os(iOS)
  struct CardPicker: View {
    let cards: [LoyaltyCard]
    @Binding var data: [String: String]
    let day: String
    let changed: () -> Void
    var body: some View {
      if !cards.isEmpty {
        Menu("选择常旅客会员卡") {
          ForEach(cards) { card in
            Button(
              card.carrier + " · " + card.program + " " + card.masked
                + (card.valid(on: day) ? "" : " · 已过期")
            ) {
              changed()
              data.merge(card.fields) { _, v in v }
            }
          }
          Button("本次不使用会员卡") {
            changed()
            for key in LoyaltyCard().fields.keys { data.removeValue(forKey: key) }
          }
        }
      }
    }
  }
#endif
