import WidgetKit
import SwiftUI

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
        guard let url = Bundle.main.url(forResource: "verses", withExtension: "json"),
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

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> VerseEntry { VerseEntry(date: Date(), verse: VerseSource.verse(for: Date())) }

    func getSnapshot(in context: Context, completion: @escaping (VerseEntry) -> Void) {
        completion(VerseEntry(date: Date(), verse: VerseSource.verse(for: Date())))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<VerseEntry>) -> Void) {
        let cal = Calendar.current
        let now = Date()
        var entries = [VerseEntry(date: now, verse: VerseSource.verse(for: now))]
        let start = cal.startOfDay(for: now)
        for d in 1...3 {
            if let day = cal.date(byAdding: .day, value: d, to: start) {
                entries.append(VerseEntry(date: day, verse: VerseSource.verse(for: day)))
            }
        }
        completion(Timeline(entries: entries, policy: .atEnd))
    }
}

private let navy = Color(red: 0.13, green: 0.23, blue: 0.42)
private let gold = Color(red: 0.69, green: 0.54, blue: 0.24)
private let paper = Color(red: 0.98, green: 0.97, blue: 0.94)

struct VerseWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: VerseEntry

    var body: some View {
        content
            .widgetURL(URL(string: "biblyinsight://bible?b=\(entry.verse.b)&c=\(entry.verse.c)&v=\(entry.verse.v)"))
            .widgetBackground(paper)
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
                Text("오늘의 말씀").font(.system(size: 11, weight: .bold)).foregroundColor(gold)
                Text(entry.verse.text)
                    .font(.system(size: 13, design: .serif))
                    .foregroundColor(navy)
                    .lineLimit(5)
                    .minimumScaleFactor(0.85)
                Spacer(minLength: 0)
                Text(entry.verse.ref).font(.system(size: 11, weight: .semibold)).foregroundColor(gold)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        default:
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("오늘의 말씀").font(.system(size: 12, weight: .bold)).foregroundColor(gold)
                    Spacer()
                    Text("바이블 인사이트").font(.system(size: 11, weight: .semibold)).foregroundColor(navy.opacity(0.55))
                }
                Text(entry.verse.text)
                    .font(.system(size: family == .systemLarge ? 20 : 15, design: .serif))
                    .foregroundColor(navy)
                    .lineSpacing(3)
                    .lineLimit(family == .systemLarge ? 12 : 4)
                    .minimumScaleFactor(0.8)
                Spacer(minLength: 0)
                Text("— \(entry.verse.ref)").font(.system(size: 13, weight: .semibold)).foregroundColor(gold)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }
}

extension View {
    /// iOS 17 부터는 containerBackground, 16 에서는 그냥 배경
    @ViewBuilder func widgetBackground(_ color: Color) -> some View {
        if #available(iOSApplicationExtension 17.0, *) {
            self.containerBackground(color, for: .widget)
        } else {
            self.padding().background(color)
        }
    }
}

@main
struct BiblyWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "BiblyVerse", provider: Provider()) { entry in
            VerseWidgetView(entry: entry)
        }
        .configurationDisplayName("오늘의 말씀")
        .description("하루 한 구절, 정본역 말씀을 홈 화면에서 읽습니다.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryRectangular, .accessoryInline])
    }
}
