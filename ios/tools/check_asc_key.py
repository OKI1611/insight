"""App Store Connect 비밀 값 4개가 맞는지 확인한다(값은 절대 출력하지 않고 모양과 결과만 알린다)."""
import os, re, sys, time, json, urllib.request, urllib.error
import jwt
from cryptography.hazmat.primitives.serialization import load_pem_private_key

def say(level, msg): print(f"::{level}::{msg}", flush=True)

raw = {k: os.environ.get(k, "") for k in ("APPLE_TEAM_ID", "ASC_KEY_ID", "ASC_ISSUER_ID", "ASC_KEY_P8")}
val = {k: v.strip().replace("\r", "") for k, v in raw.items()}
bad = False
UUID = r"[0-9a-fA-F]{8}-([0-9a-fA-F]{4}-){3}[0-9a-fA-F]{12}"
TEN = r"[A-Z0-9]{10}"
shape = {"APPLE_TEAM_ID": (TEN, "영문 대문자·숫자 10자"), "ASC_KEY_ID": (TEN, "영문 대문자·숫자 10자"),
         "ASC_ISSUER_ID": (UUID, "8-4-4-4-12 모양 36자")}
for k, (pat, desc) in shape.items():
    if not re.fullmatch(pat, val[k]):
        looks = "Issuer ID 모양" if re.fullmatch(UUID, val[k]) else "키 ID·팀 ID 모양" if re.fullmatch(TEN, val[k]) else "p8 내용" if "PRIVATE KEY" in val[k] else "알 수 없는 모양"
        say("error", f"{k}: 모양이 다릅니다(기대: {desc} / 실제: 길이 {len(val[k])}, {looks})"); bad = True
    elif val[k] != raw[k]:
        say("warning", f"{k}: 앞뒤에 빈칸이나 줄바꿈이 있었습니다(자동으로 지우고 씁니다)")
if val["APPLE_TEAM_ID"] and val["APPLE_TEAM_ID"] == val["ASC_KEY_ID"]:
    say("warning", "APPLE_TEAM_ID 와 ASC_KEY_ID 에 같은 값이 들어 있습니다 — 아래 결과로 어느 쪽이 틀렸는지 가립니다")
key = None
try:
    key = load_pem_private_key((val["ASC_KEY_P8"] + "\n").encode(), None)
except Exception as e:
    p = val["ASC_KEY_P8"]
    say("error", f"ASC_KEY_P8: 열쇠 파일로 읽히지 않습니다({type(e).__name__}, {len(p.splitlines())}줄, "
        f"BEGIN 줄 {'있음' if 'BEGIN PRIVATE KEY' in p else '없음'}, END 줄 {'있음' if 'END PRIVATE KEY' in p else '없음'})"); bad = True
if bad: sys.exit(1)

def call(path, individual=False):
    now = int(time.time())
    c = {"iat": now, "exp": now + 600, "aud": "appstoreconnect-v1"}
    c.update({"sub": "user"} if individual else {"iss": val["ASC_ISSUER_ID"]})
    t = jwt.encode(c, key, algorithm="ES256", headers={"kid": val["ASC_KEY_ID"], "typ": "JWT"})
    try:
        with urllib.request.urlopen(urllib.request.Request("https://api.appstoreconnect.apple.com" + path,
                                    headers={"Authorization": "Bearer " + t}), timeout=30) as r:
            return r.status, json.load(r)
    except urllib.error.HTTPError as e:
        return e.code, {}

st, d = call("/v1/apps?limit=5")
if st == 200:
    apps = [a["attributes"]["bundleId"] for a in d["data"]]
    say("notice", f"인증 성공 · 보이는 앱: {', '.join(apps)}")
    st2, d2 = call("/v1/bundleIds?limit=50")
    if st2 != 200:
        say("error", f"인증은 되지만 서명에 필요한 권한이 없습니다(응답 {st2}). 키의 역할이 「앱 관리」나 「관리」여야 합니다"); sys.exit(1)
    teams = {b["attributes"].get("seedId") for b in d2["data"]}
    if teams and val["APPLE_TEAM_ID"] not in teams:
        say("error", "ASC_KEY_ID 는 맞고, APPLE_TEAM_ID 만 이 계정의 팀 ID 와 다릅니다"); sys.exit(1)
    say("notice", "권한·팀 ID 확인 완료"); sys.exit(0)
if call("/v1/apps?limit=1", individual=True)[0] == 200:
    say("error", "개인용 키입니다. 「팀 키」로 새로 만들어야 합니다"); sys.exit(1)
say("error", f"애플이 인증을 거절했습니다(응답 {st}). 네 값의 모양은 맞으므로, ASC_KEY_ID·ASC_ISSUER_ID·ASC_KEY_P8 이 서로 같은 키의 값이 아닙니다(또는 키가 취소됨)")
sys.exit(1)
