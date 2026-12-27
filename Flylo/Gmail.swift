import AuthenticationServices
import CryptoKit
import UIKit

@MainActor final class GmailLogin: NSObject, ASWebAuthenticationPresentationContextProviding {
  static var id: String? {
    guard let id = Bundle.main.object(forInfoDictionaryKey: "FlyloGoogleClient") as? String,
      !id.contains("unconfigured"), id.hasSuffix(".apps.googleusercontent.com")
    else { return nil }
    return id
  }
  private var browser: ASWebAuthenticationSession?
  private let window: UIWindow
  init(window: UIWindow) { self.window = window }
  func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
    window
  }
  func cancel() { browser?.cancel() }
  func login() async throws -> String {
    guard let id = Self.id else { throw SyncIssue("请先在 Xcode 配置 Google iOS 客户端。") }
    let scheme = id.split(separator: ".").reversed().joined(separator: ".")
    let redirect = scheme + ":/oauthredirect"
    let state = UUID().uuidString
    let verifier = UUID().uuidString + UUID().uuidString
    let challenge = Data(SHA256.hash(data: Data(verifier.utf8))).base64EncodedString()
      .replacingOccurrences(of: "+", with: "-").replacingOccurrences(of: "/", with: "_")
      .replacingOccurrences(of: "=", with: "")
    var auth = URLComponents(string: "https://accounts.google.com/o/oauth2/v2/auth")!
    auth.queryItems = [
      "client_id": id, "redirect_uri": redirect, "response_type": "code",
      "scope": "https://www.googleapis.com/auth/gmail.readonly", "state": state,
      "code_challenge": challenge, "code_challenge_method": "S256", "prompt": "select_account",
      "access_type": "online",
    ].map { URLQueryItem(name: $0.key, value: $0.value) }
    let callback: URL = try await withCheckedThrowingContinuation { continuation in
      let session = ASWebAuthenticationSession(url: auth.url!, callbackURLScheme: scheme) {
        url, _ in
        if let url {
          continuation.resume(returning: url)
        } else {
          continuation.resume(throwing: SyncIssue("未完成授权，没有读取邮件。"))
        }
      }
      browser = session
      session.presentationContextProvider = self
      session.prefersEphemeralWebBrowserSession = true
      if !session.start() { continuation.resume(throwing: SyncIssue("无法打开 Google 登录页。")) }
    }
    browser = nil
    try Task.checkCancellation()
    let items = URLComponents(url: callback, resolvingAgainstBaseURL: false)?.queryItems ?? []
    guard callback.scheme == scheme, callback.host == nil, callback.path == "/oauthredirect",
      items.first(where: { $0.name == "state" })?.value == state,
      let code = items.first(where: { $0.name == "code" })?.value
    else { throw SyncIssue("授权回调不匹配，请重新连接。") }
    var request = URLRequest(url: URL(string: "https://oauth2.googleapis.com/token")!)
    request.httpMethod = "POST"
    request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
    let fields = [
      "code": code, "client_id": id, "code_verifier": verifier, "grant_type": "authorization_code",
      "redirect_uri": redirect,
    ]
    request.httpBody = Data(
      fields.map {
        $0.key + "=" + ($0.value.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "")
      }.joined(separator: "&").utf8)
    let session = URLSession(configuration: .ephemeral)
    defer { session.invalidateAndCancel() }
    let (data, res) = try await session.data(for: request)
    struct Token: Decodable { var access_token: String }
    guard (res as? HTTPURLResponse)?.statusCode == 200,
      let token = try? JSONDecoder().decode(Token.self, from: data)
    else { throw SyncIssue("Google 授权失败，请检查客户端 ID、应用标识和测试用户。") }
    return token.access_token
  }
}

enum GmailScan {
  struct Ref: Decodable { let id: String }
  struct Page: Decodable {
    var messages: [Ref]?
    var nextPageToken: String?
  }
  struct Mail: Decodable { var payload: MailPart }
  static func fetch(
    token: String, existing: [Flight], query: String, progress: @escaping @MainActor (Int) -> Void
  ) async throws -> ConnectionBatch {
    let session = URLSession(configuration: .ephemeral)
    defer { session.invalidateAndCancel() }
    func read<T: Decodable>(_ path: String, _ params: [String: String]) async throws -> T {
      try Task.checkCancellation()
      var url = URLComponents(
        string: "https://gmail.googleapis.com/gmail/v1/users/me/messages" + path)!
      url.queryItems = params.map { URLQueryItem(name: $0.key, value: $0.value) }
      var req = URLRequest(url: url.url!, timeoutInterval: 25)
      req.setValue("Bearer " + token, forHTTPHeaderField: "Authorization")
      let (bytes, res) = try await session.data(for: req)
      guard (res as? HTTPURLResponse)?.statusCode == 200, bytes.count < 20_000_000 else {
        throw SyncIssue("Google 未返回可读取的邮件。请检查授权和 Gmail API 设置。")
      }
      return try JSONDecoder().decode(T.self, from: bytes)
    }
    var batch = ConnectionBatch(existing)
    var next: String?
    var count = 0
    repeat {
      var params = ["maxResults": "25", "q": query]
      params["pageToken"] = next
      let page: Page = try await read("", params)
      for ref in page.messages ?? [] {
        if count >= 100 { break }
        try Task.checkCancellation()
        let mail: Mail = try await read("/" + ref.id, ["format": "full"])
        let part = mail.payload
        batch.source = "Gmail · 第 \(count+1) 封"
        let body = part.text ?? ""
        let attachments = part.documents
        if SmartText.cancelled(body) {
          batch.skipped += 1
        } else {
          let before = batch.rows.count
          for (i, pair) in attachments.prefix(4).enumerated() {
            try Task.checkCancellation()
            let (kind, file) = pair
            guard (file.size ?? 0) <= 12_000_000 else {
              batch.skipped += 1
              continue
            }
            var raw = file.data
            if let id = file.attachmentId {
              let response: MailPart.Body = try await read("/" + ref.id + "/attachments/" + id, [:])
              raw = response.data
            }
            guard let raw, let data = MailPart.decode(raw), data.count <= 12_000_000 else {
              batch.skipped += 1
              continue
            }
            batch.source = "Gmail · 第 \(count+1) 封 · 附件 \(i+1)"
            do {
              if kind == "pdf" {
                let chunk = try await Capture.pdf(data, source: batch.source, existing: [])
                for f in chunk.rows {
                  batch.labels[f.id] = chunk.labels[f.id]
                  batch.add(f)
                }
                batch.pending.append(
                  contentsOf: chunk.pending.prefix(max(0, 500 - batch.pending.count)))
                batch.duplicates += chunk.duplicates
                batch.skipped += chunk.skipped
              } else {
                try batch.table(SheetReader().read(data, excel: kind == "xlsx"))
              }
            } catch is CancellationError { throw CancellationError() } catch { batch.skipped += 1 }
          }
          if !body.isEmpty
            && (batch.rows.count == before || !TicketHints(text: body).number.isEmpty)
          {
            batch.source = "Gmail · 第 \(count+1) 封"
            batch.message(body)
          } else if attachments.isEmpty {
            batch.skipped += 1
          }
        }
        count += 1
        await progress(count)
      }
      next = page.nextPageToken
    } while next != nil && count < 100
    return batch
  }
}
