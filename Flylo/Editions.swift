import SwiftUI

extension Flight {
  var starred: Bool { boarding?["star029"] == "1" }
  func revised(_ changes: [String: String]) -> Flight {
    var copy = self
    var b = boarding ?? [:]
    for (k, v) in changes { b[k] = v.isEmpty ? nil : v }
    copy.boarding = b
    return copy
  }
}

extension PaperStock {
  var layout028: String { f.boarding?["layout028"] ?? matched?.layout ?? "" }
  @ViewBuilder var edition: some View {
    if ["mail", "matrix"].contains(layout028) { vintage } else { self }
  }
  var watermark: some View {
    Canvas { ctx, size in
      var waves = Path()
      for n in 0..<13 {
        let y = CGFloat(n * 4) + 184
        waves.move(to: CGPoint(x: 0, y: y))
        waves.addCurve(
          to: CGPoint(x: 840, y: y - 80), control1: CGPoint(x: 340, y: y + 200),
          control2: CGPoint(x: 610, y: y - 220))
      }
      ctx.stroke(waves, with: .color(base.opacity(0.068)), lineWidth: 0.8)
    }.frame(width: 840, height: 318)
  }
  var vintage: some View {
    let mail = layout028 == "mail"
    let ink = f.boarding?["ink028"] == nil && !mail ? rgb(0x254871) : base
    let face: Font.Design = mail ? .serif : .monospaced
    return ZStack(alignment: .topLeading) {
      (stock == "standard" ? rgb(mail ? 0xFCF4DF : 0xEBF3F4) : paper)
      Canvas { ctx, _ in
        for i in 0..<43 {
          for y in [0.0, 306.0] {
            let x = Double(i * 20)
            if mail {
              var p = Path()
              p.move(to: .init(x: x, y: y))
              p.addLine(to: .init(x: x - 9, y: y + 12))
              ctx.stroke(p, with: .color(i % 2 == 0 ? rgb(0xAC3E31) : rgb(0x264865)), lineWidth: 10)
            } else {
              ctx.fill(
                Path(ellipseIn: CGRect(x: x + 6, y: y + 2, width: 8, height: 8)),
                with: .color(ink.opacity(0.3)))
            }
          }
        }
        var p = Path()
        p.move(to: .init(x: 612, y: 0))
        p.addLine(to: .init(x: 612, y: 318))
        ctx.stroke(
          p, with: .color(ink.opacity(0.65)), style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
      }.frame(width: 840, height: 318)
      CarrierMark(code: code).frame(width: 105, height: 42).offset(x: 19, y: 24)
      line(mail ? "Boarding Pass" : "BOARDING PASS", 142, 23, 280, 31, ink, .bold, face)
      line(traveller.cabinMark, 430, 33, 162, 16, ink, .bold, face)
      Rectangle().fill(ink.opacity(0.11)).frame(width: 612, height: 94).offset(y: 78)
      line(f.from.code + "   →   " + f.to.code, 24, 77, 555, 51, ink, .bold, face)
      line(airport(f.from) + "   /   " + airport(f.to), 25, 142, 562, 17, ink, .medium, face)
      line(
        "FLIGHT          DATE          GATE       BOARDING", 24, 182, 573, 15, ink, .medium,
        .monospaced)
      line(num, 24, 202, 132, 25, black, .bold, face)
      line(date, 168, 202, 120, 25, black, .bold, face)
      line(value("gate"), 294, 202, 90, 25, black, .bold, face)
      line(value("time"), 397, 202, 180, 25, black, .bold, face)
      line(passenger, 24, 247, 335, 17, ink, .medium, .monospaced)
      line(traveller.badge, 372, 247, 215, 16, ink, .bold, face)
      line(
        (f.sample ? "FLYLO SAMPLE" : "FLYLO SOUVENIR") + "    /    NOT VALID FOR TRAVEL", 24, 281,
        550, 12, ink, .semibold, .monospaced)
      line(mail ? "Passenger Coupon" : "PASSENGER COPY", 631, 33, 190, 18, ink, .bold, face)
      line(f.from.code + " / " + f.to.code, 631, 86, 190, 24, ink, .bold, face)
      line(num + "   " + date, 631, 130, 190, 18, ink, .bold, face)
      line("SEAT", 631, 187, 185, 15, ink, .medium, .monospaced)
      line(seat, 627, 207, 190, 48, ink, .bold, face)
      line(f.day, 631, 280, 190, 13, ink, .medium, .monospaced)
    }.frame(width: 840, height: 318).clipped().environment(\.colorScheme, .light).environment(
      \.dynamicTypeSize, .medium)
  }
}

extension Medal {
  func relevant(_ rows: [Flight]) -> [Flight] {
    switch id {
    case "飞行作家": return rows.filter { $0.log.memory?.hasContent == true }
    case "跨越赤道": return rows.filter { $0.from.lat * $0.to.lat < 0 }
    case "钢铁图鉴":
      return rows.filter { !$0.registration.trimmingCharacters(in: .whitespaces).isEmpty }
    case "重逢老友": return CollectionData(rows).planes.values.filter { $0.count >= 2 }.flatMap { $0 }
    case "云端百小时": return rows.filter { AirTime.calculate($0, log: $0.log).minutes != nil }
    case "机型猎人": return rows.filter { !$0.aircraft.isEmpty }
    case "环球印记":
      return rows.filter {
        !CollectionData.country($0.from).isEmpty || !CollectionData.country($0.to).isEmpty
      }
    case "航司巡礼": return rows.filter { !$0.airlineCode.isEmpty }
    default: return rows
    }
  }
  func milestone(_ rows: [Flight]) -> String? {
    guard earned, !rows.isEmpty else { return nil }
    var lo = 1
    var hi = rows.count
    while lo < hi {
      let mid = (lo + hi) / 2
      if CollectionData(Array(rows.prefix(mid))).medals.first(where: { $0.id == id })?.earned
        == true
      {
        hi = mid
      } else {
        lo = mid + 1
      }
    }
    return rows[lo - 1].day
  }
}
#if os(iOS)
  struct MedalHistory: View {
    @ObservedObject var store: Archive
    let medal: Medal
    var body: some View {
      let rows = medal.relevant(store.flights).sorted { $0.day < $1.day }
      List {
        MedalTile(m: medal)
        if let d = medal.milestone(rows) {
          LabeledContent("首次达成", value: d)
        } else {
          Text("还差 \(max(0,medal.target-medal.count)) \(medal.unit)")
        }
        Section("相关航段 · 按日期排序") { FlightLinks(store: store, list: rows) }
      }.navigationTitle(medal.id)
    }
  }
  struct EditionActions: View {
    @ObservedObject var store: Archive
    let f: Flight
    var body: some View {
      HStack {
        NavigationLink {
          TicketStudio(store: store, flight: f)
        } label: {
          Label("票面工坊", systemImage: "paintpalette")
        }
        Spacer()
        Button {
          var rows = store.flights
          if let i = rows.firstIndex(where: { $0.id == f.id }) {
            rows[i] = rows[i].revised(["star029": f.starred ? "" : "1"])
            store.commit(rows, select: f.id)
          }
        } label: {
          Label(f.starred ? "已星标" : "星标", systemImage: f.starred ? "star.fill" : "star")
        }.buttonStyle(.borderless)
      }.buttonStyle(.borderless).foregroundStyle(Color.ember)
    }
  }
  struct TicketStudio: View {
    @ObservedObject var store: Archive
    let flight: Flight
    @Environment(\.dismiss) var dismiss
    @LocalState var layout = ""
    @LocalState var stock = ""
    @LocalState var ink = ""
    @LocalState var hint = ""
    @LocalState var busy = false
    @LocalState var ready = false
    var edits: [String: String] { ["layout028": layout, "stock": stock, "ink028": ink] }
    var body: some View {
      ScrollView {
        VStack(alignment: .leading, spacing: 18) {
          Ticket(f: flight.revised(edits))
          Text("票面版式").font(.headline)
          LazyVGrid(columns: [GridItem(.adaptive(minimum: 140))]) {
            ForEach(["", "route", "compact", "mail", "matrix"], id: \.self) { key in
              Button {
                layout = key
              } label: {
                VStack {
                  Ticket(f: flight.revised(["layout028": key, "stock": stock, "ink028": ink]))
                  Text(
                    [
                      "": "航司自动", "route": "航线大字", "compact": "紧凑票联", "mail": "航空信笺",
                      "matrix": "针式联票",
                    ][key] ?? ""
                  ).font(.caption.bold())
                }.padding(8).background(
                  layout == key ? Color.ember.opacity(0.18) : Color.secondary.opacity(0.08),
                  in: RoundedRectangle(cornerRadius: 13))
              }.buttonStyle(.plain)
            }
          }
          Picker("票纸", selection: $stock) {
            Text("自动").tag("")
            Text("白纸").tag("plain")
            Text("香槟金").tag("gold")
            Text("银灰").tag("silver")
            Text("蓝").tag("blue")
            Text("绿").tag("green")
            Text("红").tag("red")
          }.pickerStyle(.menu)
          if flight.passFile != nil {
            Button(busy ? "正在分析原票…" : "从原票提取主色与版式建议") { Task { await suggest() } }.disabled(busy)
            Text(hint.isEmpty ? "本机取色，并参考票面文字密度推荐排版。保存后生效，不改航班资料。" : hint).font(.footnote)
              .foregroundStyle(.secondary)
          }
          Button("恢复航司自动样式") {
            layout = ""
            ink = ""
            stock = ""
            hint = ""
          }.disabled(busy)
          Text("所有版式均为纪念设计，不能用于登机或证明会员等级。").font(.caption).foregroundStyle(.secondary)
        }.padding().frame(maxWidth: 680)
      }.navigationTitle("票面工坊").navigationBarTitleDisplayMode(.inline)
        .onAppear {
          if !ready {
            layout = flight.boarding?["layout028"] ?? ""
            stock = flight.boarding?["stock"] ?? ""
            ink = flight.boarding?["ink028"] ?? ""
            ready = true
          }
        }
        .toolbar {
          Button("保存") {
            var list = store.flights
            if let i = list.firstIndex(where: { $0.id == flight.id }) {
              list[i] = list[i].revised(edits)
              if store.commit(list, select: flight.id) { dismiss() }
            }
          }.disabled(busy)
        }
    }
    @MainActor func suggest() async {
      busy = true
      defer { busy = false }
      guard let name = flight.passFile, let img = TravelMedia.image(name, maxSize: 1500),
        let data = img.jpegData(compressionQuality: 0.86)
      else {
        hint = "无法读取原票"
        return
      }
      let text = await Scan.read(data)
      let draft = IntakeDraft.extract(text, source: "原票")
      if draft.number.count > 2 && draft.number.prefix(2) != flight.number.prefix(2) {
        hint = "识别到 \(draft.number)，与所选航司不一致，请检查原票。"
        return
      }
      let tiny = UIGraphicsImageRenderer(
        size: CGSize(width: 130, height: 68), format: UIGraphicsImageRendererFormat.default()
      ).image { _ in img.draw(in: CGRect(x: 0, y: 0, width: 130, height: 68)) }
      if let png = tiny.pngData(), let color = InkSampler.hex(png) { ink = color }
      if text.count > 12 { layout = text.count > 160 ? "compact" : "route" }
      hint =
        (ink.isEmpty ? "未提取到明显色彩" : "主色 #" + ink)
        + (text.count > 12 ? " · 已推荐版式，保存前可调整。" : " · 未读到足够文字，保留版式。")
    }
  }
#endif
