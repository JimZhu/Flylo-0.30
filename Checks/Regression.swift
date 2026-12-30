import SwiftUI

@main struct Regression {
  @MainActor static func checkConnections() throws {
    precondition(LogoSource.codes.allSatisfy { CarrierIndex.names[$0] != nil })
    for ext in ["xlsx", "csv"] {
      let input = try Data(contentsOf: URL(fileURLWithPath: "Examples/TestFlights." + ext))
      let sheet = try SheetReader().read(input, excel: ext == "xlsx")
      var b = ConnectionBatch([])
      try b.table(sheet)
      precondition(
        b.rows.map(\.number) == ["9D5671", "MU523", "HU7181"] && b.duplicates == 1
          && b.skipped == 1, String(describing: b.rows.map(\.number)))
      precondition(b.rows[2].cabinLabel == "公务舱")
      var old = ConnectionBatch(b.rows)
      try old.table(sheet)
      precondition(old.rows.isEmpty && old.duplicates == 4)
    }
    precondition((try? SheetReader().read(Data("bad".utf8), excel: true)) == nil)
    let raw = try Data(contentsOf: URL(fileURLWithPath: "Examples/styles.json"))
    let pack = try PassDesign.parse(raw)
    precondition(pack.count == 3 && PassDesign.unpack(pack["CZ"]?.packed) == pack["CZ"])
    let sample = "CZ 3101 2026年09月15日 CAN → PEK 经济舱 SEAT 03A"
    let mail = MailPart(
      mimeType: "text/html",
      body: .init(data: Data(("<p>" + sample + "</p>").utf8).base64EncodedString()))
    var box = ConnectionBatch([])
    box.message(mail.text ?? "")
    box.message("取消通知 " + sample)
    box.message(sample + " CZ3102")
    precondition(
      box.rows.first?.number == "CZ3101" && box.skipped == 2 && box.rows.first?.seat == "03A")
    let shot = TicketHints(text: "天骄航空 9D5671 呼和浩特白塔 乌兰浩特义勒力特 20 JUL 2026")
    precondition(shot.ports == ["HET", "HLH"] && shot.carrier == "天骄航空" && shot.day != nil)
    precondition(TicketHints(text: "HAINAN AIRLINES").carrier == "海南航空")
    for (k, spec) in PassDesign.builtin {
      var f = box.rows[0]
      f.number = k + "123"
      f.boarding?["design022"] = spec.packed
      precondition(ImageRenderer(content: Ticket(f: f).frame(width: 840)).cgImage?.height == 318)
    }
    print("OK: XLSX, CSV, mail HTML, ticket text, duplicate and ambiguity filters, style rendering")
  }
  @MainActor static func checkSpaces() throws {
    let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: folder) }
    let clean = Archive(root: folder)
    precondition(clean.personalCount == 0 && clean.flights.isEmpty && clean.exampleCount == 104)
    var demo = Flight.samples[0]
    demo.passFile = "shared.jpg"
    demo.log.memory = Journey(photos: ["test.jpg"], message: "保留寄语")
    var record = demo
    record.id = UUID()
    record.sample = false
    record.log.memory = nil
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    for name in ["test.jpg", "shared.jpg"] { try Data([1]).write(to: folder.appending(path: name)) }
    let file = folder.appending(path: "flights.json")
    try JSONEncoder().encode([record, demo]).write(to: file)
    let store = Archive(root: folder)
    precondition(store.flights.map(\.id) == [record.id] && store.exampleCount == 1)
    let split = try JSONDecoder().decode([Flight].self, from: Data(contentsOf: file))
    precondition(split.map(\.id) == [record.id])
    precondition(!store.commit([demo, record], select: nil))
    store.switchSpace(true)
    precondition(store.current?.log.memory?.message == "保留寄语" && store.current?.id == demo.id)
    precondition(store.commit(store.flights, select: demo.id))
    store.switchSpace(false)
    precondition(store.current?.id == record.id)
    precondition(store.commit([], select: nil))
    let again = Archive(root: folder)
    precondition(again.flights.isEmpty && !again.showcasing)
    again.switchSpace(true)
    precondition(again.current?.id == demo.id && again.current?.files.contains("test.jpg") == true)
    for name in ["test.jpg", "shared.jpg"] {
      precondition(FileManager.default.fileExists(atPath: folder.appending(path: name).path))
    }
    precondition(again.commit([], select: nil))
    precondition(Archive(root: folder).exampleCount == 0)
    precondition(!FileManager.default.fileExists(atPath: folder.appending(path: "shared.jpg").path))
    var p = Pilot(nickname: "Jim")
    let cx = LoyaltyCard(
      carrier: "CX", program: "国泰会员", member: "00056789", tier: "钻石卡", expiry: "2027-01-01")
    p.cards = [cx]
    precondition(again.update(p))
    precondition(Archive(root: folder).pilot == p && cx.masked == "•••• 6789")
    precondition(p.match("CX", on: "2027-01-01")?.traveller.automatic == "oneworld Emerald")
    precondition(p.match("CX", on: "2027-01-02") == nil && p.match("MU", on: "2026-01-01") == nil)
    p.autoFill = false
    precondition(p.match("CX", on: "2026-01-01") == nil)
    p.autoFill = true
    p.cards.append(cx)
    precondition(p.match("CX", on: "2026-01-01") == nil)
    let bad = Data("invalid".utf8)
    try bad.write(to: file)
    let broken = Archive(root: folder)
    precondition(!broken.commit([], select: nil))
    let preserved = try Data(contentsOf: file)
    precondition(preserved == bad)
    print(
      "OK: 0.23 clean install, migration, shared files, isolation, relaunch, invalid archive and loyalty matching"
    )
  }
  @MainActor static func checkAtlas() {
    precondition(
      Atlas.fields.count == 11801 && Atlas.operators.count == 899 && Atlas.planes.count == 2614)
    precondition(
      Atlas.fields.allSatisfy {
        abs($0.value.lat) <= 90 && abs($0.value.lon) <= 180 && !$0.value.name.isEmpty
      })
    precondition(
      Atlas.fields.values.filter { ["CN", "HK", "MO", "TW"].contains($0.region) }.allSatisfy {
        !$0.localName.isEmpty
      })
    precondition(Port.onDate("HET", "2026-11-25").airportName == "呼和浩特白塔")
    precondition(Port.onDate("HET", "2026-11-26").airportName == "呼和浩特盛乐")
    precondition(Port.all["EHU"]?.airportName == "鄂州花湖")
    precondition(Port.all["EHU"]?.zone?.identifier == "Asia/Shanghai")
    precondition(Port.normalized("zhec") == "EHU" && Port.normalized("ZSPD") == "PVG")
    precondition(CarrierIndex.port("成都天府国际机场")?.code == "TFU" && CarrierIndex.port("北京") == nil)
    precondition(CarrierIndex.identify("Rossiya") == "FV" && CarrierIndex.names["FV"] == "俄罗斯罗刹航空")
    let p = DirectoryItem.ports
    let beijing = Set(DirectoryItem.find("北京", in: p).map(\.code))
    precondition(beijing.isSuperset(of: ["PEK", "PKX"]))
    precondition(DirectoryItem.find("zhec", in: p).contains { $0.code == "EHU" })
    precondition(
      DirectoryItem.find("Rossiya", in: DirectoryItem.companies).contains { $0.code == "FV" })
    precondition(
      DirectoryItem.find("G650", in: DirectoryItem.planes).contains { $0.code == "GLF6" })
    precondition(FleetType("GLF6").maker == "湾流" && FleetType("C172").maker == "塞斯纳")
    precondition(
      FleetType("A359").subtype == "A350-900" && FleetType("B77W").subtype == "B777-300ER")
    let h = TicketHints(text: "FROM ZHEC TO ZSPD SEAT 12A CZ1234 13 JUL 2026")
    precondition(h.ports == ["EHU", "PVG"] && h.number == "CZ1234", String(describing: h.ports))
    let a = AirTime.instant(
      day: "2026-07-01", clock: "10:00", shift: 0, zone: Port.all["CHC"]!.zone!)
    let b = AirTime.instant(
      day: "2026-07-01", clock: "10:00", shift: 0, zone: Port.all["EHU"]!.zone!)
    precondition(b!.timeIntervalSince(a!) == 14400)
    var old = Flight.samples.first { $0.number == "FV6124" }!
    old.airline = "俄罗斯航空 Rossiya"
    precondition(old.normalizedPorts().airline == "俄罗斯罗刹航空")
    print(
      "OK: global lookup, HET transfer, city ambiguity, ICAO OCR, UTC, manufacturer and FV migration"
    )
  }
  @MainActor static func check025() throws {
    let dir = Pack.temp()
    defer { try? FileManager.default.removeItem(at: dir) }
    let store = Archive(root: dir)
    store.switchSpace(true)
    let reloaded = Archive(root: dir)
    precondition(reloaded.showcasing && reloaded.flights.count == 104)
    let collection = CollectionData(store.flights)
    precondition(
      collection.planes.count > 20 && collection.models.count > 20 && collection.regions.count > 20
        && collection.medals.count == 12)
    try Snapshot(demo: true, list: store.flights).validate()
    reloaded.switchSpace(false)
    precondition(!Archive(root: dir).showcasing)
    var f = Flight.samples[0]
    f.sample = false
    f.trip = "旅行"
    f.tripCover = "demo.jpg"
    f.passFile = f.tripCover
    f.log.photo = f.tripCover
    f.log.memory = Journey(
      photos: ["demo.jpg"], layers: [Scrap(kind: .photo, value: "demo.jpg")], cover: "demo.jpg")
    f.boarding = ["member": "1234567", "passenger": "TEST", "tier": "金卡", "gate": "B1"]
    let copy = SharingMask.minimal.copy(f)
    precondition(
      copy.traveller.number.isEmpty && copy.seat.isEmpty && copy.day == "—"
        && copy.traveller.tier.isEmpty && copy.boarding?["gate"] == nil
        && copy.boarding?["passenger"] != "TEST" && SharingMask.full.copy(f) == f)
    var g = f
    g.id = UUID()
    precondition(Audit([g, f]).duplicates.count == 1)
    let sample = Data(repeating: 31, count: 1_048_590)
    try sample.write(to: dir.appending(path: "demo.jpg"))
    let url = dir.appending(path: "test.flylo")
    let snap = Snapshot(demo: false, list: [f], profile: Pilot(nickname: "Jim"))
    try Pack.write(snap, root: dir, url: url)
    let stage = try Pack.read(url)
    defer { stage.remove() }
    precondition(
      stage.snapshot.profile?.nickname == "Jim"
        && stage.merge(existing: [g], selected: [f.id]).isEmpty)
    let (rows, urls) = try stage.materialize(stage.merge(existing: [], selected: [f.id]), in: dir)
    let same = try Data(contentsOf: urls[0])
    precondition(
      rows.count == 1 && urls.count == 1 && same == sample && rows[0].trip == "旅行"
        && rows[0].log.memory?.layers.first?.value == rows[0].tripCover
        && rows[0].passFile != f.passFile)
    var broken = try Data(contentsOf: url)
    broken[broken.count - 45] ^= 1
    try broken.write(to: url)
    precondition((try? Pack.read(url)) == nil)
    for excel in [false, true] {
      let sheet = try SheetReader().read(
        excel ? FlightTable.xlsx([f]) : FlightTable.csv([f]), excel: excel)
      precondition(sheet.count == 2 && sheet[1][1] == f.number)
    }
    for (w, h) in [(320, 520), (375, 716), (695, 780), (780, 695), (820, 360), (960, 712)] {
      for n in 0..<360 {
        let path = LaunchPath(size: CGSize(width: w, height: h), t: Double(n % 90) / 70)
        let boxes = (0..<path.paperCount).map { i -> CGRect in
          let pose = PaperPose(i, path, Double(n) / 19)
          let a = pose.angle * .pi / 180
          let x = pose.width * (abs(cos(a)) + 318.0 / 840 * abs(sin(a)))
          let y = pose.width * (abs(sin(a)) + 318.0 / 840 * abs(cos(a)))
          return CGRect(x: pose.center.x - x / 2, y: pose.center.y - y / 2, width: x, height: y)
        }
        for (i, b) in boxes.enumerated() {
          precondition(!boxes.prefix(i).contains(where: { $0.intersects(b) }))
        }
      }
    }
    print(
      "OK: 0.25 spaces, collections, masking, dedup, backup roundtrip & corruption, CSV/XLSX, 2160 paper layouts"
    )
  }

  @MainActor static func checkClubs() throws {
    precondition(ClubDesign.index.count == 60 && ClubDesign.programs.count == 46)
    precondition(
      ClubDesign.notice.contains("仅限收藏展示") && ClubDesign.notice.contains("不可作为会员身份或等级证明"))
    let prior = LoyaltyCard(
      carrier: "CX", program: "国泰会员", member: "00012345", tier: "钻石卡", expiry: "2027-03-09")
    let decoded = try JSONDecoder().decode(LoyaltyCard.self, from: JSONEncoder().encode(prior))
    precondition(
      decoded == prior && decoded.traveller.level == "oneworld Emerald"
        && decoded.masked == "•••• 2345")
    var total = 0
    for d in ClubDesign.catalog {
      let glyph = CarrierEtching.outlines[d.id]!.boundingBoxOfPath
      precondition(glyph.width > 0 && glyph.height > 0)
      for width: CGFloat in [230, 272, 320, 348, 400, 520] {
        let area = CarrierEtching.rect(CGSize(width: width, height: 178), glyph)
        precondition(area.minX >= width * 0.605 - 17.01 && abs(area.maxX - (width - 17)) < 0.01)
        precondition(area.minY >= 16.9 && area.maxY <= 99.1)
      }
      precondition(
        CarrierIndex.names[d.id] != nil && !d.tiers.isEmpty && Set(d.tiers).count == d.tiers.count)
      for rank in d.tiers {
        let card = LoyaltyCard(
          carrier: d.id, program: d.name, member: "00012345", tier: rank, expiry: "2026-02-01")
        let output = ImageRenderer(content: ClubFace(card: card).frame(width: 272)).cgImage
        precondition(output?.width == 272 && (output?.height ?? 0) > 200)
        total += 1
      }
    }
    for width in [230, 320, 400, 520] {
      let fallback = LoyaltyCard(carrier: "ZZ", program: "自定义常旅客计划", member: "001", tier: "私人收藏")
      let output = ImageRenderer(content: ClubFace(card: fallback).frame(width: CGFloat(width)))
        .cgImage
      precondition(output?.width == width && (output?.height ?? 0) > 200)
    }
    print(
      "OK: rendered \(total) carrier/tier pairs, custom card at four sizes, loyalty model, masking & notice"
    )
  }
  @MainActor static func check026() throws {
    let a = Pack.temp()
    let b = Pack.temp()
    let fm = FileManager.default
    defer {
      try? fm.removeItem(at: a)
      try? fm.removeItem(at: b)
    }
    try fm.createDirectory(at: a, withIntermediateDirectories: true)
    var f = Flight.samples[0]
    f.sample = false
    f.trip = "双设备"
    f.tripCover = "trip.jpg"
    f.passFile = "trip.jpg"
    f.log.photo = "trip.jpg"
    f.log.memory = Journey(
      photos: ["trip.jpg"], layers: [Scrap(kind: .photo, value: "trip.jpg")], cover: "trip.jpg")
    let data = Data([1, 2, 3, 4])
    try data.write(to: a.appending(path: "trip.jpg"))
    var p = Pilot(nickname: "Traveller")
    p.cards = [LoyaltyCard(carrier: "CX", program: "国泰会员", member: "001234", tier: "钻石卡")]
    let key = f.id.uuidString
    func state(_ rows: [Flight], _ include: Bool = false) -> CloudInputs {
      CloudInputs(
        flights: rows, pilot: include ? p : Pilot(), skip: include, includeProfile: include,
        includeSettings: include)
    }
    func plan(_ rows: [Flight], _ base: [String: String], _ remote: [String: String]) throws
      -> SyncPlan
    {
      try SyncPlan(input: state(rows), base: base, server: remote, labels: [:])
    }
    let start = try SyncPlan(input: state([f], true), base: [:], server: [:], labels: [:])
    precondition(start.steps.count == 3 && start.steps.allSatisfy { $0.action == .upload })
    let cloud = start.local
    let first = try plan([], [:], cloud)
    precondition(first.steps.count == 1 && first.steps.first?.action == .download)
    let demo = try? plan(Flight.samples, [:], cloud)
    precondition(demo == nil)
    let target = Archive(root: b)
    var installed = CloudFiles()
    for (id, item) in start.items {
      let local = a.appending(path: id + ".flylo")
      try Pack.write(item.snapshot, root: a, url: local)
      let stage = try Pack.read(local)
      defer { stage.remove() }
      let value = try CloudItem.decode(stage.snapshot, id: id)
      let digest = try value.fingerprint()
      precondition(value == item && digest == cloud[id])
      try installed.install(stage, at: b)
      try installed.install(stage, at: b)
      switch value {
      case .flight(let row): precondition(target.commit([row], select: row.id))
      case .profile(let pilot): precondition(target.update(pilot))
      case .preference(let v): precondition(v)
      }
    }
    let second = Archive(root: b)
    let photo = try Data(contentsOf: b.appending(path: "trip.jpg"))
    precondition(
      installed.created.count == 1 && photo == data && second.pilot == p
        && second.flights.first?.trip == "双设备")
    let base = [key: cloud[key]!]
    let ledger = CloudLedger(owner: "one", base: base, last: Date())
    try ledger.save(b)
    let restore = try CloudLedger.read(b)
    precondition(restore?.base == base)
    var edit = f
    edit.seat = "99B"
    var other = f
    other.seat = "03Z"
    let changed = try [key: CloudItem.flight(other).fingerprint()]
    let tomb = [key: SyncPlan.deleted]
    let cases: [([Flight], [String: String], [String: String], SyncDirection?)] = [
      ([f], base, cloud, nil), ([edit], base, cloud, .upload), ([f], base, changed, .download),
      ([edit], base, changed, .conflict), ([edit], [:], changed, .conflict),
      ([], base, cloud, .removeThere),
      ([f], base, tomb, .removeHere), ([], base, changed, .conflict),
      ([edit], base, tomb, .conflict),
      ([], base, tomb, nil), ([f], base, [:], .conflict), ([f], [:], tomb, .conflict),
    ]
    for (local, history, server, expected) in cases {
      let sync = try plan(local, history, server)
      precondition(sync.steps.first?.action == expected)
      if let step = sync.steps.first, step.review {
        precondition(step.choosing(local: true) == (local.isEmpty ? .removeThere : .upload))
        precondition(
          step.choosing(local: false)
            == (server[key] == nil || server[key] == SyncPlan.deleted ? .removeHere : .download))
      }
    }
    let stage = try Pack.read(a.appending(path: key + ".flylo"))
    defer { stage.remove() }
    try Data([9]).write(to: b.appending(path: "trip.jpg"))
    var blocked = CloudFiles()
    do {
      try blocked.install(stage, at: b)
      preconditionFailure()
    } catch SyncError.attachment {}
    let protected = try Data(contentsOf: b.appending(path: "trip.jpg"))
    precondition(protected == Data([9]))
    print(
      "OK: 0.26 simulated two local archives, new phone, 12 sync decisions, ledger, attachment dedup + collision, cards, settings & isolation"
    )
  }
  @MainActor static func check027() throws {
    var b = ConnectionBatch([])
    b.message(
      "MU523 2026-09-15 PVG T1 → NRT T2 SEAT 03A 公务舱\nCX101 2026-10-18 HKG → SYD SEAT 24A\nCX101 2026-10-18 HKG → SYD SEAT 24A\nCA123 PEK → ICN"
    )
    var padded = b.rows[0]
    padded.number = "MU 0523"
    precondition(ImportBatch.key(padded) == ImportBatch.key(b.rows[0]))
    precondition(b.rows.count == 2 && b.duplicates == 1 && b.pending.count == 1)
    var fixed = b.pending[0]
    precondition(fixed.flight == nil)
    fixed.day = "2026-03-15"
    precondition(fixed.flight?.number == "CA123")
    let raw = "M1" + String(repeating: " ", count: 28) + "PVGNRTMU 00523258Y003A00001100"
    let code = PassCode(raw)!
    precondition(
      PassCode("M2" + raw.dropFirst(2)) == nil && code.number == "MU523"
        && code.matches("2026-09-15") && code.seat == "03A")
    let partial = IntakeDraft.extract("", source: "sample", barcode: code)
    precondition(partial.flight == nil && !partial.reason.isEmpty)
    let good = IntakeDraft.extract("15 SEP 2026", source: "sample", barcode: code)
    precondition(good.flight?.from.code == "PVG" && good.reason.isEmpty)
    let conflict = IntakeDraft.extract("CA123 2026-09-15 PEK → ICN", source: "test", barcode: code)
    precondition(!conflict.reason.isEmpty)
    let h = IntakeDraft.extract(
      "ＭＵ５２３ 2026年9月15日 PVG T1 → NRT T2 机型 A350-900 登机口 B18 SEAT 03A", source: "ocr")

    precondition(
      h.flight?.aircraft == "A350-900" && h.number == "MU523" && h.fields["gate"] == "B18"
        && h.seat == "03A")
    var html = ConnectionBatch([])
    let text =
      "<p>Flight confirmation</p><div>MU523 2026-09-15 PVG → NRT</div><div>CX101 2026-10-18 HKG → SYD</div>"
    let msg = MailPart(
      mimeType: "text/html", body: .init(data: Data(text.utf8).base64EncodedString()))
    html.message(msg.text!)
    precondition(html.rows.count == 2)
    let n = html.rows.count
    html.message("Flight cancelled MU526 2026-09-16 NRT → PVG")
    html.message("BA12 2026-09-16 SIN → LHR 2026-09-17")
    precondition(html.rows.count == n)
    var f = b.rows[0]
    f.trip = "日本"
    f.log.values = [
      "REG": "B-123X", "TAKEOFF": "23:00", "LANDING": "04:01", "LANDING DAY": "1",
      "CLOCK BASIS": "UTC",
    ]
    var table = ConnectionBatch([])
    try table.table(FlightTable.rows([f]))
    precondition(
      table.rows[0].trip == f.trip && table.rows[0].log.day(.landing) == 1
        && table.rows[0].log.basis == "UTC" && table.rows[0].cabinLabel == f.cabinLabel)
    var known = f
    known.aircraft = "A350-900"
    table.completeModels(using: [known])
    precondition(table.rows[0].aircraft == "A350-900")
    var mail = ConnectionBatch([])
    mail.message("MU523\n2026-09-15\nPVG → NRT\nCX101\n2026-10-18\nHKG → SYD")
    precondition(mail.rows.count == 2)
    print(
      "OK: 0.27 multiple segments, repairs, ambiguity, HTML, barcode/date checks, OCR normalization, table round trip and history model"
    )
  }
  @MainActor static func check031() throws {
    let rows = Flight.samples
    var a = rows[0]
    a.trip = "旅行分组"
    a = a.assigning("=项目,A").revised([
      "passenger":"PRIVATE_NAME", "member":"PRIVATE_MEMBER", "star029":"1",
      "fare031":"12.30", "claim031":"已提交", "purpose031":"勘景"
    ])
    a.log.values["NOTE"]="PRIVATE_NOTE"
    let b = rows[1].assigning(a.production).revised(["fare031":"0.10","claim031":"已报销"])
    let c = rows[2].assigning(a.production).revised([
      "fare031":"120","currency031":"USD","claim031":"无需报销"
    ])
    let d = rows[3].assigning(a.production)
    let report = ProductionReport([a,b,c,d])
    let pending = report.filtered(status:"待结清",currency:"CNY")
    precondition(Set(pending.rows.map(\.id)) == Set([a.id,d.id]))
    precondition(pending.missing==1 && pending.totals==["CNY":Decimal(123)/10])
    precondition(report.filtered(status:"未填金额",currency:"").rows == [d])
    precondition(report.filtered(status:"已报销",currency:"USD").rows.isEmpty)
    let single=report.filtered(status:"无需报销",currency:"USD")
    precondition(single.rows==[c] && String(decoding:single.csv,as:UTF8.self).components(separatedBy:"\r\n").count==2)
    precondition(report.filtered(status:"",currency:"").rows==report.rows)
    precondition(report.totals == ["CNY":Decimal(124)/10,"USD":120])
    precondition(report.pending == ["CNY":Decimal(123)/10] && report.missing == 1)
    precondition(report.hours.minutes == AirTotals([a,b,c,d]).minutes)
    precondition(ProductionReport.amount("12,30") == Decimal(123)/10)
    for invalid in ["-1","1.123","1,234.56","1e3",""] {
      precondition(ProductionReport.amount(invalid) == nil)
    }
    let csv=String(decoding:report.csv,as:UTF8.self)
    precondition(!csv.contains("PRIVATE_") && csv.contains("'=项目,A"))
    let restored = try JSONDecoder().decode(Flight.self,from:JSONEncoder().encode(a))
    precondition(restored.production == a.production && restored.fareText == "12.30")
    let clear = restored.assigning("")
    precondition(clear.production.isEmpty && clear.fareText.isEmpty && clear.starred)
    precondition(clear.trip == "旅行分组" && clear.purpose == "拍摄" && clear.claimState == "待整理")
    precondition(ProductionReport([]).totals.isEmpty)
    print("OK: 0.31 projects, separate currencies, pending fares, CSV redaction and archive round trip")
  }
  @MainActor static func main() throws {
    try check031()
    var count032=0
    for (width,height) in [(320,548),(375,734),(390,763),(393,759),(402,778),(414,814),(428,845),(430,839),(440,860),(680,315),(730,354),(840,404)] {
      let size=CGSize(width:width-24,height:height-12)
      let bounds=CGRect(origin:.zero,size:size)
      precondition(!PhoneLayout.prefersOriginal(phone:true,hinge:false,side:false,division:false,viewport:size))
      for flag in 0..<4 {
        precondition(PhoneLayout.prefersOriginal(phone:flag != 0,hinge:flag==1,side:flag==2,division:flag==3,viewport:size))
      }
      for focus in [false,true] {
        for drag in stride(from:-500,through:500,by:10) {
          let p=PhoneLayout(size,focus:focus,translation:CGFloat(drag))
          precondition([p.earth,p.wallet,p.dock].allSatisfy{bounds.contains($0)})
          precondition(!p.earth.intersects(p.wallet) && !p.dock.intersects(p.wallet) && !p.dock.intersects(p.earth))
          precondition(p.dock.height>=44 && p.wallet.height>=200 && p.earth.height>=180)
          if width<height {precondition(p.earth.maxY==p.wallet.minY)}
          else {precondition(p.earth.maxX<p.wallet.minX)}
          count032+=1
        }
      }
    }
    precondition(PhoneLayout.prefersOriginal(phone:true,hinge:false,side:false,division:false,viewport:CGSize(width:622,height:868)))
    print("OK: 0.32 phone layouts",count032,"Duo routing, project filters and scoped CSV")
    let rows030 = Flight.samples
    for k in Atlas.gaKeys {
      precondition(Atlas.identify(k)?.code == k && Port.all[k]?.zone != nil,k)
    }
    precondition(Atlas.identify("法库财湖通用机场")?.code == "ZYFK")
    precondition(DirectoryItem.find("法库财湖通用机场",in:DirectoryItem.ports).first?.code=="ZYFK")
    for (a,b) in Atlas.gaAliases {precondition(Atlas.identify(a)?.code == b)}
    let first030=rows030[0]
    for key in ["","mail","matrix","compact","route"] {
      let test030=first030.revised(["star029":"1","layout028":key])
      let round=try JSONDecoder().decode(Flight.self,from:JSONEncoder().encode(test030))
      precondition(round.starred && round.id==first030.id && round.boarding?["layout028"]==(key.isEmpty ? nil:key))
      let img=ImageRenderer(content:Ticket(f:round).frame(width:840,height:318)).cgImage!
      precondition(img.width==840 && img.height==318)
    }
    let year030=String(first030.day.prefix(4))
    let story=StoryData(rows030,year:year030)
    if let _ = MemoryBook(StoryData([], year: "")) { preconditionFailure("Empty year") }
    let memoir = MemoryBook(story)!
    precondition(memoir.months.reduce(0,+) == story.rows.count)
    precondition(memoir.ports.map(\.count).reduce(0,+) == story.rows.count * 2)
    precondition(memoir.far.distance == story.rows.map(\.distance).max())
    precondition(Chapter.at(3.99) == .first && Chapter.at(4) == .calendar && Chapter.at(28) == .poster)
    let duplicate = MemoryBook(StoryData([first030,first030], year: ""))!
    precondition(duplicate.routes.count == 1 && duplicate.data.rows.count == 2)
    for part in Chapter.allCases {
      let frame = ImageRenderer(content: MemoryFrame(book: memoir, chapter: part))
      frame.scale = 3
      guard let image = frame.cgImage else { preconditionFailure("Missing frame") }
      precondition(image.width == 1080 && image.height == 1920)
    }
    precondition(!story.rows.isEmpty && story.rows.allSatisfy{$0.day.hasPrefix(year030)})
    precondition(story.km==story.rows.map(\.distance).reduce(0,+))
    precondition(StoryData([],year:"").rows.isEmpty)
    for m in CollectionData(rows030).medals where m.earned{
      let relevant=m.relevant(rows030).sorted{$0.day<$1.day}
      let date=m.milestone(relevant)!
      precondition(CollectionData(relevant.filter{$0.day<=date}).medals.first{$0.id==m.id}!.earned,m.id)
      precondition(!CollectionData(relevant.filter{$0.day<date}).medals.first{$0.id==m.id}!.earned,m.id)
    }
    for report in [true,false]{
      let output=ImageRenderer(content:StoryFrame(data:story,flight:first030,progress:0.55,report:report))
      output.scale=report ? 3:2
      precondition(output.cgImage?.height==(report ? 1920:1280))
    }
    print("OK: 0.28–0.30 GA lookup, templates, favorite persistence, milestones, year filtering, poster & movie frame")
    try check027()
    try check026()
    try checkClubs()
    try check025()
    checkAtlas()
    try checkSpaces()
    try checkConnections()
    let full = Flight.samples
    let added17 = Flight.regional017
    precondition(added17.count == 9 && Flight.missingExamples(added17, in: full).isEmpty)
    precondition(FleetType("B350").model == "King Air 350" && FleetType("350").model == "A350")
    precondition(
      added17.prefix(6).map(\.registration) == ["B-10HF", "", "B-10KN", "B-10DZ", "B-3831", ""])
    precondition(Flight.missingExamples(added17, in: Flight.legacy017).isEmpty)
    var priorGA = Flight.legacy017[2]
    priorGA.registration = "B-TEST"
    priorGA.boarding?["departure"] = "09:44"
    let migrated = Flight.upgradedGA(priorGA)
    precondition(
      migrated.id == priorGA.id && migrated.number == "T21035" && migrated.registration == "B-TEST"
        && migrated.boarding?["departure"] == "09:44")
    priorGA.sample = false
    precondition(Flight.upgradedGA(priorGA) == priorGA)
    let ping = added17[4]
    precondition(
      ping.from.code == "A61" && ping.from.mapName == "哈尔滨 平房"
        && Port.zones["A61"] == "Asia/Shanghai")
    precondition(TicketHints(text: "A61 LDS").ports == ["A61", "LDS"])
    var pingLegacy = ping
    pingLegacy.from.code = "平房"
    precondition(pingLegacy.normalizedPorts() == ping)
    pingLegacy.to.code = "平房"
    precondition(pingLegacy.normalizedPorts().to.code == "A61")
    let extra020 = Flight.routes020
    let codes020 = Set(extra020.map(\.airlineCode))
    precondition(
      codes020.count == 10 && codes020.isDisjoint(with: Flight.priorSamples.map(\.airlineCode)))
    precondition(AirTotals(Flight.priorSamples).minutes == 16820)
    precondition(Flight.missingExamples(extra020, in: full).isEmpty)
    precondition(FleetType("CRJ705").maker == "庞巴迪" && FleetType("E175").maker == "巴西航空工业")
    let historical = Flight.routes021
    precondition(historical.count == 10 && Flight.missingExamples(historical, in: full).isEmpty)
    precondition(historical.filter { $0.radarPlayback != nil }.count == 9)
    precondition(FleetType("An-148").maker == "安东诺夫" && FleetType("328JET").maker == "费尔柴尔德·多尼尔")
    precondition(
      FleetType("Dash 8-200").model == "Dash 8" && FleetType("Saab 2000").maker == "萨博"
        && FleetType("Fokker 70").maker == "福克")
    let ticket021 = PaperStock(f: historical[0], privateFields: false)
    precondition(ticket021.chineseRoute && ticket021.airport(Port.all["HGH"]!) == "杭州萧山")
    var abroad = historical[0]
    abroad.from = Port.all["JFK"]!
    abroad.to = Port.all["LHR"]!
    let ticketIntl = PaperStock(f: abroad, privateFields: false)
    for p in Port.legacy.values {
      precondition(ticketIntl.airport(p).utf8.allSatisfy { $0 < 128 }, p.code)
    }
    var oldKX = added17[5]
    oldKX.from.code = "敖镇"
    oldKX.airline = "江西快线通勤航空"
    precondition(
      oldKX.normalizedPorts() == added17[5] && TicketHints(text: "A41 DSN").ports == ["A41", "DSN"])
    for row in full.prefix(94) {
      precondition(row.withTestLog() == row)
      for key in [
        "PAX", "CREW", "TAKEOFF", "LANDING", "OFF BLOCK", "ON BLOCK", "TRIP FUEL", "VR", "FL",
      ] {
        precondition(!(row.log.values[key] ?? "").isEmpty, row.number + key)
      }
    }
    var real = Flight.priorSamples[1]
    real.sample = false
    precondition(real.withTestLog() == real)
    for (before, after) in zip(Flight.priorSamples, full) {
      for (key, v) in before.log.values where !v.isEmpty {
        precondition(after.log.values[key] == v, key)
      }
    }
    for i in Stationery.themes.indices {
      let caption = Scrap(
        kind: .lettering, value: "Flying home 回家", angle: Scrap.wrapped(382), fontIndex: i % 5,
        textColor: "CC0055", bold: true, italic: true, underline: true, strike: true)
      let journal = Journey(layers: [caption], theme: i)
      let copy = try JSONDecoder().decode(Journey.self, from: JSONEncoder().encode(journal))
      precondition(copy.preparedForEditing() == journal && caption.angle == 22)
      let card = ImageRenderer(content: Postcard(flight: extra020[0], journal: copy, pictures: [:]))
        .cgImage!
      precondition(card.width == 360 && card.height == 450)
    }
    let idx = full.map(FlightSearch.init)
    func find(_ q: String) -> [Flight] { FlightSearch.results(idx, q) }
    precondition(find("A61").first?.id == ping.id && find("平房").first?.id == ping.id)
    precondition(find("海航 公务舱").first?.number == "HU7181")
    precondition(find("HAK 商务舱").first?.number == "HU7181")
    precondition(find("通航 大棕熊").count == 2 && find("运-12").first?.number == "L81101")
    precondition(find("上海浦东 350").contains { $0.number == "MU523" })
    precondition(find("9v-sna").first?.number == "SQ12" && find("不存在的航空").isEmpty)
    precondition(find("通航").count == 6 && find("B350").count == 2)
    precondition(find("空客350").first?.aircraft.hasPrefix("A350") == true)
    precondition(find("海航 经济舱").first?.number == "HU7320")
    precondition(PaperStock(f: Flight.islandRoutes[0], privateFields: false).goldHU)
    precondition(PaperStock(f: added17[6], privateFields: false).stock == "red")
    precondition(PaperStock(f: added17[7], privateFields: false).stock == "gold")
    let demo = Archive(demo: true)
    var linked = WalletState()
    let target = added17[0]
    demo.locate(target)
    linked.reveal(demo.current!.id)
    linked.toggle(target.id)
    demo.locate(target)
    precondition(demo.revealRequest == 2 && linked.expanded == nil)
    linked.reveal(demo.current!.id)
    precondition(linked.canOpen(target.id))
    print("OK: map to wallet, repeated route, offline keyword search, cabin styles")
    let added = Flight.newRoutes
    precondition(
      added.count == 10 && added.allSatisfy { !$0.registration.isEmpty && $0.radarPlayback != nil })
    precondition(Flight.missingExamples(added, in: full).isEmpty)
    var changed = Flight.baseline.first { $0.number == "MU523" }!
    precondition(Flight.revised(changed).registration == "B-329E")
    changed.seat = "99X"
    precondition(Flight.revised(changed) == changed)
    precondition(full.first { $0.number == "AD4102" }?.airline == "巴西蔚蓝航空")
    precondition(Panels.topTools(CGSize(width: 622, height: 868), side: false))
    precondition(!Panels.topTools(CGSize(width: 390, height: 866), side: false))
    precondition(!Panels.topTools(CGSize(width: 868, height: 622), side: true))
    precondition(PaperStock(f: added[4], privateFields: false).stock == "gold")
    for width in [223, 287, 355] {
      let card = DeckCard(f: added[0], pitch: 52, paper: 85).frame(width: CGFloat(width))
      precondition(ImageRenderer(content: card).cgImage?.width == width)
    }
    let all = Array(full.prefix(35))
    let tracked = Flight.trackedSamples
    let mins = tracked.map { AirTime.calculate($0, log: $0.log).minutes ?? -1 }
    precondition(
      mins == [174, 215, 447, 335, 167, 339, 620, 67, 39, 441, 293, 47, 774, 128, 74],
      String(describing: mins))
    precondition(Set(tracked.map(\.airlineCode)).count == 15)
    precondition(
      tracked.allSatisfy {
        $0.radarPlayback != nil && $0.radarFlight != nil
          && Flight.radarAircraft($0.registration) != nil
      })
    precondition(full.filter { !$0.registration.isEmpty }.count == 60)
    precondition(
      Flight.missingExamples(tracked, in: full).isEmpty
        && Flight.missingExamples(tracked, in: Array(full.prefix(45))).count == 15)
    precondition(Flight.radarAircraft("../bad") == nil && all[0].radarPlayback == nil)
    let csv = ImportBatch(
      text:
        "date,flight,from,to,airline,aircraft,seat,registration\n2026-12-01,AF1123,MUC,CDG,法国航空,A220-300,5A,f-hpnc",
      existing: [])
    precondition(csv.records.first?.registration == "F-HPNC")
    precondition(LogParser.parse("REG: N984TW")["REG"] == "N984TW")
    let cx = Traveller(data: ["tier": "钻石卡", "member": "123456789"], code: "CX")
    precondition(
      cx.badge == "oneworld Emerald" && cx.priority
        && cx.passLine(full: false) == "CX  ••••6789  OWE")
    precondition(Traveller(data: ["tier": "银卡"], code: "CX").badge == "oneworld Ruby")
    precondition(Traveller(data: ["tier": "金卡", "priority": "no"], code: "CX").badge.isEmpty)
    precondition(Traveller(data: ["tier": "钻石卡", "level": "none"], code: "CX").badge.isEmpty)
    precondition(Traveller(data: ["tier": "金卡"], code: "CA").printedCode == "CA*G")
    precondition(Traveller(data: ["tier": "金卡", "program": "东方万里行"], code: "CX").badge.isEmpty)
    precondition(Traveller(data: ["cabin": "公务舱"], code: "AF").badge == "SKY PRIORITY")
    precondition(Traveller(data: ["cabin": "头等舱"], code: "EK").badge == "FIRST PRIORITY")
    precondition(
      ["B767", "B717", "B747", "B737"].sorted(by: FleetType.ascending) == [
        "B717", "B737", "B747", "B767",
      ])
    var card = all[0]
    card.boarding = cx.data
    for visible in [true, false] {
      let renderer = ImageRenderer(
        content: Ticket(f: card, privateFields: visible).frame(width: 840, height: 318).background(
          .white))
      renderer.scale = 3
      let image = renderer.cgImage!
      precondition(image.width == 2520 && image.height == 954)
    }
    var auto = tracked[0]
    auto.registration = ""
    auto.fillKnownRegistration()
    precondition(auto.registration == "F-ONEA")
    auto.registration = "CUSTOM"
    auto.fillKnownRegistration()
    precondition(auto.registration == "CUSTOM")
    auto.registration = ""
    auto.aircraft = "A320-200"
    auto.fillKnownRegistration()
    precondition(auto.registration.isEmpty)
    auto.day = "2025-01-01"
    auto.aircraft = ""
    auto.fillKnownRegistration()
    precondition(auto.registration.isEmpty && auto.radarPlayback == nil)
    let c = Flight.classics
    let b = Breakdown(full)
    print(
      "Classic", c.map { AirTime.calculate($0, log: $0.log).minutes ?? -1 }, b.makers, b.alliances)
    precondition(full.count == 104 && c.count == 10 && c.allSatisfy { $0.sample })
    precondition(
      Flight.missingExamples(c, in: all).count == 10 && Flight.missingExamples(c, in: full).isEmpty)
    precondition(
      AirTotals(full).valid == 102 && AirTotals(full).minutes == 24853
        && AirTotals(full.filter { !$0.sample }).minutes == 0)
    precondition(
      b.details["MD-80"]?["MD-83"] == 1 && b.total("麦道") == 2 && b.total("皮拉图斯") == 2
        && b.total("图波列夫") == 1)
    precondition(
      b.details["B717"]?["B717-200"] == 2 && FleetType("麦道80").model == "MD-80"
        && FleetType("Pilatus PC-12").model == "PC-12")
    precondition(b.details["Tu-204"]?["Tu-204-300"] == 1)
    precondition(
      full.allSatisfy {
        ProofImages.carriers[$0.airlineCode] != nil
      })
    print("104 samples, 102 timed", AirTotals(full).minutes)
    precondition(
      Port.legacy.keys.allSatisfy { Port.airportNames[$0] != nil }
        && Port.all.values.allSatisfy { !$0.airportName.isEmpty })
    for (key, expected) in [
      "HGH": "杭州萧山", "PEK": "北京首都", "PKX": "北京大兴", "BKK": "曼谷素万纳普", "DMK": "曼谷廊曼", "NRT": "东京成田",
      "HND": "东京羽田",
    ] {
      precondition(Port.all[key]?.airportName == expected)
    }
    precondition(Port(code: "ZZZ", city: "测试", lat: 0, lon: 0).airportName == "测试 ZZZ")
    precondition(Port.all["HGH"]!.mapName + "T4" == "杭州 萧山T4")
    precondition(Port.all["BKK"]!.mapName == "曼谷 素万纳普")
    precondition(Port.all["NRT"]!.mapName == "东京 成田")
    var old = Logbook(values: ["TAKEOFF": "23:51", "LANDING": "04:05"])
    precondition(
      old.basis == "原表时区" && old.displayTime(.arrival) == "—"
        && old.displayTime(.landing) == "04:05")
    old.setTime(.arrival, text: "0425", offset: 1, basis: "机场当地时间")
    precondition(old.displayTime(.arrival) == "04:25 次日" && old.values["LANDING"] == "04:05")
    old.setTime(.takeoff, text: "25:30", offset: 1, basis: "UTC")
    precondition(old.displayTime(.takeoff) == "23:51")
    let savedTimes = try JSONDecoder().decode(Logbook.self, from: JSONEncoder().encode(old))
    precondition(savedTimes == old)
    var fresh = Logbook()
    fresh.setTime(.arrival, text: "0：00", offset: -1, basis: "UTC")
    precondition(fresh.displayTime(.arrival) == "00:00 前一天")
    fresh.setTime(.arrival, text: "", offset: 0, basis: "UTC")
    precondition(!fresh.exists && fresh.values.isEmpty)
    precondition(LogMoment.parse("24:00") == nil && LogMoment.parse("12:60") == nil)
    let recognized = LogParser.parse("OFF BLOCK 2150\nTAKE OFF: 22:05\n实际降落：03:00\n实际到达时间 0317")
    precondition(
      recognized == [
        "OFF BLOCK": "21:50", "TAKEOFF": "22:05", "LANDING": "03:00", "ON BLOCK": "03:17",
      ])
    precondition(
      LogParser.parse("计划起飞 09:30\nTAKEOFF 25:15\nON BLOCK 09:61\nLANDING FUEL 1320").isEmpty)
    for width in [230, 320, 350, 410] {
      for f in all {
        let caption = ImageRenderer(
          content: RouteCaption(f: f).frame(width: CGFloat(width), height: 34)
        ).cgImage
        precondition(caption?.width == width)
      }
      let card = ImageRenderer(
        content: FlightTimes(f: all[0], log: old, edit: { _ in }).frame(width: CGFloat(width))
      ).cgImage
      precondition(card?.width == width)
    }
    print("OK: \(Port.all.count) airports, 140 route captions, actual times, midnight and old logs")

    for size in [
      CGSize(width: 320, height: 550), CGSize(width: 390, height: 770),
      CGSize(width: 870, height: 620), CGSize(width: 770, height: 356),
    ] {
      for f in all {
        let launch = LaunchPath(size: size, t: 0, flightRecord: f)
        precondition(launch.point(0) == launch.origin && launch.point(1) == launch.destination)
        precondition(CGRect(origin: .zero, size: size).contains(launch.destination))
        for frame in 0...80 {
          let p = LaunchPath(size: size, t: Double(frame) / 60, flightRecord: f)
          let position = p.point(p.flight)
          precondition(position.x.isFinite && position.y.isFinite && (0...1).contains(p.flight))
        }
      }
    }
    precondition(Insignia.names.count == 23 && Insignia.names["其他"] == nil)
    print("OK: launch path at 6480 sample times, 23 statistics marks")
    precondition(all.count == 35 && Flight.regional.count == 10)
    precondition(
      Flight.missingRegional(in: all).isEmpty
        && Flight.missingRegional(in: Array(all.prefix(10))).count == 10)
    let missing = Port.all.values.filter { $0.zone == nil }.map {
      $0.code + "=" + (Port.zones[$0.code] ?? "nil")
    }
    precondition(missing.isEmpty, missing.joined(separator: ","))
    print(
      "Atlas counts", Port.all.count, CarrierIndex.names.count, Atlas.planes.count,
      Atlas.former.count)
    let durations = Flight.regional.compactMap { AirTime.calculate($0, log: $0.log).minutes }
    print("Regional minutes", durations)
    precondition(durations == [51, 113, 48, 75, 108, 95, 63, 65, 25, 20])
    let world = Flight.worldwide
    precondition(world.count == 15 && world.allSatisfy { $0.sample })
    precondition(
      Flight.missingExamples(world, in: all).isEmpty
        && Flight.missingExamples(world, in: Array(all.prefix(20))).count == 15)
    let times = world.map { AirTime.calculate($0, log: $0.log).minutes ?? -1 }
    precondition(AirTotals(all).minutes == 6885 && AirTotals(all).valid == 35)
    precondition(AirTotals(world).minutes == 1972 && Set(world.map(\.airlineCode)).count == 15)
    print("OK: 35 samples, 35 timed")
    precondition(
      times == [35, 104, 71, 83, 48, 51, 122, 36, 216, 62, 134, 686, 168, 54, 102],
      String(describing: times))
    let summary = AirTotals(Array(all.prefix(20)))
    precondition(
      summary.valid == 20 && summary.minutes == 4913
        && AirTotals(all.filter { !$0.sample }).minutes == 0)
    func duration(
      _ from: String, _ to: String, _ day: String, _ t: String, _ l: String, _ shift: Int = 0,
      _ basis: String = "机场当地时间"
    ) -> Int? {
      var f = all[0]
      f.from = Port.all[from]!
      f.to = Port.all[to]!
      f.day = day
      let log = Logbook(values: [
        "TAKEOFF": t, "LANDING": l, "CLOCK BASIS": basis, "LANDING DAY": String(shift),
      ])
      return AirTime.calculate(f, log: log).minutes
    }
    precondition(duration("HKG", "SYD", "2026-12-06", "19:12", "06:25", 1) == 493)
    precondition(duration("HKG", "SYD", "2026-06-06", "19:12", "06:25", 1) == 553)
    precondition(duration("BKK", "KTM", "2026-03-12", "08:00", "09:45") == 180)
    precondition(duration("NRT", "SFO", "2026-01-15", "00:15", "16:15", -1) == 540)
    precondition(duration("SFO", "NRT", "2026-01-15", "12:00", "16:00", 1) == 660)
    precondition(duration("SHA", "NRT", "2026-01-15", "00:01", "03:01", 0, "UTC") == 180)
    precondition(duration("SHA", "NRT", "2026-01-15", "00:01", "03:01", 0, "原表时区") == nil)
    precondition(duration("JFK", "LAX", "2026-03-08", "02:15", "08:05") == nil)
    precondition(duration("JFK", "LAX", "2026-11-01", "01:30", "08:05") == nil)
    precondition(duration("PEK", "SHA", "2026-02-30", "01:30", "08:05") == nil)
    precondition(duration("PEK", "SHA", "2026-02-28", "22:30", "00:05") == nil)
    precondition(
      AirTime.calculate(
        all[0],
        log: Logbook(values: ["TAKEOFF": "18:20", "ON BLOCK": "23:30", "CLOCK BASIS": "UTC"])
      ).minutes == nil)
    for size in [
      CGSize(width: 390, height: 844), CGSize(width: 840, height: 380),
      CGSize(width: 880, height: 644),
    ] {
      for side in [0.0, 48, 74] {
        let inset = EdgeInsets(top: 54, leading: 0, bottom: 34, trailing: side)
        let intro = IntroBounds(size: size, insets: inset)
        let path = LaunchPath(size: intro.safe, t: 0)
        precondition(intro.safe.width + side == size.width && intro.safe.height + 88 == size.height)
        precondition(path.origin.y + 27 <= intro.safe.height)
        let view = Intro(flights: all, phase: 1, insets: inset, start: {}).frame(
          width: size.width, height: size.height)
        precondition(ImageRenderer(content: view).cgImage?.width == Int(size.width))
      }
    }
    print("OK: 20 timed samples; DST, UTC, date line, 9 intro renders")
    let combined = Breakdown(all)
    print(combined.makers, combined.alliances)
    precondition(combined.makers == ["空客", "波音", "中国商飞", "巴西航空工业", "ATR", "苏霍伊", "塞斯纳", "庞巴迪"])
    precondition(combined.total("塞斯纳") == 1 && combined.total("庞巴迪") == 2)
    precondition(combined.alliances == [.star: 10, .sky: 3, .one: 4, .independent: 18])
    for name in ["C208B", "塞斯纳208B", "Cessna 208B Grand Caravan", "C208B Grand Caravan"] {
      precondition(FleetType(name).subtype == "C208B Grand Caravan")
    }
    precondition(FleetType("巴航工业 E195").maker == "巴西航空工业")
    let totals = Breakdown(Array(all.prefix(20)))
    precondition(
      totals.total("巴西航空工业") == 3 && totals.total("中国商飞") == 3 && totals.total("苏霍伊") == 1
        && totals.total("ATR") == 3)
    precondition(
      ["FFJ100", "Sukhoi Superjet 100", "SSJ-100", "SU95"].allSatisfy {
        FleetType($0).model == "SSJ100"
      })
    precondition(FleetType("Embraer E195-E2").subtype == "E195-E2")

    precondition(totals.alliances == [.star: 5, .sky: 2, .one: 2, .independent: 11])
    precondition(totals.total("空客") == 5 && totals.total("波音") == 5)
    precondition(totals.fleet["波音"]?["B777"] == 4 && totals.fleet["空客"]?["A350"] == 2)
    for (raw, series) in [
      "A350-1000": "A350", "A359": "A350", "350": "A350", "Airbus A320neo": "A320", "320": "A320",
      "A20N": "A320", "B738": "B737", "737 MAX 8": "B737", "7M8": "B737", "波音 787-9": "B787",
      "B78X": "B787", "Embraer 190": "E190", "E195-E2": "E195", "ARJ21-700": "C909",
      "ATR 72-600": "ATR 72", "": "未记录机型", "X100": "X100",
    ] {
      precondition(FleetType(raw).model == series, raw)
    }
    precondition(totals.details["B777"] == ["B777-200LR": 1, "B777-300ER": 3])
    precondition(totals.details["A320"] == ["子型号未注明": 1])
    for (key, expected) in [
      "波音777-200": "B777-200", "777-300": "B777-300", "B777-200ER": "B777-200ER",
      "77L": "B777-200LR", "B77W": "B777-300ER", "A350-1000": "A350-1000", "359": "A350-900",
      "A35K": "A350-1000", "空客 A320-200": "A320-200", "32N": "A320neo", "A20N": "A320neo",
      "A320NEO": "A320neo", "A332": "A330-200", "A320": "子型号未注明", "B777": "子型号未注明",
      "B737": "子型号未注明", "B737 MAX 8": "B737 MAX 8", "7M8": "B737 MAX 8", "B788": "B787-8",
      "B789": "B787-9", "E195-E2": "E195-E2",
    ] {
      precondition(FleetType(key).subtype == expected, key)
    }
    for row in FleetType.catalogue {
      for token in row.dropFirst() {
        let entry = FleetType(token)
        precondition(
          entry.model.uppercased().replacingOccurrences(of: "-", with: "")
            == ([
              "KINGAIR350": "KING AIR 350", "KODIAK100": "KODIAK 100", "SF34": "SAAB 340",
              "F100": "FOKKER 100", "F70": "FOKKER 70", "J328": "328JET", "SB20": "SAAB 2000",
              "DHC8": "DASH 8",
            ][row[0]]
              ?? row[0].replacingOccurrences(of: "ATR", with: "ATR ")),
          token)
        precondition(entry.subtype == row[1].replacingOccurrences(of: "_", with: " "), token)
      }
    }
    for family in totals.details.keys {
      precondition(
        totals.details[family]!.values.reduce(0, +)
          == totals.fleet.values.compactMap { $0[family] }.reduce(0, +))
    }
    print("OK: \(FleetType.catalogue.count) variants and \(FleetType.variants.count) input forms")
    func transparentCorners<V: View>(_ view: V) -> Bool {
      let renderer = ImageRenderer(content: view)
      guard let image = renderer.cgImage else { return false }
      let rep = NSBitmapImageRep(cgImage: image)
      let corners = [
        (0, 0), (0, image.height - 1), (image.width - 1, 0), (image.width - 1, image.height - 1),
      ]
      return corners.allSatisfy { (rep.colorAt(x: $0.0, y: $0.1)?.alphaComponent ?? 1) < 0.01 }
    }
    let quest = ImageRenderer(content: Insignia(name: "奎斯特"))
    quest.scale = 3
    let bitmap = NSBitmapImageRep(cgImage: quest.cgImage!)
    let w = bitmap.pixelsWide
    let h = bitmap.pixelsHigh
    var occupied = 0
    for y in 0..<h {
      for x in 0..<w {
        if bitmap.colorAt(x: x, y: y)!.alphaComponent > 0.4 { occupied += 1 }
      }
    }
    let ratio = Double(occupied) / Double(w * h)
    print("Quest coverage", ratio)
    precondition(ratio > 0.05 && ratio < 0.34)
    for code in LogoSource.codes {
      for dark in [true, false] {
        precondition(
          transparentCorners(CarrierMark(code: code, reversed: dark).frame(width: 148, height: 42)),
          code)
      }
    }
    for key in Insignia.names.keys { precondition(transparentCorners(Insignia(name: key)), key) }
    print("OK: transparent logo corners in 559 renders")
    let marks = LogoSource.codes
    let bundled = LogoSource.read(URL(fileURLWithPath: "Flylo/BrandPack.json"))
    precondition(Port.legacy.values.allSatisfy { $0.mapName.contains(" ") })
    for id in LogoSource.regional {
      let original = try Data(contentsOf: URL(fileURLWithPath: "Flylo/Brand-" + id + ".png"))
      precondition(bundled[id] == original)
    }
    precondition(Set(bundled.keys) == Set(marks))
    let symbols = try JSONDecoder().decode(
      [String: Data].self, from: Data(contentsOf: URL(fileURLWithPath: "Flylo/AllianceMarks.json")))
    precondition(
      Set(symbols.keys) == Set(Insignia.names.values).union(["FTP"])
        && symbols.values.allSatisfy(LogoSource.verified))
    precondition(all.allSatisfy { ProofImages.carriers[$0.airlineCode] != nil })
    print("Offline images:", bundled.count, symbols.count)
    var wallet = WalletState()
    precondition(wallet.expanded == nil)
    for f in full {
      precondition(!wallet.canOpen(f.id))
      wallet.toggle(f.id)
      precondition(wallet.canOpen(f.id))
      precondition(full.filter { wallet.canOpen($0.id) }.count == 1)
    }
    wallet.toggle(full.last!.id)
    precondition(wallet.expanded == nil)
    let extraRoutes = Flight.islandRoutes
    precondition(
      extraRoutes.count == 5
        && extraRoutes.allSatisfy { $0.radarPlayback != nil && !$0.registration.isEmpty })
    precondition(Flight.missingExamples(extraRoutes, in: full).isEmpty)
    precondition(Flight.missingExamples(extraRoutes, in: Array(full.prefix(70))).count == 5)
    precondition(PaperStock(f: extraRoutes[0], privateFields: false).hainanPort)
    precondition(extraRoutes[0].traveller.cabinMark == "BUSINESS")
    precondition(Port.all["LAX"]!.detailName("B") == "洛杉矶国际 B · LAX")
    precondition(Port.all["PVG"]!.detailName("2") == "上海浦东 T2 · PVG")
    precondition(Port.all["PVG"]!.detailName("") == "上海浦东 · PVG")
    let custom = Traveller(
      data: ["program": "Wings", "tier": "Black", "member": "0001"], code: "HU")
    precondition(
      custom.program == "Wings" && custom.tier == "Black" && custom.number == "0001"
        && custom.automatic.isEmpty)
    precondition(
      extraRoutes.dropFirst().map { FleetType($0.aircraft).maker }
        == ["布里顿·诺曼", "加拿大德哈维兰", "萨博", "福克"])
    precondition(
      marks.count == Set(marks).count && marks.count >= 200
        && ["MU", "SQ", "CA", "CZ", "3U", "NH", "CX", "EK", "BA", "AA", "LH", "QR", "LA"].allSatisfy
        { marks.contains($0) })
    precondition(
      !LogoSource.valid("A/") && !LogoSource.valid("MU5")
        && !LogoSource.verified(Data("not an image".utf8)))
    let icon = try Data(
      contentsOf: URL(fileURLWithPath: "Flylo/Assets.xcassets/FlyloMark.imageset/Mark.png"))
    precondition(LogoSource.verified(icon))
    let scratch = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: scratch) }
    try LogoSource.write(["MU": icon, "SQ": Data(), "..": icon], to: scratch)
    precondition(LogoSource.read(scratch) == ["MU": icon])
    print("OK: logo storage, malformed responses and \(marks.count) unique airline codes")
    let gold = Traveller(
      data: ["tier": "金卡", "member": "0012345678", "terminal": "1", "arrivalTerminal": "T2"],
      code: "MU")
    precondition(
      gold.level == "SkyTeam Elite Plus" && gold.priority && gold.departure == "T1"
        && gold.arrival == "T2")
    precondition(
      gold.memberLine(full: true).contains("0012345678")
        && !gold.memberLine(full: false).contains("001234"))
    precondition(Traveller(data: ["tier": "银卡"], code: "MU").level == "SkyTeam Elite")
    precondition(!Traveller(data: ["tier": "银卡"], code: "MU").priority)
    precondition(!Traveller(data: ["tier": "金卡", "priority": "no"], code: "MU").priority)
    precondition(Traveller(data: ["tier": "白金卡"], code: "MU").priority)
    precondition(
      Traveller(data: ["level": "oneworld Emerald"], code: "CX").level == "oneworld Emerald")
    precondition(
      Traveller(data: ["level": "Star Alliance Gold"], code: "SQ").level == "Star Alliance Gold")
    precondition(Traveller(data: ["tier": "金卡"], code: "SQ").level == "Star Alliance Gold")
    let sampleTicket = TicketHints(text: "MU523 PVG T1 → NRT T2")
    precondition(sampleTicket.departureTerminal == "T1" && sampleTicket.arrivalTerminal == "T2")
    let labelTicket = TicketHints(text: "出发航站楼：2A\n到达航站楼 T3")
    precondition(labelTicket.departureTerminal == "T2A" && labelTicket.arrivalTerminal == "T3")
    let extra = ImportBatch(
      text:
        "date,flight,from,to,airline,aircraft,seat,departure_terminal,arrival_terminal\n2025-11-08,MU523,PVG,NRT,China Eastern,A330,32A,1,T2",
      existing: [])
    precondition(
      extra.records.first?.traveller.arrival == "T2"
        && extra.records.first?.traveller.departure == "T1")
    for width in [223, 260, 315, 390] {
      for f in extraRoutes {
        let header = DeckCard(f: f, pitch: 54, paper: 0).frame(width: CGFloat(width))
        precondition(ImageRenderer(content: header).cgImage?.height == 54)
      }
    }
    precondition(ImageRenderer(content: FlyloTitle()).cgImage!.width > 75)
    print(
      "OK: collapsed stack, exclusive expansion, airport and terminal, custom program, new makers")
    precondition(Projection.land.count > 4000)
    var n = 0
    for w in stride(from: 280, through: 1150, by: 10) {
      for h in stride(from: 380, through: 940, by: 20) {
        let size = CGSize(width: w, height: h)
        let p = Panels(size)
        let bounds = CGRect(origin: .zero, size: size)
        precondition(bounds.contains(p.earth) && bounds.contains(p.wallet))
        precondition(!p.earth.intersects(p.wallet))
        precondition(p.earth.width >= 200 && p.wallet.width >= 223)
        n += 1
      }
    }
    let leftRight = Panels(
      CGSize(width: 867, height: 620), division: CGRect(x: 463, y: 0, width: 6, height: 620))
    precondition(leftRight.earth.maxX < 463 && leftRight.wallet.minX > 469)
    let topBottom = Panels(
      CGSize(width: 600, height: 840), division: CGRect(x: 0, y: 419, width: 600, height: 4))
    precondition(topBottom.earth.maxY < 419 && topBottom.wallet.minY > 423)
    print("Layout:", n, "window sizes and two hinge axes")
    for flight in all {
      let c = flight.focus
      let p = Projection(CGSize(width: 392, height: 393), c.x, c.y, 1)
      let pts = p.route(flight)
      precondition(pts.compactMap { $0 }.count == 65)
      precondition(p.nearest(pts[32]!, all)?.id == flight.id)
      precondition(flight.distance > 0 && flight.distance < 20100)
    }
    let bytes = try JSONEncoder().encode(full)
    let decoded = try JSONDecoder().decode([Flight].self, from: bytes)
    precondition(decoded == full)
    var legacy = try JSONSerialization.jsonObject(with: bytes) as! [[String: Any]]
    for idx in legacy.indices {
      legacy[idx]["boarding"] = nil
      var old = legacy[idx]["log"] as! [String: Any]
      old["memory"] = nil
      legacy[idx]["log"] = old
    }
    let v2 = try JSONDecoder().decode(
      [Flight].self, from: JSONSerialization.data(withJSONObject: legacy))
    precondition(v2[0].log.memory == nil && v2[0].log.values["VR"] == "149")
    var test = v2[0]
    test.log.photo = "crew.jpg"
    test.passFile = "pass.jpg"
    var book = Journey(photos: ["a.jpg", "b.jpg", "c.jpg", "d.jpg", "e.jpg", "f.jpg"])
    book.layers = [Scrap(kind: .bubble, value: "你好"), Scrap(kind: .pass, value: "纪念票")]
    for (mode, count) in [3, 1, 6].enumerated() {
      book.arrange(mode)
      precondition(book.layers.count == count + 2 && book.layers.last?.kind == .pass)
    }
    book.layers[0].move(CGPoint(x: -900, y: 780))
    precondition(book.layers[0].x == 8 && book.layers[0].y == 442)
    test.log.memory = book
    precondition(test.files.count == 8)
    let saved = try JSONDecoder().decode(Flight.self, from: JSONEncoder().encode(test))
    precondition(saved == test)
    var longLog = test.log
    longLog.values["NOTE"] = String(repeating: "旅行日记、航班与机组。", count: 150)
    let tall = ImageRenderer(content: Letterback(f: test, log: longLog)).cgImage!
    precondition(tall.width == 360 && tall.height > 1000)
    print("OK: v0.2 migration, photo associations, layouts, layer coding, long story", tall.height)
    // Exercise the same editor preparation and ImageIO decode paths using a real
    // bundled asset, missing bytes, empty drafts, invalid indices and a full album.
    let sunset = URL(fileURLWithPath: "Flylo/Sunset.png")
    let bytesPhoto = try Data(contentsOf: sunset)
    precondition(Thumbnail.decode(url: nil, data: Data([0, 1, 2]), maxSize: 160) == nil)
    precondition(Thumbnail.decode(url: nil, data: nil, maxSize: 160) == nil)
    let small = Thumbnail.decode(url: sunset, data: nil, maxSize: 160)!
    precondition(max(small.width, small.height) <= 160)
    let large = Thumbnail.decode(url: nil, data: bytesPhoto, maxSize: 720)!
    precondition(max(large.width, large.height) <= 720)
    let wideBook = historical[0].log.memory!
    precondition(
      wideBook.wide && wideBook.coverFile == "Sunset.png" && wideBook.previewNames == ["Sunset.png"]
    )
    let roundTrip = try JSONDecoder().decode(Journey.self, from: JSONEncoder().encode(wideBook))
    precondition(roundTrip == wideBook && RouteSeal(flight: historical[0]).date == "2026.07.20")
    let oldBook = try JSONDecoder().decode(
      Journey.self, from: Data(#"{"photos":[],"layers":[],"theme":0,"headline":""}"#.utf8))
    precondition(!oldBook.wide)
    func checkSize<V: View>(_ v: V, _ w: Int, _ h: Int) {
      let renderer = ImageRenderer(content: v)
      renderer.scale = 3
      let cg = renderer.cgImage!
      precondition(cg.width == w && cg.height == h)
    }
    let face = WidePhoto(
      book: wideBook, image: Image(decorative: large, scale: 1),
      aspect: CGFloat(large.width) / CGFloat(large.height))
    let address = MailSide(flight: historical[0], book: wideBook)
    checkSize(face, 1800, 1200)
    checkSize(address, 1800, 1200)
    checkSize(MailPair(photo: face, reverse: address), 1908, 2562)
    var album = Journey(photos: (0..<24).map { "photo-\($0).jpg" })
    album.arrange(2)
    precondition(album.previewNames.count == 6)
    var damaged = album
    damaged.layers.append(damaged.layers[0])
    damaged.photos.append(damaged.photos[0])
    damaged.theme = 20
    damaged.layers[0].size = 22
    damaged.layers[1].angle = -460
    let fixed = damaged.preparedForEditing()
    precondition(fixed.theme == 0 && fixed.photos.count == 24 && fixed.layers[0].size == 2.8)
    precondition(Set(fixed.layers.map(\.id)).count == fixed.layers.count)
    for entry in [Journey(), Journey.example, album, damaged] {
      for iteration in 0..<5 {
        let j = entry.preparedForEditing()
        var pics = [String: Image]()
        if iteration > 0 {
          for k in j.previewNames { pics[k] = Image(decorative: large, scale: 1) }
        }
        let front = Postcard(flight: all[0], journal: j, pictures: pics)
        let result = ImageRenderer(content: front).cgImage!
        precondition(result.width == 360 && result.height == 450)
      }
    }
    for flight in full {
      for w in [240, 375, 840] {
        let ticket = ImageRenderer(content: Ticket(f: flight).frame(width: CGFloat(w))).cgImage!
        precondition(ticket.width == w && abs(Double(ticket.height) - Double(w) * 318 / 840) < 1.5)
      }
    }
    print("OK: 20 editor canvas renders, missing media, 24-photo album, 312 pass sizes")
    let fields = LogParser.parse("VR 149 KT   V2: 155\nV1 143\nTOW 205,600\nOAT -54\nREG: B-123A")
    precondition(
      fields["VR"] == "149" && fields["V2"] == "155" && fields["V1"] == "143"
        && fields["TOW"] == "205600" && fields["OAT"] == "-54" && fields["REG"] == "B-123A")
    precondition(LogParser.parse("V1: ? VR - V2 999\n") == [:])
    let source =
      "date,flight,from,to,airline,aircraft,seat\r\n2025-11-08,MU523,PVG,NRT,China Eastern,A330,32A\r\n2025-11-08,MU523,PVG,NRT,China Eastern,,\r\n2025-02-29,MU523,XXX,NRT,Test,,"
    let batch = ImportBatch(text: source, existing: [])
    precondition(batch.records.count == 1 && batch.duplicates == 1 && batch.skipped == [4])
    precondition(ImportBatch(text: source, existing: batch.records).duplicates == 2)
    let hints = TicketHints(text: "PVG  上海  NRT  东京  2025年9月13日   MU 523   SEAT 32A")
    precondition(
      hints.ports == ["PVG", "NRT"] && hints.number == "MU523" && hints.seat == "32A"
        && hints.day != nil)
    print("OK: CSV validation and deduplication")
    print("OK: routes, picking, archive round trip, log extraction")
  }
}
