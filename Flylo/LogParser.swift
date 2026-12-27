import Foundation

enum LogParser {
  static func parse(_ source: String) -> [String: String] {
    let input = source.uppercased()
    var found = [String: String]()
    for tag in [
      "V1", "VR", "V2", "VREF", "VAPP", "VLOF", "TOW", "LW", "ZFW", "PAYLOAD", "TRIP FUEL",
      "BLOCK FUEL", "PAX", "FL", "GS", "MACH", "OAT", "REG",
    ] {
      let value =
        tag == "REG"
        ? "((?:[A-Z0-9]{1,3}-[A-Z0-9]{2,6}|N[1-9][A-Z0-9]{0,4}|JA[A-Z0-9]{4}))(?![A-Z0-9])"
        : "(-?[0-9]+(?:,[0-9]{3})*(?:\\.[0-9]+)?)"
      let pattern = "\\b" + tag + "[ \\t:：=.]*\\n?\\s*" + value + "(?![\\d.,])"
      guard let re = try? NSRegularExpression(pattern: pattern),
        let m = re.firstMatch(in: input, range: NSRange(input.startIndex..., in: input)),
        let r = Range(m.range(at: 1), in: input)
      else { continue }
      let text = String(input[r]).replacingOccurrences(of: ",", with: "")
      if tag.hasPrefix("V") && !(50...300).contains(Int(text) ?? 0) { continue }
      found[tag] = text
    }
    let times: [LogMoment: String] = [
      .takeoff: #"实际起飞(?:时间)?|离地时间|(?:ACTUAL[ \t]+)?TAKE[ -]?OFF(?: TIME)?|ATOT"#,
      .arrival:
        #"实际到达(?:时间)?|实际到位(?:时间)?|(?:ACTUAL[ \t]+)?ON[ -]?BLOCKS?|ACTUAL ARRIVAL(?: TIME)?|AIBT"#,
      .landing: #"实际降落(?:时间)?|实际着陆(?:时间)?|落地时间|LANDING(?: TIME)?|ALDT"#,
      .out: #"实际推出(?:时间)?|OFF[ -]?BLOCKS?|AOBT"#,
    ]
    for (moment, label) in times {
      let pattern =
        #"(?m)^[ \t]*(?:"# + label + #")[ \t:：=]+([0-9]{1,2}[:：][0-9]{2}|[0-9]{4})(?=[ \t\r\n]|$)"#
      if let re = try? NSRegularExpression(pattern: pattern),
        let match = re.firstMatch(in: input, range: NSRange(input.startIndex..., in: input)),
        let r = Range(match.range(at: 1), in: input), let (h, m) = LogMoment.parse(String(input[r]))
      {
        found[moment.rawValue] = String(format: "%02d:%02d", h, m)
      }
    }
    return found
  }
}
