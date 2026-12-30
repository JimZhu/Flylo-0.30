import SwiftUI

enum Chapter:Int,CaseIterable{
  case first,calendar,longest,time,ports,fleet,poster
  static let seconds = 4
  static var duration:Int{seconds*allCases.count}
  var title:String{["启程","飞行月历","最长航段","空中时光","常去机场","同行伙伴","飞行海报"][rawValue]}
  static func at(_ t:Double)->Self{Self(rawValue:min(allCases.count-1,Int(max(0,t)/Double(seconds)))) ?? .first}
}
struct MemoryBook{
  struct Rank:Identifiable{let id:String;let count:Int}
  let data:StoryData
  let first,far:Flight
  let ports,carriers,planes:[Rank]
  let names:[String:String]
  let months:[Int]
  let peak,regions,stars:Int
  let routes:[Flight]
  let carrierName:String
  static func rank(_ values:[String])->[Rank]{
    var counts = [String:Int]()
    for value in values where !value.isEmpty{counts[value,default:0]+=1}
    return counts.map{Rank(id:$0.key,count:$0.value)}.sorted{a,b in a.count == b.count ? a.id < b.id : a.count > b.count}
  }
  init?(_ data:StoryData){
    guard let initial = data.rows.first,let longest = data.rows.max(by:{$0.distance<$1.distance}) else{return nil}
    self.data = data;first = initial;far = longest
    var m = Array(repeating:0,count:12),labels = [String:String](),countries = Set<String>(),seen = Set<String>(),lines = [Flight]()
    for f in data.rows{
      let date = f.day.split(separator:"-")
      if date.count>=2,let i = Int(date[1]),(1...12).contains(i){m[i-1]+=1}
      for p in [f.from,f.to]{labels[p.code] = p.mapName;countries.insert(CollectionData.country(p))}
      if seen.insert(f.from.code+"-"+f.to.code).inserted{lines.append(f)}
    }
    routes = lines.map { route in
      route.from.code == longest.from.code && route.to.code == longest.to.code ? longest : route
    }
    stars = data.rows.filter{$0.starred}.count
    names = labels;months = m;peak = m.firstIndex(of:m.max() ?? 0) ?? 0
    regions = countries.subtracting([""]).count
    ports = Self.rank(data.rows.flatMap{[$0.from.code,$0.to.code]})
    let airlines = Self.rank(data.rows.map(\.airlineCode))
    carriers = airlines
    carrierName = data.rows.first{$0.airlineCode==airlines.first?.id}?.airline ?? ""
    planes = Self.rank(data.rows.map{CollectionData.type($0)})
  }
  var recorded:String{data.time.valid==0 ? "未记录":AirTime.format(data.time.minutes)}
}

