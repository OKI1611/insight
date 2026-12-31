import SwiftUI
import UserNotifications

/// 바이블 인사이트 아카데미 아이폰 앱.
/// 성경 · 사전 · 홈 · 강의 목록은 아이폰 화면(SwiftUI)으로 직접 그리고,
/// 로그인 · 질문방 · 회원 탈퇴처럼 계정이 필요한 곳만 홈페이지 화면(WebScreen)을 띄운다.
/// 성경 · 사전 데이터는 앱 안(Data 폴더, ios/tools/pack_data.py 로 묶음)에 있어 인터넷 없이 읽힌다.
@main
struct BiblyInsightApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @StateObject private var router = AppRouter.shared
    @StateObject private var user = UserData.shared

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(router)
                .environmentObject(user)
                .tint(Theme.navy)
        }
    }
}

enum AppTab: String, CaseIterable {
    case home, bible, lectures, dict, my
}

/// 탭 이동과 「이 구절 열기」 같은 화면 사이 이동을 맡는다.
final class AppRouter: ObservableObject {
    static let shared = AppRouter()
    @Published var tab: AppTab = .home
    @Published var bibleTarget: BibleRef?          // 성경 탭에서 열 위치
    @Published var web: WebDestination?            // 홈페이지 화면(시트)
    @Published var lectureGroup: String?           // 강의 탭에서 펼칠 과목 묶음

    private init() {
        // 자동 화면 검사(GitHub Actions)용: 실행 인수 -shotTab bible 처럼 주면 그 탭으로 시작
        if let t = UserDefaults.standard.string(forKey: "shotTab"), let tab = AppTab(rawValue: t) {
            self.tab = tab
        }
    }

    func openBible(_ ref: BibleRef) {
        bibleTarget = ref
        tab = .bible
    }

    func openWeb(_ path: String, title: String) {
        web = WebDestination(path: path, title: title)
    }
}

struct WebDestination: Identifiable {
    let path: String
    let title: String
    var id: String { path }
    var url: URL {
        let sep = path.contains("?") ? "&" : "?"
        return URL(string: "https://www.biblynote.com\(path)\(sep)source=ios")!
    }
}

struct RootView: View {
    @EnvironmentObject var router: AppRouter

    var body: some View {
        TabView(selection: $router.tab) {
            HomeView()
                .tabItem { Label("홈", systemImage: "house") }
                .tag(AppTab.home)
            BibleView()
                .tabItem { Label("성경", systemImage: "book") }
                .tag(AppTab.bible)
            LecturesView()
                .tabItem { Label("강의", systemImage: "play.rectangle") }
                .tag(AppTab.lectures)
            DictionaryView()
                .tabItem { Label("사전", systemImage: "character.book.closed") }
                .tag(AppTab.dict)
            MyView()
                .tabItem { Label("MY", systemImage: "person.crop.circle") }
                .tag(AppTab.my)
        }
        .sheet(item: $router.web) { dest in
            WebScreen(destination: dest)
        }
        .fullScreenCover(isPresented: .constant(UserDefaults.standard.bool(forKey: "shotWidget"))) {
            WidgetPreviewScreen()
        }
        .onChange(of: router.tab) { _ in Haptics.tap() }
        .overlay { PopupOverlay() }
        .onAppear { PopupStore.shared.start() }
        // 위젯을 누르면 biblyinsight://bible?b=John&c=3&v=16 으로 들어와 그 구절을 연다
        .onOpenURL { url in
            guard url.scheme == "biblyinsight" else { return }
            let q = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
            func val(_ k: String) -> String? { q.first { $0.name == k }?.value }
            if url.host == "bible", let b = val("b"), let c = val("c").flatMap(Int.init) {
                router.openBible(BibleRef(book: b, chapter: c, verse: val("v").flatMap(Int.init)))
            }
        }
    }
}

/// 알림을 눌렀을 때 그 구절을 연다 · 앱을 열 때 아침 말씀 알림을 다시 채운다
final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        if UserData.shared.reminderOn { Reminder.schedule(minutes: UserData.shared.reminderMinutes) }
        return true
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .sound])
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
                                withCompletionHandler completionHandler: @escaping () -> Void) {
        let info = response.notification.request.content.userInfo
        if let b = info["b"] as? String, let c = info["c"] as? Int {
            DispatchQueue.main.async { AppRouter.shared.openBible(BibleRef(book: b, chapter: c, verse: info["v"] as? Int)) }
        }
        completionHandler()
    }
}

enum AppConfig {
    static let startURL = URL(string: "https://www.biblynote.com/?source=ios")!
    static let homeURL = URL(string: "https://www.biblynote.com/app?source=ios")!
    static let userAgentSuffix = "BiblyIOS/1.0.1"
    static let site = "https://www.biblynote.com"
    /// 카카오·Apple 로그인(NativeLogin.swift). Supabase 주소는 공개 값이다.
    static let supabaseURL = "https://bmxkndkwefdgsomlznoo.supabase.co"
    static let authScheme = "com.biblynote.app"
    static let authCallback = "com.biblynote.app://auth-callback"   // Supabase 「Redirect URLs」 허용 목록에 등록

    /// 앱 안에서 여는 주소. 그 밖의 사이트는 앱 안의 사파리 화면으로 연다.
    static let appHosts: Set<String> = ["biblynote.com", "www.biblynote.com"]

    /// App Store 심사 지침(3.1.1 디지털 상품 결제 · 3.2.2 기부) 때문에 앱 안에서 열지 않는 페이지.
    /// 홈페이지 app-mode.js 도 같은 주소를 막는다(이중 안전장치).
    static let blockedPaths: Set<String> = [
        "/academy", "/support", "/booklet", "/orders", "/consult", "/start",
        "/pay-success", "/pay-fail", "/level",
        "/counsel"    // 신앙상담: 생년월일·상담 내용 등 민감한 정보를 받으므로 아이폰 앱에서는 열지 않는다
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
