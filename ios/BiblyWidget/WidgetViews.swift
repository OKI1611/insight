import SwiftUI
import UIKit
import WidgetKit

/// 홈 화면 · 잠금 화면 위젯 「오늘의 말씀」 — 앱과 같은 60구절을 연중 일수로 돌린다(인터넷 필요 없음).
struct VerseItem: Codable {
    let b: String
    let c: Int
    let v: Int
    let text: String
    let ref: String
}

struct VerseEntry: TimelineEntry {
    let date: Date
    let verse: VerseItem
}

enum VerseSource {
    static let all: [VerseItem] = {
        guard let url = Bundle.main.url(forResource: "verses", withExtension: "json")
                ?? Bundle.main.url(forResource: "verses", withExtension: "json", subdirectory: "Data"),
              let data = try? Data(contentsOf: url),
              let list = try? JSONDecoder().decode([VerseItem].self, from: data), !list.isEmpty else {
            return [VerseItem(b: "John", c: 3, v: 16,
                              text: "하나님이 세상을 이토록 사랑하사 그 독생자를 주셨으니, 누구든지 그를 믿는 자는 멸망하지 아니하고 영생을 얻게 하려 하심이라.",
                              ref: "요한복음 3:16")]
        }
        return list
    }()

    static func verse(for date: Date) -> VerseItem {
        let day = Calendar.current.ordinality(of: .day, in: .year, for: date) ?? 1
        return all[(day - 1) % all.count]
    }
}

let widgetNavy = Color(red: 0.13, green: 0.23, blue: 0.42)
let widgetGold = Color(red: 0.69, green: 0.54, blue: 0.24)
let widgetPaper = Color(red: 0.98, green: 0.97, blue: 0.94)

/// 앱과 같은 명조(Noto Serif KR). 위젯 묶음에도 글꼴 파일을 넣고 Info.plist 에 등록했다.
func widgetSerif(_ size: CGFloat, bold: Bool = false) -> Font {
    .custom(bold ? "NotoSerifKR-Bold" : "NotoSerifKR-Regular", size: size)
}

/// 아침 창가 그림(앱 홈과 같은 그림). 앱에서는 Assets 의 art_hero, 위젯에서는 widget_art.jpg
var widgetArt: UIImage? {
    if let p = Bundle.main.path(forResource: "widget_art", ofType: "jpg"), let i = UIImage(contentsOfFile: p) { return i }
    return UIImage(named: "art_hero")
}

struct VerseWidgetView: View {
    @Environment(\.widgetFamily) private var envFamily
    let entry: VerseEntry
    var fixedFamily: WidgetFamily? = nil      // 앱 안 미리보기에서 크기를 정해 그릴 때
    private var family: WidgetFamily { fixedFamily ?? envFamily }

    var body: some View {
        content
            .widgetURL(URL(string: "biblyinsight://bible?b=\(entry.verse.b)&c=\(entry.verse.c)&v=\(entry.verse.v)"))
            .widgetBackground(widgetPaper)
    }

    @ViewBuilder private var content: some View {
        switch family {
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 1) {
                Text(entry.verse.ref).font(.system(size: 12, weight: .bold))
                Text(entry.verse.text).font(.system(size: 12)).lineLimit(3)
            }
        case .accessoryInline:
            Text("\(entry.verse.ref) · \(entry.verse.text)")
        case .systemSmall:
            VStack(alignment: .leading, spacing: 6) {
                Text("오늘의 말씀").font(.system(size: 11, weight: .bold)).foregroundColor(widgetGold)
                Text(entry.verse.text)
                    .font(widgetSerif(14))
                    .foregroundColor(widgetNavy)
                    .lineSpacing(2)
                    .lineLimit(5)
                    .minimumScaleFactor(0.75)
                Spacer(minLength: 0)
                Text(entry.verse.ref).font(.system(size: 11, weight: .semibold)).foregroundColor(widgetGold)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        case .systemMedium:
            HStack(spacing: 14) {
                if let art = widgetArt {
                    Image(uiImage: art).resizable().scaledToFill()
                        .frame(width: 96).frame(maxHeight: .infinity).clipped()
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                VStack(alignment: .leading, spacing: 6) {
                    Text("오늘의 말씀").font(.system(size: 12, weight: .bold)).foregroundColor(widgetGold)
                    Text(entry.verse.text)
                        .font(widgetSerif(16))
                        .foregroundColor(widgetNavy)
                        .lineSpacing(3)
                        .lineLimit(4)
                        .minimumScaleFactor(0.75)
                    Spacer(minLength: 0)
                    Text("— \(entry.verse.ref)").font(.system(size: 12, weight: .semibold)).foregroundColor(widgetGold)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            }
        default:
            VStack(alignment: .leading, spacing: 12) {
                if let art = widgetArt {
                    Image(uiImage: art).resizable().scaledToFill()
                        .frame(maxWidth: .infinity).frame(height: 140).clipped()
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                HStack {
                    Text("오늘의 말씀").font(.system(size: 12, weight: .bold)).foregroundColor(widgetGold)
                    Spacer()
                    Text("바이블 인사이트").font(.system(size: 11, weight: .semibold)).foregroundColor(widgetNavy.opacity(0.55))
                }
                Text(entry.verse.text)
                    .font(widgetSerif(19))
                    .foregroundColor(widgetNavy)
                    .lineSpacing(5)
                    .lineLimit(6)
                    .minimumScaleFactor(0.7)
                Spacer(minLength: 0)
                Text("— \(entry.verse.ref)").font(.system(size: 13, weight: .semibold)).foregroundColor(widgetGold)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }
}

extension View {
    /// iOS 17 부터는 containerBackground, 16 에서는 그냥 배경
    @ViewBuilder func widgetBackground(_ color: Color) -> some View {
        if #available(iOS 17.0, *) {
            self.containerBackground(color, for: .widget)
        } else {
            self.padding().background(color)
        }
    }
}