struct MemoryFrame:View{
  let book:MemoryBook
  let chapter:Chapter
  var phase:Double = 1
  var motion = true
  var data:StoryData{book.data}
  var gold:Color{Color(red:1,green:0.77,blue:0.38)}
  var cyan:Color{Color(red:0.56,green:0.86,blue:0.94)}
  var quiet:Color{Color.white.opacity(0.7)}
  var p:Double{motion ? min(1,max(0,phase)):1}
  var ease:Double{1-pow(1-min(1,p*2.3),3)}
  func mono(_ s:String,_ size:CGFloat = 11)->some View{
    Text(verbatim:s).font(.system(size:size,weight:.medium,design:.monospaced)).tracking(0.7).lineLimit(1).minimumScaleFactor(0.55)
  }
  func heading(_ s:String,_ size:CGFloat = 28)->some View{
    Text(verbatim:s).font(.system(size:size,weight:.bold,design:.rounded)).lineLimit(1).minimumScaleFactor(0.48)
  }
  func detail(_ s:String)->some View{
    Text(verbatim:s).font(.system(size:13,weight:.medium)).lineLimit(2).minimumScaleFactor(0.78).foregroundStyle(quiet)
  }
  var body:some View{
    VStack(alignment:.leading,spacing:0){
      HStack(spacing:6){
        Image(systemName:"airplane").rotationEffect(.degrees(-28)).foregroundStyle(gold)
        heading("Flylo",22)
        Spacer()
        mono((book.first.sample ? "DEMO   /   ":"")+data.title,12).foregroundStyle(gold)
      }.frame(height:30)
      Spacer(minLength:0)
      Group{
        switch chapter{
          case .first:opening
          case .calendar:calendar
          case .longest:distance
          case .time:clock
          case .ports:airports
          case .fleet:partners
          case .poster:summary
        }
      }.frame(width:316,height:540).offset(y:10*(1-ease)).opacity(0.58+0.42*ease)
      Spacer(minLength:0)
      HStack{
        mono(chapter == .poster ? "EVERY FLIGHT, REMEMBERED." : "FLIGHT JOURNAL   /   "+chapter.title,10).foregroundStyle(quiet)
        Spacer()
        if chapter == .poster{Image(systemName:"airplane.departure").foregroundStyle(gold)}
        else{mono(String(format:"%02d / 07",chapter.rawValue+1),10).foregroundStyle(gold)}
      }.frame(height:16)
    }.padding(.horizontal,22).padding(.vertical,21).frame(width:360,height:640).foregroundStyle(.white)
    .background{
      ZStack{
        LinearGradient(colors:[Color(red:0.045,green:0.12,blue:0.19),Color(red:0.014,green:0.04,blue:0.078)],startPoint:.topLeading,endPoint:.bottomTrailing)
        RadialGradient(colors:[(chapter == .time ? gold:cyan).opacity(0.13),.clear],center:UnitPoint(x:0.8-0.2*p,y:0.28),startRadius:1,endRadius:300)
      }
    }.clipped().environment(\.colorScheme,.dark).environment(\.dynamicTypeSize,.medium)
  }
  func globe(_ flight:Flight,_ width:CGFloat,all:Bool = false)->some View{
    let turn = (all ? 48.0:12.0)*pow(1-min(1,p*1.15),2)
    return Orb(lon:Double(flight.focus.x)-turn,lat:Double(flight.focus.y),zoom:1,progress:min(1,p*1.5),flights:all ? book.routes:[flight],active:flight.id,replay:true)
    .frame(width:width,height:width).frame(width:316)
  }
  func line(_ title:String,_ value:String)->some View{
    HStack(spacing:10){detail(title);Spacer(minLength:0);heading(value,18)}.frame(height:32)
  }
  var opening:some View{
    let f = book.first
    return VStack(alignment:.leading,spacing:6){
      mono("01    /    DEPARTURES").foregroundStyle(cyan)
      heading("从 "+f.from.code+" 起飞",35)
      detail("第一段航程，抵达"+f.to.mapName+"。")
      globe(f,331,all:true)
      HStack{
        VStack(alignment:.leading,spacing:5){mono(f.day);heading(f.from.code+" → "+f.to.code,24)}
        Spacer()
        Rectangle().fill(Color.night.opacity(0.2)).frame(width:1,height:44)
        VStack(alignment:.trailing,spacing:5){mono("FLIGHT",10);heading(f.number,17)}.frame(width:82)
      }.foregroundStyle(Color.night).padding(15).background(Color(red:1,green:0.95,blue:0.83),in:RoundedRectangle(cornerRadius:13))
    }
  }
  var calendar:some View{
    let peak = book.months[book.peak]
    return VStack(alignment:.leading,spacing:13){
      mono("02    /    FLIGHT CALENDAR").foregroundStyle(cyan)
      heading(peak>0 ? "\(book.peak+1) 月，最常在路上":"飞行月份待补充",29)
      detail(data.title=="全部年份" ? "将不同年份的同一月份合并统计。":"按出发日期统计每月的飞行次数。")
      Spacer()
      HStack(alignment:.firstTextBaseline,spacing:7){
        heading("\(data.rows.count)",70).foregroundStyle(gold);heading("段飞行",20)
      }
      HStack(alignment:.bottom,spacing:5){
        ForEach(0..<12,id:\.self){i in
          let n = book.months[i]
          let height = Double(n)/Double(max(1,peak))*180*min(1,max(0,p*2.1-Double(i)*0.07))
          VStack(spacing:7){
            mono(n>0 ? "\(n)":"",10)
            RoundedRectangle(cornerRadius:5).fill(n==peak && n>0 ? gold:cyan.opacity(n>0 ? 0.74:0.17)).frame(height:max(3,height))
            mono(String(format:"%02d",i+1),10).foregroundStyle(quiet)
          }.frame(maxWidth:.infinity)
        }
      }.frame(height:226,alignment:.bottom)
      Spacer()
      line("有航班的月份","\(book.months.filter{$0>0}.count) / 12")
      line("单月最高","\(peak) 段")
    }.padding(.vertical,15)
  }
  var distance:some View{
    let f = book.far
    return VStack(alignment:.leading,spacing:4){
      mono("03    /    LONGEST FLIGHT").foregroundStyle(cyan)
      heading("飞得最远的一段",30)
      globe(f,318)
      heading(f.distance.formatted()+" km",42).foregroundStyle(gold)
      heading(f.from.mapName+" → "+f.to.mapName,19)
      detail(f.day+"   ·   "+f.number+"   ·   机场间大圆距离")
    }
  }
  var clock:some View{
    let minutes = data.time.minutes
    let coverage = CGFloat(min(1,p*1.5)) * CGFloat(data.time.valid) / CGFloat(data.rows.count)
    return VStack(alignment:.leading,spacing:16){
      mono("04    /    TIME ALOFT").foregroundStyle(gold)
      heading("在云层之上",34)
      ZStack{
        ForEach(0..<60,id:\.self){i in
          Capsule().fill(i%5==0 ? gold:quiet.opacity(0.52)).frame(width:i%5==0 ? 2:1,height:i%5==0 ? 13:6).offset(y:-136).rotationEffect(.degrees(Double(i)*6))
        }
        Circle().trim(from:0,to:coverage).stroke(gold,style:StrokeStyle(lineWidth:4,lineCap:.round)).frame(width:238,height:238).rotationEffect(.degrees(-90))
        VStack(spacing:9){
          mono("HOURS    /    MINUTES",10).foregroundStyle(quiet)
          heading(data.time.valid>0 ? String(format:"%02d:%02d",minutes/60,minutes%60):"— : —",44).frame(width:205)
          detail("累计飞行时长")
        }
      }.frame(width:316,height:302)
      line("时刻完整","\(data.time.valid) / \(data.rows.count) 段")
      detail("按两地时区计算离地至触地的时间。缺少有效时刻的航段不计入时长。")
    }
  }
  var airports:some View{
    VStack(alignment:.leading,spacing:13){
      mono("05    /    AIRPORTS").foregroundStyle(cyan)
      heading("常去的机场",32)
      detail("按起降次数排序，转机也计入。")
      Spacer()
      if let top = book.ports.first{
        HStack(alignment:.lastTextBaseline){
          heading(top.id,66).foregroundStyle(gold)
          Spacer();heading("\(top.count) 次",22)
        }
        heading(book.names[top.id] ?? top.id,20)
      }
      Divider().overlay(quiet)
      ForEach(Array(book.ports.dropFirst().prefix(4))){r in
        HStack{mono(r.id,16).foregroundStyle(cyan);detail(book.names[r.id] ?? r.id);Spacer();mono("\(r.count) 次",13)}.frame(height:34)
      }
      Spacer()
      line("起降机场","\(data.airports) 座")
      line("涉及国家和地区","\(book.regions) 个")
    }.padding(.vertical,18)
  }
  func ranks(_ title:String,_ list:[MemoryBook.Rank])->some View{
    VStack(alignment:.leading,spacing:12){
      HStack{heading(title,17);Spacer();mono("\(list.count) "+(title=="机型" ? "款":"家"),12).foregroundStyle(quiet)}
      if list.isEmpty{detail("尚未填写")}
      ForEach(Array(list.prefix(3))){r in
        HStack{heading(r.id,15);Spacer();mono("\(r.count) 段",12)}
        GeometryReader{size in Capsule().fill(cyan).frame(width:size.size.width * CGFloat(r.count) / CGFloat(list[0].count) * CGFloat(ease))}.frame(height:4)
      }
    }.padding(15).frame(maxWidth:.infinity,alignment:.leading).background(.white.opacity(0.063),in:RoundedRectangle(cornerRadius:16))
  }
  var partners:some View{
    VStack(alignment:.leading,spacing:14){
      mono("06    /    AIRLINES + FLEET").foregroundStyle(cyan)
      heading("一路同行",32)
      detail(book.carrierName.isEmpty ? "按已记录航段统计":book.carrierName+"   ·   乘坐次数最多的航司")
      ranks("航空公司",book.carriers)
      ranks("机型",book.planes)
    }
  }
  func stat(_ label:String,_ value:String)->some View{
    VStack(alignment:.leading,spacing:3){heading(value,20);Text(label).font(.system(size:11)).foregroundStyle(quiet)}.frame(maxWidth:.infinity,alignment:.leading)
  }
  var summary:some View{
    VStack(alignment:.leading,spacing:6){
      HStack{mono("FLIGHT ATLAS",11).foregroundStyle(cyan);Spacer();detail("飞行足迹")}
      heading(data.km.formatted()+" km",41).foregroundStyle(gold)
      globe(book.far,286,all:true)
      VStack(spacing:14){
        HStack{stat("飞行航段","\(data.rows.count)");stat("机场","\(data.airports)");stat("航司","\(data.airlines)")}
        HStack{stat("国家和地区","\(book.regions)");stat("机型","\(book.planes.count)");stat("星标票","\(book.stars)")}
      }.padding(14).background(.white.opacity(0.075),in:RoundedRectangle(cornerRadius:16))
      HStack{detail("空中时长 · \(data.time.valid) 段");Spacer();heading(book.recorded,16)}
      HStack{detail("最长航段");Spacer();mono(book.far.from.code+" → "+book.far.to.code+"  /  "+book.far.distance.formatted()+" km",12)}
    }
  }
}

