import Foundation

struct Chapter: Codable, Hashable {
    let t: String
    let label: String
    var seconds: Int {
        t.split(separator: ":").compactMap { Int($0) }.reduce(0) { $0 * 60 + $1 }
    }
}

struct Lesson: Codable, Identifiable, Hashable {
    let title: String
    let youtube: String
    let duration: String?
    let free: Bool?
    let tags: [String]?
    let summary: String?
    let added: String?
    let chapters: [Chapter]?
    var videoId: String {
        let s = youtube.split(separator: "/").last.map(String.init) ?? youtube
        if let r = s.range(of: "v=") { return String(s[r.upperBound...].prefix(11)) }
        return String(s.prefix(11))
    }
    var id: String { videoId }
    var thumbnail: URL? { URL(string: "https://i.ytimg.com/vi/\(videoId)/hqdefault.jpg") }
}

struct Track: Codable, Identifiable, Hashable {
    let name: String
    let level: String?
    let group: String?
    let desc: String?
    let tagline: String?
    let lessons: [Lesson]
    var id: String { name }
    /// 아이폰 앱은 무료 강의만 보여 준다(유료 과정 · 결제 화면 없음 — 심사 지침 3.1.1)
    var freeLessons: [Lesson] { lessons.filter { $0.free ?? true } }
}

struct LessonItem: Identifiable {
    let lesson: Lesson
    let track: Track
    var id: String { lesson.videoId + "|" + track.name }
}

struct Course: Codable {
    let title: String?
    let levels: [Track]
}

/// 강의 목록 — 홈페이지의 content/course.json 을 받아 오고, 받은 사본을 휴대폰에 둔다.
/// 인터넷이 없으면 마지막 사본(처음에는 앱에 넣은 사본)을 쓴다.
final class CourseStore: ObservableObject {
    static let shared = CourseStore()
    @Published private(set) var tracks: [Track] = []
    @Published private(set) var refreshing = false

    private var cacheURL: URL {
        FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0].appendingPathComponent("course.json")
    }

    private init() {
        if let data = try? Data(contentsOf: cacheURL), let c = try? JSONDecoder().decode(Course.self, from: data) {
            tracks = c.levels
        } else if let c = try? BibleStore.decode(Course.self, "course.json") {
            tracks = c.levels
        }
    }

    func refresh() {
        guard !refreshing, let url = URL(string: "\(AppConfig.site)/content/course.json") else { return }
        refreshing = true
        var req = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 15)
        req.setValue("BiblyIOS/1.0", forHTTPHeaderField: "User-Agent")
        URLSession.shared.dataTask(with: req) { data, _, _ in
            var fresh: [Track]?
            if let data = data, let c = try? JSONDecoder().decode(Course.self, from: data), !c.levels.isEmpty {
                try? data.write(to: self.cacheURL)
                fresh = c.levels
            }
            DispatchQueue.main.async {
                if let f = fresh { self.tracks = f }
                self.refreshing = false
            }
        }.resume()
    }

    var allLessons: [LessonItem] {
        tracks.flatMap { t in t.freeLessons.map { LessonItem(lesson: $0, track: t) } }
    }

    /// 새 강의 — added 날짜 최신순
    var newest: [LessonItem] {
        allLessons.filter { $0.lesson.added != nil }.sorted { ($0.lesson.added ?? "") > ($1.lesson.added ?? "") }
    }

    func lesson(_ videoId: String) -> LessonItem? { allLessons.first { $0.lesson.videoId == videoId } }

    var groups: [String] {
        var seen = Set<String>(), out: [String] = []
        for t in tracks { let g = t.group ?? "그 외"; if !seen.contains(g) { seen.insert(g); out.append(g) } }
        return out
    }
}

// MARK: 강의 노트 · 퀴즈 (홈페이지 content/notes · content/quiz)

struct NoteSection: Decodable, Hashable {
    let heading: String
    let body: String
    let points: [String]
    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: K.self)
        heading = (try? c.decode(String.self, forKey: .heading)) ?? ""
        body = (try? c.decode(String.self, forKey: .body)) ?? ((try? c.decode([String].self, forKey: .body))?.joined(separator: "\n") ?? "")
        points = (try? c.decode([String].self, forKey: .points)) ?? []
    }
    enum K: String, CodingKey { case heading, body, points }
}

struct NotePair: Decodable, Hashable {
    let a: String
    let b: String
    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: K.self)
        a = (try? c.decode(String.self, forKey: .ref)) ?? (try? c.decode(String.self, forKey: .term)) ?? (try? c.decode(String.self, forKey: .wrong)) ?? ""
        b = (try? c.decode(String.self, forKey: .note)) ?? (try? c.decode(String.self, forKey: .def)) ?? (try? c.decode(String.self, forKey: .right)) ?? ""
    }
    enum K: String, CodingKey { case ref, note, term, def, wrong, right }
}

struct LectureNote: Decodable {
    let thesis: String
    let overview: String
    let sections: [NoteSection]
    let scriptures: [NotePair]
    let terms: [NotePair]
    let misconceptions: [NotePair]
    let takeaways: [String]
    let application: [String]
    let questions: [String]
    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: K.self)
        thesis = (try? c.decode(String.self, forKey: .thesis)) ?? ""
        overview = (try? c.decode(String.self, forKey: .overview)) ?? ""
        sections = (try? c.decode([NoteSection].self, forKey: .sections)) ?? []
        scriptures = (try? c.decode([NotePair].self, forKey: .scriptures)) ?? []
        terms = (try? c.decode([NotePair].self, forKey: .terms)) ?? []
        misconceptions = (try? c.decode([NotePair].self, forKey: .misconceptions)) ?? []
        takeaways = (try? c.decode([String].self, forKey: .takeaways)) ?? []
        application = (try? c.decode([String].self, forKey: .application)) ?? []
        questions = (try? c.decode([String].self, forKey: .questions)) ?? []
    }
    enum K: String, CodingKey { case thesis, overview, sections, scriptures, terms, misconceptions, takeaways, application, questions }
}

struct QuizItem: Decodable, Hashable {
    let q: String
    let options: [String]
    let answer: Int
    let explanation: String?
}

enum Remote {
    static func fetch<T: Decodable>(_ path: String, as type: T.Type, done: @escaping (T?) -> Void) {
        guard let url = URL(string: "\(AppConfig.site)/\(path)") else { return done(nil) }
        let req = URLRequest(url: url, cachePolicy: .returnCacheDataElseLoad, timeoutInterval: 15)
        URLSession.shared.dataTask(with: req) { data, _, _ in
            let v = data.flatMap { try? JSONDecoder().decode(type, from: $0) }
            DispatchQueue.main.async { done(v) }
        }.resume()
    }
}
