import SwiftUI
import WebKit

/// 강의 탭 — 과목 목록 → 강의 목록 → 강의 보기(유튜브 재생 · 장면 · 요약 노트 · 확인 문제)
struct LecturesView: View {
    @StateObject private var course = CourseStore.shared
    @EnvironmentObject var router: AppRouter
    @State private var path = NavigationPath()

    private var groups: [String] {
        course.groups.filter { g in course.tracks.contains { ($0.group ?? "그 외") == g && !$0.freeLessons.isEmpty } }
    }

    var body: some View {
        NavigationStack(path: $path) {
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("\(course.allLessons.count)강 · 모두 무료").font(.system(size: 14, weight: .semibold)).foregroundColor(Theme.gold)
                            Text("말씀을 차근차근, 과목별로").font(Theme.serif(22, bold: true)).foregroundColor(Theme.navy)
                        }
                        .padding(.horizontal, 20)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(groups, id: \.self) { g in
                                    Button {
                                        withAnimation { proxy.scrollTo(g, anchor: .top) }
                                    } label: {
                                        Text(g).font(.system(size: 15, weight: .semibold))
                                            .padding(.horizontal, 14).padding(.vertical, 8)
                                            .background(Color.white)
                                            .foregroundColor(Theme.ink)
                                            .clipShape(Capsule())
                                            .overlay(Capsule().stroke(Theme.line))
                                    }
                                }
                            }
                            .padding(.horizontal, 20)
                        }
                        ForEach(groups, id: \.self) { g in
                            let tracks = course.tracks.filter { ($0.group ?? "그 외") == g && !$0.freeLessons.isEmpty }
                            VStack(alignment: .leading, spacing: 10) {
                                ArtBanner(image: Theme.groupArt(g), title: g,
                                          subtitle: "\(tracks.count)과목 · \(tracks.reduce(0) { $0 + $1.freeLessons.count })강")
                                ForEach(tracks) { t in
                                    NavigationLink(value: t) { trackCard(t) }.buttonStyle(.plain)
                                }
                            }
                            .padding(.horizontal, 20)
                            .id(g)
                        }
                        Color.clear.frame(height: 10)
                    }
                    .padding(.vertical, 14)
                }
                .onAppear { jump(proxy) }
                .onChange(of: router.lectureGroup) { _ in jump(proxy) }
            }
            .background(Theme.paper.ignoresSafeArea())
            .navigationTitle("강의")
            .navigationBarTitleDisplayMode(.inline)
            .refreshable { course.refresh() }
            .navigationDestination(for: Track.self) { t in TrackView(track: t) }
            .navigationDestination(for: Lesson.self) { l in LessonView(lesson: l) }
        }
        .onAppear { if !course.refreshing { course.refresh() } }
    }

    private func jump(_ proxy: ScrollViewProxy) {
        guard let g = router.lectureGroup else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            withAnimation { proxy.scrollTo(g, anchor: .top) }
            router.lectureGroup = nil
        }
    }

    private func trackCard(_ t: Track) -> some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 5) {
                if let lv = t.level, !lv.isEmpty { Text(lv).font(.system(size: 12, weight: .bold)).foregroundColor(Theme.gold) }
                Text(t.name).font(.system(size: 18, weight: .bold)).foregroundColor(Theme.ink)
                if let d = t.tagline ?? t.desc { Text(d).font(.system(size: 14)).foregroundColor(Theme.ink.opacity(0.65)).lineLimit(2) }
            }
            Spacer(minLength: 0)
            VStack(spacing: 2) {
                Text("\(t.freeLessons.count)").font(.system(size: 20, weight: .bold, design: .rounded)).foregroundColor(Theme.navy)
                Text("강").font(.system(size: 12)).foregroundColor(Theme.soft)
            }
            Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold)).foregroundColor(Theme.soft)
        }
        .card()
    }
}

struct TrackView: View {
    let track: Track
    @EnvironmentObject var user: UserData

