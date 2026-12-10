import Foundation

struct BibleBook: Codable, Identifiable, Hashable {
    let file: String
    let ko: String
    let en: String
    let ch: Int
    let t: String          // "ot" | "nt"
    let abbr: String
    let names: [String]
    var id: String { file }
}

struct BibleRef: Hashable, Codable, Identifiable {
    var book: String       // 파일 이름(Genesis …)
    var chapter: Int
    var verse: Int?        // 처음 보일 절
    var id: String { "\(book)-\(chapter)-\(verse ?? 0)" }
}

struct DailyVerse: Codable, Hashable {
    let b: String
    let c: Int
    let v: Int
    let text: String
    let ref: String
}

/// 앱 안에 넣은 성경 데이터(Data 폴더)를 읽는다. 장 단위로 메모리에 잡아 둔다.
final class BibleStore {
    static let shared = BibleStore()

    let books: [BibleBook]
    private let byFile: [String: BibleBook]
    private let byName: [String: BibleBook]
    private var krCache: [String: [String: [String]]] = [:]
    private var kjvCache: [String: [String: [String]]] = [:]
    private lazy var headingMap: [String: [String: [HeadingItem]]] = Self.loadHeadings()
    lazy var dailyVerses: [DailyVerse] = (try? Self.decode([DailyVerse].self, "verses.json")) ?? []

    static var dataURL: URL { Bundle.main.url(forResource: "Data", withExtension: nil) ?? Bundle.main.bundleURL }

    static func decode<T: Decodable>(_ type: T.Type, _ path: String) throws -> T {
        let data = try Data(contentsOf: dataURL.appendingPathComponent(path))
        return try JSONDecoder().decode(type, from: data)
    }

    private init() {
        books = (try? Self.decode([BibleBook].self, "books.json")) ?? []
        var f: [String: BibleBook] = [:], n: [String: BibleBook] = [:]
        for b in books {
            f[b.file] = b
            for name in b.names { n[name] = b }
        }
        byFile = f
        byName = n
    }

    func book(_ file: String) -> BibleBook? { byFile[file] }

    private let lock = NSLock()   // 본문 검색은 뒤에서(다른 스레드) 읽으므로 잠금

    func korean(_ file: String, _ chapter: Int) -> [String] {
        lock.lock(); defer { lock.unlock() }
        if krCache[file] == nil { krCache[file] = try? Self.decode([String: [String]].self, "kr/\(file).json") }
        return krCache[file]?[String(chapter)] ?? []
    }

    func english(_ file: String, _ chapter: Int) -> [String] {
        lock.lock(); defer { lock.unlock() }
        if kjvCache[file] == nil { kjvCache[file] = try? Self.decode([String: [String]].self, "kjv/\(file).json") }
        return kjvCache[file]?[String(chapter)] ?? []
    }

    /// 소제목: 절 번호 → 제목
    func headings(_ file: String, _ chapter: Int) -> [Int: String] {
        var out: [Int: String] = [:]
        for item in headingMap[file]?[String(chapter)] ?? [] { out[item.verse] = item.title }
        return out
    }

    func title(_ ref: BibleRef) -> String {
        let name = book(ref.book)?.ko ?? ref.book
        if let v = ref.verse { return "\(name) \(ref.chapter):\(v)" }
        return "\(name) \(ref.chapter)장"
    }

    /// "마26:15", "살전 4:16-17", "요한복음 3:16" 같은 표기를 성경 위치로 바꾼다.
    func parse(_ text: String) -> BibleRef? {
        let s = text.trimmingCharacters(in: .whitespaces)
        var name = ""
        var rest = Substring(s)
        // 앞의 숫자(1·2·3) + 한글/영문 이름
        while let c = rest.first, (c.isLetter || (name.isEmpty && c.isNumber)) {
            name.append(c)
            rest = rest.dropFirst()
        }
        rest = rest.drop(while: { $0 == " " })
        guard let b = byName[name] else { return nil }
        let nums = rest.split(whereSeparator: { !$0.isNumber }).compactMap { Int($0) }
        guard let ch = nums.first, ch >= 1, ch <= b.ch else { return nil }
        let verse = nums.count > 1 ? nums[1] : nil
        return BibleRef(book: b.file, chapter: ch, verse: verse)
    }

    /// 오늘의 말씀 — 연중 일수 기준으로 돌린다(홈페이지 앱 홈과 같은 규칙)
    func verseOfDay(_ date: Date = Date()) -> DailyVerse? {
        guard !dailyVerses.isEmpty else { return nil }
        let day = Calendar.current.ordinality(of: .day, in: .year, for: date) ?? 1
        return dailyVerses[(day - 1) % dailyVerses.count]
    }

    private static func loadHeadings() -> [String: [String: [HeadingItem]]] {
        // headings.json: {"Genesis": {"1": [[1, "천지 창조"], [26, "…"]]}}
        guard let data = try? Data(contentsOf: dataURL.appendingPathComponent("headings.json")),
              let raw = try? JSONDecoder().decode([String: [String: [HeadingItem]]].self, from: data) else { return [:] }
        return raw
    }
}

/// 소제목 한 줄 [절, "제목"] 을 읽기 위한 도우미 — 배열 안에 숫자와 글자가 섞여 있다.
struct HeadingItem: Decodable {
    let verse: Int
    let title: String
    init(from decoder: Decoder) throws {
        var c = try decoder.unkeyedContainer()
        verse = try c.decode(Int.self)
        title = try c.decode(String.self)
    }
}
