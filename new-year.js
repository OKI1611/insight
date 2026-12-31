/* new-year.js — 2027 새해 말씀 카드 팝업(홈 index.html · 앱 홈 app.html 공용, 2026-12-31)
   · 카드 세 장 중 하나를 골라 「말씀 카드」(3:4) 또는 「휴대폰 배경」(9:16)으로 저장한다.
   · END(한국 시간)가 지나면 저절로 뜨지 않는다. 미리 보기: 주소에 ?newyear=1
   · 카드 글자가 한국어라 한국어 화면에서만 띄운다.
   · 이 팝업이 뜨는 방문에는 책 팝업을 띄우지 않는다(한 번 방문에 팝업 하나). index.html 에서는 책 팝업 스크립트보다 먼저 불러올 것.
   · 그림 만드는 도구: D:/책 지필 작업/홈페이지 제작/2027 새해 카드/도구/make_cards.py */
(function(){
  var END = Date.parse('2027-01-16T00:00:00+09:00');
  var KEY = 'bibly_ny2027_until', SEEN = 'bibly_ny2027_seen';
  var test = /[?&]newyear=1\b/.test(location.search);
  if(window.__ny2027) return; window.__ny2027 = 1;
  if((document.documentElement.getAttribute('data-ui') || 'ko') !== 'ko') return;
  if(!test){
    if(Date.now() >= END) return;
    try{ if(Date.now() < (+localStorage.getItem(KEY) || 0) || sessionStorage.getItem(SEEN)) return; }catch(e){}
  }
  try{ sessionStorage.setItem('bibly_book_popup_seen', '1'); }catch(e){}

  var DIR = '/images/newyear/2027-', V = '?v=1';
  var CARDS = [
    { k:'shepherd', t:'주님과 함께 걷는 새해', a:'주님과 함께 걷는 새해. 여호와는 나의 목자시니, 내게 모자람이 없도다. 시편 23:1' },
    { k:'newpath',  t:'새 길로 나서는 새해',   a:'새 길로 나서는 새해. 보라, 내가 새 일을 행하리니 이제 나타날 것이라. 이사야 43:19' },
    { k:'morning',  t:'아침마다 새로운 은혜',  a:'아침마다 새로운 은혜. 그 인자와 긍휼이 아침마다 새로우니, 주의 신실하심이 크시도다. 예레미야애가 3:23' }
  ];
  var cur = 0, box, last, files = {};
  var ua = navigator.userAgent || '';
  var iOS = /iPhone|iPad|iPod/.test(ua) || (navigator.platform === 'MacIntel' && navigator.maxTouchPoints > 1);

  var CSS = '#ny27{position:fixed;inset:0;z-index:130;display:flex;align-items:center;justify-content:center;padding:max(12px,env(safe-area-inset-top)) 12px max(12px,env(safe-area-inset-bottom));font-family:Pretendard,system-ui,sans-serif;color:#1f2937;word-break:keep-all}'
  + '#ny27 *{box-sizing:border-box}#ny27 .bg{position:absolute;inset:0;background:rgba(17,28,48,.55)}'
  + '#ny27 .bx{position:relative;width:100%;max-width:372px;max-height:100%;overflow:auto;background:#fffdf8;border-radius:22px;box-shadow:0 30px 70px -20px rgba(0,0,0,.5);padding:14px 14px 6px;animation:ny27 .35s ease-out}'
  + '@keyframes ny27{from{opacity:0;transform:translateY(14px)}}@media(prefers-reduced-motion:reduce){#ny27 .bx{animation:none}}'
  + '#ny27 .pic{position:relative;margin:0 auto;aspect-ratio:3/4;width:min(100%,calc((100dvh - 292px)*.75));min-width:150px;border-radius:14px;overflow:hidden;background:#dbe8f2}'
  + '#ny27 .pic img{display:block;width:100%;height:100%;object-fit:cover;-webkit-touch-callout:default}'
  + '#ny27 .x{position:absolute;top:4px;right:4px;z-index:2;width:44px;height:44px;border:0;background:none;padding:6px;cursor:pointer}'
  + '#ny27 .x span{display:flex;align-items:center;justify-content:center;width:32px;height:32px;border-radius:50%;background:rgba(255,255,255,.88);color:#1f3a68;box-shadow:0 2px 8px rgba(0,0,0,.18)}'
  + '#ny27 .th{display:flex;align-items:center;justify-content:center;gap:10px;margin:10px 0}'
  + '#ny27 .th button{width:46px;height:46px;padding:0;border:2px solid transparent;border-radius:12px;overflow:hidden;background:none;opacity:.6;cursor:pointer}'
  + '#ny27 .th button[aria-pressed=true]{border-color:#1f3a68;opacity:1}#ny27 .th img{display:block;width:100%;height:100%;object-fit:cover;border-radius:9px}'
  + '#ny27 h2{margin:10px 0 0;text-align:center;font-size:18px;font-weight:800;line-height:1.35;color:#1f3a68;letter-spacing:-.02em}#ny27 .d{display:none;margin:8px 0 0;font-size:16px;line-height:1.6;color:#4b5563}'
  + '#ny27 .bt{display:flex;gap:8px}#ny27 .bt button{flex:1;min-width:0;min-height:48px;padding:6px 8px;border-radius:12px;border:1.5px solid #1f3a68;background:#fff;color:#1f3a68;font:inherit;font-size:15.5px;font-weight:700;line-height:1.25;cursor:pointer}'
  + '#ny27 .bt .p{background:#1f3a68;color:#fff}#ny27 .ms{margin:6px 0 0;min-height:20px;text-align:center;font-size:13.5px;line-height:1.45;color:#4b5563}'
  + '#ny27 .ft{display:flex;justify-content:space-between;align-items:center;gap:8px}#ny27 .ft button,#ny27 .ft label{min-height:44px;display:flex;align-items:center;gap:7px;border:0;background:none;font:inherit;font-size:14px;color:#4b5563;cursor:pointer;padding:0 4px}'
  + '#ny27 .ft input{width:18px;height:18px;accent-color:#1f3a68;margin:0}#ny27 button:focus-visible{outline:3px solid #c99a4b;outline-offset:2px}'
  + '@media(min-width:760px) and (min-height:460px){#ny27 .bx{max-width:744px;padding:20px;display:grid;grid-template-columns:auto 1fr;column-gap:26px}#ny27 .pic{width:min(340px,calc((100dvh - 80px)*.75))}#ny27 .sd{display:flex;flex-direction:column;justify-content:center;min-width:0}#ny27 .w{padding-right:30px}#ny27 h2{margin:0;text-align:left;font-size:24px}#ny27 .d{display:block}#ny27 .th{justify-content:flex-start;margin:20px 0}#ny27 .th button{width:62px;height:62px}#ny27 .bt{flex-direction:column}#ny27 .bt button{flex:none}#ny27 .ms{text-align:left}#ny27 .x{position:absolute;top:8px;right:8px}#ny27 .x span{background:#f1f3f7;box-shadow:none}}'
  + '@media(max-width:340px){#ny27 .bt button{font-size:14px}}';

  function url(kind){ return DIR + CARDS[cur].k + '-' + kind + '.jpg' + V; }
  function say(t){ box.querySelector('.ms').textContent = t; }
  function show(i){
    cur = (i + CARDS.length) % CARDS.length;
    var im = box.querySelector('.pic img'); im.src = url('view'); im.alt = CARDS[cur].a;
    box.querySelectorAll('.th button').forEach(function(b, n){ b.setAttribute('aria-pressed', n === cur ? 'true' : 'false'); });
    say('');
    if(iOS){ load('card'); load('wallpaper'); }   // 아이폰 공유창은 누른 즉시 떠야 해서 파일을 미리 받아 둔다
  }
  function load(kind){
    var u = url(kind), name = 'BibleInsight-2027-' + CARDS[cur].k + '-' + kind + '.jpg';
    if(!files[u]) files[u] = { p: fetch(u).then(function(r){ if(!r.ok) throw 0; return r.blob(); })
      .then(function(b){ return (files[u].f = new File([b], name, { type:'image/jpeg' })); })
      .catch(function(){ delete files[u]; return null; }) };
    return files[u];
  }
  function save(kind){
    var done = kind === 'card' ? '말씀 카드를 저장했습니다.' : '휴대폰 배경 그림을 저장했습니다.';
    if(iOS && navigator.canShare){          // 아이폰: 공유창의 「이미지 저장」이 사진 앱으로 들어간다
      var o = load(kind);
      if(!o.f){ say('그림을 준비하고 있습니다. 잠시 뒤 한 번 더 눌러 주세요.'); return; }
      if(navigator.canShare({ files:[o.f] })){
        say('열린 창에서 「이미지 저장」을 눌러 주세요.');
        navigator.share({ files:[o.f] }).catch(function(){ say(''); });
        return;
      }
    }
    var a = document.createElement('a'); a.href = url(kind); a.download = 'BibleInsight-2027-' + CARDS[cur].k + '-' + kind + '.jpg';
    document.body.appendChild(a); a.click(); a.remove();
    say(/KAKAOTALK|Instagram|FBAN|FBAV|NAVER/i.test(ua) ? '저장이 안 되면 위 그림을 길게 눌러 저장해 주세요.' : done);
  }
  function close(){
    try{ if(box.querySelector('input').checked) localStorage.setItem(KEY, String(Date.now() + 864e5)); }catch(e){}
    document.removeEventListener('keydown', key); box.remove(); if(last && last.focus) last.focus();
  }
  function key(e){
    if(e.key === 'Escape') close();
    else if(e.key === 'ArrowRight') show(cur + 1);
    else if(e.key === 'ArrowLeft') show(cur - 1);
    else if(e.key === 'Tab'){
      var f = box.querySelectorAll('button,input'), a = f[0], z = f[f.length - 1];
      if(e.shiftKey && document.activeElement === a){ e.preventDefault(); z.focus(); }
      else if(!e.shiftKey && document.activeElement === z){ e.preventDefault(); a.focus(); }
    }
  }
  function open(){
    if(document.getElementById('ny27')) return;
    var st = document.createElement('style'); st.textContent = CSS; document.head.appendChild(st);
    box = document.createElement('div'); box.id = 'ny27';
    box.setAttribute('role', 'dialog'); box.setAttribute('aria-modal', 'true'); box.setAttribute('aria-label', '2027 새해 말씀 카드');
    box.innerHTML = '<div class="bg"></div><div class="bx">'
      + '<button type="button" class="x" aria-label="닫기"><span><svg width="16" height="16" viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round"><path d="M3 3l10 10M13 3L3 13"/></svg></span></button>'
      + '<div class="pic"><img width="720" height="960"></div>'
      + '<div class="sd"><div class="w"><h2>새해 복 많이 받으세요</h2><p class="d">2027년에도 말씀과 함께 걷겠습니다. 마음에 드는 말씀 카드를 골라 간직해 주세요.</p></div>'
      + '<div class="th">' + CARDS.map(function(c, i){ return '<button type="button" data-i="' + i + '" aria-label="' + c.t + '"><img src="' + DIR + c.k + '-thumb.jpg' + V + '" alt="" width="160" height="160"></button>'; }).join('') + '</div>'
      + '<div class="bt"><button type="button" class="p" data-s="card">말씀 카드 저장</button><button type="button" data-s="wallpaper">휴대폰 배경 저장</button></div>'
      + '<p class="ms" role="status"></p>'
      + '<div class="ft"><label><input type="checkbox">오늘 하루 보지 않기</label><button type="button" class="c">닫기</button></div></div></div>';
    last = document.activeElement;
    document.body.appendChild(box); show(0);
    box.querySelector('.bg').onclick = box.querySelector('.x').onclick = box.querySelector('.c').onclick = close;
    box.querySelector('.th').onclick = function(e){ var b = e.target.closest('button'); if(b) show(+b.dataset.i); };
    box.querySelector('.bt').onclick = function(e){ var b = e.target.closest('button'); if(b) save(b.dataset.s); };
    var x0 = null, pic = box.querySelector('.pic');
    pic.addEventListener('touchstart', function(e){ x0 = e.touches[0].clientX; }, { passive:true });
    pic.addEventListener('touchend', function(e){ if(x0 === null) return; var d = e.changedTouches[0].clientX - x0; x0 = null; if(Math.abs(d) > 45) show(cur + (d < 0 ? 1 : -1)); });
    document.addEventListener('keydown', key);
    box.querySelector('.x').focus({ preventScroll:true });
    try{ sessionStorage.setItem(SEEN, '1'); }catch(e){}
  }
  // 첫 카드 그림이 준비된 뒤에 연다(빈 상자가 먼저 보이지 않게)
  function start(){ setTimeout(function(){ var i = new Image(), t = setTimeout(open, 4000); i.onload = function(){ clearTimeout(t); open(); }; i.src = url('view'); }, 900); }
  if(document.body) start(); else document.addEventListener('DOMContentLoaded', start);
})();
