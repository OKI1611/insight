# -*- coding: utf-8 -*-
"""review_sync_en.py — bible/en 의 ko(한국어 사본)를 정본 bible/kr 에 맞춘다.

노트가 몇 절 것인지는 순번이 아니라 영어 어구로 찾는다(tools/en_align.py).
  ※ 2026-11-30 이전에는 노트 수=절 수인 장을 순번대로 덮어써 시 11편·겔 32장의 ko 가 한 절씩 밀렸다.

동작
  (i)  노트의 절을 찾아, 아래 둘 중 하나일 때만 그 절의 kr 로 ko 를 바꾼다(로그 ko-sync).
         · 영어가 그 절 (거의) 전문이다
         · ko 가 이미 그 절 전문의 다른 표현이다
  (ii) 손대지 않는 노트 — 시편 표제(title) · 절 일부만 옮긴 노트(partial) · 절을 못 찾은 노트(no-verse).
       ko 가 다른 절의 정본역과 똑같은데 (i)에 들지 않으면 suspect 로 남긴다(사람이 확인).
  en 항목의 수·순서와 ko 이외의 필드는 바꾸지 않는다.

  --realign  (옛 동작, 기본 꺼짐) 노트 수≠절 수인 장의 en 항목을 절 순서로 재배열한다.
             ⚠️ 매칭 안 된 노트(시편 표제·발췌 노트와 그 해설)를 버린다. 백업 없이 쓰지 말 것.

사용: python tools/review_sync_en.py [--dry-run] [--book Psalms] [--realign]
산출: tools/_review/sync_en_log.tsv (실행할 때마다 새로 쓴다)
"""
import json, os, sys, re, argparse, difflib

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
from review_apply import detect_style, serialize, atomic_write   # noqa: E402  (stdout UTF-8 설정도 여기서 한다)
from en_align import align, norm_words, TITLE                    # noqa: E402
BIBLE = os.path.join(ROOT, 'bible')
REV = os.path.join(ROOT, 'tools', '_review'); os.makedirs(REV, exist_ok=True)
BOOKS = json.load(open(os.path.join(BIBLE, 'books.json'), encoding='utf-8'))

FULL_EN = 0.85        # 영어가 절 길이의 이만큼 이상이면 '전문'
KO_RATIO = 0.6        # ko 와 kr 이 이만큼 비슷하고
KO_LEN = (0.7, 1.4)   # 길이도 비슷하면 '전문의 다른 표현'

def norm(s): return re.sub(r'[^a-z0-9]', '', (s or '').lower())
def norm_ko(s): return re.sub(r'[^가-힣]', '', s or '')

def is_full_en(note, verse, score):
    a, b = norm_words(note.get('en', '')), norm_words(verse)
    return bool(b) and score >= 0.6 and len(a) / len(b) >= FULL_EN

def is_same_verse_ko(ko, kr):
    a, b = norm_ko(ko), norm_ko(kr)
    if not (a and b) or not KO_LEN[0] <= len(a) / len(b) <= KO_LEN[1]: return False
    return difflib.SequenceMatcher(None, a, b).ratio() >= KO_RATIO

def sync_chapter(book, en, kr, kv):
    """en 의 ko 를 제자리에서 고치고 [(노트 번호, 결과, 절)] 을 돌려준다. ko 가 이미 같은 노트는 넣지 않는다."""
    out = []; kr_n = [norm_ko(x) for x in kr]
    for i, (e, (v, score)) in enumerate(zip(en, align(book, en, kv))):
        ko = e.get('ko', '')
        if v == TITLE: out.append((i, 'title', '')); continue
        if v is None or v >= len(kr): out.append((i, 'no-verse', '')); continue
        if ko == kr[v]: continue
        if is_full_en(e, kv[v], score) or is_same_verse_ko(ko, kr[v]):
            e['ko'] = kr[v]; out.append((i, 'ko-sync', v + 1))
        elif len(norm_ko(ko)) >= 8 and norm_ko(ko) in kr_n: out.append((i, 'suspect', v + 1))
        else: out.append((i, 'partial', v + 1))
    return out

