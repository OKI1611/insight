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
                .font(.system(size: 24, weight: .bold, design: .serif)).foregroundColor(Theme.navy)
        }
        .padding(.top, 12)
    }

    private func todayVerse(_ v: DailyVerse) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("오늘의 말씀").font(.system(size: 13, weight: .bold)).foregroundColor(Theme.gold)
            Text(v.text)
                .font(.system(size: 21, design: .serif))
                .lineSpacing(9)
                .foregroundColor(.white)
            HStack {
                Text(v.ref).font(.system(size: 15, weight: .semibold)).foregroundColor(.white.opacity(0.85))
                Spacer()
                Button { share = "\(v.text)\n— \(v.ref) (정본역)" } label: {
                    Image(systemName: "square.and.arrow.up").foregroundColor(.white.opacity(0.85)).padding(6)
                }
                .accessibilityLabel("말씀 공유")
                Button { router.openBible(BibleRef(book: v.b, chapter: v.c, verse: v.v)) } label: {
                    Text("본문 읽기").font(.system(size: 14, weight: .bold))
                        .padding(.horizontal, 14).padding(.vertical, 8)
                        .background(Theme.gold)
                        .foregroundColor(.white)
                        .clipShape(Capsule())
                }
            }
        }
        .padding(22)
        .background(LinearGradient(colors: [Theme.navy, Theme.navy.opacity(0.88)], startPoint: .topLeading, endPoint: .bottomTrailing))
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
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
                shortcut("questionmark.bubble", "질의응답", "말씀 질문과 답") { router.openWeb("/qna", title: "질의응답") }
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