    var body: some View {
        List {
            if let d = track.desc {
                Text(d).font(.system(size: 16)).foregroundColor(Theme.ink.opacity(0.8)).listRowBackground(Color.clear)
            }
            ForEach(Array(track.freeLessons.enumerated()), id: \.element.id) { i, l in
                NavigationLink(value: l) { LessonRow(index: i + 1, lesson: l, current: user.lastWatched?.videoId == l.videoId) }
            }
        }
        .listStyle(.plain)
        .navigationTitle(track.name)
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct LessonRow: View {
    let index: Int
    let lesson: Lesson
    var current = false

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text(String(format: "%02d", index))
                .font(.system(size: 15, weight: .bold, design: .rounded))
                .foregroundColor(current ? .white : Theme.navy)
                .frame(width: 36, height: 36)
                .background(current ? Theme.gold : Theme.navy.opacity(0.08))
                .clipShape(Circle())
            VStack(alignment: .leading, spacing: 4) {
                Text(lesson.title).font(.system(size: 17, weight: .semibold)).foregroundColor(Theme.ink).lineLimit(3)
                HStack(spacing: 6) {
                    if let d = lesson.duration { Text(d) }
                    if current { Text("· 최근에 본 강의").foregroundColor(Theme.gold) }
                }
                .font(.system(size: 13)).foregroundColor(Theme.soft)
            }
        }
        .padding(.vertical, 6)
    }
}

struct LessonView: View {
    let lesson: Lesson
    @EnvironmentObject var user: UserData
    @EnvironmentObject var router: AppRouter
    @State private var start = 0
    @State private var autoplay = false
    @State private var tab = 0
    @State private var note: LectureNote?
    @State private var quiz: [QuizItem]?
    @State private var noteFailed = false

    /// 장면 정보가 없는 강의는 「장면」 칸을 빼고 요약 노트를 먼저 보인다(빈 화면 방지).
    private var hasScenes: Bool { !(lesson.summary ?? "").isEmpty || !(lesson.chapters ?? []).isEmpty }
    private var shownTab: Int { tab == 0 && !hasScenes ? 1 : tab }

    private var track: String { CourseStore.shared.lesson(lesson.videoId)?.track.name ?? "" }

