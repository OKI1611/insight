import SwiftUI
import UserNotifications

/// MY 탭 — 내 밑줄 · 메모 · 책갈피(휴대폰 안), 글자 크기, 아침 말씀 알림, 계정(홈페이지 화면)
struct MyView: View {
    @EnvironmentObject var router: AppRouter
    @EnvironmentObject var user: UserData
    @State private var notifDenied = false
    private let bible = BibleStore.shared

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Button { router.openWeb("/mylearning", title: "내 학습") } label: {
                        HStack(spacing: 14) {
                            Image(systemName: "person.crop.circle.fill").font(.system(size: 40)).foregroundColor(Theme.navy.opacity(0.8))
                            VStack(alignment: .leading, spacing: 3) {
                                Text("로그인 · 내 학습").font(.system(size: 18, weight: .bold)).foregroundColor(Theme.ink)
                                Text("강의는 로그인 없이 볼 수 있어요. 질문을 남기거나 학습 기록을 저장할 때만 로그인합니다.")
                                    .font(.system(size: 13)).foregroundColor(Theme.soft)
                            }
                        }
                        .padding(.vertical, 6)
                    }
                }

                Section("내 성경") {
                    NavigationLink { MarkList(title: "밑줄", items: user.highlighted) } label: {
                        row("highlighter", "밑줄", user.highlighted.count)
                    }
                    NavigationLink { MarkList(title: "메모", items: user.noted) } label: {
                        row("note.text", "메모", user.noted.count)
                    }
                    NavigationLink { MarkList(title: "책갈피", items: user.bookmarks) } label: {
                        row("bookmark", "책갈피", user.bookmarks.count)
                    }
                }

                Section {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Label("성경 글자 크기", systemImage: "textformat.size")
                            Spacer()
                            Text("\(Int(user.fontSize))").foregroundColor(Theme.soft)
                        }
                        Slider(value: $user.fontSize, in: 14...32, step: 1)
                        Picker("글꼴", selection: $user.serifBible) {
                            Text("명조체").tag(true)
                            Text("고딕체").tag(false)
                        }
                        .pickerStyle(.segmented)
                        Text("태초에 말씀이 계셨고 그 말씀이 하나님과 함께 계셨으며")
                            .font(Theme.bibleFont(user.fontSize))
                            .foregroundColor(Theme.ink)
                    }
                    .padding(.vertical, 4)
                    Toggle(isOn: Binding(get: { user.reminderOn }, set: { setReminder($0) })) {
                        Label("아침 말씀 알림", systemImage: "bell")
                    }
                    if user.reminderOn {
                        DatePicker("알림 시각", selection: Binding(get: { reminderDate }, set: { setTime($0) }), displayedComponents: .hourAndMinute)
                    }
                    if notifDenied {
                        Text("알림이 꺼져 있어요. 아이폰 「설정 → 알림 → 바이블 인사이트 아카데미」에서 켜 주세요.")
                            .font(.footnote).foregroundColor(.red.opacity(0.8))
                    }
                } header: { Text("읽기 · 알림") }

                Section {
                    webRow("questionmark.bubble", "질문과 답", "/app-menu?p=qna")
                    webRow("bubble.left.and.bubble.right", "수강생 질문방", "/app-menu?p=board")
                    webRow("square.grid.2x2", "주제별 성경", "/app-menu?p=themes")
                    webRow("character.bubble", "바이블 잉글리시", "/app-menu?p=english")
                    webRow("text.book.closed", "성경 번역 이야기", "/app-menu?p=notes")
                    webRow("folder", "자료실", "/app-menu?p=resources")
                    webRow("megaphone", "공지사항", "/app-menu?p=notices")
                    webRow("books.vertical", "저자의 책", "/app-menu?p=books")
                    webRow("magnifyingglass", "전체 검색", "/app-menu?p=search")
                } header: { Text("더 많은 코너") }

                Section("앱 정보") {
                    webRow("doc.text", "이용약관", "/terms")
                    webRow("lock.shield", "개인정보처리방침", "/privacy")
                    webRow("person.crop.circle.badge.xmark", "차단 관리 · 회원 탈퇴", "/mylearning")
                    Link(destination: URL(string: "mailto:contact@biblynote.com")!) {
                        Label("문의 · contact@biblynote.com", systemImage: "envelope")
                    }
                    HStack {
                        Text("버전")
                        Spacer()
                        Text(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "")
                            .foregroundColor(Theme.soft)
                    }
                }
            }
            .navigationTitle("MY")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private func row(_ icon: String, _ title: String, _ count: Int) -> some View {
        HStack {
            Label(title, systemImage: icon)
            Spacer()
            Text("\(count)").foregroundColor(Theme.soft)
        }
    }

    private func webRow(_ icon: String, _ title: String, _ path: String) -> some View {
        Button { router.openWeb(path, title: title) } label: {
            Label(title, systemImage: icon).foregroundColor(Theme.ink)
        }
    }

    // MARK: 아침 말씀 알림(휴대폰 안에서 예약 — 서버 없음)

    private var reminderDate: Date {
        Calendar.current.date(bySettingHour: user.reminderMinutes / 60, minute: user.reminderMinutes % 60, second: 0, of: Date()) ?? Date()
    }

    private func setTime(_ d: Date) {
        let c = Calendar.current.dateComponents([.hour, .minute], from: d)
        user.reminderMinutes = (c.hour ?? 7) * 60 + (c.minute ?? 0)
        Reminder.schedule(minutes: user.reminderMinutes)
    }

    private func setReminder(_ on: Bool) {
        if !on {
            user.reminderOn = false
            Reminder.cancel()
            return
        }
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { ok, _ in
            DispatchQueue.main.async {
                notifDenied = !ok
                user.reminderOn = ok
                if ok { Reminder.schedule(minutes: user.reminderMinutes) }
            }
        }
    }
}

