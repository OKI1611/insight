/* site-header.js — 공통 헤더 컴포넌트 (모든 하위 페이지 공용)
   사용법: 본문 맨 위에 <div id="siteHeader" data-active="community.html"></div> 를 두고,
           <head> 에서 <script src="/site-header.js"></script> 로 불러온다.
   - 로고 + 메뉴(content/site.json, 없으면 기본값) + 인증영역(내 강의실 · 후원 · 로그인/로그아웃)을 그린다.
   - 로그인 모달이 필요한 페이지는 window.biblyHeaderLogin 함수를 정의하면 '로그인' 클릭 시 그 함수가 호출된다(없으면 index.html 로 이동).
   - <head> 로드(=content-loader.js 와 동일)라 미리보기 환경에서도 실행됨. */
// ── 앱 모드(플레이 스토어 앱·홈 화면 PWA): 상단바·하단 탭바 스타일/스크립트를 함께 싣는다 (app-mode.js 가 html.app 를 붙임)
(function(){
  try{
    if(!document.documentElement.classList.contains('app')) return;
    var l = document.createElement('link'); l.rel = 'stylesheet'; l.href = '/app.css?v=20261220a'; document.head.appendChild(l);
    var j = document.createElement('script'); j.src = '/app-shell.js?v=20261221a'; j.defer = true; document.head.appendChild(j);
  }catch(e){}
})();
// ── 다국어: 고른 언어를 화면이 그려지기 전에 표시(html[data-ui]) + i18n.js 불러오기 ──
(function(){
  try{
    if(window.__biblyI18nBoot) return; window.__biblyI18nBoot = true;
    // 앱(플레이 스토어 앱·홈 화면 PWA)에는 아직 다국어를 넣지 않는다(2026-11-27 저자 지시) → 한국어 고정
    if((document.documentElement.classList.contains('app') || (function(){ try{ return sessionStorage.getItem('bibly_app') === '1'; }catch(e){ return false; } })())){ document.documentElement.setAttribute('data-ui', 'ko'); return; }
    var ok = { ko:1, en:1, es:1, ja:1, zh:1 }, l = 'ko';
    var q = new URLSearchParams(location.search).get('lang');
    if(q && ok[q]) l = q; else { var s = localStorage.getItem('bibly_lang'); if(s && ok[s]) l = s; }
    document.documentElement.setAttribute('data-ui', l);
    if(!window.__biblyI18n){ var j = document.createElement('script'); j.src = '/i18n.js?v=20261223a'; document.head.appendChild(j); }
    // 수강생 질문방 새 글 알림(🔔 + N)
    if(!window.__biblyQnaBell){ var qb = document.createElement('script'); qb.src = '/qna-notify.js?v=20261223a'; qb.defer = true; document.head.appendChild(qb); }
  }catch(e){}
})();
(function(){
  if(window.__biblyHeaderInit) return; window.__biblyHeaderInit = true;
  var SB = 'https://bmxkndkwefdgsomlznoo.supabase.co';
  var AK = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImJteGtuZGt3ZWZkZ3NvbWx6bm9vIiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODA1NzAwODIsImV4cCI6MjA5NjE0NjA4Mn0.l1yHhMVYwMqYSL8ub9PtrJPOl7CYr7yqstG2AER1EaU';
  var ADMIN = 'josephoh1611@gmail.com';
  // 폴백 메뉴 — content/site.json 의 nav 와 동일하게 유지(불일치 시 첫 로드에 깜빡임 발생).
  var DEFAULT_MENU = [
    { label:'소개', href:'about.html', children:[
      { label:'우리의 사명·소개', href:'about.html' },
      { label:'스터디 가이드', href:'guide.html' },
      { label:'강사 소개', href:'about.html#instructor' },
      { label:'설립 이야기 · 간증', href:'about.html#story' },
      { label:'1기 창립 멤버', href:'founding.html' }
    ]},
    { label:'강의·커리큘럼', href:'curriculum.html', children:[
      { label:"무료로 시작하기", href:"welcome.html" },
      { label:"나에게 맞는 강의 찾기", href:"find.html" },
      { label:"커리큘럼 소개", href:"curriculum-guide.html" },
      { label:"커리큘럼 전체 보기", href:"curriculum.html" },
      { label:"기초 단계", href:"curriculum.html?track=0", children:[
          { label:"기독교 기초 · 처음 만나는 신앙", href:"curriculum.html?track=0" },
          { label:"교회 생활 안내", href:"curriculum.html?track=1" },
          { label:"구원 · 복음의 핵심", href:"curriculum.html?track=2" },
          { label:"예수 그리스도 · 그분은 누구신가", href:"curriculum.html?track=3" },
          { label:"기도 · 하나님과의 대화", href:"curriculum.html?track=9" },
          { label:"크리스천 인간관계 · 사람과 사랑", href:"curriculum.html?track=20" },
          { label:"다시 일어서는 힘 · 동기부여", href:"curriculum.html?track=21" }
        ]},
      { label:"초급 단계", href:"curriculum.html?track=4", children:[
          { label:"성경 궁금증 · 자주 묻는 질문", href:"curriculum.html?track=4" },
          { label:"성경 각 권 강해 · 통독", href:"curriculum.html?track=5" },
          { label:"성령의 열매", href:"curriculum.html?track=8" },
          { label:"사도바울 — 은혜와 근성의 사람", href:"curriculum.html?track=18" },
          { label:"위대한 설교자", href:"curriculum.html?track=19" },
          { label:"크리스천 리더십", href:"curriculum.html?track=22" },
          { label:"영화를 읽다 · 문화 속 진리", href:"curriculum.html?track=23" },
          { label:"신앙 에세이 · 분별", href:"curriculum.html?track=24" },
          { label:"단편 강의 · 그 외 말씀", href:"curriculum.html?track=25" }
        ]},
      { label:"중급 단계", href:"curriculum.html?track=6", children:[
          { label:"레위기 강해", href:"curriculum.html?track=6" },
          { label:"로마서 핵심 강해", href:"curriculum.html?track=7" },
          { label:"기독교 세계관 · 들리는 강의", href:"curriculum.html?track=10" },
          { label:"신학노트 · 핵심 교리", href:"curriculum.html?track=11" },
          { label:"이단·사이비 분별", href:"curriculum.html?track=12" },
          { label:"예언의 기초 · 구약과 다니엘", href:"curriculum.html?track=13" },
          { label:"성경예언 마스터 · 개념잡기", href:"curriculum.html?track=14" },
          { label:"창세기 강해 · 선악과의 비밀", href:"curriculum.html?track=28" }
        ]},
      { label:"고급 단계", href:"curriculum.html?track=15", children:[
          { label:"천년왕국 세미나", href:"curriculum.html?track=15" },
          { label:"휴거와 재림 Q&A", href:"rapture.html" },
          { label:"요한계시록 강해 · 짐승의 정체", href:"curriculum.html?track=16" },
          { label:"종말과 국제정세 · 제3성전", href:"curriculum.html?track=17" },
          { label:"요한계시록 강해", href:"curriculum.html?track=27" }
        ]},
      { label:"교양 · 특강", href:"curriculum.html?track=26" }
    ]},
    { label:'성경', href:'bible.html', children:[
      { label:'성경 읽기', href:'bible.html' },
      { label:'말씀묵상 노트', href:'meditation.html' },
      { label:'기도 모음', href:'prayers.html' },
      { label:'성경암송 365', href:'memorize.html' },
      { label:'성경 통독표 (1년 1독)', href:'bible-plan.html' },
      { label:'바이블 잉글리시', href:'bible-english.html' },
      { label:'자료실 (PDF 자료)', href:'resources.html' },
      { label:'1611년 킹제임스 서문', href:'kjv-preface.html' }
    ]},
    { label:'성경사전', href:'dictionary.html', children:[
      { label:'성경사전', href:'dictionary.html' },
      { label:'주제별 성경 Q&A', href:'themes.html' },
      { label:'성경 권별 Q&A', href:'qa-book.html' }
    ]},
    { label:'질의응답', href:'qna.html', children:[
      { label:'질의응답 전체', href:'qna.html' },
      { label:'요한계시록 Q&A', href:'qna.html?room=rev' },
      { label:'휴거와 재림 Q&A', href:'rapture.html' },
      { label:'신앙·성경 Q&A', href:'qna.html?room=gen' },
      { label:'이단 바로 알기', href:'heresy.html' },
      { label:'무엇이든 물어보세요', href:'ask.html' },
      { label:'수강생 질문방', href:'qna-board.html' },
      { label:'자료실', href:'resources.html' },
      { label:'칼럼', href:'column.html' }
    ]},
    { label:'스토어', href:'booklet.html', children:[
      { label:'인증과정 수강권', href:'booklet.html#academy' },
      { label:'PDF 책자·이용권', href:'booklet.html' },
      { label:'장바구니', href:'booklet.html#cart' },
      { label:'주문·결제 내역', href:'orders.html' },
      { label:'고객센터(결제·환불)', href:'store-help.html' },
      { label:'환불 정책', href:'refund.html' }
    ]},
    { label:'저자의 책', href:'books.html', cols:2, children:[
      { label:'저자의 책 전체', href:'books.html' },
      { label:'종말·예언', href:'books.html?cat=end', children:[
        { label:'천년왕국을 아십니까 (대표작)', href:'books.html#millennium' },
        { label:'라스트 세븐 (신간)', href:'books.html#lastseven' },
        { label:'THE MARK 더 마크 (신간)', href:'books.html#mark' },
        { label:'결말을 아는 사람', href:'books.html#ending' },
        { label:'그 나라에서 만나요', href:'books.html#seeyou' },
        { label:'마귀는 거짓말을 하지 않는다', href:'books.html#devil' }
      ]},
      { label:'교회와 신앙', href:'books.html?cat=church', children:[
        { label:'새겨진 이름 (신간)', href:'books.html#engraved' },
        { label:'가이사의 교회, 하나님의 교회', href:'books.html#caesar' },
        { label:'교회를 떠나고서야, 예수를 만났다', href:'books.html#church' }
      ]},
      { label:'성경', href:'books.html?cat=bible', children:[
        { label:'킹제임스 성경 정본역 한영대역', href:'books.html#kjv' }
      ]},
      { label:'에세이·소설', href:'books.html?cat=essay', children:[
        { label:'가면의 시대', href:'books.html#mask' },
        { label:'엄마 향기', href:'books.html#mom' }
      ]}
    ]},
    { label:'아카데미 인증과정', href:'academy.html', children:[
      { label:'과정 소개', href:'academy.html' },
      { label:'급수 패키지·수강료', href:'academy.html#packages' },
      { label:'등록 신청', href:'academy.html#apply' }
    ]}
  ];

  function esc(s){ return String(s == null ? '' : s).replace(/[&<>"]/g, function(c){ return {'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;'}[c]; }); }

  function readStored(){
    try{
      for(var i=0;i<localStorage.length;i++){
        var k = localStorage.key(i); if(!/auth-token/.test(k)) continue;
        var v = JSON.parse(localStorage.getItem(k));
        var s = (v && v.user) ? v : (v && v.currentSession) ? v.currentSession : null;
        if(s && s.user){ if(s.expires_at && s.expires_at*1000 < Date.now()) return null; return s; }
      }
    }catch(e){}
    return null;
  }
  window.__biblyLogout = window.__biblyLogout || function(){
    try{ for(var i=localStorage.length-1;i>=0;i--){ var k=localStorage.key(i); if(/-auth-token/.test(k)) localStorage.removeItem(k); } }catch(e){}
    location.reload();
  };
  window.__biblyHeaderLoginClick = function(){
    if(typeof window.biblyHeaderLogin === 'function'){ try{ window.biblyHeaderLogin(); return; }catch(e){} }
    location.href = 'index.html';
  };
  // 홈/로고 클릭: 이미 홈(index)에 있으면 해시 제거 후 맨 위로 (엉뚱한 위치로 가는 문제 방지)
  window.__biblyHome = function(e){
    var p = location.pathname;
    var onIndex = p === '/' || p === '/index.html' || /\/index\.html$/.test(p) || p.charAt(p.length-1) === '/';
    if(onIndex){
      if(e && e.preventDefault) e.preventDefault();
      if(location.hash){ try{ history.replaceState(null,'',p); }catch(_){} }
      window.scrollTo({ top:0, behavior:'smooth' });
      return false;
    }
    return true;
  };

  // 새 로고(logo-heritage-wide)에 BIBLE INSIGHT 워드마크가 포함되어 있어
  // 옆에 한글 브랜드명을 병기하면 중복 + 헤더 폭 초과 → 로고 단독 사용(2026-08-05).
  // 휴대폰에서는 오른쪽 버튼 묶음(검색·바로 수강·메뉴) 때문에 한 줄에 13자가 안 들어간다.
  // → sm 미만에서만 '아카데미'를 아랫줄로 내리고 영문 줄을 대신 감춘다(같은 남색·같은 굵기).
  var LOGO =
    '<a href="index.html" onclick="return __biblyHome(event)" class="bhLogo flex items-center gap-2.5 shrink-0" aria-label="바이블 인사이트 아카데미 홈">'
    + '<img src="/images/icon-192.png?v=8" alt="바이블 인사이트 아카데미 모노그램" class="w-9 h-9 md:w-10 md:h-10 rounded-lg shadow-soft shrink-0" />'
    + '<span class="leading-none"><span class="bhName block font-display text-[17px] md:text-[19px] font-extrabold tracking-tight whitespace-nowrap" style="color:#182c54">바이블 인사이트<span class="hidden sm:inline"> 아카데미</span></span>'
    + '<span class="mt-[3px] block sm:hidden font-display text-[12px] font-extrabold tracking-tight" style="color:#182c54">아카데미</span>'
    + '<span class="mt-1 hidden sm:block text-[12px] font-bold tracking-[0.22em]" style="color:#00704a">BIBLE INSIGHT</span></span></a>';

  var mount, active;

  function _hrefOf(h){ return String(h).charAt(0) === '#' ? ('index.html' + h) : h; }
  function _isOn(h){ return _hrefOf(h).split('?')[0] === active; }
  function _qsOf(h){ var q = String(h||'').split('#')[0].split('?')[1]; return q || ''; }
  function _qsOn(h){
    var q = _qsOf(h); if(!q) return false;
    var cur = new URLSearchParams(location.search || ''), want = new URLSearchParams(q), ok = true;
    want.forEach(function(v, k){ if(cur.get(k) !== v) ok = false; });
    return ok;
  }
  // 같은 파일을 가리키는 형제가 여럿이면(질의응답 전체 / ?room=rev / ?room=gen)
  // 쿼리까지 맞는 하나만 켠다. 쿼리가 없는 '전체'는 나머지가 다 어긋날 때만 켠다.
  function _kidOn(h, sibs){
    if(!_isOn(h)) return false;
    var same = (sibs || []).filter(function(c){ return _isOn(c.href); });
    if(same.length < 2) return true;
    if(_qsOf(h)) return _qsOn(h);
    return !same.some(function(c){ return _qsOf(c.href) && _qsOn(c.href); });
  }
  function menuHTML(menu){
    return menu.map(function(m){
      var href = _hrefOf(m.href), kids = m.children || [];
      var on = _isOn(m.href) || kids.some(function(c){ return _isOn(c.href); });
      var cls = on ? 'text-gold font-semibold biblyOn' : 'hover:text-gold';
      if(!kids.length) return '<a href="' + href + '" class="biblyTop whitespace-nowrap ' + cls + '">' + esc(m.label) + '</a>';
      var caret = '<svg width="11" height="11" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5" class="ml-0.5 opacity-60"><path d="M6 9l6 6 6-6"/></svg>';
      var sub = kids.map(function(c){
        var gk = c.children || [];
        var head = '<a href="' + _hrefOf(c.href) + '"' + (gk.length ? ' class="navGroupHead"' : '') + '>' + esc(c.label) + '</a>';
        if(!gk.length) return head;
        return '<div class="navGrp">' + head + gk.map(function(g){ return '<a href="' + _hrefOf(g.href) + '" class="navSub">' + esc(g.label) + '</a>'; }).join('') + '</div>';
      }).join('');
      // cols:2(예: 저자의 책) → 묶음을 두 단으로 놓아 세로로 길어지지 않게, 오른쪽 끝 메뉴라 오른쪽에 맞춘다
      return '<div class="navItem"><a href="' + href + '" class="biblyTop whitespace-nowrap inline-flex items-center ' + cls + '">' + esc(m.label) + caret + '</a>'
        + '<div class="navDrop' + (m.cols ? ' navR' : '') + '"><div class="navDropCard' + (m.cols ? ' navCols' : '') + '">' + sub + '</div></div></div>';
    }).join('');
  }

  // 메인 헤더 우측 CTA — 두란노식 강조 '바로 수강' + 내 강의실(로그인/로그아웃은 상단 퀵바)
  function mainCtaHTML(){
    return '<a href="search.html" aria-label="스마트 검색" title="스마트 검색" class="bhSearch inline-flex items-center justify-center w-9 h-9 rounded-full hover:bg-ink/5 text-neutral-900/70"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"><circle cx="11" cy="11" r="7"/><path d="m20 20-3.4-3.4"/></svg></a>'
      // 색은 초록(주 버튼) 하나만 — 후원·내 강의실은 무채색 테두리 버튼으로(2026-09-18 정돈)
      + '<a href="watch.html" class="bhCta inline-flex items-center gap-1 bg-gold text-white font-bold px-3.5 py-1.5 rounded-full hover:opacity-90 transition text-xs whitespace-nowrap shadow-soft">▶ 바로 수강</a>'
      + '<a href="support.html" class="hidden md:inline-flex items-center gap-1.5 border border-neutral-300 bg-white text-neutral-700 font-bold px-4 py-1.5 rounded-full hover:border-neutral-500 hover:text-neutral-900 transition text-xs whitespace-nowrap"><svg width="12" height="12" viewBox="0 0 24 24" fill="#e11d48" aria-hidden="true"><path d="M12 21.35l-1.45-1.32C5.4 15.36 2 12.28 2 8.5 2 5.42 4.42 3 7.5 3c1.74 0 3.41.81 4.5 2.09C13.09 3.81 14.76 3 16.5 3 19.58 3 22 5.42 22 8.5c0 3.78-3.4 6.86-8.55 11.54L12 21.35z"/></svg> 후원하기</a>'
      + '<a href="mylearning.html" class="hidden 2xl:inline-flex items-center gap-1 border border-neutral-300 bg-white text-neutral-700 font-semibold px-3 py-1.5 rounded-full hover:border-neutral-500 hover:text-neutral-900 transition text-xs whitespace-nowrap">내 강의실</a>';
  }
  // 상단 퀵바(유틸리티) — 수학싸부식: 공지·이벤트·후원 + 로그인 상태/마이메뉴
  function topbarHTML(){
    var sep = '<span class="sep hidden sm:inline">·</span>';
    var common = '<a href="notices.html">공지사항</a>' + sep
      + '<a href="event.html" class="font-semibold">혜택 이벤트</a>' + sep
      + '<a href="support.html" class="hidden sm:inline">후원</a>';
    var s = readStored(), right;
    if(s && s.user){
      var nm = (s.user.user_metadata && (s.user.user_metadata.full_name || s.user.user_metadata.name)) || (s.user.email ? s.user.email.split('@')[0] : '회원');
      var admin = (s.user.email === ADMIN) ? sep + '<a href="admin.html" class="!text-gold font-semibold">관리자</a>' : '';
      right = '<span id="biblyLangSlot"></span>' + sep + '<span id="biblyAuthName" class="font-semibold !text-paper/90">' + esc(nm) + '님</span>' + sep
        + '<a href="mylearning.html" class="hidden sm:inline">마이</a>' + sep
        + '<a href="bible-plan.html" class="hidden sm:inline">성경 통독</a>' + sep
        + common + admin + sep
        + '<button onclick="__biblyLogout()">로그아웃</button>';
    } else {
      right = '<span id="biblyLangSlot"></span>' + sep + common + sep + '<button onclick="__biblyHeaderLoginClick()" class="font-semibold !text-gold">로그인</button>';
    }
    return '<div class="bibly-topbar bg-ink text-xs"><div class="max-w-7xl mx-auto px-4 h-9 flex items-center justify-end gap-x-2.5 overflow-x-auto">' + right + '</div></div>';
  }

  // 모바일 드롭다운 메뉴(햄버거)
  function mobileMenuHTML(menu){
    var items = menu.map(function(m){
      var href = _hrefOf(m.href), kids = m.children || [];
      if(!kids.length) return '<a href="' + href + '" class="py-3 border-b border-ink/5 ' + (_isOn(m.href) ? 'text-gold font-semibold' : 'text-neutral-900/75') + '">' + esc(m.label) + '</a>';
      var head = '<a href="' + href + '" class="pt-3 pb-1 font-bold ' + (_isOn(m.href) ? 'text-gold' : 'text-neutral-900/80') + '">' + esc(m.label) + '</a>';
      var sub = kids.map(function(c){
        var gk = c.children || [];
        var a = '<a href="' + _hrefOf(c.href) + '" class="py-2 pl-4 border-b border-ink/5 text-[14px] ' + (_kidOn(c.href, kids) ? 'text-gold font-semibold' : 'text-neutral-900/60') + '">└ ' + esc(c.label) + '</a>';
        if(!gk.length) return a;
        // 묶음(단계·책 분류)은 눌러서 펼치는 접이식 — 지금 보고 있는 곳이 든 묶음만 펼쳐 둔다
        var open = _kidOn(c.href, kids) || gk.some(function(g){ return _kidOn(g.href, gk); });
        return '<details class="mGrp"' + (open ? ' open' : '') + '><summary class="py-2.5 pl-4 border-b border-ink/5 text-[14px] ' + (open ? 'text-gold font-semibold' : 'text-neutral-900/70 font-medium') + '">└ ' + esc(c.label) + '</summary>'
          + '<a href="' + _hrefOf(c.href) + '" class="py-2 pl-9 border-b border-ink/5 text-[13.5px] text-gold font-semibold">· 전체 보기</a>'
          + gk.map(function(g){ return '<a href="' + _hrefOf(g.href) + '" class="py-2 pl-9 border-b border-ink/5 text-[13.5px] ' + (_kidOn(g.href, gk) ? 'text-gold font-semibold' : 'text-neutral-900/55') + '">· ' + esc(g.label) + '</a>'; }).join('')
          + '</details>';
      }).join('');
      return head + sub;
    }).join('');
    return '<div class="max-w-6xl mx-auto px-4 py-1 flex flex-col text-[15px]">'
      + '<a href="search.html" class="py-3 border-b border-ink/5 text-gold font-semibold">스마트 검색</a>' + items
      + '<a href="mylearning.html" class="py-3 border-b border-ink/5 text-gold font-semibold">내 강의실</a>'
      + '<a href="index.html" onclick="return __biblyHome(event)" class="py-3 text-neutral-900/55">홈</a>'
      + '</div>';
  }
  window.__biblyToggleMenu = function(){ var m = document.getElementById('biblyMobMenu'); if(m) m.classList.toggle('hidden'); };

  function headerHTML(menu){
    return topbarHTML()
      + '<header class="sticky top-0 z-40 bg-paper/90 backdrop-blur border-b border-ink/8">'
      + '<div class="bhRow max-w-7xl mx-auto px-3 sm:px-4 h-14 flex items-center gap-2 sm:gap-3">'
      + LOGO
      // 1280px(xl) 화면에서 로고+메뉴 9개+버튼이 가로로 넘치지 않게, 2xl 미만에서는 간격·글자를 좁힌다
      + '<nav id="navmenu" class="hidden xl:flex items-center gap-3 2xl:gap-5 text-[13.5px] 2xl:text-[14.5px] font-medium text-neutral-900 whitespace-nowrap pl-1">' + menuHTML(menu) + '</nav>'
      // 360px 폭(갤럭시 계열)에서 메뉴 버튼이 화면 밖으로 7px 밀려나지 않게 sm 미만의 여백·간격을 줄인다
      + '<div class="ml-auto flex items-center gap-1 sm:gap-3 text-sm shrink-0">' + mainCtaHTML()
      + '<button id="biblyHamb" aria-label="메뉴 열기" onclick="__biblyToggleMenu()" class="bhHamb xl:hidden w-9 h-9 -mr-1 flex items-center justify-center rounded-lg hover:bg-ink/5 text-neutral-900/70"><svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"><path d="M4 6h16M4 12h16M4 18h16"/></svg></button>'
      + '</div>'
      + '</div>'
      + '<div id="biblyMobMenu" class="xl:hidden hidden border-t border-ink/8 bg-paper/95 backdrop-blur shadow-sm max-h-[calc(100dvh-6.5rem)] overflow-y-auto overscroll-contain">' + mobileMenuHTML(menu) + '</div>'
      + '</header>';
  }

  // 로그인한 회원의 실제 이름(profiles.full_name)으로 보강 — 비차단
  function refineName(s){
    if(!s || !s.user || !s.user.id) return;
    var uid = s.user.id;
    fetch(SB + '/rest/v1/profiles?select=full_name&id=eq.' + uid, { headers:{ apikey:AK, Authorization:'Bearer ' + (s.access_token || AK) } })
      .then(function(r){ return r.ok ? r.json() : []; })
      .then(function(rows){
        var fn = rows && rows[0] && rows[0].full_name; if(!fn) return;
        var span = document.getElementById('biblyAuthName'); if(!span) return;
        var admin = (s.user.email === ADMIN) ? ' <span class="text-gold font-semibold">· 관리자</span>' : '';
        span.innerHTML = esc(fn) + '님' + admin + ' · <button onclick="__biblyLogout()" class="hover:text-gold">로그아웃</button>';
      }).catch(function(){});
  }

  // 공통 푸터(하위 페이지) — 이미 footer가 있는 페이지는 건너뜀
  var YT = 'https://www.youtube.com/channel/UC82IOMnZud8NNt3BYzAxTMg';
  var BLOG = 'https://blog.naver.com/gaonview';
  function footerHTML(){
    function lnk(href, label){ return '<a href="' + href + '" class="text-neutral-600 hover:text-gold transition">' + label + '</a>'; }
    return '<footer class="bibly-footer bg-paper border-t border-neutral-200 pt-14 pb-10 mt-16">'
      + '<div class="max-w-6xl mx-auto px-5 grid gap-10 md:grid-cols-[1.5fr_1fr]">'
      + '<div class="max-w-md">'
      + '<p class="font-bold text-xl tracking-tight text-neutral-900">BIBLY<span class="text-gold">.</span> <span class="text-neutral-500 text-sm font-medium">바이블 인사이트</span></p>'
      + '<p class="text-sm mt-3 text-neutral-600 leading-relaxed">말씀으로 시대를 읽다 — 유튜브 「오광일의 인사이트 브리핑」 공식 강의 플랫폼</p>'
      + '<p class="text-sm mt-4 text-neutral-800 font-medium">contact@biblynote.com</p>'
      + '<p class="text-xs mt-4 text-neutral-400 leading-relaxed">본 사이트 강의 영상의 무단 다운로드·녹화·재배포를 금합니다.</p>'
      + '</div>'
      + '<nav class="grid grid-cols-2 gap-x-8 gap-y-3 text-sm">'
      + lnk('curriculum.html', '커리큘럼') + lnk('academy.html', '정규 심화 과정')
      + lnk('about.html', '우리의 사명') + lnk('qna.html', '질의응답')
      + lnk('resources.html', '자료실') + lnk('column.html', '칼럼')
      + lnk('mylearning.html', '내 강의실') + lnk(YT, '유튜브 채널')
      + lnk('support.html', '후원 안내') + lnk(BLOG, '네이버 블로그')
      + lnk('terms.html', '이용약관') + lnk('refund.html', '환불 정책')
      + '</nav>'
      + '</div>'
      + '<p class="text-center text-neutral-400 text-xs mt-12 pt-7 border-t border-neutral-200 max-w-6xl mx-auto px-5">© 2026 BIBLY · 바이블 인사이트 (오광일의 인사이트 브리핑). All rights reserved.</p>'
      + '</footer>';
  }

  function injectNavCSS(){
    if(document.getElementById('biblyNavCSS')) return;
    var st = document.createElement('style'); st.id = 'biblyNavCSS';
    // 2026-09-18 전면 정돈 — 색을 검정 글자 + 초록 포인트 하나로 줄인 깔끔한 메뉴(언론사 헤더 참고).
    // 금색 그라데이션 밑줄·초록 점·색 배경을 걷어내고, 선택/호버는 초록 글자 + 가는 초록 밑줄만 쓴다.
    st.textContent = '.navItem{position:relative}.navItem>a{cursor:pointer}'
      + '.biblyTop{position:relative;padding:6px 2px;letter-spacing:-.005em;color:#222;transition:color .15s}'
      + '.biblyTop:hover,.navItem:hover>.biblyTop,.biblyOn{color:#00704a}'
      + '.biblyTop::after{content:"";position:absolute;left:2px;right:2px;bottom:0;height:2px;background:#00704a;border-radius:2px;transform:scaleX(0);transform-origin:left;transition:transform .18s ease}'
      + '.biblyTop:hover::after,.navItem:hover>.biblyTop::after,.biblyOn::after{transform:scaleX(1)}'
      + '.navDrop{position:absolute;left:0;top:100%;padding-top:12px;opacity:0;visibility:hidden;transform:translateY(6px);transition:opacity .16s,transform .16s,visibility .16s;z-index:60}'
      + '.navItem:hover .navDrop{opacity:1;visibility:visible;transform:none}'
      + '.navDropCard{background:#fff;border:1px solid rgba(21,32,58,.12);border-radius:.8rem;box-shadow:0 18px 50px -22px rgba(21,32,58,.4);padding:.4rem;min-width:220px;'
      + 'max-height:calc(100vh - 170px);overflow-y:auto;overscroll-behavior:contain}'   // 단계별 과목 목록이 길어져 세로 스크롤
      + '.navDropCard a{display:block;padding:.55rem .85rem;border-radius:.5rem;font-size:.9rem;font-weight:600;color:#222;white-space:nowrap;transition:background .12s,color .12s}'
      + '.navDropCard a:hover{background:#f4f5f7;color:#00704a}'
      + '.navDropCard a.navGroupHead{margin-top:.3rem;padding-top:.65rem;border-top:1px solid rgba(21,32,58,.09);font-size:.78rem;font-weight:800;color:#8a94a6;letter-spacing:.06em}'
      + '.navDropCard a.navGroupHead:hover{background:none;color:#00704a}'
      + '.navDropCard a.navSub{padding:.42rem .85rem .42rem 1.35rem;font-size:.84rem;font-weight:500;color:#3c485e}'
      + '.navDrop.navR{left:auto;right:-40px}.navDropCard.navCols{column-count:2;column-gap:.3rem;min-width:470px}.navCols .navGrp{break-inside:avoid}.navCols>a:first-child{break-after:avoid}'
      + '.mGrp>summary{list-style:none;cursor:pointer;display:flex;align-items:center;justify-content:space-between}.mGrp>summary::-webkit-details-marker{display:none}'
      + '.mGrp>summary::after{content:"";width:8px;height:8px;margin-right:6px;border-right:2px solid #9aa3b2;border-bottom:2px solid #9aa3b2;transform:rotate(45deg);transition:transform .15s}'
      + '.mGrp[open]>summary::after{transform:rotate(-135deg)}.mGrp>a{display:block}'
      + '.bibly-topbar a,.bibly-topbar button{color:rgba(247,249,252,.72);white-space:nowrap;transition:color .15s}'
      + '.bibly-topbar a:hover,.bibly-topbar button:hover{color:#ffffff}'
      + '.bibly-topbar .sep{color:rgba(247,249,252,.22)}'
      + '.bibly-topbar>div{scrollbar-width:none}.bibly-topbar>div::-webkit-scrollbar{display:none}'
      // 휴대폰 폭 맞춤(2026-12-20) — 갤럭시 화면 폭은 280(폴드 바깥)·320·344·360·384·412px로 제각각이고, 글자 크기를 키우면 rem 치수도 함께 커진다.
      // 머리글이 화면보다 넓어지면 폰이 페이지 전체를 축소해 보여 주므로, 머리글만은 px로 고정하고 좁을수록 덜 중요한 단추부터 감춘다(감춘 것은 메뉴 안에 있다).
      + '.bibly-topbar>div{justify-content:flex-start!important}.bibly-topbar>div>:first-child{margin-left:auto}.bibly-topbar>div>*{flex-shrink:0}'
      + '.bibly-topbar,.bhRow{-webkit-text-size-adjust:100%;text-size-adjust:100%}'
      + 'input.flex-1,textarea.flex-1,select.flex-1{min-width:0}'
      + '@media (max-width:639px){'
      +   '.bibly-topbar>div{font-size:12.5px;height:38px!important;padding-left:12px!important;padding-right:12px!important;column-gap:9px!important}'
      +   '.bhRow{height:56px!important;padding-left:12px!important;padding-right:8px!important;gap:6px!important}'
      +   '.bhRow .bhLogo{gap:8px!important}.bhRow .bhLogo img{width:36px!important;height:36px!important}.bhRow .bhName{font-size:17px!important}'
      +   '.bhRow .bhSearch{width:40px!important;height:44px!important}.bhRow .bhHamb{width:44px!important;height:44px!important;margin-right:0!important}'
      +   '.bhRow .bhCta{font-size:12.5px!important;padding:0 12px!important;height:36px!important}'
      + '}'
      + '@media (max-width:389px){.bhRow .bhLogo img{width:34px!important;height:34px!important}.bhRow .bhName{font-size:16px!important}.bhRow .bhCta{font-size:12px!important;padding:0 9px!important}.bhRow .bhSearch{width:34px!important}}'
      + '@media (max-width:359px){.bhRow .bhSearch{display:none!important}}'
      + '@media (max-width:389px){.bibly-topbar a[href="notices.html"]{display:none}}@media (max-width:319px){.bibly-topbar a[href="event.html"]{display:none}}'
      + '@media (max-width:309px){.bhRow .bhCta{display:none!important}}';
    document.head.appendChild(st);
  }
  function build(){
    mount = document.getElementById('siteHeader');
    if(!mount) return;
    injectNavCSS();
    active = mount.getAttribute('data-active') || (location.pathname.split('/').pop() || 'index.html');
    // 1) 즉시 렌더 — 직전 방문에서 캐시한 최신 메뉴가 있으면 그것으로(깜빡임 방지), 없으면 기본 메뉴
    var initMenu = DEFAULT_MENU;
    try{ var cm = JSON.parse(localStorage.getItem('bibly_nav') || 'null'); if(cm && cm.length) initMenu = cm; }catch(e){}
    var initKey = JSON.stringify(initMenu);
    mount.outerHTML = headerHTML(initMenu);
    // 2) site.json 으로 메뉴 갱신 — 캐시 저장 + 내용이 다를 때만 재렌더(불필요한 교체·깜빡임 방지)
    fetch('content/site.json?t=' + Date.now()).then(function(r){ return r.json(); }).then(function(s){
      var mn = (s && s.nav && s.nav.length) ? s.nav : (s && s.menu);
      if(mn){
        try{ localStorage.setItem('bibly_nav', JSON.stringify(mn)); }catch(e){}
        if(JSON.stringify(mn) !== initKey){
          var nav = document.getElementById('navmenu'); if(nav){ nav.className = nav.className.replace('text-neutral-900/90','text-neutral-900'); nav.innerHTML = menuHTML(mn); }
          var mob = document.getElementById('biblyMobMenu'); if(mob) mob.innerHTML = mobileMenuHTML(mn);
        }
      }
      // 사업자 정보 공통 표기(전 페이지 하단 자동 · 이미 표기된 페이지는 건너뜀)
      try{
        var biz = s && s.business;
        if(biz && biz.reg_no && document.body.innerText.indexOf(biz.reg_no) < 0){
          var eco = biz.ecommerce_no ? ('제 ' + biz.ecommerce_no + ' 호') : (biz.ecommerce_status || '신고 준비 중');
          var addr = String(biz.address || '').replace('강남구', '<span style="color:#00704a;font-weight:600">강남구</span>');
          var cell = function(label, val){
            return '<div style="display:flex;gap:12px;align-items:baseline">'
              + '<span style="flex:none;min-width:90px;color:#9ca3af;font-size:12px;font-weight:600;letter-spacing:.01em">' + label + '</span>'
              + '<span style="color:#404040;font-size:12px;line-height:1.55">' + val + '</span></div>';
          };
          var ytSvg = '<svg width="15" height="15" viewBox="0 0 24 24" fill="#fff" aria-hidden="true"><path d="M23.5 6.2a3 3 0 0 0-2.1-2.1C19.5 3.5 12 3.5 12 3.5s-7.5 0-9.4.6A3 3 0 0 0 .5 6.2 31 31 0 0 0 0 12a31 31 0 0 0 .5 5.8 3 3 0 0 0 2.1 2.1c1.9.6 9.4.6 9.4.6s7.5 0 9.4-.6a3 3 0 0 0 2.1-2.1A31 31 0 0 0 24 12a31 31 0 0 0-.5-5.8zM9.5 15.6V8.4l6.3 3.6z"/></svg>';
          var blogSvg = '<svg width="12" height="12" viewBox="0 0 24 24" fill="#fff" aria-hidden="true"><path d="M16.273 12.845 7.376 0H0v24h7.726V11.156L16.624 24H24V0h-7.727v12.845z"/></svg>';
          var blogUrl = (s && s.blog && s.blog.url) || BLOG;
          var bl = document.createElement('div');
          bl.setAttribute('data-bibly-bizinfo','');
          bl.style.cssText = 'max-width:1120px;margin:40px auto 0;padding:30px 20px 8px;text-align:left;border-top:1px solid #e5e5e5';
          bl.innerHTML =
            '<div style="display:flex;justify-content:space-between;align-items:center;flex-wrap:wrap;gap:12px;margin-bottom:22px">'
            +   '<div style="display:flex;align-items:center;gap:10px">'
            +     '<img src="/images/logo-heritage-wide.png?v=3" alt="바이블 인사이트" style="height:28px;width:auto"/>'
            +     '<span style="font-weight:700;font-size:14px;color:#262626;letter-spacing:-.01em">BIBLY <span style="color:#00704a">·</span> 바이블 인사이트</span>'
            +   '</div>'
            +   '<div style="display:flex;align-items:center;gap:8px">'
            +     '<a href="' + YT + '" target="_blank" rel="noopener" aria-label="YouTube" style="display:inline-flex;align-items:center;justify-content:center;width:30px;height:30px;border-radius:50%;background:#00704a">' + ytSvg + '</a>'
            +     '<a href="' + blogUrl + '" target="_blank" rel="noopener" aria-label="네이버 블로그" style="display:inline-flex;align-items:center;justify-content:center;width:30px;height:30px;border-radius:50%;background:#00704a">' + blogSvg + '</a>'
            +   '</div>'
            + '</div>'
            + '<div style="display:grid;grid-template-columns:repeat(auto-fit,minmax(min(240px,100%),1fr));gap:12px 34px">'
            +   cell('상호', biz.name)
            +   cell('대표', biz.ceo)
            +   cell('사업자등록번호', biz.reg_no)
            +   cell('통신판매업 신고', eco)
            +   cell('주소', addr)
            +   cell('전화', biz.phone || '')
            +   cell('문의', biz.contact_email || '')
            + '</div>';
          var f = document.querySelector('footer');
          if(f) f.appendChild(bl); else document.body.appendChild(bl);
        }
      }catch(e){}
      // 통신판매업 신고번호 단일화: data-biz="eco" 표시 자리를 site.json 값으로 채움
      //  (하드코딩 페이지 index·store-help·terms 도 site.json 한 곳만 고치면 자동 반영)
      try{
        var bz = s && s.business;
        var ecoTxt = (bz && bz.ecommerce_no) ? ('제 ' + bz.ecommerce_no + ' 호')
                     : ((bz && bz.ecommerce_status) ? bz.ecommerce_status : '신고 준비 중');
        var nodes = document.querySelectorAll('[data-biz="eco"]');
        for(var i=0;i<nodes.length;i++){ nodes[i].textContent = ecoTxt; }
      }catch(e){}
      // 왼쪽 퀵메뉴 바(전 페이지 공통 · 자주 쓰는 곳 바로가기 + 맨 위로)
      try{ buildQuickRail(s); }catch(e){}
    }).catch(function(){ try{ buildQuickRail(null); }catch(e){} });
    // 3) 로그인 이름 보강
    refineName(readStored());
    // 4) 공통 푸터(기존 footer 없을 때만)
    try{
      if(!document.querySelector('footer')){
        var wrap = document.createElement('div'); wrap.innerHTML = footerHTML();
        document.body.appendChild(wrap.firstChild);
      }
    }catch(e){}
    // 5) 왼쪽 퀵메뉴 바(site.json 흐름과 무관하게 항상 생성 · 중복 방지 가드 있음)
    try{ buildQuickRail(null); }catch(e){}
  }

  // 왼쪽 퀵메뉴 바(메가스터디식) — 자주 쓰는 곳 바로가기 + 맨 위로. 전 페이지 공통, 데스크톱 섹션 사이드바와 겹치면 자동 숨김.
  function buildQuickRail(s){
    if(document.getElementById('biblyRail')) return;
    var yt = (s && s.youtube && s.youtube.channel_url) || 'https://www.youtube.com/channel/UC82IOMnZud8NNt3BYzAxTMg';
    var items = [
      { ic:'▶', lb:'유튜브', href:yt, ext:true },
      { ic:'', lb:'성경', href:'bible.html' },
      { ic:'', lb:'사전', href:'dictionary.html' },
      { ic:'', lb:'강의', href:'curriculum.html' },
      { ic:'', lb:'교재구매', href:'booklet.html' },
      { ic:'', lb:'장바구니', href:'booklet.html#cart' },
      { ic:'', lb:'후원', href:'support.html' }
    ];
    if(!document.getElementById('biblyRailCSS')){
      var st = document.createElement('style'); st.id='biblyRailCSS';
      st.textContent =
        // 위아래를 헤더 아래~화면 끝으로 묶고 margin:auto 로 그 사이에서만 세로 중앙 정렬한다.
        // (top:50% 로 중앙에 두면 화면이 짧을 때 상단이 스티키 헤더 밑으로 들어가 잘렸다)
        '#biblyRail{position:fixed;left:12px;top:var(--railTop,150px);bottom:12px;height:max-content;margin:auto 0;'
        + 'max-height:calc(100vh - var(--railTop,150px) - 24px);overflow-y:auto;overscroll-behavior:contain;'
        + 'z-index:44;display:flex;flex-direction:column;gap:1px;background:#fff;border:1px solid rgba(33,58,107,.1);border-radius:16px;box-shadow:0 12px 34px -14px rgba(21,32,58,.35);padding:6px}'
        + '#biblyRail::-webkit-scrollbar{width:0;height:0}'
        + '#biblyRail a{display:flex;flex-direction:column;align-items:center;gap:2px;width:58px;padding:9px 0;border-radius:12px;text-decoration:none;color:#42506c;transition:background .15s,color .15s;cursor:pointer}'
        + '#biblyRail a:hover{background:#f4f7fc;color:#00704a}'
        + '#biblyRail .ic{font-size:17px;line-height:1}'
        + '#biblyRail .lb{font-size:12px;font-weight:700;letter-spacing:-.02em}'
        + '#biblyRail .rtop{border-top:1px solid rgba(33,58,107,.08);margin-top:3px;padding-top:9px;color:rgba(33,58,107,.45)}'
        + '@media(max-width:767px){#biblyRail{display:none}}'    // 모바일에선 본문 가림 방지로 숨김
        + '@media(max-height:420px){#biblyRail{display:none}}';  // 화면이 너무 낮으면(가로 모드 등) 숨김
      document.head.appendChild(st);
    }
    var rail = document.createElement('nav'); rail.id='biblyRail'; rail.setAttribute('aria-label','빠른 이동 메뉴');
    var html = items.map(function(it){
      return '<a href="'+it.href+'"'+(it.ext?' target="_blank" rel="noopener"':'')+' title="'+it.lb+'"><span class="ic">'+it.ic+'</span><span class="lb">'+it.lb+'</span></a>';
    }).join('');
    html += '<a class="rtop" title="맨 위로" onclick="window.scrollTo({top:0,behavior:\'smooth\'});return false;"><span class="ic">⤴</span><span class="lb">TOP</span></a>';
    rail.innerHTML = html;
    document.body.appendChild(rail);
    // 퀵바는 항상 화면 맨 왼쪽 가장자리에 고정
    rail.style.left = '12px'; rail.style.right = 'auto';

    // 상단 스티키 헤더 높이를 재서 레일 시작 위치(--railTop)로 넘긴다.
    // 헤더 높이는 페이지·화면폭·스크롤에 따라 달라지므로 리사이즈·스크롤 때 다시 잰다.
    function syncRailTop(){
      var h = 0;
      try{
        // 스크롤 전에는 헤더가 아직 상단에 붙어 있지 않으므로 '현재 위치'가 아니라
        // 'top:0 으로 붙게 되어 있는가(css top)'로 판별하고 높이만 가져온다.
        var cand = document.querySelectorAll('header,[data-sticky-header]');
        for(var i=0;i<cand.length;i++){
          var cs = getComputedStyle(cand[i]);
          if(cs.position!=='sticky' && cs.position!=='fixed') continue;
          if(cs.display==='none') continue;
          var ct = parseFloat(cs.top);
          if(isNaN(ct) || ct>2) continue;                        // 상단 고정이 아닌 것 제외
          var b = cand[i].getBoundingClientRect();
          if(b.width < innerWidth*0.7) continue;                 // 전체폭 헤더만
          if(b.height < 30 || b.height > innerHeight*0.6) continue;  // 전면 오버레이 등 제외
          if(b.height > h) h = b.height;
        }
      }catch(e){}
      if(!h) h = 138;                                   // 헤더를 못 찾으면 안전한 기본값
      document.documentElement.style.setProperty('--railTop', Math.round(h+12)+'px');
    }
    syncRailTop();
    var t=null;
    function later(){ clearTimeout(t); t=setTimeout(syncRailTop,120); }
    window.addEventListener('resize', later);
    window.addEventListener('scroll', later, { passive:true });
  }

  if(document.readyState === 'loading') document.addEventListener('DOMContentLoaded', build);
  else build();
})();

// ── 공지 바 자동 로드(전 페이지 공통) — 헤더 아래 상시 노출, notice-bar.js 참조 ──
(function(){
  var s = document.createElement('script');
  s.src = '/notice-bar.js?v=4'; s.defer = true;
  document.head.appendChild(s);
})();

/* ── 모바일 터치 영역 확장 (공통 모듈 · 중복 실행 방지 가드 있음) ── */
(function(){
  // ===== 모바일 터치 영역 넓히기 (모든 페이지 공통) =====
  //  40~60대 이용자가 많아 손가락으로 누르기 좋아야 한다. 다만 글자 크기나 줄 간격을
  //  바꾸면 디자인이 흐트러지므로, 보이는 모습은 그대로 두고 '누를 수 있는 범위'만
  //  가상 요소(::after)로 위아래로 넓힌다.
  //  이웃한 다른 링크와 겹치면 엉뚱한 곳이 눌리므로, 위아래 여유만큼만 넓힌다.
  try{
    (function(){
      if(window.__biTapInit) return; window.__biTapInit = true;
      var MQ = window.matchMedia('(max-width: 767px)');
      var TARGET = 40;     // 목표 최소 탭 높이(px)
      var MINGAIN = 6;     // 이보다 적게 넓어지면 굳이 손대지 않는다

      function injectCSS(){
        if(document.getElementById('biTapCSS')) return;
        var st = document.createElement('style'); st.id = 'biTapCSS';
        st.textContent =
          '@media(max-width:767px){'
          + '.biTap{position:relative}'
          + '.biTap::after{content:"";position:absolute;left:0;right:0;top:50%;'
          +   'transform:translateY(-50%);height:var(--biTapH,100%);'
          +   'min-height:100%;pointer-events:auto}'
          + '}';
        document.head.appendChild(st);
      }

      function run(){
        if(!MQ.matches) return;
        injectCSS();
        var nodes = [];
        document.querySelectorAll('a[href],button').forEach(function(el){
          var cs = getComputedStyle(el);
          if(cs.display === 'none' || cs.visibility === 'hidden') return;
          var r = el.getBoundingClientRect();
          if(r.width < 8 || r.height <= 0) return;
          nodes.push({ el: el, r: r, cs: cs });
        });

        nodes.forEach(function(n){
          var el = n.el, r = n.r;
          if(r.height >= 32) return;                       // 이미 충분함
          if(!(el.textContent || '').trim()) return;        // 아이콘 전용은 건드리지 않음
          if(el.closest('.biTap')) return;                  // 중첩 방지
          // 문단 속에 끼인 인라인 링크는 제외 — 넓히면 윗줄·아랫줄 글자를 덮는다
          if(n.cs.display === 'inline'){
            var p = el.parentElement;
            if(p && p.textContent.trim().length > (el.textContent || '').trim().length + 12) return;
          }
          // 위아래로 얼마나 여유가 있는지 — 가로가 겹치는 다른 클릭 요소까지의 거리
          var up = Infinity, down = Infinity;
          nodes.forEach(function(o){
            if(o.el === el || el.contains(o.el) || o.el.contains(el)) return;
            var q = o.r;
            if(q.right <= r.left + 1 || q.left >= r.right - 1) return;   // 가로로 안 겹치면 무관
            if(q.bottom <= r.top + 1) up = Math.min(up, r.top - q.bottom);
            else if(q.top >= r.bottom - 1) down = Math.min(down, q.top - r.bottom);
          });
          var room = Math.max(0, Math.min(up, down));

          // 이웃도 같이 넓어지므로 여유의 '절반'까지만 차지한다(서로 겹치지 않게)
          var grow = isFinite(room) ? Math.max(0, room / 2 - 1) : TARGET;
          var h = Math.min(TARGET, r.height + grow * 2);
          if(h - r.height < MINGAIN) return;                // 효과가 미미하면 건너뜀
          el.classList.add('biTap');
          el.style.setProperty('--biTapH', Math.round(h) + 'px');
        });
      }

      var t = null;
      function later(){ clearTimeout(t); t = setTimeout(run, 300); }
      if(document.readyState === 'loading') document.addEventListener('DOMContentLoaded', later);
      else later();
      window.addEventListener('load', later);
      window.addEventListener('resize', later);
    })();
  }catch(e){}

})();

/* ===== 공개 게시판 표시 이름 (2026-09-07 신설) =====
   게시판·댓글의 author_name 컬럼은 정책상 익명도 읽을 수 있다(select using(true)).
   여기에 실명이나 이메일이 그대로 들어가면 그대로 공개 노출된다.
   그래서 '저장 시점에' 가려서 넣는다. 화면에서만 가리는 것은 소용없다 —
   API 로 표를 직접 조회하면 원본이 그대로 나오기 때문이다.
   가리기 규칙은 db/founding_wall.sql 의 mask_name 과 동일하게 맞춘다.
     1글자 → *  /  2글자 → 김*  /  3글자 이상 → 홍*동
   ⚠이메일은 어떤 형태로도 쓰지 않는다. 앞부분만 잘라 써도 계정 추측에 쓰인다. */
window.biblyMaskName = function(name){
  var s = String(name == null ? '' : name).trim();
  if(!s) return '회원';
  var a = Array.from(s);                       // 이모지·결합문자 안전하게 분해
  if(a.length === 1) return '*';
  if(a.length === 2) return a[0] + '*';
  return a[0] + new Array(a.length - 1).join('*') + a[a.length - 1];
};
/* profiles.full_name 을 받아 공개용 표시 이름을 만든다.
   keepFull=true 는 운영자(강사) 전용 — 강사 이름은 채널 브랜드라 가리지 않는다. */
window.biblyDisplayName = function(fullName, keepFull){
  var s = String(fullName == null ? '' : fullName).trim();
  if(!s || s.indexOf('@') >= 0) return '회원';  // 이메일이 흘러들어온 경우도 차단
  return keepFull ? s : window.biblyMaskName(s);
};
