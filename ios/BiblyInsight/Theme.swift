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