def realign_chapter(en, kr, kv):
    """옛 재배열. (새 en | None, 로그)"""
    en_n = [norm(e.get('en', '')) for e in en]; used = set(); new_en = []; matched = 0
    for i, kjv_v in enumerate(kv):
        target = norm(kjv_v); best = None; best_r = 0
        for j, s in enumerate(en_n):
            if j in used or not s: continue
            r = difflib.SequenceMatcher(None, target, s).ratio()
            if r > best_r: best_r = r; best = j
        if best is not None and best_r >= 0.85:
            e = dict(en[best]); used.add(best); matched += 1
        else:
            e = {'en': kjv_v, 'ko': '', 'note': ''}
        e['ko'] = kr[i] if i < len(kr) else e.get('ko', '')
        new_en.append(e)
    if matched / max(1, len(kv)) < 0.7:
        return None, f'MANUAL\tmatch {matched}/{len(kv)} en={len(en)} kr={len(kr)}'
    return new_en, f'REALIGN\tmatch {matched}/{len(kv)} dropped {len(en_n) - len(used)}'

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--dry-run', action='store_true'); ap.add_argument('--book')
    ap.add_argument('--realign', action='store_true', help='노트 수≠절 수인 장을 재배열(매칭 안 된 노트를 버림)')
    a = ap.parse_args()
    cnt = {}
    with open(os.path.join(REV, 'sync_en_log.tsv'), 'w', encoding='utf-8') as log:
        for b in BOOKS:
            bf = b['file']
            if a.book and bf != a.book: continue
            kjv = json.load(open(os.path.join(BIBLE, 'kjv', bf + '.json'), encoding='utf-8'))
            for ch in range(1, b['ch'] + 1):
                krp = os.path.join(BIBLE, 'kr', f'{bf}-{ch}.json'); enp = os.path.join(BIBLE, 'en', f'{bf}-{ch}.json')
                if not (os.path.exists(krp) and os.path.exists(enp)): continue
                kr = json.load(open(krp, encoding='utf-8')); en_raw = open(enp, 'rb').read(); en = json.loads(en_raw.decode('utf-8'))
                kv = kjv.get(str(ch), [])
                changed = False
                if a.realign and len(en) != len(kr):
                    new_en, msg = realign_chapter(en, kr, kv)
                    kind = msg.split('\t')[0]; cnt[kind] = cnt.get(kind, 0) + 1
                    log.write(f'{bf}-{ch}\t{msg}\n')
                    if new_en is None: continue
                    en = new_en; changed = True
                else:
                    for i, kind, v in sync_chapter(bf, en, kr, kv):
                        cnt[kind] = cnt.get(kind, 0) + 1; changed = changed or kind == 'ko-sync'
                        log.write(f'{bf}-{ch}\t#{i + 1}\t{kind}\t{v}\n')
                if changed and not a.dry_run:
                    st = detect_style(en_raw, json.loads(en_raw.decode('utf-8'))) or {'indent': 1, 'separators': (',', ': '), 'eol': '\r\n' if b'\r\n' in en_raw else '\n', 'trailing': en_raw.endswith(b'\n')}
                    atomic_write(enp, serialize(en, st))
    g = lambda k: cnt.get(k, 0)
    print(('[DRY-RUN] ' if a.dry_run else '') + f'ko 동기 {g("ko-sync")}개 · 그대로 둠: 표제 {g("title")} · 절 일부 {g("partial")} · 절 못 찾음 {g("no-verse")} · 확인 필요 {g("suspect")}'
          + (f' · 재배열 {g("REALIGN")}장 · 수동 {g("MANUAL")}장' if a.realign else '') + ' → tools/_review/sync_en_log.tsv')

if __name__ == '__main__':
    main()
