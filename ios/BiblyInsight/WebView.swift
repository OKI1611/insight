import SwiftUI
import WebKit
import SafariServices

final class WebModel: ObservableObject {
    @Published var progress: Double = 0
    @Published var failed = false
    @Published var title = ""
    weak var webView: WKWebView?
    let startURL: URL

    init(startURL: URL = AppConfig.startURL) { self.startURL = startURL }

    func retry() {
        failed = false
        guard let w = webView else { return }
        if w.url == nil { w.load(URLRequest(url: startURL)) } else { w.reload() }
    }
}

struct WebView: UIViewRepresentable {
    @ObservedObject var model: WebModel

    func makeCoordinator() -> Coordinator { Coordinator(model: model) }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.applicationNameForUserAgent = AppConfig.userAgentSuffix
        config.allowsInlineMediaPlayback = true            // 유튜브 강의를 화면 안에서 재생
        config.mediaTypesRequiringUserActionForPlayback = []
        config.websiteDataStore = .default()               // 로그인 유지(localStorage)
        // 안드로이드 앱용 화면(app-shell)의 위 제목 막대·아래 탭 막대는 아이폰 앱의 탭·제목과 겹치므로 숨긴다
        let css = "#appTabs,#appBar{display:none!important}:root:root body{padding-bottom:calc(20px + env(safe-area-inset-bottom))!important}"
        let js = "(function(){var s=document.createElement('style');s.textContent='\(css)';(document.head||document.documentElement).appendChild(s);})();"
        config.userContentController.addUserScript(WKUserScript(source: js, injectionTime: .atDocumentEnd, forMainFrameOnly: true))
        // 카카오·Apple 로그인 다리 — 홈페이지 app-mode.js 가 이 표시를 보고 ios-login.js 를 불러온다(1.0 에는 없음)
        config.userContentController.addUserScript(WKUserScript(source: "window.BIBLY_NATIVE_LOGIN=1;", injectionTime: .atDocumentStart, forMainFrameOnly: true))
        config.userContentController.add(context.coordinator.login, name: "biblyLogin")

        let web = WKWebView(frame: .zero, configuration: config)
        web.navigationDelegate = context.coordinator
        web.uiDelegate = context.coordinator
        web.allowsBackForwardNavigationGestures = true     // 화면 왼쪽 끝을 밀어 뒤로 가기
        web.scrollView.contentInsetAdjustmentBehavior = .never
        web.isOpaque = false
        web.backgroundColor = .white
        #if DEBUG
        if #available(iOS 16.4, *) { web.isInspectable = true }
        #endif

        let refresh = UIRefreshControl()
        refresh.addTarget(context.coordinator, action: #selector(Coordinator.pullToRefresh(_:)), for: .valueChanged)
        web.scrollView.refreshControl = refresh

        context.coordinator.observe(web)
        context.coordinator.login.webView = web
        model.webView = web
        web.load(URLRequest(url: model.startURL))
        return web
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}

    // MARK: - Coordinator

    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate, WKDownloadDelegate {
        let model: WebModel
        let login = NativeLogin()
        private var progressObs: NSKeyValueObservation?
        private var downloads: [WKDownload: URL] = [:]

        init(model: WebModel) { self.model = model }

        func observe(_ web: WKWebView) {
            progressObs = web.observe(\.estimatedProgress, options: [.new]) { [weak self] w, _ in
                DispatchQueue.main.async { self?.model.progress = w.estimatedProgress }
            }
        }

        @objc func pullToRefresh(_ sender: UIRefreshControl) {
            model.webView?.reload()
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { sender.endRefreshing() }
        }

        // MARK: 주소 이동 규칙

        func webView(_ webView: WKWebView,
                     decidePolicyFor action: WKNavigationAction,
                     decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            guard let url = action.request.url else { return decisionHandler(.cancel) }
            let scheme = (url.scheme ?? "").lowercased()

            if action.shouldPerformDownload { return decisionHandler(.download) }

            if ["tel", "mailto", "sms", "kakaotalk", "itms-apps"].contains(scheme) {
                UIApplication.shared.open(url)
                return decisionHandler(.cancel)
            }
            if ["about", "blob", "data", "javascript"].contains(scheme) { return decisionHandler(.allow) }

            // 유튜브 영상 같은 페이지 안의 틀(iframe)은 그대로 허용
            if let frame = action.targetFrame, !frame.isMainFrame { return decisionHandler(.allow) }

            if AppConfig.isAppHost(url.host) {
                if AppConfig.isBlocked(url) {             // 결제·후원 페이지는 앱 안에서 열지 않는다
                    return decisionHandler(.cancel)
                }
                if action.targetFrame == nil {            // target=_blank → 같은 화면에서
                    webView.load(action.request)
                    return decisionHandler(.cancel)
                }
                return decisionHandler(.allow)
            }

            // 다른 사이트(유튜브 앱 링크·서점·블로그 등)는 앱 안의 사파리 화면으로
            if scheme == "http" || scheme == "https" { openInSafari(url) } else { UIApplication.shared.open(url) }
            decisionHandler(.cancel)
        }

        func webView(_ webView: WKWebView,
                     decidePolicyFor response: WKNavigationResponse,
                     decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void) {
            decisionHandler(response.canShowMIMEType ? .allow : .download)
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            model.failed = false
            model.title = webView.title ?? ""
            webView.scrollView.refreshControl?.endRefreshing()
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            handle(error)
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            handle(error)
        }

        private func handle(_ error: Error) {
            model.webView?.scrollView.refreshControl?.endRefreshing()
            let e = error as NSError
            if e.domain == NSURLErrorDomain && e.code == NSURLErrorCancelled { return }
            if e.domain == "WebKitErrorDomain" && e.code == 102 { return }   // 다운로드로 바뀐 이동
            let offline: Set<Int> = [NSURLErrorNotConnectedToInternet, NSURLErrorNetworkConnectionLost,
                                     NSURLErrorTimedOut, NSURLErrorCannotFindHost, NSURLErrorCannotConnectToHost,
                                     NSURLErrorDNSLookupFailed, NSURLErrorDataNotAllowed]
            if e.domain == NSURLErrorDomain && offline.contains(e.code) { model.failed = true }
        }

        func webViewWebContentProcessDidTerminate(_ webView: WKWebView) { webView.reload() }

        // MARK: 새 창(target=_blank, window.open)

        func webView(_ webView: WKWebView,
                     createWebViewWith configuration: WKWebViewConfiguration,
                     for action: WKNavigationAction,
                     windowFeatures: WKWindowFeatures) -> WKWebView? {
            if let url = action.request.url {
                if AppConfig.isAppHost(url.host) {
                    if !AppConfig.isBlocked(url) { webView.load(URLRequest(url: url)) }
                } else if ["http", "https"].contains((url.scheme ?? "").lowercased()) {
                    openInSafari(url)
                }
            }
            return nil
        }

        // MARK: alert / confirm / prompt (회원 탈퇴 확인 등)

        func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String,
                     initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping () -> Void) {
            let a = UIAlertController(title: nil, message: message, preferredStyle: .alert)
            a.addAction(UIAlertAction(title: "확인", style: .default) { _ in completionHandler() })
            present(a) { completionHandler() }
        }

