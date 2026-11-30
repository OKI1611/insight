# -*- coding: utf-8 -*-
"""en_align.py — bible/en 노트가 KJV 몇 절의 것인지 찾는다(순번으로 추정하지 않는다).

bible.html 의 enVerseLabels() 와 같은 규칙이다. **한쪽을 고치면 다른 쪽도 고칠 것.**
  - 노트의 영어 어구와 KJV 절의 단어쌍 일치도를 재고, 노트 순서를 거스르지 않으면서 합이 가장 큰 배치를 고른다.
  - 노트 수와 절 수가 같아도 밀린 장이 있어(시 11·28·88·90, 욥 16, 사 16, 겔 32) 개수로 판단하지 않는다.
"""
import difflib, re

TITLE = 'title'
FULL_EN = 0.85        # 영어가 절 길이의 이만큼 이상이면 '전문'
KO_RATIO = 0.6        # ko 와 kr 이 이만큼 비슷하고
KO_LEN = (0.7, 1.4)   # 길이도 비슷하면 '전문의 다른 표현'


def norm_words(s):
    s = re.sub("[’']", '', (s or '').lower())
    return ' '.join(re.sub(r'[^a-z0-9 ]', ' ', s).split())


def _pairs(s):
    w = s.split(' ')
    return w if len(w) < 2 else [w[i] + ' ' + w[i + 1] for i in range(len(w) - 1)]


def fragments(en):
    return [f for f in (norm_words(x) for x in re.split(r'\.\.\.|…', en or '')) if f]


def align(book, notes, verses):
    """노트마다 (절 번호(0부터) | TITLE | None, 일치도 0~1) 목록을 돌려준다."""
    n, m = len(notes), len(verses)
    if not n or not m:
        return [(None, 0.0)] * n
    kv = [norm_words(v) for v in verses]
    kp = [set(s.split(' ')) | set(_pairs(s)) for s in kv]
    sc = []
    for e in notes:
        fr = fragments(e.get('en', ''))
        ps = [p for f in fr for p in _pairs(f)]
        sc.append([0.0 if not ps else 1.0 if all(f in kv[j] for f in fr)
                   else 0.9 * sum(p in kp[j] for p in ps) / len(ps) for j in range(m)])
    title = book == 'Psalms' and max(sc[0]) < 0.5
    best, frm = [], []
    for i in range(n):
        row, src = [], []
        top, top_j = float('-inf'), 0
        for j in range(m):
            if i == 0:
                top = 0.0
            elif best[i - 1][j] >= top:
                top, top_j = best[i - 1][j], j
            row.append(top + (0.0 if i == 0 and title else sc[i][j]) + (0.05 if n == m and i == j else 0.0))
            src.append(top_j)
        best.append(row)
        frm.append(src)
    pos = [0] * n
    j = max(range(m), key=lambda k: best[-1][k])
    for i in range(n - 1, -1, -1):
        pos[i] = j
        j = frm[i][j]
    out = []
    for i, p in enumerate(pos):
        if i == 0 and title:
            out.append((TITLE, 0.0))
        elif sc[i][p] >= 0.4 or (n == m and p == i):
            out.append((p, sc[i][p]))
        else:
            out.append((None, sc[i][p]))
    return out


def norm_ko(s):
    return re.sub(r'[^가-힣]', '', s or '')


def is_full_en(note, verse, score):
    """노트의 영어가 그 절의 (거의) 전문인가."""
    a, b = norm_words(note.get('en', '')), norm_words(verse)
    return bool(b) and score >= 0.6 and len(a) / len(b) >= FULL_EN


def is_same_verse_ko(ko, kr):
    """ko 가 kr 절 전문의 다른 표현인가(절 일부만 옮긴 것이 아니라)."""
    a, b = norm_ko(ko), norm_ko(kr)
    if not (a and b) or not KO_LEN[0] <= len(a) / len(b) <= KO_LEN[1]:
        return False
    return difflib.SequenceMatcher(None, a, b).ratio() >= KO_RATIO