enum Reminder {
    /// 앞으로 30일 치 말씀을 날짜별로 예약한다(매일 다른 구절). 앱을 열 때마다 다시 채운다.
    static func schedule(minutes: Int) {
        let center = UNUserNotificationCenter.current()
        cancel()
        let cal = Calendar.current
        for d in 0..<30 {
            guard let day = cal.date(byAdding: .day, value: d, to: Date()),
                  let fire = cal.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: day),
                  fire > Date(),
                  let v = BibleStore.shared.verseOfDay(day) else { continue }
            let content = UNMutableNotificationContent()
            content.title = "오늘의 말씀 · \(v.ref)"
            content.body = v.text
            content.sound = .default
            content.userInfo = ["b": v.b, "c": v.c, "v": v.v]
            let comps = cal.dateComponents([.year, .month, .day, .hour, .minute], from: fire)
            let req = UNNotificationRequest(identifier: "verse-\(d)",
                                            content: content,
                                            trigger: UNCalendarNotificationTrigger(dateMatching: comps, repeats: false))
            center.add(req)
        }
    }

    static func cancel() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: (0..<30).map { "verse-\($0)" })
    }
}

struct MarkList: View {
    let title: String
    let items: [VerseMark]
    @EnvironmentObject var router: AppRouter
    @EnvironmentObject var user: UserData

    var body: some View {
        List {
            if items.isEmpty {
                Text("아직 없습니다. 성경 탭에서 절을 누르면 \(title)을(를) 남길 수 있어요.")
                    .foregroundColor(Theme.soft)
            }
            ForEach(items) { m in
                Button { router.openBible(m.ref) } label: {
                    VStack(alignment: .leading, spacing: 5) {
                        HStack(spacing: 6) {
                            if let c = m.color, let col = Theme.marks[c] { Circle().fill(col).frame(width: 10, height: 10) }
                            Text(BibleStore.shared.title(m.ref)).font(.system(size: 14, weight: .bold)).foregroundColor(Theme.gold)
                        }
                        Text(verseText(m)).font(.system(size: 16)).foregroundColor(Theme.ink).lineLimit(3)
                        if let n = m.note, !n.isEmpty {
                            Text(n).font(.system(size: 14)).foregroundColor(Theme.navy)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
            .onDelete { idx in
                for i in idx {
                    let m = items[i]
                    user.update(m.ref) { mk in
                        switch title {
                        case "밑줄": mk.color = nil
                        case "메모": mk.note = nil
                        default: mk.bookmarked = false
                        }
                    }
                }
            }
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func verseText(_ m: VerseMark) -> String {
        let vs = BibleStore.shared.korean(m.book, m.chapter)
        return m.verse - 1 < vs.count ? vs[m.verse - 1] : ""
    }
}
