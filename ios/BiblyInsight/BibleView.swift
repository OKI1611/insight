import SwiftUI
import UIKit

/// 성경 탭 — 정본역 한글 · KJV 영어, 소제목, 글자 크기, 절을 눌러 밑줄 · 메모 · 책갈피 · 복사 · 공유.
struct BibleView: View {
    @EnvironmentObject var router: AppRouter
    @EnvironmentObject var user: UserData
    private let store = BibleStore.shared

    @State private var ref = BibleRef(book: "John", chapter: 3, verse: nil)
    @State private var showPicker = false
    @State private var showSearch = false
    @State private var selected: Int?          // 누른 절
    @State private var noteDraft = ""
    @State private var editingNote = false
    @State private var shareText: String?
    @State private var focusVerse: Int?

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                modeBar
                Divider()
                chapterBody
            }
            .background(Theme.paper.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Button { showPicker = true } label: {
                        HStack(spacing: 4) {
                            Text(store.title(BibleRef(book: ref.book, chapter: ref.chapter, verse: nil)))
                                .font(.system(size: 18, weight: .bold)).foregroundColor(Theme.ink)
                            Image(systemName: "chevron.down").font(.system(size: 12, weight: .bold)).foregroundColor(Theme.soft)
                        }
                    }
                    .accessibilityIdentifier("biblePicker")
                }
                ToolbarItem(placement: .navigationBarLeading) {
                    Button { showSearch = true } label: { Image(systemName: "magnifyingglass") }
                        .accessibilityLabel("본문 검색")
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Menu {
                        Button { user.serifBible.toggle() } label: { Label(user.serifBible ? "고딕체로 보기" : "명조체로 보기", systemImage: "textformat") }
                        Button { user.fontSize = min(user.fontSize + 2, 32) } label: { Label("글자 크게", systemImage: "textformat.size.larger") }
                        Button { user.fontSize = max(user.fontSize - 2, 14) } label: { Label("글자 작게", systemImage: "textformat.size.smaller") }
                    } label: { Image(systemName: "textformat.size") }
                    .accessibilityLabel("글자 크기")
                }
            }
            .sheet(isPresented: $showPicker) {
                BookPicker(current: ref) { picked in
                    go(picked)
                    showPicker = false
                }
            }
            .sheet(isPresented: $showSearch) {
                BibleSearchView { picked in
                    showSearch = false
                    go(picked)
                }
            }
            .sheet(isPresented: $editingNote) { noteEditor }
            .sheet(item: Binding(get: { shareText.map { ShareItem(text: $0) } }, set: { shareText = $0?.text })) { item in
                ShareSheet(items: [item.text])
            }
        }
        .onAppear {
            if let t = router.bibleTarget { go(t); router.bibleTarget = nil }
            else if let last = user.lastRead { ref = BibleRef(book: last.book, chapter: last.chapter, verse: nil) }
        }
        .onChange(of: router.bibleTarget) { t in
            if let t = t { go(t); router.bibleTarget = nil }
        }
    }

    private func go(_ r: BibleRef) {
        guard store.book(r.book) != nil else { return }
        ref = BibleRef(book: r.book, chapter: r.chapter, verse: nil)
        focusVerse = r.verse
        selected = nil
        user.lastRead = BibleRef(book: r.book, chapter: r.chapter, verse: r.verse ?? 1)
    }

    // MARK: 한글 · 한영 · 영어

    private var modeBar: some View {
        HStack {
            Picker("보기", selection: $user.bibleMode) {
                ForEach(BibleMode.allCases, id: \.self) { Text($0.label).tag($0) }
            }
            .pickerStyle(.segmented)
            .frame(maxWidth: 240)
            Spacer()
            Button { step(-1) } label: { Image(systemName: "chevron.left").padding(8) }
                .disabled(!canStep(-1))
                .accessibilityLabel("이전 장")
            Button { step(1) } label: { Image(systemName: "chevron.right").padding(8) }
                .disabled(!canStep(1))
                .accessibilityLabel("다음 장")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(Color.white)
    }

    private func neighbour(_ d: Int) -> BibleRef? {
        guard let b = store.book(ref.book), let i = store.books.firstIndex(of: b) else { return nil }
        let c = ref.chapter + d
        if c >= 1 && c <= b.ch { return BibleRef(book: b.file, chapter: c, verse: nil) }
        let j = i + d
        guard j >= 0 && j < store.books.count else { return nil }
        let nb = store.books[j]
        return BibleRef(book: nb.file, chapter: d > 0 ? 1 : nb.ch, verse: nil)
    }
    private func canStep(_ d: Int) -> Bool { neighbour(d) != nil }
    private func step(_ d: Int) { if let n = neighbour(d) { Haptics.tap(); go(n) } }

    // MARK: 본문

    private var chapterBody: some View {
        let kr = store.korean(ref.book, ref.chapter)
        let en = store.english(ref.book, ref.chapter)
        let heads = store.headings(ref.book, ref.chapter)
        let count = max(kr.count, en.count)
        return ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    Text(store.title(BibleRef(book: ref.book, chapter: ref.chapter, verse: nil)))
                        .font(Theme.serif(26, bold: true))
                        .foregroundColor(Theme.navy)
                        .padding(.bottom, 14)
                    ForEach(0..<count, id: \.self) { i in
                        let v = i + 1
                        if let h = heads[v], user.bibleMode != .english {
                            Text(h)
                                .font(Theme.bibleFont(user.fontSize - 2, bold: true))
                                .foregroundColor(Theme.gold)
                                .padding(.top, v == 1 ? 0 : 18)
                                .padding(.bottom, 8)
                        }
                        verseRow(v, kr: i < kr.count ? kr[i] : "", en: i < en.count ? en[i] : "")
                            .id(v)
                    }
                    Color.clear.frame(height: 40)
                }
                .padding(.horizontal, 20)
                .padding(.top, 18)
            }
            .onAppear { scroll(proxy) }
            .onChange(of: focusVerse) { _ in scroll(proxy) }
            .onChange(of: ref) { _ in
                if focusVerse == nil { withAnimation { proxy.scrollTo(1, anchor: .top) } }
            }
        }
    }

    private func scroll(_ proxy: ScrollViewProxy) {
        guard let v = focusVerse else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
            withAnimation { proxy.scrollTo(v, anchor: .top) }
            focusVerse = nil
        }
    }

    @ViewBuilder
    private func verseRow(_ v: Int, kr: String, en: String) -> some View {
        let r = BibleRef(book: ref.book, chapter: ref.chapter, verse: v)
        let m = user.mark(r)
        let bg = m?.color.flatMap { Theme.marks[$0] }
        Button {
            Haptics.tap()
            selected = v
        } label: {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text("\(v)")
                    .font(.system(size: max(user.fontSize - 6, 11), weight: .bold))
                    .foregroundColor(Theme.gold)
                    .frame(minWidth: 22, alignment: .trailing)
                VStack(alignment: .leading, spacing: 6) {
                    if user.bibleMode != .english {
                        Text(kr)
                            .font(Theme.bibleFont(user.fontSize))
                            .lineSpacing(user.fontSize * 0.45)
                            .foregroundColor(Theme.ink)
                    }
                    if user.bibleMode != .korean {
                        Text(en)
                            .font(.system(size: user.bibleMode == .both ? user.fontSize - 3 : user.fontSize, design: .serif))
                            .lineSpacing(user.fontSize * 0.35)
                            .foregroundColor(user.bibleMode == .both ? Theme.soft : Theme.ink)
                    }
                    if let note = m?.note, !note.isEmpty {
                        Label(note, systemImage: "note.text")
                            .font(.system(size: 14))
                            .foregroundColor(Theme.navy)
                            .padding(8)
                            .background(Theme.navy.opacity(0.06))
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                }
                Spacer(minLength: 0)
                if m?.bookmarked == true {
                    Image(systemName: "bookmark.fill").font(.system(size: 13)).foregroundColor(Theme.gold)
                }
            }
            .padding(.vertical, 6)
            .padding(.horizontal, 4)
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .fill(bg ?? (selected == v ? Theme.navy.opacity(0.06) : Color.clear))
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .confirmationDialog(store.title(r), isPresented: Binding(get: { selected == v }, set: { if !$0 { selected = nil } }), titleVisibility: .visible) {
            ForEach(Theme.markOrder, id: \.self) { c in
                Button(colorName(c) + " 밑줄") { user.update(r) { $0.color = c }; Haptics.done() }
            }
            if m?.color != nil { Button("밑줄 지우기", role: .destructive) { user.update(r) { $0.color = nil } } }
            Button(m?.note == nil ? "메모 쓰기" : "메모 고치기") {
                noteDraft = m?.note ?? ""
                editingNote = true
            }
            Button(m?.bookmarked == true ? "책갈피 빼기" : "책갈피 꽂기") { user.update(r) { $0.bookmarked.toggle() }; Haptics.done() }
            Button("복사") { UIPasteboard.general.string = copyText(v, kr: kr, en: en); Haptics.done() }
            Button("공유") { shareText = copyText(v, kr: kr, en: en) }
            Button("닫기", role: .cancel) { selected = nil }
        }
    }

    private func colorName(_ c: String) -> String {
        ["yellow": "노랑", "green": "초록", "blue": "파랑", "pink": "분홍", "purple": "보라"][c] ?? c
    }

    private func copyText(_ v: Int, kr: String, en: String) -> String {
        let title = store.title(BibleRef(book: ref.book, chapter: ref.chapter, verse: v))
        switch user.bibleMode {
        case .korean: return "\(kr)\n— \(title) (정본역)"
        case .english: return "\(en)\n— \(title) (KJV)"
        case .both: return "\(kr)\n\(en)\n— \(title)"
        }
    }

    private var noteEditor: some View {
        NavigationStack {
            TextEditor(text: $noteDraft)
                .font(.system(size: 18))
                .padding()
                .navigationTitle(store.title(BibleRef(book: ref.book, chapter: ref.chapter, verse: selected)))
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("취소") { editingNote = false } }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("저장") {
                            if let v = selected {
                                let text = noteDraft.trimmingCharacters(in: .whitespacesAndNewlines)
                                user.update(BibleRef(book: ref.book, chapter: ref.chapter, verse: v)) { $0.note = text.isEmpty ? nil : text }
                                Haptics.done()
                            }
                            editingNote = false
                            selected = nil
                        }
                    }
                }
        }
        .presentationDetents([.medium, .large])
    }
}

