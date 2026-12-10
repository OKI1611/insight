import SwiftUI
import WidgetKit

/// 위젯 미리보기 — 자동 화면 검사(실행 인수 -shotWidget YES)에서만 열린다. 위젯과 같은 보기 코드(WidgetViews.swift)로 그린다.
struct WidgetPreviewScreen: View {
    private let entry = VerseEntry(date: Date(), verse: VerseSource.verse(for: Date()))

    var body: some View {
        ScrollView {
            VStack(spacing: 22) {
                Text("홈 화면 위젯 「오늘의 말씀」").font(.system(size: 17, weight: .bold)).foregroundColor(.white)
                HStack(spacing: 22) {
                    tile(.systemSmall, w: 170, h: 170)
                    Spacer(minLength: 0)
                }
                tile(.systemMedium, w: 364, h: 170)
                tile(.systemLarge, w: 364, h: 382)
                Text("잠금 화면").font(.system(size: 15, weight: .semibold)).foregroundColor(.white.opacity(0.85))
                VerseWidgetView(entry: entry, fixedFamily: .accessoryRectangular)
                    .foregroundColor(.white)
                    .frame(width: 170, height: 76, alignment: .leading)
                    .padding(8)
                    .background(Color.white.opacity(0.18))
                    .clipShape(RoundedRectangle(cornerRadius: 14))
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 40)
        }
        .background(
            LinearGradient(colors: [Color(red: 0.55, green: 0.70, blue: 0.86), Color(red: 0.86, green: 0.78, blue: 0.86)],
                           startPoint: .top, endPoint: .bottom).ignoresSafeArea()
        )
    }

    private func tile(_ f: WidgetFamily, w: CGFloat, h: CGFloat) -> some View {
        VerseWidgetView(entry: entry, fixedFamily: f)
            .padding(16)
            .frame(width: w, height: h)
            .background(widgetPaper)
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .shadow(color: .black.opacity(0.15), radius: 10, y: 4)
    }
}
