import SwiftUI

/// 바이블 인사이트 아이폰 앱.
/// 홈페이지(biblynote.com)의 「앱 모드」를 WKWebView 로 띄운다. 홈페이지를 고치면(git push) 앱 화면도 바로 바뀐다.
/// 앱 전용 처리는 홈페이지 app-mode.js 의 iosGuard() 와 이 앱의 AppConfig 두 곳에 있다.
@main
struct BiblyInsightApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}

enum AppConfig {
    /// 시작 주소 — source=ios 가 홈페이지 앱 모드를 켠다(사용자 에이전트 BiblyIOS 로도 판정)
    static let startURL = URL(string: "https://www.biblynote.com/?source=ios")!
    static let homeURL = URL(string: "https://www.biblynote.com/app")!
    static let userAgentSuffix = "BiblyIOS/1.0"

    /// 앱 안에서 여는 주소. 그 밖의 사이트는 앱 안의 사파리 화면으로 연다.
    static let appHosts: Set<String> = ["biblynote.com", "www.biblynote.com"]

    /// App Store 심사 지침(3.1.1 디지털 상품 결제 · 3.2.2 기부) 때문에 앱 안에서 열지 않는 페이지.
    /// 홈페이지 app-mode.js 도 같은 주소를 막는다(이중 안전장치).
    static let blockedPaths: Set<String> = [
        "/academy", "/support", "/booklet", "/orders", "/consult", "/start",
        "/pay-success", "/pay-fail", "/level"
    ]
    static let blockedAppMenu: Set<String> = ["academy", "support", "store"]

    static func isAppHost(_ host: String?) -> Bool {
        guard let h = host?.lowercased() else { return false }
        return appHosts.contains(h)
    }

    static func isBlocked(_ url: URL) -> Bool {
        var p = url.path.lowercased()
        if p.hasSuffix(".html") { p = String(p.dropLast(5)) }
        while p.count > 1 && p.hasSuffix("/") { p.removeLast() }
        if blockedPaths.contains(p) { return true }
        if p == "/app-menu",
           let v = URLComponents(url: url, resolvingAgainstBaseURL: false)?
               .queryItems?.first(where: { $0.name == "p" })?.value,
           blockedAppMenu.contains(v) {
            return true
        }
        return false
    }
}