        func webView(_ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String,
                     initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (Bool) -> Void) {
            let a = UIAlertController(title: nil, message: message, preferredStyle: .alert)
            a.addAction(UIAlertAction(title: "취소", style: .cancel) { _ in completionHandler(false) })
            a.addAction(UIAlertAction(title: "확인", style: .default) { _ in completionHandler(true) })
            present(a) { completionHandler(false) }
        }

        func webView(_ webView: WKWebView, runJavaScriptTextInputPanelWithPrompt prompt: String,
                     defaultText: String?, initiatedByFrame frame: WKFrameInfo,
                     completionHandler: @escaping (String?) -> Void) {
            let a = UIAlertController(title: nil, message: prompt, preferredStyle: .alert)
            a.addTextField { $0.text = defaultText }
            a.addAction(UIAlertAction(title: "취소", style: .cancel) { _ in completionHandler(nil) })
            a.addAction(UIAlertAction(title: "확인", style: .default) { _ in completionHandler(a.textFields?.first?.text) })
            present(a) { completionHandler(nil) }
        }

        // MARK: 파일 내려받기(요약 노트 PDF 등) → 공유 시트로 저장

        func webView(_ webView: WKWebView, navigationAction: WKNavigationAction, didBecome download: WKDownload) {
            download.delegate = self
        }

        func webView(_ webView: WKWebView, navigationResponse: WKNavigationResponse, didBecome download: WKDownload) {
            download.delegate = self
        }

        func download(_ download: WKDownload, decideDestinationUsing response: URLResponse,
                      suggestedFilename: String, completionHandler: @escaping (URL?) -> Void) {
            let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            let dest = dir.appendingPathComponent(suggestedFilename.isEmpty ? "download" : suggestedFilename)
            downloads[download] = dest
            completionHandler(dest)
        }

        func downloadDidFinish(_ download: WKDownload) {
            guard let url = downloads.removeValue(forKey: download) else { return }
            DispatchQueue.main.async {
                let share = UIActivityViewController(activityItems: [url], applicationActivities: nil)
                self.present(share, fallback: nil)
            }
        }

        func download(_ download: WKDownload, didFailWithError error: Error, resumeData: Data?) {
            downloads.removeValue(forKey: download)
        }

        // MARK: 화면 띄우기 도우미

        private func openInSafari(_ url: URL) {
            let vc = SFSafariViewController(url: url)
            vc.preferredControlTintColor = UIColor(red: 0.13, green: 0.23, blue: 0.42, alpha: 1)
            present(vc, fallback: nil)
        }

        private func present(_ vc: UIViewController, fallback: (() -> Void)?) {
            guard let top = Self.topViewController() else { fallback?(); return }
            if let pop = vc.popoverPresentationController {
                pop.sourceView = top.view
                pop.sourceRect = CGRect(x: top.view.bounds.midX, y: top.view.bounds.maxY - 40, width: 1, height: 1)
            }
            top.present(vc, animated: true)
        }

        static func topViewController() -> UIViewController? {
            let scene = UIApplication.shared.connectedScenes
                .compactMap { $0 as? UIWindowScene }
                .first { $0.activationState == .foregroundActive } ?? UIApplication.shared.connectedScenes.first as? UIWindowScene
            var top = scene?.windows.first { $0.isKeyWindow }?.rootViewController ?? scene?.windows.first?.rootViewController
            while let next = top?.presentedViewController { top = next }
            return top
        }
    }
}
