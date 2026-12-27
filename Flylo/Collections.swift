import PhotosUI
import SwiftUI

struct FlightLine: View {
  let f: Flight
  var body: some View {
    VStack(alignment: .leading, spacing: 5) {
      Text("\(f.from.code) → \(f.to.code)   \(f.number)").font(.headline.monospacedDigit())
      Text([f.day, f.aircraft, f.registration].filter { !$0.isEmpty }.joined(separator: " · "))
        .font(.caption).foregroundStyle(.secondary)
    }.frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle())
  }
}
struct FlightReview: View {
  @ObservedObject var store: Archive
  let id: UUID
  var body: some View {
    if let f = store.flights.first(where: { $0.id == id }) {
      List {
        Section { EnlargedTicket(flight: f).listRowInsets(EdgeInsets()) }
        EditionActions(store: store, f: f)
        NavigationLink("编辑登机牌信息") { BoardingFields(store: store, flight: f) }
        NavigationLink("FlyLog · 旅行记忆与明信片") { LogEditor(store: store, flight: f) }
        if let text = f.log.values["NOTE"], !text.isEmpty { Text(text) }
        PhotoStrip(list: [f])
      }.navigationTitle(f.number).navigationBarTitleDisplayMode(.inline)
    }
  }
}
struct FlightLinks: View {
  @ObservedObject var store: Archive
  let list: [Flight]
  var body: some View {
    ForEach(list) { f in
      NavigationLink {
        FlightReview(store: store, id: f.id)
      } label: {
        FlightLine(f: f)
      }
    }
  }
}
struct PhotoStrip: View {
  let list: [Flight]
  var body: some View {
    let names = list.flatMap { $0.log.memory?.photos ?? [] }
    if !names.isEmpty {
      ScrollView(.horizontal) {
        LazyHStack {
          ForEach(Array(names.enumerated()), id: \.offset) { _, n in
            if let im = TravelMedia.image(n, maxSize: 360) {
              Image(uiImage: im).resizable().scaledToFill().frame(width: 132, height: 104)
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
          }
        }
      }.scrollIndicators(.hidden)
    }
  }
}
struct AlbumGlobe: View {
  let list: [Flight]
  let focus: CGPoint
  @LocalState var angle = 0.0
  @GestureState var offset = 0.0
  var body: some View {
    Orb(
      lon: focus.x + angle - offset, lat: focus.y, zoom: 1, progress: 1, flights: list, active: nil,
      highlightGroup: true
    )
    .frame(height: 234).clipped().contentShape(Rectangle())
    .gesture(
      DragGesture(minimumDistance: 12).updating($offset) { v, state, _ in
        state = v.translation.width * 0.55
      }.onEnded { angle -= $0.translation.width * 0.55 })
  }
}
struct AlbumReview: View {
  @ObservedObject var store: Archive
  let title: String
  let ids: Set<UUID>
  init(_ store: Archive, _ title: String, _ rows: [Flight]) {
    self.store = store
    self.title = title
    ids = Set(rows.map(\.id))
  }
  var body: some View {
    let list = store.recent.filter { ids.contains($0.id) }
    let t = AirTotals(list)
    List {
      if let first = list.first, let last = list.last {
        Section {
          AlbumGlobe(list: list, focus: last.focus)
          LabeledContent("首次 · 最近", value: "\(last.day)  /  \(first.day)")
          LabeledContent(
            "\(list.count) 段 · \(list.reduce(0){$0+$1.distance}) km",
            value: t.valid == 0 ? "时间待补" : AirTime.format(t.minutes))
          LabeledContent(
            "注册号 · FlyLog",
            value:
              "\(Set(list.map(\.registration)).subtracting([""]).count) 架 · \(list.filter{$0.log.exists}.count) 份"
          )
          PhotoStrip(list: list)
        }
        Section("航段与旅行记忆") { FlightLinks(store: store, list: list) }
      }
    }.navigationTitle(title).navigationBarTitleDisplayMode(.inline)
  }
}
struct CollectionsCenter: View {
  @ObservedObject var store: Archive
  @LocalState var page = 0
  @LocalState var byTail = false
  @LocalState var search = ""
  var body: some View {
    let data = CollectionData(store.flights)
    VStack {
      Picker("收藏", selection: $page) {
        Text("我的机库").tag(0)
        Text("飞行护照").tag(1)
        Text("成就").tag(2)
        Text("星标").tag(3)
      }.pickerStyle(.segmented).padding(.horizontal)
      if store.flights.isEmpty {
        ContentUnavailableView(
          "等待第一次飞行", systemImage: "airplane", description: Text("添加航班后，这里会自动生成你的收藏。"))
      } else if page == 3 {
        let stars = store.flights.filter { $0.starred }.sorted { $0.day > $1.day }
        if stars.isEmpty {
          ContentUnavailableView(
            "还没有星标票", systemImage: "star", description: Text("在登机牌详情点亮星标，即可在这里回看。"))
        } else {
          List(stars) { f in
            NavigationLink {
              FlightReview(store: store, id: f.id)
            } label: {
              VStack {
                Ticket(f: f)
                FlightLine(f: f)
              }
            }
          }
        }
      } else if page == 0 {
        let entries = byTail ? data.planes : data.models
        List {
          Toggle("按飞机注册号查看", isOn: $byTail)
          TextField("搜索机型或注册号", text: $search).autocorrectionDisabled()
          Section("\(entries.count) \(byTail ? "架飞机":"款机型")") {
            ForEach(
              entries.keys.sorted { $0.localizedStandardCompare($1) == .orderedAscending }.filter {
                k in
                search.isEmpty || k.localizedCaseInsensitiveContains(search)
                  || entries[k]!.contains {
                    ($0.aircraft + " " + $0.registration).localizedCaseInsensitiveContains(search)
                  }
              }, id: \.self
            ) { k in
              if let rows = entries[k], let f = rows.first {
                NavigationLink {
                  AlbumReview(store, k, rows)
                } label: {
                  HStack(spacing: 12) {
                    Image(systemName: "airplane").foregroundStyle(Color.ember)
                    VStack(alignment: .leading) {
                      Text(k).bold()
                      Text(byTail ? f.aircraft : FleetType(f.aircraft).maker).font(.caption)
                        .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Text("\(rows.count) 次").font(.subheadline)
                  }
                }
              }
            }
          }
        }
      } else {
        ScrollView {
          VStack(alignment: .leading, spacing: 14) {
            Text(
              page == 1
                ? "\(data.regions.count) 个国家和地区 · 印章日期为首次涉及该地的航班日期，按起降机场统计，含转机，不代表入境。"
                : "已获得 \(data.medals.filter(\.earned).count) / \(data.medals.count) 枚 · 按当前空间的航班记录计算。"
            ).font(.callout).foregroundStyle(.secondary)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 130))], spacing: 14) {
              if page == 1 {
                ForEach(data.regions.keys.sorted(), id: \.self) { code in
                  if let rows = data.regions[code] {
                    NavigationLink {
                      AlbumReview(store, Atlas.regions[code] ?? code, rows)
                    } label: {
                      StampTile(code: code, flights: rows)
                    }.buttonStyle(.plain)
                  }
                }
              } else {
                ForEach(data.medals) { m in
                  NavigationLink {
                    MedalHistory(store: store, medal: m)
                  } label: {
                    MedalTile(m: m)
                  }.buttonStyle(.plain)
                }
              }
            }
          }.padding()
        }
      }
    }.navigationTitle(store.showcasing ? "飞行收藏 · 演示" : "飞行收藏").navigationBarTitleDisplayMode(
      .inline)
  }
}
struct CheckCenter: View {
  @ObservedObject var store: Archive
  @LocalState var pending: Flight?
  var body: some View {
    let audit = Audit(store.recent)
    List {
      Section {
        LabeledContent("记录完整度", value: "\(audit.percent)%")
        ProgressView(value: Double(audit.percent), total: 100)
      } footer: {
        Text("按以下五项计算。通航机场或未分配座位的航班可以保留空白。")
      }
      Section("待补充") {
        ForEach(Gap.allCases, id: \.self) { g in
          let rows = audit.gaps[g] ?? []
          NavigationLink {
            List { FlightLinks(store: store, list: rows) }.navigationTitle(g.rawValue)
          } label: {
            LabeledContent(g.rawValue, value: "\(rows.count)")
          }.disabled(rows.isEmpty)
        }
      }
      Section("疑似重复 · \(audit.duplicates.count) 组") {
        Text("同一天、航班号与起降机场均相同。点开核对原记录，左滑可选择删除。").font(.footnote).foregroundStyle(.secondary)
        ForEach(audit.duplicates, id: \.first?.id) { group in
          ForEach(group) { f in
            NavigationLink {
              FlightReview(store: store, id: f.id)
            } label: {
              VStack(alignment: .leading) {
                FlightLine(f: f)
                Text("座位 \(f.seat) · \(f.files.count) 份附件").font(.caption)
              }
            }
            .swipeActions { Button("删除", role: .destructive) { pending = f } }
          }
        }
      }
    }.navigationTitle("记录检查").alert(
      "删除这条记录及其独有附件？",
      isPresented: Binding(get: { pending != nil }, set: { if !$0 { pending = nil } }),
      presenting: pending
    ) { f in
      Button("删除 \(f.number)", role: .destructive) {
        store.commit(
          store.flights.filter { $0.id != f.id },
          select: store.selected == f.id ? nil : store.selected)
      }
      Button("取消", role: .cancel) {}
    }
  }
}
struct TripsCenter: View {
  @ObservedObject var store: Archive
  var body: some View {
    let groups = Dictionary(grouping: store.recent.filter { $0.trip != nil }, by: { $0.trip ?? "" })
    List {
      NavigationLink {
        TripEdit(store: store, old: nil)
      } label: {
        Label("新建旅行", systemImage: "plus.circle")
      }.disabled(store.flights.isEmpty)
      if groups.isEmpty { Text("将往返、转机或多城市航段放入同一次旅行。每个航段只属于一次旅行。").foregroundStyle(.secondary) }
      ForEach(groups.keys.sorted(), id: \.self) { name in
        if let rows = groups[name] {
          Section {
            NavigationLink {
              AlbumReview(store, name, rows)
            } label: {
              VStack(alignment: .leading) {
                if let n = rows.first?.tripCover ?? rows.first?.log.memory?.coverFile,
                  let photo = TravelMedia.image(n, maxSize: 800)
                {
                  Image(uiImage: photo).resizable().scaledToFit().frame(maxHeight: 180).clipShape(
                    RoundedRectangle(cornerRadius: 14))
                }
                Text(name).font(.headline)
                Text("\(rows.last?.day ?? "") · \(rows.count) 段").font(.caption).foregroundStyle(
                  .secondary)
              }
            }
            NavigationLink("编辑旅行") { TripEdit(store: store, old: name) }.font(.footnote)
          }
        }
      }
    }.navigationTitle("旅行分组")
  }
}
struct TripEdit: View {
  @ObservedObject var store: Archive
  let old: String?
  @Environment(\.dismiss) var dismiss
  @LocalState var name = ""
  @LocalState var selected = Set<UUID>()
  @LocalState var cover: String?
  @LocalState var item: PhotosPickerItem?
  @LocalState var data: Data?
  @LocalState var issue = ""
  @LocalState var loading = false
  @LocalState var confirm = false
  var clean: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }
  var body: some View {
    Form {
      Section {
        TextField("例如 · 巴西亚马逊之旅", text: $name)
        PhotosPicker(selection: $item, matching: .images) { Label("选择封面", systemImage: "photo") }
        if let im = data.flatMap({ UIImage(data: $0) })
          ?? cover.flatMap({ TravelMedia.image($0, maxSize: 700) })
        {
          Image(uiImage: im).resizable().scaledToFit().frame(maxHeight: 160)
          Button("移除封面") {
            data = nil
            cover = nil
            item = nil
          }
        }
        if !issue.isEmpty { Text(issue).foregroundStyle(.red) }
      }
      Section("已选 \(selected.count) 段 · 选择其他旅行的航班会将它移入本组") {
        ForEach(store.recent) { f in
          Button {
            if !selected.insert(f.id).inserted { selected.remove(f.id) }
          } label: {
            HStack {
              Image(systemName: selected.contains(f.id) ? "checkmark.circle.fill" : "circle")
              VStack(alignment: .leading) {
                FlightLine(f: f)
                if let trip = f.trip { Text(trip).font(.caption) }
              }
            }
          }
        }
      }
      if old != nil { Button("解散旅行", role: .destructive) { confirm = true } }
    }.navigationTitle(old ?? "新建旅行")
      .toolbar {
        Button("保存") { save(false) }.disabled(clean.isEmpty || selected.isEmpty || loading)
      }
      .onAppear {
        if let old {
          name = old
          let rows = store.flights.filter { $0.trip == old }
          selected = Set(rows.map(\.id))
          cover = rows.first?.tripCover
        }
      }
      .task(id: item) {
        if let item {
          loading = true
          let v = await TravelMedia.read(item)
          if !Task.isCancelled {
            loading = false
            if let v { data = v } else { issue = "无法读取照片" }
          }
        } else {
          loading = false
        }
      }
      .alert("解散后保留全部航班和旅行记忆，移除分组及专属封面。", isPresented: $confirm) {
        Button("解散", role: .destructive) { save(true) }
        Button("取消", role: .cancel) {}
      }
  }
  func save(_ deleting: Bool) {
    if !deleting && old != clean && store.flights.contains(where: { $0.trip == clean }) {
      issue = "请换一个旅行名称"
      return
    }
    var files = [String: Data]()
    var img = cover
    if let data, !deleting {
      let n = TravelMedia.filename(data)
      files[n] = data
      img = n
    }
    do { try TravelMedia.save(files) } catch {
      issue = "封面保存失败"
      return
    }
    var rows = store.flights
    for i in rows.indices {
      if !deleting && selected.contains(rows[i].id) {
        rows[i].trip = clean
        rows[i].tripCover = img
      } else if old != nil && rows[i].trip == old {
        rows[i].trip = nil
        rows[i].tripCover = nil
      }
    }
    if store.commit(rows, select: store.selected) {
      dismiss()
    } else {
      TravelMedia.remove(files)
      issue = "旅行未保存"
    }
  }
}
