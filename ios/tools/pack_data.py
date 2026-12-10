"""아이폰 앱에 넣을 데이터를 홈페이지 저장소에서 묶는다 (GitHub Actions 빌드 직전에 실행).

  python ios/tools/pack_data.py

결과: ios/BiblyInsight/Data/ (git 에는 올리지 않음 — .gitignore)
  books.json            66권 목록 + 약어
  kr/<File>.json        정본역 한글 {"1": [절...], ...}
  kjv/<File>.json       KJV 영어  {"1": [절...], ...}
  headings.json         소제목 {"Genesis": {"1": [[1, "천지 창조"], ...]}}
  dict.json             성경사전 목록(심화 해설 제외)
  dict_deep.json        성경사전 깊이 읽기 {"용어": [{"h": 소제목, "p": 문단}]} — 상세 화면에서만 읽음
  verses.json           오늘의 말씀(본문 포함)
  course.json           강의 목록 사본(인터넷이 없을 때 첫 화면용)
홈페이지와 같은 원본을 쓰므로 성경 문구는 사이트와 항상 같다.
"""
import json, os, shutil, sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
OUT = os.path.join(ROOT, 'ios', 'BiblyInsight', 'Data')

ABBR = {
    'Genesis': '창', 'Exodus': '출', 'Leviticus': '레', 'Numbers': '민', 'Deuteronomy': '신',
    'Joshua': '수', 'Judges': '삿', 'Ruth': '룻', '1Samuel': '삼상', '2Samuel': '삼하',
    '1Kings': '왕상', '2Kings': '왕하', '1Chronicles': '대상', '2Chronicles': '대하', 'Ezra': '스',
    'Nehemiah': '느', 'Esther': '에', 'Job': '욥', 'Psalms': '시', 'Proverbs': '잠',
    'Ecclesiastes': '전', 'SongofSolomon': '아', 'Isaiah': '사', 'Jeremiah': '렘', 'Lamentations': '애',
    'Ezekiel': '겔', 'Daniel': '단', 'Hosea': '호', 'Joel': '욜', 'Amos': '암', 'Obadiah': '옵',
    'Jonah': '욘', 'Micah': '미', 'Nahum': '나', 'Habakkuk': '합', 'Zephaniah': '습', 'Haggai': '학',
    'Zechariah': '슥', 'Malachi': '말',
    'Matthew': '마', 'Mark': '막', 'Luke': '눅', 'John': '요', 'Acts': '행', 'Romans': '롬',
    '1Corinthians': '고전', '2Corinthians': '고후', 'Galatians': '갈', 'Ephesians': '엡',
    'Philippians': '빌', 'Colossians': '골', '1Thessalonians': '살전', '2Thessalonians': '살후',
    '1Timothy': '딤전', '2Timothy': '딤후', 'Titus': '딛', 'Philemon': '몬', 'Hebrews': '히',
    'James': '약', '1Peter': '벧전', '2Peter': '벧후', '1John': '요일', '2John': '요이', '3John': '요삼',
    'Jude': '유', 'Revelation': '계',
}
# 사전에 섞여 있는 다른 이름
EXTRA = {'Lamentations': ['애가', '예레미야애가'], 'John': ['요한']}


def load(p):
    with open(os.path.join(ROOT, p), encoding='utf-8') as f:
        return json.load(f)


def dump(name, obj):
    path = os.path.join(OUT, name)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, 'w', encoding='utf-8') as f:
        json.dump(obj, f, ensure_ascii=False, separators=(',', ':'))


def main():
    if os.path.isdir(OUT):
        shutil.rmtree(OUT)
    os.makedirs(OUT)

    books = load('bible/books.json')
    out_books = []
    for b in books:
        f = b['file']
        if f not in ABBR:
            sys.exit(f'약어 없음: {f}')
        names = [ABBR[f], b['ko']] + EXTRA.get(f, [])
        out_books.append({'file': f, 'ko': b['ko'], 'en': b['en'], 'ch': b['ch'], 't': b['t'],
                          'abbr': ABBR[f], 'names': names})
        kr = {}
        for c in range(1, b['ch'] + 1):
            kr[str(c)] = load(f'bible/kr/{f}-{c}.json')
        dump(f'kr/{f}.json', kr)
        kjv = load(f'bible/kjv/{f}.json')
        if len(kjv) != b['ch']:
            sys.exit(f'KJV 장 수 다름: {f}')
        dump(f'kjv/{f}.json', kjv)
    dump('books.json', out_books)
    dump('headings.json', load('bible/headings/ko.json'))

    entries = load('dictionary/entries.json')
    slim, deep = [], {}
    for e in entries:
        slim.append({k: e.get(k) for k in ('term', 'en', 'original', 'category', 'def', 'scriptures', 'related', 'note')})
        if e.get('deep'):
            deep[e['term']] = [{'h': d.get('h', ''), 'p': d.get('p', '')} for d in e['deep']]
    dump('dict.json', slim)
    dump('dict_deep.json', deep)

    by_file = {b['file']: b for b in books}
    verses = []
    for v in load('content/app-verses.json')['verses']:
        text = load(f"bible/kr/{v['b']}-{v['c']}.json")[v['v'] - 1]
        verses.append({'b': v['b'], 'c': v['c'], 'v': v['v'], 'text': text,
                       'ref': f"{by_file[v['b']]['ko']} {v['c']}:{v['v']}"})
    dump('verses.json', verses)

    shutil.copyfile(os.path.join(ROOT, 'content', 'course.json'), os.path.join(OUT, 'course.json'))

    total = sum(os.path.getsize(os.path.join(d, f)) for d, _, fs in os.walk(OUT) for f in fs)
    print(f'packed {len(out_books)} books, {len(slim)} dictionary entries, {len(verses)} verses → {total/1e6:.1f} MB')


if __name__ == '__main__':
    main()