struct ShareItem: Identifiable {
    let text: String
    var id: String { text }
}

/// 책 · 장 고르기
struct BookPicker: View {
    let current: BibleRef
    let onPick: (BibleRef) -> Void
    private let store = BibleStore.shared
    @State private var testament = "ot"
    @State private var book: BibleBook?

    var body: some View {
        NavigationStack {
            Group {
                if let b = book {
                    ScrollView {
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 5), spacing: 10) {
                            ForEach(1...b.ch, id: \.self) { c in
                                Button {
                                    Haptics.tap()
                                    onPick(BibleRef(book: b.file, chapter: c, verse: nil))
                                } label: {
                                    Text("\(c)")
                                        .font(.system(size: 18, weight: .semibold))
                                        .frame(maxWidth: .infinity, minHeight: 50)
                                        .background(b.file == current.book && c == current.chapter ? Theme.navy : Color.white)
                                        .foregroundColor(b.file == current.book && c == current.chapter ? .white : Theme.ink)
                                        .clipShape(RoundedRectangle(cornerRadius: 10))
                                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.line))
                                }
                            }
                        }
                        .padding(16)
                    }
                    .navigationTitle(b.ko)
                    .toolbar { ToolbarItem(placement: .cancellationAction) { Button("책 목록") { book = nil } } }
                } else {
                    VStack(spacing: 0) {
                        Picker("", selection: $testament) {
                            Text("구약").tag("ot")
                            Text("신약").tag("nt")
                        }
                        .pickerStyle(.segmented)
                        .padding(16)
                        List(store.books.filter { $0.t == testament }) { b in
                            Button {
                                if b.ch == 1 { onPick(BibleRef(book: b.file, chapter: 1, verse: nil)) } else { book = b }
                            } label: {
                                HStack {
                                    Text(b.ko).font(.system(size: 18)).foregroundColor(Theme.ink)
                                    Spacer()
                                    Text("\(b.ch)장").font(.system(size: 14)).foregroundColor(Theme.soft)
                                }
                                .padding(.vertical, 4)
                            }
                        }
                        .listStyle(.plain)
                    }
                    .navigationTitle("성경 66권")
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .background(Theme.paper)
        }
        .onAppear { testament = store.book(current.book)?.t ?? "ot" }
    }
}

