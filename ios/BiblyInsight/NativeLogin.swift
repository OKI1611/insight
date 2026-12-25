import AuthenticationServices
import CryptoKit
import UIKit
import WebKit

/// 카카오 · Apple 로그인 다리 (1.0.1).
/// 홈페이지 ios-login.js 가 `window.webkit.messageHandlers.biblyLogin.postMessage({provider, redirect})` 로 부르고,
/// 로그인이 끝나면 `window.biblyNativeDone({...})` 로 결과를 돌려준다(세션 저장·화면 다시 열기는 홈페이지 쪽이 한다).
/// - 카카오: 애플 보안 로그인 창(ASWebAuthenticationSession)에서 Supabase 카카오 로그인 → 돌아온 주소(#access_token…)의 토큰을 넘긴다.
///   웹뷰 안에서 바로 열지 않는 까닭: 카카오톡 앱 로그인으로 넘어갔다 돌아오는 길과 쿠키 처리가 이 창에서만 안정적이다.
/// - Apple: 아이폰 기본 「Apple로 로그인」 → 신원 토큰과 nonce 를 넘겨 Supabase signInWithIdToken 으로 로그인한다.
final class NativeLogin: NSObject, WKScriptMessageHandler {
    weak var webView: WKWebView?
    private var session: ASWebAuthenticationSession?
    private var rawNonce = ""
    private var appleRedirect = ""

    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let body = message.body as? [String: Any], let provider = body["provider"] as? String else { return }
        var redirect = AppConfig.site + "/app"
        if let r = body["redirect"] as? String, let u = URL(string: r), AppConfig.isAppHost(u.host) { redirect = r }
        switch provider {
        case "kakao": kakao(redirect: redirect)
        case "apple": apple(redirect: redirect)
        default: break
        }
    }

    // MARK: 카카오

    private func kakao(redirect: String) {
        guard session == nil else { return }
        var c = URLComponents(string: AppConfig.supabaseURL + "/auth/v1/authorize")!
        c.queryItems = [URLQueryItem(name: "provider", value: "kakao"),
                        URLQueryItem(name: "redirect_to", value: AppConfig.authCallback)]
        guard let url = c.url else { return }
        let s = ASWebAuthenticationSession(url: url, callbackURLScheme: AppConfig.authScheme) { [weak self] callback, error in
            DispatchQueue.main.async {
                guard let self else { return }
                self.session = nil
                if let e = error as? ASWebAuthenticationSessionError, e.code == .canceledLogin { return }
                guard let callback else { return self.finish(["error": "카카오 로그인 창이 닫혔습니다"]) }
                let items = Self.params(callback)
                if let token = items["access_token"], let refresh = items["refresh_token"] {
                    self.finish(["kind": "session", "access_token": token, "refresh_token": refresh, "redirect": redirect])
                } else {
                    self.finish(["error": items["error_description"] ?? items["error"] ?? "토큰을 받지 못했습니다"])
                }
            }
        }
        s.presentationContextProvider = self
        s.prefersEphemeralWebBrowserSession = false
        session = s
        if !s.start() { session = nil; finish(["error": "로그인 창을 열지 못했습니다"]) }
    }

    /// 돌아온 주소의 # 뒤(implicit flow)와 ? 뒤(오류)를 모두 읽는다.
    private static func params(_ url: URL) -> [String: String] {
        var out: [String: String] = [:]
        for part in [url.query, url.fragment].compactMap({ $0 }) {
            for item in URLComponents(string: "x://x?" + part)?.queryItems ?? [] { out[item.name] = item.value ?? "" }
        }
        return out
    }

    // MARK: Apple

    private func apple(redirect: String) {
        appleRedirect = redirect
        rawNonce = Self.randomNonce()
        let request = ASAuthorizationAppleIDProvider().createRequest()
        request.requestedScopes = [.fullName, .email]
        request.nonce = Self.sha256(rawNonce)
        let controller = ASAuthorizationController(authorizationRequests: [request])
        controller.delegate = self
        controller.presentationContextProvider = self
        controller.performRequests()
    }

    private static func randomNonce(length: Int = 32) -> String {
        let chars = Array("0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._")
        var bytes = [UInt8](repeating: 0, count: length)
        if SecRandomCopyBytes(kSecRandomDefault, length, &bytes) != errSecSuccess {
            return UUID().uuidString + UUID().uuidString
        }
        return String(bytes.map { chars[Int($0) % chars.count] })
    }

    private static func sha256(_ s: String) -> String {
        SHA256.hash(data: Data(s.utf8)).map { String(format: "%02x", $0) }.joined()
    }

    // MARK: 결과를 홈페이지로

    private func finish(_ result: [String: String]) {
        guard let data = try? JSONSerialization.data(withJSONObject: result),
              let json = String(data: data, encoding: .utf8) else { return }
        webView?.evaluateJavaScript("window.biblyNativeDone && window.biblyNativeDone(\(json));", completionHandler: nil)
    }

    fileprivate var anchor: ASPresentationAnchor {
        if let w = webView?.window { return w }
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        return scenes.flatMap { $0.windows }.first { $0.isKeyWindow } ?? ASPresentationAnchor()
    }
}

extension NativeLogin: ASAuthorizationControllerDelegate, ASAuthorizationControllerPresentationContextProviding {
    func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor { anchor }

    func authorizationController(controller: ASAuthorizationController, didCompleteWithAuthorization authorization: ASAuthorization) {
        guard let cred = authorization.credential as? ASAuthorizationAppleIDCredential,
              let data = cred.identityToken, let token = String(data: data, encoding: .utf8) else {
            return finish(["error": "Apple 신원 토큰을 받지 못했습니다"])
        }
        var name = ""
        if let n = cred.fullName {
            // 한국식 이름 순서(성 + 이름). Apple 은 이름을 처음 로그인할 때만 알려 준다.
            name = [n.familyName, n.givenName].compactMap { $0 }.joined().trimmingCharacters(in: .whitespaces)
        }
        finish(["kind": "apple", "token": token, "nonce": rawNonce, "name": name, "redirect": appleRedirect])
    }

    func authorizationController(controller: ASAuthorizationController, didCompleteWithError error: Error) {
        if let e = error as? ASAuthorizationError, e.code == .canceled { return }
        finish(["error": error.localizedDescription])
    }
}

extension NativeLogin: ASWebAuthenticationPresentationContextProviding {
    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor { anchor }
}
