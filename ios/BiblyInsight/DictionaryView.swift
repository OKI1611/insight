import SwiftUI

struct DictEntry: Codable, Identifiable, Hashable {
    let term: String
    let en: String?
    let original: String?
    let category: String?
    let def: String?
    let scriptures: [String]?
    let related: [String]?
    let note: String?
    var id: String { term }
}

/// 성경사전 — 앱 안에 넣은 5,453항목. 처음 사전 탭을 열 때 한 번 읽는다.
final class DictionaryStore: ObservableObject {
    static let shared = DictionaryStore()
    @Published private(set) var entries: [DictEntry] = []
    @Published private(set) var loaded = false
    private var byTerm: [String: DictEntry] = [:]
    private var deep: [String: [DeepPara]]?

    func load() {
        guard !loaded else { return }
        DispatchQueue.global(qos: .userInitiated).async {
            let list = (try? BibleStore.decode([DictEntry].self, "dict.json")) ?? []
            var map: [String: DictEntry] = [:]
            for e in list { map[e.term] = e }
            DispatchQueue.main.async {
                self.entries = list
                self.byTerm = map
                self.loaded = true
            }
        }
    }

    func entry(_ term: String) -> DictEntry? { byTerm[term] }

    private let lock = NSLock()

    func deepText(_ term: String) -> [DeepPara] {
        lock.lock(); defer { lock.unlock() }
        if deep == nil { deep = (try? BibleStore.decode([String: [DeepPara]].self, "dict_deep.json")) ?? [:] }
        return deep?[term] ?? []
    }

    func search(_ q: String) -> [DictEntry] {
        let s = q.trimmingCharacters(in: .whitespaces).lowercased()
        guard !s.isEmpty else { return [] }
        let starts = entries.filter { $0.term.lowercased().hasPrefix(s) || ($0.en ?? "").lowercased().hasPrefix(s) }
        let contains = entries.filter { e in
            !(e.term.lowercased().hasPrefix(s) || (e.en ?? "").lowercased().hasPrefix(s)) &&
            (e.term.lowercased().contains(s) || (e.en ?? "").lowercased().contains(s))
        }
        return Array((starts + contains).prefix(200))
    }

    var categories: [String] {
        var seen = Set<String>(), out: [String] = []
        for e in entries { if let c = e.category, !c.isEmpty, !seen.contains(c) { seen.insert(c); out.append(c) } }
        return out
    }
}

struct DeepPara: Codable, Hashable {
    let h: String?
    let p: String?
}

struct DictionaryView: View {
    @StateObject private var store = DictionaryStore.shared
    @State private var query = ""
    @State private var category: String?

    private let featured = ["휴거", "천년왕국", "칭의", "대환난", "적그리스도", "새 예루살렘", "은혜", "백보좌 심판"]

    var body: some View {
        NavigationStack {
            Group {
                if !store.loaded {
                    VStack(spacing: 12) { ProgressView(); Text("사전을 펼치는 중…").foregroundColor(Theme.soft) }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if !query.isEmpty {
                    let found = store.search(query)
                    List(found) { e in row(e) }
                        .listStyle(.plain)
                        .overlay { if found.isEmpty { Text("찾는 낱말이 없습니다.").foregroundColor(Theme.soft) } }
                } else if let c = category {
                    List(store.entries.filter { $0.category == c }) { e in row(e) }
                        .listStyle(.plain)
                        .navigationTitle(c)
                        .toolbar { ToolbarItem(placement: .cancellationAction) { Button("분류") { category = nil } } }
                } else {
                    home
                }
            }
            .background(Theme.paper.ignoresSafeArea())
            .navigationTitle(category ?? "성경사전")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "인물 · 지명 · 용어 (한글 또는 영어)")
            .navigationDestination(for: DictEntry.self) { e in DictDetailView(entry: e) }
        }
        .onAppear { store.load() }
    }

    private func row(_ e: DictEntry) -> some View {
        NavigationLink(value: e) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .firstTextBaseline) {
                    Text(e.term).font(.system(size: 18, weight: .bold)).foregroundColor(Theme.ink)
                    if let en = e.en, !en.isEmpty { Text(en).font(.system(size: 14)).foregroundColor(Theme.soft) }
                }
                if let d = e.def { Text(d).font(.system(size: 15)).foregroundColor(Theme.ink.opacity(0.8)).lineLimit(2) }
            }
            .padding(.vertical, 4)
        }
    }

    private var home: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("\(store.entries.count.formatted())항목 · 인터넷 없이")
                        .font(.system(size: 14, weight: .semibold)).foregroundColor(Theme.gold)
                    Text("성경의 인물 · 지명 · 용어를 원어와 관련 구절로 풀었습니다. 구절을 누르면 성경이 바로 열립니다.")
                        .font(.system(size: 16)).foregroundColor(Theme.ink.opacity(0.8))
                }
                VStack(alignment: .leading, spacing: 10) {
                    SectionTitle(text: "많이 찾는 낱말")
                    FlowWrap(items: featured.filter { store.entry($0) != nil }) { t in
                        NavigationLink(value: store.entry(t)!) {
                            Text(t).font(.system(size: 16, weight: .semibold))
                                .padding(.horizontal, 14).padding(.vertical, 9)
                                .background(Color.white)
                                .foregroundColor(Theme.navy)
                                .clipShape(Capsule())
                                .overlay(Capsule().stroke(Theme.line))
                        }
                    }
                }
                VStack(alignment: .leading, spacing: 10) {
                    SectionTitle(text: "분류로 찾기")
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                        ForEach(store.categories, id: \.self) { c in
                            Button { category = c } label: {
                                HStack {
                                    Text(c).font(.system(size: 16, weight: .semibold)).foregroundColor(Theme.ink)
                                    Spacer()
                                    Text("\(store.entries.filter { $0.category == c }.count)")
                                        .font(.system(size: 13)).foregroundColor(Theme.soft)
                                }
                                .padding(14)
                                .background(Color.white)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.line))
                            }
                        }
                    }
                }
            }
            .padding(20)
        }
    }
}

