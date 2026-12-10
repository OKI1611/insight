import SwiftUI
import UIKit

/// 홈페이지와 같은 색 — 남색 #213a6b · 금색 #b08a3e · 따뜻한 종이색 #faf7f0
enum Theme {
    static let navy = Color(red: 0.13, green: 0.23, blue: 0.42)
    static let gold = Color(red: 0.69, green: 0.54, blue: 0.24)
    static let paper = Color(red: 0.98, green: 0.97, blue: 0.94)
    static let ink = Color(red: 0.12, green: 0.12, blue: 0.14)
    static let line = Color.black.opacity(0.08)
    static let soft = Color.black.opacity(0.55)

    /// 밑줄 색 다섯 가지
    static let marks: [String: Color] = [
        "yellow": Color(red: 1.0, green: 0.90, blue: 0.45),
        "green": Color(red: 0.72, green: 0.90, blue: 0.70),
        "blue": Color(red: 0.70, green: 0.84, blue: 1.0),
        "pink": Color(red: 1.0, green: 0.78, blue: 0.84),
        "purple": Color(red: 0.84, green: 0.78, blue: 1.0),
    ]
    static let markOrder = ["yellow", "green", "blue", "pink", "purple"]

    /// 성경 본문 · 제목용 명조(Noto Serif KR, 앱에 넣은 무료 공개 글꼴 — OFL). 고딕을 고르면 아이폰 기본 글꼴.
    static func serif(_ size: CGFloat, bold: Bool = false) -> Font {
        .custom(bold ? "NotoSerifKR-Bold" : "NotoSerifKR-Regular", size: size)
    }

    static func bibleFont(_ size: CGFloat, bold: Bool = false) -> Font {
        UserData.shared.serifBible ? serif(size, bold: bold) : .system(size: size, weight: bold ? .bold : .regular)
    }

    /// 강의 과목 묶음마다 그림(힉스필드로 만든 글자 없는 그림, Assets 의 art_*)
    static func groupArt(_ group: String) -> String {
        let map = ["신앙의 기초": "art_g1", "성경으로 더 깊이": "art_g2", "세계관과 분별": "art_g3",
                   "종말과 예언": "art_g4", "인물에게 배우다": "art_g5", "삶으로 살아내기": "art_g6",
                   "그 외": "art_g7", "교양 · 특강": "art_g8"]
        if let n = map[group] { return n }
        if group.contains("교양") { return "art_g8" }
        return "art_g7"
    }
}

/// 그림 배너 — 그림 위에 아래쪽으로 어두워지는 막을 깔고 흰 글씨
struct ArtBanner: View {
    let image: String
    let title: String
    var subtitle: String? = nil
    var height: CGFloat = 150

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            Image(image)
                .resizable()
                .scaledToFill()
                .frame(height: height)
                .frame(maxWidth: .infinity)
                .clipped()
            // 밝은 그림의 색을 살리려고 아래쪽에만 옅은 남색 그늘(글자 자리)
            LinearGradient(stops: [.init(color: .clear, location: 0.0),
                                   .init(color: .clear, location: 0.42),
                                   .init(color: Theme.navy.opacity(0.62), location: 1.0)],
                           startPoint: .top, endPoint: .bottom)
            VStack(alignment: .leading, spacing: 4) {
                if let s = subtitle {
                    Text(s).font(.system(size: 13, weight: .bold)).foregroundColor(.white.opacity(0.92))
                        .shadow(color: .black.opacity(0.35), radius: 3, y: 1)
                }
                Text(title).font(Theme.serif(23, bold: true)).foregroundColor(.white)
                    .shadow(color: .black.opacity(0.35), radius: 4, y: 1)
            }
            .padding(18)
        }
        .frame(height: height)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

enum Haptics {
    static func tap() { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
    static func done() { UINotificationFeedbackGenerator().notificationOccurred(.success) }
}

/// 카드 모양(흰 바탕 · 둥근 모서리 · 옅은 테두리)
struct CardStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Theme.line, lineWidth: 1))
    }
}

extension View {
    func card() -> some View { modifier(CardStyle()) }
}

struct SectionTitle: View {
    let text: String
    var trailing: String? = nil
    var action: (() -> Void)? = nil

    var body: some View {
        HStack {
            Text(text).font(.system(size: 19, weight: .bold)).foregroundColor(Theme.ink)
            Spacer()
            if let t = trailing, let a = action {
                Button(t, action: a).font(.system(size: 15, weight: .semibold)).foregroundColor(Theme.gold)
            }
        }
    }
}

/// 공유 시트
struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ vc: UIActivityViewController, context: Context) {}
}
