import WidgetKit
import SwiftUI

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
