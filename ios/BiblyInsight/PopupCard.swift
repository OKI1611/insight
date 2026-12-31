import SwiftUI
import Photos

/// 첫 화면 팝업(새해 말씀 카드 등). 내용은 홈페이지 content/app-popup.json 에서 읽는다 —
/// 그 파일만 바꾸면 앱 심사 없이 다음 팝업으로 바뀐다. 인터넷이 없거나 기간이 지나면 조용히 뜨지 않는다.
struct PopupInfo: Decodable {
    struct Card: Decodable, Hashable {
        let title: String
        let alt: String
        let view: String
        let thumb: String
        let card: String
        let wallpaper: String
    }
    let id: String
    let active: Bool
    let from: String
    let until: String
    let title: String
    let cards: [Card]

    var isOpen: Bool {
        let f = ISO8601DateFormatter()
        guard active, !cards.isEmpty, let a = f.date(from: from), let b = f.date(from: until) else { return false }
        return Date() >= a && Date() < b
    }
}

final class PopupStore: ObservableObject {
    static let shared = PopupStore()
    @Published private(set) var info: PopupInfo?
    @Published private(set) var images: [String: UIImage] = [:]
    @Published var index = 0
    @Published var message = ""
    @Published private(set) var saving = false
    private var started = false
    private var saveNo = 0

    private init() {}

    private func hideKey(_ id: String) -> String { "popup_hide_\(id)" }

    /// 앱을 켤 때마다 한 번만. 첫 카드 그림까지 받은 뒤에 띄운다(빈 상자가 보이지 않게).
    func start() {
        guard !started, !UserDefaults.standard.bool(forKey: "noPopup") else { return }
        started = true
        data("content/app-popup.json", fresh: true) { d in
            guard let d = d, let p = try? JSONDecoder().decode(PopupInfo.self, from: d), p.isOpen,
                  Date().timeIntervalSince1970 >= UserDefaults.standard.double(forKey: self.hideKey(p.id)) else { return }
            self.image(p.cards[0].view) { ok in
                guard ok else { return }
                withAnimation(.easeOut(duration: 0.3)) { self.info = p }
                for c in p.cards { self.image(c.thumb); self.image(c.view) }
            }
        }
    }

    func close(hideToday: Bool) {
        if hideToday, let id = info?.id {
            UserDefaults.standard.set(Date().addingTimeInterval(86400).timeIntervalSince1970, forKey: hideKey(id))
        }
        withAnimation(.easeOut(duration: 0.2)) { info = nil }
    }

    func select(_ i: Int) {
        guard let n = info?.cards.count, n > 0 else { return }
        index = (i + n) % n
        message = ""
    }

    /// 사진 앱에 저장(추가 권한만 쓴다 — 사용자의 사진은 읽지 않는다)
    func save(_ path: String, done text: String) {
        guard !saving else { return }
        saving = true
        message = "저장하고 있습니다."
        saveNo += 1
        let no = saveNo
        // 사진 앱이 오래 대답하지 않아도 단추가 잠긴 채 남지 않게(끝나면 결과 문구가 다시 덮어쓴다)
        DispatchQueue.main.asyncAfter(deadline: .now() + 40) {
            guard self.saving, self.saveNo == no else { return }
            self.saving = false
            self.message = "시간이 걸리고 있습니다. 잠시 뒤 사진 앱을 확인해 주세요."
        }
        data(path) { d in
            guard let d = d, UIImage(data: d) != nil else { return self.finish("그림을 받지 못했습니다. 인터넷 연결을 확인해 주세요.") }
            PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
                guard status == .authorized || status == .limited else {
                    return self.finish("아이폰 설정 → 앱 → 바이블 인사이트에서 사진 추가를 허용해 주세요.")
                }
                PHPhotoLibrary.shared().performChanges({
                    PHAssetCreationRequest.forAsset().addResource(with: .photo, data: d, options: nil)
                }, completionHandler: { ok, _ in
                    self.finish(ok ? text : "저장하지 못했습니다. 다시 눌러 주세요.", success: ok)
                })
            }
        }
    }

    private func finish(_ text: String, success: Bool = false) {
        DispatchQueue.main.async {
            self.saving = false
            self.message = text
            if success { Haptics.done() }
        }
    }

    private func image(_ path: String, done: ((Bool) -> Void)? = nil) {
        if images[path] != nil { done?(true); return }
        data(path) { d in
            let im = d.flatMap { UIImage(data: $0) }
            if let im = im { self.images[path] = im }
            done?(im != nil)
        }
    }

    private func data(_ path: String, fresh: Bool = false, done: @escaping (Data?) -> Void) {
        guard let url = URL(string: "\(AppConfig.site)/\(path)") else { return done(nil) }
        let req = URLRequest(url: url, cachePolicy: fresh ? .reloadIgnoringLocalCacheData : .returnCacheDataElseLoad, timeoutInterval: 15)
        URLSession.shared.dataTask(with: req) { d, res, _ in
            let ok = (res as? HTTPURLResponse)?.statusCode == 200
            DispatchQueue.main.async { done(ok ? d : nil) }
        }.resume()
    }
}

struct PopupOverlay: View {
    @ObservedObject private var store = PopupStore.shared
    @State private var hideToday = false