#if os(iOS)
struct MemoryPlayer:View{
  let book:MemoryBook
  @Environment(\.dismiss) private var dismiss
  @Environment(\.accessibilityReduceMotion) private var reduce
  @Environment(\.scenePhase) private var scene
  @LocalState private var t = 0.0
  @LocalState private var playing = false
  @LocalState private var manual = false
  @LocalState private var started = false
  @LocalState private var progress = 0.0
  @LocalState private var exportTask:Task<Void,Never>?
  @LocalState private var result:URL?
  @LocalState private var poster:UIImage?
  @LocalState private var message = ""
  var current:Chapter{Chapter.at(t)}
  var end:Double{Double(Chapter.duration)}
  var fraction:Double{min(1,max(0,(t-Double(current.rawValue*Chapter.seconds))/Double(Chapter.seconds)))}
  func go(_ page:Int){
    playing = false
    manual = true
    t = Double(max(0,min(6,page))*Chapter.seconds)
  }
  func toggle(){
    if t>=end{t = 0}
    manual = false
    playing.toggle()
  }
  var body:some View{
    GeometryReader{g in
      let wide = g.size.width>g.size.height
      VStack(spacing:4){
        HStack{
          Button{dismiss()}label:{Image(systemName:"xmark").frame(width:44,height:44)}.accessibilityLabel("关闭")
          Spacer()
          Text(current.title).font(.headline).lineLimit(1)
          Spacer()
          Button("海报"){go(6)}.frame(minWidth:44,minHeight:44)
        }
        HStack(spacing:4){
          ForEach(Chapter.allCases,id:\.rawValue){part in
            Button{go(part.rawValue)}label:{
              GeometryReader{bar in
                let amount: Double = part.rawValue < current.rawValue ? 1.0 : (part == current ? (manual ? 1 : fraction) : 0)
                Capsule().fill(.white.opacity(0.22)).overlay(alignment:.leading){
                  Capsule().fill(Color.ember).frame(width:bar.size.width*amount)
                }
              }.frame(height:4).frame(maxHeight:.infinity).contentShape(Rectangle())
            }.accessibilityLabel(part.title)
          }
        }.frame(height:20)
        if wide{HStack(spacing:12){stage;controls.frame(maxWidth:245)}}else{stage;controls}
      }.padding(.horizontal,12).padding(.bottom,6)
    }.background(Color.black.ignoresSafeArea()).preferredColorScheme(.dark).foregroundStyle(.white).buttonStyle(.plain)
    .onAppear{if !started{started = true;playing = !reduce}}
    .onChange(of:scene){_,new in if new != .active{playing = false}}
    .task(id:playing){
      guard playing else{return}
      let origin = ProcessInfo.processInfo.systemUptime-t
      while playing && !Task.isCancelled{
        t = min(end,ProcessInfo.processInfo.systemUptime-origin)
        if t>=end{playing = false;return}
        try? await Task.sleep(nanoseconds:reduce ? 100_000_000:41_666_667)
      }
    }
    .onDisappear{playing = false;exportTask?.cancel()}
  }
  var stage:some View{
    GeometryReader{g in
      let scale = min(g.size.width/360,g.size.height/640)
      MemoryFrame(book:book,chapter:current,phase:manual ? 1:fraction,motion:!reduce)
      .clipShape(RoundedRectangle(cornerRadius:18))
      .scaleEffect(scale).position(x:g.size.width/2,y:g.size.height/2)
      .frame(width:g.size.width,height:g.size.height).clipped()
      .contentShape(Rectangle())
      .onTapGesture{point in
        if point.x < g.size.width*0.33{go(current.rawValue-1)}
        else if point.x > g.size.width*0.67{go(current.rawValue+1)}
        else{toggle()}
      }
      .simultaneousGesture(DragGesture(minimumDistance:28).onEnded{v in
        if abs(v.translation.width)>abs(v.translation.height){go(current.rawValue+(v.translation.width<0 ? 1:-1))}
      })
    }
  }
  var controls:some View{
    VStack(spacing:5){
      HStack{
        Button{go(current.rawValue-1)}label:{Image(systemName:"backward.end.fill").frame(width:44,height:44)}.disabled(current == .first).accessibilityLabel("上一页")
        Button{toggle()}label:{Image(systemName:t>=end ? "arrow.counterclockwise":(playing ? "pause.fill":"play.fill")).frame(width:44,height:44).foregroundStyle(Color.ember)}.accessibilityLabel(t>=end ? "重播":(playing ? "暂停":"播放"))
        Button{go(current.rawValue+1)}label:{Image(systemName:"forward.end.fill").frame(width:44,height:44)}.disabled(current == .poster).accessibilityLabel("下一页")
        Text("\(current.rawValue+1) / 7").font(.caption.monospacedDigit())
      }.disabled(exportTask != nil)
      if let task = exportTask{
        ProgressView(value:progress)
        Button("取消导出"){task.cancel()}.frame(minHeight:40)
      }else{
        HStack(spacing:14){
          if let poster{
            ShareLink(item:Image(uiImage:poster),preview:SharePreview("Flylo · 飞行海报",image:Image(uiImage:poster))){Text("分享海报")}
          }else{Button("生成海报"){
              go(6)
              let r = ImageRenderer(content:MemoryFrame(book:book,chapter:.poster))
              r.scale = 3
              poster = r.uiImage
              if poster==nil{message = "海报生成失败"}
            }}
          if let url = result{
            Menu("分享回忆"){
              ShareLink(item:url){Text("分享 "+url.pathExtension.uppercased())}
              Button("重新选择格式"){result = nil}
            }
          }else{
            Menu("导出回忆"){
              Button("MP4 · 28 秒"){export(false)}
              Button("GIF · 28 秒"){export(true)}
            }
          }
        }.font(.subheadline.bold()).lineLimit(1).minimumScaleFactor(0.76).foregroundStyle(Color.night).padding(.horizontal,15).frame(minHeight:44).background(Color.ember,in:Capsule())
      }
      if !message.isEmpty{Text(message).font(.caption).foregroundStyle(Color.ember)}
      else{Text("轻点两侧翻页 · 轻点中央播放或暂停").font(.caption2).foregroundStyle(.secondary).lineLimit(1).minimumScaleFactor(0.65)}
    }
  }
  func export(_ gif:Bool){
    playing = false;progress = 0;message = ""
    exportTask = Task{@MainActor in
      defer{exportTask = nil}
      do{
        if gif{result = try await StoryMovie.gif(book.data,rows:book.data.rows,book:book){progress = $0}}
        else{result = try await StoryMovie.write(book.data,rows:book.data.rows,book:book){progress = $0}}
      }catch is CancellationError{}catch{
        message = gif ? "动图导出失败，请检查存储空间":"视频编码失败，可改用 GIF"
      }
    }
  }
}
#endif