struct DictDetailView: View {
    let entry: DictEntry
    @EnvironmentObject var router: AppRouter
    @State private var deep: [DeepPara] = []
    @State private var showDeep = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 6) {
                    if let c = entry.category { Text(c).font(.system(size: 13, weight: .bold)).foregroundColor(Theme.gold) }
                    Text(entry.term).font(.system(size: 30, weight: .bold, design: .serif)).foregroundColor(Theme.navy)
                    if let en = entry.en, !en.isEmpty { Text(en).font(.system(size: 17)).foregroundColor(Theme.soft) }
                    if let o = entry.original, !o.isEmpty {
                        Text("원어 · \(o)").font(.system(size: 15)).foregroundColor(Theme.ink.opacity(0.75))
                    }
                }
                if let d = entry.def, !d.isEmpty {
                    Text(d).font(.system(size: 19)).lineSpacing(7).foregroundColor(Theme.ink).card()
                }
                if let refs = entry.scriptures, !refs.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        SectionTitle(text: "관련 구절")
                        Text("누르면 성경이 열립니다").font(.system(size: 13)).foregroundColor(Theme.soft)
                        FlowWrap(items: refs) { r in
                            Button {
                                if let ref = BibleStore.shared.parse(r) { router.openBible(ref) }
                            } label: {
                                Text(r).font(.system(size: 16, weight: .semibold))
                                    .padding(.horizontal, 12).padding(.vertical, 8)
                                    .background(Theme.navy.opacity(0.07))
                                    .foregroundColor(Theme.navy)
                                    .clipShape(Capsule())
                            }
                            .disabled(BibleStore.shared.parse(r) == nil)
                        }
                    }
                }
                if let n = entry.note, !n.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        SectionTitle(text: "묵상 한 줄")
                        Text(n).font(.system(size: 17)).lineSpacing(6).foregroundColor(Theme.ink.opacity(0.85))
                    }
                }
                if !deep.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Button {
                            withAnimation { showDeep.toggle() }
                        } label: {
                            HStack {
                                Text("깊이 읽기").font(.system(size: 19, weight: .bold)).foregroundColor(Theme.ink)
                                Spacer()
                                Image(systemName: showDeep ? "chevron.up" : "chevron.down").foregroundColor(Theme.soft)
                            }
                        }
                        if showDeep {
                            ForEach(deep, id: \.self) { para in
                                VStack(alignment: .leading, spacing: 6) {
                                    if let h = para.h, !h.isEmpty {
                                        Text(h).font(.system(size: 17, weight: .bold)).foregroundColor(Theme.navy)
                                    }
                                    if let p = para.p, !p.isEmpty {
                                        Text(p).font(.system(size: 17)).lineSpacing(7).foregroundColor(Theme.ink.opacity(0.9))
                                    }
                                }
                                .padding(.top, 6)
                            }
                        }
                    }
                }
                if let rel = entry.related, !rel.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        SectionTitle(text: "함께 찾아볼 낱말")
                        FlowWrap(items: rel) { t in
                            if let e = DictionaryStore.shared.entry(t) {
                                NavigationLink(value: e) { chip(t, active: true) }
                            } else {
                                chip(t, active: false)
                            }
                        }
                    }
                }
            }
            .padding(20)
        }
        .background(Theme.paper.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                ShareLink(item: "\(entry.term) — \(entry.def ?? "")\n바이블 인사이트 성경사전") { Image(systemName: "square.and.arrow.up") }
            }
        }
        .onAppear {
            DispatchQueue.global(qos: .userInitiated).async {
                let d = DictionaryStore.shared.deepText(entry.term)
                DispatchQueue.main.async { deep = d }
            }
        }
    }

    private func chip(_ t: String, active: Bool) -> some View {
        Text(t).font(.system(size: 15, weight: .semibold))
            .padding(.horizontal, 12).padding(.vertical, 7)
            .background(Color.white)
            .foregroundColor(active ? Theme.navy : Theme.soft)
            .clipShape(Capsule())
            .overlay(Capsule().stroke(Theme.line))
    }
}

/// 칩을 줄 바꿔 늘어놓는 간단한 배치(iOS 16 Layout)
struct FlowWrap<Item: Hashable, Content: View>: View {
    let items: [Item]
    @ViewBuilder let content: (Item) -> Content

    var body: some View {
        FlowLayout(spacing: 8) {
            ForEach(items, id: \.self) { content($0) }
        }
    }
}

struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxW = proposal.width ?? .infinity
        var x: CGFloat = 0, y: CGFloat = 0, rowH: CGFloat = 0, widest: CGFloat = 0
        for v in subviews {
            let s = v.sizeThatFits(.unspecified)
            if x > 0 && x + s.width > maxW { x = 0; y += rowH + spacing; rowH = 0 }
            x += s.width + spacing
            rowH = max(rowH, s.height)
            widest = max(widest, x - spacing)
        }
        return CGSize(width: proposal.width ?? widest, height: y + rowH)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, rowH: CGFloat = 0
        for v in subviews {
            let s = v.sizeThatFits(.unspecified)
            if x > bounds.minX && x + s.width > bounds.maxX { x = bounds.minX; y += rowH + spacing; rowH = 0 }
            v.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(s))
            x += s.width + spacing
            rowH = max(rowH, s.height)
        }
    }
}
