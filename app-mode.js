/* app-mode.js — 「앱으로 열렸는가」를 페인트 전에 판정해 <html class="app">를 붙인다.
   플레이 스토어 앱(TWA com.biblynote.twa, 시작 주소 /?source=pwa)·홈 화면에 추가한 PWA(standalone)가 대상.
   세션 저장소만 쓴다: TWA와 크롬 브라우저는 저장소를 공유하므로 localStorage에 남기면
   브라우저로 들어온 방문까지 앱 모드가 되어 버린다. ?app=0 으로 해제(디버그). */
(function(){
  try{
    var q = location.search || '';
    var KEY = 'bibly_app';
    if(/[?&]app=0\b/.test(q)){ try{ sessionStorage.removeItem(KEY); }catch(e){} return; }
    var standalone = false;
    try{ standalone = (window.matchMedia && matchMedia('(display-mode: standalone)').matches) || window.navigator.standalone === true; }catch(e){}
    var fromTwa = /^android-app:\/\/com\.biblynote\.twa/i.test(document.referrer || '');
    // 아이폰 앱(App Store, WKWebView 래퍼): 사용자 에이전트에 BiblyIOS 를 붙이고 시작 주소는 /?source=ios
    var ios = /BiblyIOS/.test(navigator.userAgent || '') || /[?&]source=ios\b/.test(q);
    try{ if(ios) sessionStorage.setItem('bibly_ios', '1'); else ios = sessionStorage.getItem('bibly_ios') === '1'; }catch(e){}
    var flagged = ios || /[?&](source=pwa|app=1)\b/.test(q);
    var session = false; try{ session = sessionStorage.getItem(KEY) === '1'; }catch(e){}
    // PC에 설치한 PWA(넓은 화면)는 웹 레이아웃이 더 낫다 — 1024px 미만에서만 앱 모드
    var narrow = Math.min(screen.width || 9999, window.innerWidth || 9999) < 1024;
    var isApp = ios || ((standalone || fromTwa || flagged || session) && narrow);
    if(!isApp) return;
    try{ sessionStorage.setItem(KEY, '1'); }catch(e){}
    document.documentElement.classList.add('app');
    window.BIBLY_APP = true;
    if(ios){ document.documentElement.classList.add('ios'); window.BIBLY_IOS = true; if(iosGuard()) return; }
    // 홈은 앱 전용 홈으로 — 히스토리를 남기지 않는다(뒤로 가기가 웹 홈으로 튀지 않게)
    var p = location.pathname.replace(/\/+$/, '') || '/';
    // 웹 세부 페이지는 앱 전용 화면(app-menu)으로 — 결제·신청 같은 웹 전용 흐름(buy=, track=, #apply, #order)은 그대로 둔다
    var sub = p.replace(/\.html$/, '');
    var MAP = { '/books':'books', '/notices':'notices', '/event':'events', '/support':'support', '/booklet':'store', '/academy':'academy', '/qna':'qna', '/dictionary':'dictionary', '/qna-board':'board', '/search':'search', '/themes':'themes', '/bible-english':'english', '/translation-notes':'notes', '/resources':'resources' };
    if(MAP[sub]){
      var qs = new URLSearchParams(q), h = location.hash || '';
      var webOnly = (sub === '/booklet' && (qs.get('buy') || qs.get('track') || /#order|#cart/.test(h)))
                 || (sub === '/academy' && /#apply|#packages|#pay/.test(h))
                 || qs.get('web') === '1';
      if(!webOnly){
        var keep = [];
        ['room','id','q','cat','book'].forEach(function(k){ if(qs.get(k)) keep.push(k + '=' + encodeURIComponent(qs.get(k))); });
        if(sub === '/books' && h) keep.push('id=' + encodeURIComponent(h.slice(1)));
        location.replace('/app-menu?p=' + MAP[sub] + (keep.length ? '&' + keep.join('&') : ''));
        return;
      }
    }
    if(p === '/' || p === '/index.html'){
      var keep = q.replace(/[?&](source=pwa|source=ios|app=1)\b/g, '').replace(/^&/, '?');
      if(keep === '?') keep = '';
      location.replace('/app' + keep + (location.hash || ''));
    }
  }catch(e){}
  // ── 아이폰 앱 전용 가드 ──
  // App Store 심사 지침 3.1.1(디지털 상품은 인앱 결제)·3.2.2(기부)·4.8(소셜 로그인) 때문에
  // 아이폰 앱 안에서는 유료 과정 결제·교재(디지털) 스토어·후원·가격 안내·구글/카카오 로그인을 보이지 않는다.
  // 웹(브라우저)과 안드로이드 앱에는 아무 영향이 없다(html.ios 일 때만 동작). 막힌 주소면 true(앱 홈으로 이동).
  function iosGuard(){
    var BLOCK = /^\/(academy|support|booklet|orders|counsel)(\.html)?$/;
    var path = location.pathname.replace(/\/+$/, '') || '/';
    var pq = new URLSearchParams(location.search || '');
    if(BLOCK.test(path) || (/^\/app-menu(\.html)?$/.test(path) && /^(academy|support|store)$/.test(pq.get('p') || ''))){
      location.replace('/app'); return true;
    }
    var css = 'html.ios .ios-hide,html.ios a[href*="academy"],html.ios a[href*="support"],html.ios a[href*="booklet"],'
      + 'html.ios a[href*="p=store"],html.ios a[href*="orders"],html.ios a[href*="paypal"],html.ios a[href*="kakaopay"],'
      + 'html.ios a[href*="toss"],html.ios a[href*="counsel"],html.ios [data-ios-hide]{display:none!important}';
    try{ var st = document.createElement('style'); st.textContent = css; (document.head || document.documentElement).appendChild(st); }catch(e){}
    var LINK = 'a[href*="academy"],a[href*="support"],a[href*="booklet"],a[href*="p=store"],a[href*="orders"]';
    var PRICE = /\d[\d,]*\s*원|후원|무료체험|얼리버드|결제|수강료|인증과정|급수 과정/;
    // 앱 1.0.1 이상은 카카오·Apple 로그인을 앱의 기본 로그인 창으로 연결한다(ios-login.js) → 구글만 숨긴다.
    // 1.0 은 그 다리가 없으므로 카카오도 숨긴다(지침 4.8: 외부 로그인에는 Apple 로그인을 함께 둔다).
    var NATIVE = !!(window.BIBLY_NATIVE_LOGIN && window.webkit && window.webkit.messageHandlers && window.webkit.messageHandlers.biblyLogin);
    var SOCIAL = NATIVE ? /(구글|google)\s*(계정)?\s*(으로|로)?\s*(로그인|시작|계속|가입)/i
                        : /(카카오|구글|kakao|google)\s*(계정)?\s*(으로|로)?\s*(로그인|시작|계속|가입)/i;
    var SOCIAL_OC = NATIVE ? /['"]google['"]/ : /['"](kakao|google)['"]/;
    function hide(el){ if(el && el !== document.body && !el.hasAttribute('data-ios-hide')) el.setAttribute('data-ios-hide', ''); }
    function sweep(){
      try{
        document.querySelectorAll(LINK).forEach(function(a){
          var c = a.closest('.rounded-2xl,.rounded-xl,.sl,li,.card,.ap-card');
          if(c && (c.textContent || '').length < 800 && PRICE.test(c.textContent || '')) hide(c);
        });
        document.querySelectorAll('p,li,span').forEach(function(el){
          if(el.children.length > 4) return;
          var t = el.textContent || '';
          if(t.length < 160 && /무료체험|얼리버드|수강료|후원 계좌/.test(t)) hide(el);
        });
        document.querySelectorAll('button,a').forEach(function(b){
          var t = (b.textContent || '').replace(/\s+/g, ' ').trim();
          var oc = (b.getAttribute('onclick') || '') + ' ' + (b.getAttribute('data-provider') || '');
          if((t.length < 40 && SOCIAL.test(t)) || SOCIAL_OC.test(oc)) hide(b);
        });
      }catch(e){}
    }
    var pending = false;
    function schedule(){ if(pending) return; pending = true; setTimeout(function(){ pending = false; sweep(); }, 80); }
    function start(){
      sweep();
      try{ new MutationObserver(schedule).observe(document.body, { childList:true, subtree:true }); }catch(e){}
    }
    /* 카카오·Apple 로그인 다리 — Supabase 라이브러리보다 먼저 읽어야 하므로 파싱 중이면 동기 로드 */
    if(NATIVE){ try{ var IL = '/ios-login.js?v=20261225a';
      if(document.readyState === 'loading') document.write('<script src="' + IL + '"><\/script>');
      else { var il = document.createElement('script'); il.src = IL; document.head.appendChild(il); } }catch(e){} }
    /* 회원 글·댓글 「신고·차단」(앱스토어 지침 1.2) — 아이폰 앱에서만 */
    try{ var UG = '/ugc-guard.js?v=20261207c';   /* 페이지가 글을 불러오기 전에 fetch 를 감싸야 하므로 파싱 중이면 동기 로드 */
      if(document.readyState === 'loading') document.write('<script src="' + UG + '"><\/script>');
      else { var ug = document.createElement('script'); ug.src = UG; document.head.appendChild(ug); } }catch(e){}
    if(document.readyState === 'loading') document.addEventListener('DOMContentLoaded', start); else start();
    return false;
  }
})();