    var body: some View {
        VStack(spacing: 0) {
            YouTubePlayer(videoId: lesson.videoId, start: start, autoplay: autoplay)
                .aspectRatio(16 / 9, contentMode: .fit)
                .background(Color.black)
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text([track, lesson.duration].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " · "))
                            .font(.system(size: 13, weight: .semibold)).foregroundColor(Theme.gold)
                        Text(lesson.title).font(.system(size: 21, weight: .bold)).foregroundColor(Theme.ink)
                    }
                    Picker("", selection: Binding(get: { shownTab }, set: { tab = $0 })) {
                        if hasScenes { Text("장면").tag(0) }
                        Text("요약 노트").tag(1)
                        Text("확인 문제").tag(2)
                    }
                    .pickerStyle(.segmented)
                    switch shownTab {
                    case 0: scenes
                    case 1: noteView
                    default: quizView
                    }
                }
                .padding(20)
            }
            .background(Theme.paper)
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Theme.paper, for: .navigationBar)    // 영상의 검은 바탕이 제목 막대로 번지지 않게
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Menu {
                    Button { router.openWeb("/watch?v=\(lesson.videoId)#qna", title: "질문하기") } label: { Label("이 강의에 질문하기", systemImage: "bubble.left.and.bubble.right") }
                    ShareLink(item: URL(string: "\(AppConfig.site)/watch?v=\(lesson.videoId)")!, subject: Text(lesson.title)) {
                        Label("강의 공유", systemImage: "square.and.arrow.up")
                    }
                } label: { Image(systemName: "ellipsis.circle") }
            }
        }
        .onAppear {
            user.lastWatched = WatchRecord(videoId: lesson.videoId, title: lesson.title, track: track,
                                           duration: lesson.duration ?? "", opened: Date())
            Remote.fetch("content/notes/\(lesson.videoId).json", as: LectureNote.self) { n in note = n; noteFailed = n == nil }
            Remote.fetch("content/quiz/\(lesson.videoId).json", as: [QuizItem].self) { q in quiz = q }
        }
    }

    // MARK: 장면

    @ViewBuilder private var scenes: some View {
        if let s = lesson.summary, !s.isEmpty {
            Text(s).font(.system(size: 16)).lineSpacing(6).foregroundColor(Theme.ink.opacity(0.85)).card()
        }
        if let chs = lesson.chapters, !chs.isEmpty {
            VStack(spacing: 0) {
                ForEach(Array(chs.enumerated()), id: \.offset) { i, c in
                    Button {
                        Haptics.tap()
                        start = c.seconds
                        autoplay = true
                    } label: {
                        HStack(alignment: .firstTextBaseline, spacing: 12) {
                            Text(c.t).font(.system(size: 15, weight: .bold, design: .monospaced)).foregroundColor(Theme.gold)
                            Text(c.label).font(.system(size: 16)).foregroundColor(Theme.ink).multilineTextAlignment(.leading)
                            Spacer()
                            Image(systemName: "play.fill").font(.system(size: 11)).foregroundColor(Theme.navy.opacity(0.5))
                        }
                        .padding(.vertical, 12)
                    }
                    if i < chs.count - 1 { Divider() }
                }
            }
            .card()
        }
    }

    // MARK: 요약 노트

    @ViewBuilder private var noteView: some View {
        if let n = note {
            if !n.thesis.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("핵심 한 문장").font(.system(size: 13, weight: .bold)).foregroundColor(Theme.gold)
                    Text(n.thesis).font(.system(size: 17)).lineSpacing(7).foregroundColor(Theme.ink)
                }
                .card()
            }
            ForEach(Array(n.sections.enumerated()), id: \.offset) { i, s in
                VStack(alignment: .leading, spacing: 8) {
                    Text(String(format: "%02d", i + 1)).font(.system(size: 13, weight: .bold)).foregroundColor(Theme.gold)
                    Text(s.heading).font(.system(size: 18, weight: .bold)).foregroundColor(Theme.navy)
                    Text(s.body).font(.system(size: 16)).lineSpacing(6).foregroundColor(Theme.ink.opacity(0.9))
                    ForEach(s.points, id: \.self) { p in
                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text("•").foregroundColor(Theme.gold)
                            Text(p).font(.system(size: 15)).foregroundColor(Theme.ink.opacity(0.8))
                        }
                    }
                }
                .card()
            }
            if !n.scriptures.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    SectionTitle(text: "핵심 성구")
                    ForEach(n.scriptures, id: \.self) { s in
                        Button {
                            if let r = BibleStore.shared.parse(firstRef(s.a)) { router.openBible(r) }
                        } label: {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(s.a).font(.system(size: 15, weight: .bold)).foregroundColor(Theme.navy)
                                Text(s.b).font(.system(size: 15)).foregroundColor(Theme.ink.opacity(0.8)).multilineTextAlignment(.leading)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        Divider()
                    }
                }
                .card()
            }
            if !n.misconceptions.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    SectionTitle(text: "흔한 오해")
                    ForEach(n.misconceptions, id: \.self) { m in
                        VStack(alignment: .leading, spacing: 4) {
                            Text("✕ " + m.a).font(.system(size: 15)).foregroundColor(.red.opacity(0.75))
                            Text("○ " + m.b).font(.system(size: 15)).foregroundColor(Theme.ink)
                        }
                    }
                }
                .card()
            }
            if !n.takeaways.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    SectionTitle(text: "한눈에 정리")
                    ForEach(n.takeaways, id: \.self) { t in
                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Image(systemName: "checkmark").font(.system(size: 12, weight: .bold)).foregroundColor(Theme.gold)
                            Text(t).font(.system(size: 15)).foregroundColor(Theme.ink)
                        }
                    }
                }
                .card()
            }
            if !n.questions.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    SectionTitle(text: "묵상 · 나눔 질문")
                    ForEach(Array(n.questions.enumerated()), id: \.offset) { i, q in
                        Text("\(i + 1). \(q)").font(.system(size: 15)).foregroundColor(Theme.ink)
                    }
                }
                .card()
            }
        } else if noteFailed {
            Text("요약 노트를 불러오지 못했어요. 인터넷 연결을 확인해 주세요.").foregroundColor(Theme.soft)
        } else {
            ProgressView().frame(maxWidth: .infinity).padding()
        }
    }

    /// "요한계시록 4:5~11; 8:5" → "요한계시록 4:5"
    private func firstRef(_ s: String) -> String {
        let head = s.split(separator: ";").first.map(String.init) ?? s
        return head.replacingOccurrences(of: "~", with: "-")
    }

    // MARK: 확인 문제

    @ViewBuilder private var quizView: some View {
        if let q = quiz, !q.isEmpty {
            QuizView(items: q)
        } else if quiz == nil {
            ProgressView().frame(maxWidth: .infinity).padding()
        } else {
            Text("이 강의에는 확인 문제가 없습니다.").foregroundColor(Theme.soft)
        }
    }
}