/// 본문 검색 — 앱 안의 정본역 전체에서 찾는다(인터넷 필요 없음)
struct BibleSearchView: View {
    let onPick: (BibleRef) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var results: [(BibleRef, String)] = []
    @State private var searching = false
    @State private var token = 0

    var body: some View {
        NavigationStack {
            List {
                if searching { HStack { ProgressView(); Text("찾는 중…").foregroundColor(Theme.soft) } }
                else if !query.isEmpty && results.isEmpty { Text("찾은 구절이 없습니다.").foregroundColor(Theme.soft) }
                ForEach(Array(results.enumerated()), id: \.offset) { _, item in
                    Button { onPick(item.0) } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(BibleStore.shared.title(item.0)).font(.system(size: 14, weight: .bold)).foregroundColor(Theme.gold)
                            Text(item.1).font(.system(size: 16)).foregroundColor(Theme.ink).lineLimit(3)
                        }
                        .padding(.vertical, 4)
                    }
                }
                if results.count >= 300 { Text("앞의 300구절만 보여 드립니다. 낱말을 더 넣어 좁혀 보세요.").font(.footnote).foregroundColor(Theme.soft) }
            }
            .listStyle(.plain)
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "예: 독생자, 사랑, 믿음")
            .onSubmit(of: .search) { run() }
            .navigationTitle("본문 검색")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("닫기") { dismiss() } } }
        }
    }

    private func run() {
        let q = query.trimmingCharacters(in: .whitespaces)
        guard q.count >= 1 else { return }
        token += 1
        let my = token
        searching = true
        results = []
        DispatchQueue.global(qos: .userInitiated).async {
            let store = BibleStore.shared
            var found: [(BibleRef, String)] = []
            outer: for b in store.books {
                for c in 1...b.ch {
                    let verses = store.korean(b.file, c)
                    for (i, t) in verses.enumerated() where t.contains(q) {
                        found.append((BibleRef(book: b.file, chapter: c, verse: i + 1), t))
                        if found.count >= 300 { break outer }
                    }
                }
            }
            DispatchQueue.main.async {
                guard my == token else { return }
                results = found
                searching = false
            }
        }
    }
}