    var body: some View {
        if let info = store.info {
            GeometryReader { geo in
                ZStack {
                    Color(red: 0.07, green: 0.11, blue: 0.19).opacity(0.55)
                        .ignoresSafeArea()
                        .onTapGesture { store.close(hideToday: hideToday) }
                        .accessibilityHidden(true)
                    // 단추·글 자리(약 250)를 뺀 높이에 3:4 카드를 맞춘다 → 작은 아이폰에서도 한 화면에 들어온다
                    let w = min(344, geo.size.width - 60, (geo.size.height - 270) * 0.75)
                    dialog(info, width: max(180, w))
                        .frame(maxWidth: 372)
                        .padding(.horizontal, 16)
                }
                .frame(width: geo.size.width, height: geo.size.height)
            }
            .transition(.opacity)
            .accessibilityAddTraits(.isModal)
        }
    }

    private func dialog(_ info: PopupInfo, width: CGFloat) -> some View {
        let card = info.cards[min(store.index, info.cards.count - 1)]
        return VStack(spacing: 0) {
            ZStack {
                Color(red: 0.86, green: 0.91, blue: 0.95)
                if let im = store.images[card.view] {
                    Image(uiImage: im).resizable().scaledToFill()
                } else {
                    ProgressView()
                }
            }
            .frame(width: width, height: width * 4 / 3)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(card.alt)
            .accessibilityAddTraits(.isImage)
            .gesture(DragGesture(minimumDistance: 30).onEnded { g in
                if abs(g.translation.width) > 45 { store.select(store.index + (g.translation.width < 0 ? 1 : -1)) }
            })

            Text(info.title)
                .font(.system(size: 19, weight: .bold)).foregroundColor(Theme.navy)
                .padding(.top, 12)

            if info.cards.count > 1 {
                HStack(spacing: 10) {
                    ForEach(Array(info.cards.enumerated()), id: \.offset) { i, c in
                        Button { store.select(i) } label: { thumb(c, on: i == store.index) }
                            .accessibilityLabel(c.title)
                            .accessibilityAddTraits(i == store.index ? .isSelected : [])
                    }
                }
                .padding(.top, 8)
            }

            HStack(spacing: 8) {
                saveButton("말씀 카드 저장", filled: true) { store.save(card.card, done: "말씀 카드를 사진 앱에 저장했습니다.") }
                saveButton("휴대폰 배경 저장", filled: false) { store.save(card.wallpaper, done: "휴대폰 배경을 사진 앱에 저장했습니다.") }
            }
            .padding(.top, 10)

            Text(store.message.isEmpty ? " " : store.message)
                .font(.system(size: 13.5)).foregroundColor(Theme.soft)
                .multilineTextAlignment(.center)
                .frame(minHeight: 20)
                .padding(.top, 6)

            HStack {
                Button { hideToday.toggle() } label: {
                    HStack(spacing: 7) {
                        Image(systemName: hideToday ? "checkmark.square.fill" : "square").font(.system(size: 19))
                        Text("오늘 하루 보지 않기").font(.system(size: 14.5))
                    }
                    .frame(minHeight: 44).contentShape(Rectangle())
                }
                .accessibilityAddTraits(hideToday ? .isSelected : [])
                Spacer()
                Button { store.close(hideToday: hideToday) } label: {
                    Text("닫기").font(.system(size: 15, weight: .semibold))
                        .frame(minWidth: 56, minHeight: 44).contentShape(Rectangle())
                }
                .accessibilityIdentifier("popupClose")
            }
            .foregroundColor(Theme.soft)
        }
        .padding(.horizontal, 14).padding(.top, 14).padding(.bottom, 4)
        .background(Color(red: 1.0, green: 0.99, blue: 0.97))
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .shadow(color: .black.opacity(0.3), radius: 24, y: 12)
        .overlay(alignment: .topTrailing) {
            Button { store.close(hideToday: hideToday) } label: {
                Image(systemName: "xmark").font(.system(size: 14, weight: .bold)).foregroundColor(Theme.navy)
                    .frame(width: 32, height: 32).background(Circle().fill(Color.white.opacity(0.92)))
                    .shadow(color: .black.opacity(0.18), radius: 4, y: 1)
                    .frame(width: 44, height: 44).contentShape(Rectangle())
            }
            .accessibilityLabel("팝업 닫기")
            .padding(10)
        }
    }

    private func thumb(_ c: PopupInfo.Card, on: Bool) -> some View {
        ZStack {
            Color(red: 0.86, green: 0.91, blue: 0.95)
            if let im = store.images[c.thumb] { Image(uiImage: im).resizable().scaledToFill() }
        }
        .frame(width: 42, height: 42)
        .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
        .padding(2)
        .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).stroke(on ? Theme.navy : .clear, lineWidth: 2))
        .opacity(on ? 1 : 0.6)
    }

    private func saveButton(_ title: String, filled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title).font(.system(size: 15.5, weight: .bold))
                .lineLimit(1).minimumScaleFactor(0.8)
                .foregroundColor(filled ? .white : Theme.navy)
                .padding(.horizontal, 6)
                .frame(maxWidth: .infinity, minHeight: 48)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(filled ? Theme.navy : Color.white))
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Theme.navy, lineWidth: 1.5))
        }
        .disabled(store.saving)
    }
}
