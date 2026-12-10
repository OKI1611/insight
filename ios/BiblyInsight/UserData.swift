import Foundation
import SwiftUI

/// 밑줄 · 메모 · 책갈피 · 읽던 곳 · 글자 크기 · 알림 설정.
/// 모두 이 휴대폰 안(UserDefaults)에만 저장된다 — 서버로 보내지 않는다.
struct VerseMark: Codable, Identifiable, Hashable {
    var book: String
    var chapter: Int
    var verse: Int
    var color: String?      // 밑줄 색(없으면 밑줄 없음)
    var note: String?       // 메모
    var bookmarked: Bool
    var updated: Date
    var id: String { "\(book)-\(chapter)-\(verse)" }
    var ref: BibleRef { BibleRef(book: book, chapter: chapter, verse: verse) }
}

struct WatchRecord: Codable, Hashable {
    var videoId: String
    var title: String
    var track: String
    var duration: String
    var opened: Date
}

enum BibleMode: String, CaseIterable, Codable {
    case korean, both, english
    var label: String {
        switch self {
        case .korean: return "한글"
        case .both: return "한영"
        case .english: return "영어"
        }
    }
}

final class UserData: ObservableObject {
    static let shared = UserData()
    private let store = UserDefaults.standard

    @Published var marks: [String: VerseMark] = [:] { didSet { save(marks, "marks") } }
    @Published var lastRead: BibleRef? { didSet { save(lastRead, "lastRead") } }
    @Published var lastWatched: WatchRecord? { didSet { save(lastWatched, "lastWatched") } }
    @Published var bibleMode: BibleMode = .korean { didSet { save(bibleMode, "bibleMode") } }
    /// 본문 글자 크기(pt). 40~70대 기준으로 19 부터 시작
    @Published var fontSize: Double = 19 { didSet { store.set(fontSize, forKey: "fontSize") } }
    /// 성경 본문 글꼴: 명조(true) · 고딕(false)
    @Published var serifBible = true { didSet { store.set(serifBible, forKey: "serifBible") } }
    @Published var reminderOn = false { didSet { store.set(reminderOn, forKey: "reminderOn") } }
    @Published var reminderMinutes = 7 * 60 { didSet { store.set(reminderMinutes, forKey: "reminderMinutes") } }

    private init() {
        marks = load([String: VerseMark].self, "marks") ?? [:]
        lastRead = load(BibleRef.self, "lastRead")
        lastWatched = load(WatchRecord.self, "lastWatched")
        bibleMode = load(BibleMode.self, "bibleMode") ?? .korean
        let fs = store.double(forKey: "fontSize")
        fontSize = fs > 0 ? fs : 19
        serifBible = store.object(forKey: "serifBible") == nil ? true : store.bool(forKey: "serifBible")
        reminderOn = store.bool(forKey: "reminderOn")
        let rm = store.integer(forKey: "reminderMinutes")
        reminderMinutes = store.object(forKey: "reminderMinutes") == nil ? 7 * 60 : rm
    }

    // MARK: 밑줄 · 메모 · 책갈피

    func mark(_ ref: BibleRef) -> VerseMark? {
        guard let v = ref.verse else { return nil }
        return marks["\(ref.book)-\(ref.chapter)-\(v)"]
    }

    func update(_ ref: BibleRef, _ change: (inout VerseMark) -> Void) {
        guard let v = ref.verse else { return }
        let key = "\(ref.book)-\(ref.chapter)-\(v)"
        var m = marks[key] ?? VerseMark(book: ref.book, chapter: ref.chapter, verse: v,
                                         color: nil, note: nil, bookmarked: false, updated: Date())
        change(&m)
        m.updated = Date()
        let empty = m.color == nil && (m.note ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !m.bookmarked
        if empty { marks.removeValue(forKey: key) } else { marks[key] = m }
    }

    var highlighted: [VerseMark] { marks.values.filter { $0.color != nil }.sorted { $0.updated > $1.updated } }
    var noted: [VerseMark] { marks.values.filter { !($0.note ?? "").isEmpty }.sorted { $0.updated > $1.updated } }
    var bookmarks: [VerseMark] { marks.values.filter { $0.bookmarked }.sorted { $0.updated > $1.updated } }

    // MARK: 저장 도우미

    private func save<T: Encodable>(_ value: T?, _ key: String) {
        guard let value = value else { store.removeObject(forKey: key); return }
        if let data = try? JSONEncoder().encode(value) { store.set(data, forKey: key) }
    }

    private func load<T: Decodable>(_ type: T.Type, _ key: String) -> T? {
        guard let data = store.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }
}
