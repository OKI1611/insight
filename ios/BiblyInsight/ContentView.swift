import SwiftUI

struct ContentView: View {
    @StateObject private var model = WebModel()

    var body: some View {
        ZStack(alignment: .top) {
            Color.white.ignoresSafeArea()

            WebView(model: model)
                .ignoresSafeArea()   // 상단 상태바·하단 홈 막대 영역은 홈페이지 CSS(env(safe-area-inset-*))가 처리

            if model.progress > 0 && model.progress < 1 {
                GeometryReader { geo in
                    Rectangle()
                        .fill(Color(red: 0.13, green: 0.23, blue: 0.42))
                        .frame(width: geo.size.width * model.progress, height: 2.5)
                        .animation(.easeOut(duration: 0.2), value: model.progress)
                }
                .frame(height: 2.5)
                .allowsHitTesting(false)
            }

            if model.failed {
                OfflineView { model.retry() }
                    .transition(.opacity)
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
                .foregroundColor(Color(red: 0.13, green: 0.23, blue: 0.42))
            Text("인터넷에 연결할 수 없어요")
                .font(.system(size: 20, weight: .bold))
            Text("와이파이나 데이터 연결을 확인한 뒤\n다시 시도해 주세요.")
                .font(.system(size: 15))
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            Button(action: retry) {
                Text("다시 시도")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 34)
                    .padding(.vertical, 13)
                    .background(Color(red: 0.13, green: 0.23, blue: 0.42))
                    .clipShape(Capsule())
            }
            .padding(.top, 6)
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.white.ignoresSafeArea())
    }
}
