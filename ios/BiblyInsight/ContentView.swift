import SwiftUI

/// 홈페이지 화면을 아래에서 올라오는 시트로 띄운다(로그인 · 질문방 · 내 학습 · 약관 · 회원 탈퇴).
struct WebScreen: View {
    let destination: WebDestination
    @StateObject private var model: WebModel
    @Environment(\.dismiss) private var dismiss

    init(destination: WebDestination) {
        self.destination = destination
        _model = StateObject(wrappedValue: WebModel(startURL: destination.url))
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .top) {
                Color.white.ignoresSafeArea()
                WebView(model: model)
                    .ignoresSafeArea(edges: .bottom)

                if model.progress > 0 && model.progress < 1 {
                    GeometryReader { geo in
                        Rectangle()
                            .fill(Theme.navy)
                            .frame(width: geo.size.width * model.progress, height: 2.5)
                            .animation(.easeOut(duration: 0.2), value: model.progress)
                    }
                    .frame(height: 2.5)
                    .allowsHitTesting(false)
                }

                if model.failed {
                    OfflineView { model.retry() }.transition(.opacity)
                }
            }
            .navigationTitle(destination.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("닫기") { dismiss() } }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button { model.webView?.goBack() } label: { Image(systemName: "chevron.backward") }
                        .accessibilityLabel("뒤로")
                }
            }
        }
    }
}

/// 인터넷이 끊겼을 때 보이는 화면
struct OfflineView: View {
    var retry: () -> Void

    var body: some View {
        VStack(spacing: 18) {
            Spacer()
            Image(systemName: "wifi.slash")
                .font(.system(size: 44, weight: .regular))
                .foregroundColor(Theme.navy)
            Text("인터넷에 연결할 수 없어요")
                .font(.system(size: 20, weight: .bold))
            Text("와이파이나 데이터 연결을 확인한 뒤\n다시 시도해 주세요.\n성경과 사전은 인터넷 없이도 읽을 수 있어요.")
                .font(.system(size: 15))
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            Button(action: retry) {
                Text("다시 시도")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 34)
                    .padding(.vertical, 13)
                    .background(Theme.navy)
                    .clipShape(Capsule())
            }
            .padding(.top, 6)
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.white.ignoresSafeArea())
    }
}