struct QuizView: View {
    let items: [QuizItem]
    @State private var picks: [Int: Int] = [:]

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            let score = picks.filter { items[$0.key].answer == $0.value }.count
            Text(picks.count == items.count ? "\(items.count)문항 중 \(score)개 맞았어요" : "보기를 누르면 정답과 해설이 나와요 · \(picks.count)/\(items.count)")
                .font(.system(size: 14, weight: .semibold)).foregroundColor(Theme.gold)
            ForEach(Array(items.enumerated()), id: \.offset) { qi, item in
                VStack(alignment: .leading, spacing: 10) {
                    Text("Q\(qi + 1). \(item.q)").font(.system(size: 17, weight: .semibold)).foregroundColor(Theme.ink)
                    ForEach(Array(item.options.enumerated()), id: \.offset) { oi, o in
                        Button {
                            guard picks[qi] == nil else { return }
                            picks[qi] = oi
                            if oi == item.answer { Haptics.done() } else { Haptics.tap() }
                        } label: {
                            HStack(alignment: .top, spacing: 8) {
                                Text(["①", "②", "③", "④", "⑤"][min(oi, 4)])
                                Text(o).multilineTextAlignment(.leading)
                                Spacer(minLength: 0)
                            }
                            .font(.system(size: 16))
                            .foregroundColor(Theme.ink)
                            .padding(12)
                            .background(optionColor(qi, oi, item.answer))
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                            .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.line))
                        }
                        .buttonStyle(.plain)
                    }
                    if picks[qi] != nil, let e = item.explanation {
                        Text((picks[qi] == item.answer ? "정답입니다. " : "정답은 \(item.answer + 1)번입니다. ") + e)
                            .font(.system(size: 15)).foregroundColor(Theme.ink.opacity(0.85))
                            .padding(12)
                            .background(Theme.paper)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                }
                .card()
            }
            if !picks.isEmpty {
                Button("처음부터 다시 풀기") { picks = [:] }.font(.system(size: 15, weight: .semibold))
            }
        }
    }

    private func optionColor(_ qi: Int, _ oi: Int, _ answer: Int) -> Color {
        guard let p = picks[qi] else { return .white }
        if oi == answer { return Color.green.opacity(0.15) }
        if oi == p { return Color.red.opacity(0.12) }
        return .white
    }
}

/// 유튜브 재생 — 홈페이지 주소를 기준(baseURL)으로 iframe 을 띄운다(유튜브가 출처 없는 재생을 막기 때문).
struct YouTubePlayer: UIViewRepresentable {
    let videoId: String
    let start: Int
    let autoplay: Bool

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        let web = WKWebView(frame: .zero, configuration: config)
        web.scrollView.isScrollEnabled = false
        web.isOpaque = false
        web.backgroundColor = .black
        return web
    }

    func updateUIView(_ web: WKWebView, context: Context) {
        let key = "\(videoId)-\(start)-\(autoplay)"
        guard context.coordinator.loaded != key else { return }
        context.coordinator.loaded = key
        let src = "https://www.youtube.com/embed/\(videoId)?playsinline=1&rel=0&modestbranding=1&start=\(start)&autoplay=\(autoplay ? 1 : 0)"
        let html = """
        <!doctype html><html><head><meta name="viewport" content="width=device-width,initial-scale=1,maximum-scale=1">
        <style>html,body{margin:0;padding:0;background:#000;height:100%;overflow:hidden}iframe{position:absolute;inset:0;width:100%;height:100%;border:0}</style>
        </head><body><iframe src="\(src)" allow="autoplay; encrypted-media; picture-in-picture; fullscreen" allowfullscreen referrerpolicy="strict-origin-when-cross-origin"></iframe></body></html>
        """
        web.loadHTMLString(html, baseURL: URL(string: AppConfig.site))
    }

    func makeCoordinator() -> Coordinator { Coordinator() }
    final class Coordinator { var loaded = "" }
}
