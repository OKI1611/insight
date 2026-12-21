import SwiftUI

/// 홈 탭 — 오늘의 말씀 · 이어 읽기/이어 보기 · 새 강의 · 바로 가기
struct HomeView: View {
    @EnvironmentObject var router: AppRouter
    @EnvironmentObject var user: UserData
    @StateObject private var course = CourseStore.shared
    @State private var share: String?
    private let bible = BibleStore.shared

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    header
                    if let v = bible.verseOfDay() { todayVerse(v) }
                    continueRow
                    newLectures
                    groupsRow
                    shortcuts
                    Text("성경 본문 · 킹제임스 성경 정본역(正本譯) : 헤리티지 에디션")
                        .font(.system(size: 12)).foregroundColor(Theme.soft)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.bottom, 12)
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
            }
            .background(Theme.paper.ignoresSafeArea())
            // 화면을 올렸을 때 글이 시계·배터리 표시와 겹치지 않게 위쪽에 바탕을 깐다
            .safeAreaInset(edge: .top, spacing: 0) {
                Color.clear.frame(height: 0).background(Theme.paper, ignoresSafeAreaEdges: .top)
            }
            .navigationBarHidden(true)
            .refreshable { course.refresh() }
            .navigationDestination(for: Lesson.self) { l in LessonView(lesson: l) }
            .sheet(item: Binding(get: { share.map { ShareItem(text: $0) } }, set: { share = $0?.text })) { s in
                ShareSheet(items: [s.text])
            }
        }
        .onAppear { course.refresh() }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(Date.now.formatted(.dateTime.month(.wide).day().weekday(.wide).locale(Locale(identifier: "ko_KR"))))
                .font(.system(size: 14, weight: .semibold)).foregroundColor(Theme.gold)
            Text("바이블 인사이트 아카데미")
                .font(Theme.serif(25, bold: true)).foregroundColor(Theme.navy)
        }
        .padding(.top, 12)
    }

    /// 오늘의 말씀 — 위는 밝은 그림 그대로, 아래는 흰 종이 위에 명조 본문
    private func todayVerse(_ v: DailyVerse) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack(alignment: .topLeading) {
                Image("art_hero").resizable().scaledToFill()
                    .frame(height: 170).frame(maxWidth: .infinity).clipped()
                Text("오늘의 말씀")
                    .font(.system(size: 13, weight: .bold))
                    .padding(.horizontal, 12).padding(.vertical, 6)
                    .background(Color.white.opacity(0.85))
                    .foregroundColor(Theme.navy)
                    .clipShape(Capsule())
                    .padding(14)
            }
            VStack(alignment: .leading, spacing: 14) {
                Text(v.text)
                    .font(Theme.serif(20))
                    .lineSpacing(9)
                    .foregroundColor(Theme.ink)
                HStack {
                    Text(v.ref).font(.system(size: 15, weight: .bold)).foregroundColor(Theme.gold)
                    Spacer()
                    Button { share = "\(v.text)\n— \(v.ref) (정본역)" } label: {
                        Image(systemName: "square.and.arrow.up").foregroundColor(Theme.navy).padding(6)
                    }
                    .accessibilityLabel("말씀 공유")
                    Button { router.openBible(BibleRef(book: v.b, chapter: v.c, verse: v.v)) } label: {
                        Text("본문 읽기").font(.system(size: 14, weight: .bold))
                            .padding(.horizontal, 14).padding(.vertical, 8)
                            .background(Theme.navy)
                            .foregroundColor(.white)
                            .clipShape(Capsule())
                    }
                }
            }
            .padding(20)
        }
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(Theme.line))
        .shadow(color: Theme.navy.opacity(0.08), radius: 12, y: 5)
    }

    /// 과목 묶음 둘러보기 — 그림 카드
    @ViewBuilder private var groupsRow: some View {
        let groups = course.groups.filter { g in course.tracks.contains { ($0.group ?? "그 외") == g && !$0.freeLessons.isEmpty } }
        if !groups.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                SectionTitle(text: "과목 둘러보기", trailing: "전체 강의") { router.tab = .lectures }
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(groups, id: \.self) { g in
                            Button {
                                router.lectureGroup = g
                                router.tab = .lectures
                            } label: {
                                ArtBanner(image: Theme.groupArt(g), title: g,
                                          subtitle: "\(course.tracks.filter { ($0.group ?? "그 외") == g }.reduce(0) { $0 + $1.freeLessons.count })강",
                                          height: 130)
                                    .frame(width: 230)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder private var continueRow: some View {
        let read = user.lastRead
        let watched = user.lastWatched
        if read != nil || watched != nil {
            VStack(alignment: .leading, spacing: 10) {
                SectionTitle(text: "이어서")
                HStack(spacing: 12) {
                    if let r = read {
                        Button { router.openBible(r) } label: {
                            continueCard(icon: "book.fill", label: "이어 읽기", title: bible.title(BibleRef(book: r.book, chapter: r.chapter, verse: nil)))
                        }
                    }
                    if let w = watched, let l = course.lesson(w.videoId)?.lesson {
                        NavigationLink(value: l) {
                            continueCard(icon: "play.fill", label: "이어 보기", title: w.title)
                        }
                    }
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func continueCard(icon: String, label: String, title: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(label, systemImage: icon).font(.system(size: 13, weight: .bold)).foregroundColor(Theme.gold)
            Text(title).font(.system(size: 16, weight: .semibold)).foregroundColor(Theme.ink).lineLimit(2)
                .multilineTextAlignment(.leading)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, minHeight: 92, alignment: .topLeading)
        .card()
    }

    @ViewBuilder private var newLectures: some View {
        let items = Array(course.newest.prefix(6))
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                SectionTitle(text: "새 강의", trailing: "전체 보기") { router.tab = .lectures }
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(items) { item in
                            NavigationLink(value: item.lesson) {
                                VStack(alignment: .leading, spacing: 8) {
                                    AsyncImage(url: item.lesson.thumbnail) { img in
                                        img.resizable().scaledToFill()
                                    } placeholder: {
                                        Theme.navy.opacity(0.1)
                                    }
                                    .frame(width: 220, height: 124)
                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                                    Text(item.track.name).font(.system(size: 12, weight: .bold)).foregroundColor(Theme.gold).lineLimit(1)
                                    Text(item.lesson.title).font(.system(size: 15, weight: .semibold)).foregroundColor(Theme.ink)
                                        .lineLimit(2).multilineTextAlignment(.leading)
                                }
                                .frame(width: 220, alignment: .leading)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
    }

    private var shortcuts: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionTitle(text: "바로 가기")
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                shortcut("book", "성경 읽기", "정본역 · KJV 한영") { router.tab = .bible }
                shortcut("character.book.closed", "성경사전", "5,453항목") { router.tab = .dict }
                shortcut("play.rectangle", "강의 목록", "\(course.allLessons.count)강 무료") { router.tab = .lectures }
                shortcut("questionmark.bubble", "질문과 답", "말씀 질문과 답") { router.openWeb("/app-menu?p=qna", title: "질문과 답") }
                shortcut("square.grid.2x2", "주제별 성경", "주제로 읽는 말씀") { router.openWeb("/app-menu?p=themes", title: "주제별 성경") }
                shortcut("character.bubble", "바이블 잉글리시", "성경으로 영어") { router.openWeb("/app-menu?p=english", title: "바이블 잉글리시") }
            }
        }
    }

    private func shortcut(_ icon: String, _ title: String, _ sub: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 6) {
                Image(systemName: icon).font(.system(size: 22)).foregroundColor(Theme.navy)
                Text(title).font(.system(size: 16, weight: .bold)).foregroundColor(Theme.ink)
                Text(sub).font(.system(size: 13)).foregroundColor(Theme.soft)
            }
            .card()
        }
        .buttonStyle(.plain)
    }
}
