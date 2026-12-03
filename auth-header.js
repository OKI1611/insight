/* 공통 헤더 인증 위젯 — #authArea 에 '내 강의실 + 로그인/로그아웃'을 렌더
   라이브러리 불필요(로컬 세션만 읽음). 모든 페이지 헤더에서 동일하게 표시 */
(function(){
  // ===== 채널톡(Channel.io) 실시간 상담 위젯 — 모든 페이지 공통 =====
  // 수강생이 채팅을 시작하면 대표강사 휴대폰/PC 앱으로 알림이 오고, 부재중이면
  // 채널톡 '운영시간·부재중 메시지'가 자동으로 정중한 안내를 보냅니다.
  try{
    (function(){var w=window;if(w.ChannelIO){return;}var ch=function(){ch.c(arguments);};ch.q=[];ch.c=function(args){ch.q.push(args);};w.ChannelIO=ch;function l(){if(w.ChannelIOInitialized){return;}w.ChannelIOInitialized=true;var s=document.createElement("script");s.type="text/javascript";s.async=true;s.src="https://cdn.channel.io/plugin/ch-plugin-web.js";var x=document.getElementsByTagName("script")[0];if(x.parentNode){x.parentNode.insertBefore(s,x);}}if(document.readyState==="complete"){l();}else{w.addEventListener("DOMContentLoaded",l);w.addEventListener("load",l);}})();
    ChannelIO('boot', { pluginKey: '37797b37-e00a-4c2f-8767-16d8fb3dcfd2', hideChannelButtonOnBoot: true });
  }catch(e){}
  // 우리 디자인의 '무엇이든 물어보세요' 버튼 → 채널톡 상담창 열기 (미로드 시 Q&A 게시판 폴백)
  window.__biblyChat = function(){
    if(window.ChannelIO){ try{ ChannelIO('showMessenger'); return; }catch(e){} }
    location.href = 'community.html?board=qna';
  };

  // 간단한 방문 통계 — 세션당 1회, 비로그인 포함 (Supabase REST, 비차단)
  try{
    if(!sessionStorage.getItem('_bv')){
      sessionStorage.setItem('_bv','1');
      var SB='https://bmxkndkwefdgsomlznoo.supabase.co';
      var AK='eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImJteGtuZGt3ZWZkZ3NvbWx6bm9vIiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODA1NzAwODIsImV4cCI6MjA5NjE0NjA4Mn0.l1yHhMVYwMqYSL8ub9PtrJPOl7CYr7yqstG2AER1EaU';
      fetch(SB+'/rest/v1/site_visits',{method:'POST',headers:{apikey:AK,'Content-Type':'application/json',Prefer:'return=minimal'},body:JSON.stringify({path:location.pathname})}).catch(function(){});
    }
  }catch(e){}

  // 전환 추적 — 프로모 카드 등에서 src= 를 달고 들어온 방문은 세션당 1회 제한 없이 따로 남긴다.
  // (어느 자리의 제안이 실제 등록 페이지 유입을 만드는지 관리자 방문통계에서 path 로 구분된다)
  try{
    var _src=new URLSearchParams(location.search).get('src');
    if(_src){
      var SB2='https://bmxkndkwefdgsomlznoo.supabase.co';
      var AK2='eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImJteGtuZGt3ZWZkZ3NvbWx6bm9vIiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODA1NzAwODIsImV4cCI6MjA5NjE0NjA4Mn0.l1yHhMVYwMqYSL8ub9PtrJPOl7CYr7yqstG2AER1EaU';
      fetch(SB2+'/rest/v1/site_visits',{method:'POST',headers:{apikey:AK2,'Content-Type':'application/json',Prefer:'return=minimal'},body:JSON.stringify({path:location.pathname+'?src='+String(_src).slice(0,40)})}).catch(function(){});
    }
  }catch(e){}

  // ===== PWA 자동 업데이트 (모든 페이지) =====
  // 설치형 앱이 새 배포를 자동 감지해 최신 상태로 갱신한다.
  try{
    if('serviceWorker' in navigator){
      var __biHadCtrl = !!navigator.serviceWorker.controller;
      var __biReloading = false;
      var __biLoadedAt = Date.now();
      var __biReload = function(){ if(__biReloading) return; __biReloading = true; location.reload(); };
      // 1) 새 서비스워커가 활성화되면(=새 버전 배포) 자동 새로고침.
      //    단, 접속 직후의 교대는 건너뛴다 — 문서·공용 스크립트는 network-first(no-store)라
      //    방금 받은 페이지가 이미 최신본이고, 이때 리로드하면 홈 책 팝업이 두 번 뜬다(2026-09-28 수정).
      navigator.serviceWorker.addEventListener('controllerchange', function(){
        if(!__biHadCtrl) return;
        if(Date.now() - __biLoadedAt < 60000) return;
        __biReload();
      });
      // 2) 콘텐츠 변경 감지: 현재 문서의 ETag가 바뀌면 갱신
      var __biTag = null;
      var __biGetTag = function(cb){
        try{
          fetch(location.href, { cache:'no-store', method:'HEAD' }).then(function(r){
            var t = r.headers.get('ETag') || r.headers.get('Last-Modified') || '';
            if(t){ cb(t); }
            else { fetch(location.href, { cache:'no-store' }).then(function(r2){ cb(r2.headers.get('ETag') || r2.headers.get('Last-Modified') || ''); }).catch(function(){}); }
          }).catch(function(){});
        }catch(e){}
      };
      var __biShowUpdate = function(){
        if(document.getElementById('biblyUpdateBar')) return;
        var a = document.activeElement;
        var typing = a && (a.tagName === 'INPUT' || a.tagName === 'TEXTAREA' || a.isContentEditable);
        if(!typing){ __biReload(); return; }   // 입력 중이 아니면 즉시 자동 새로고침
        var bar = document.createElement('div');  // 입력 중이면 작성 내용 보호 위해 '탭하여 새로고침' 배너
        bar.id = 'biblyUpdateBar';
        bar.style.cssText = 'position:fixed;left:50%;transform:translateX(-50%);bottom:78px;z-index:2147483647;background:#213a6b;color:#ffffff;padding:11px 18px;border-radius:9999px;box-shadow:0 10px 34px rgba(0,0,0,.32);font-size:14px;display:flex;gap:10px;align-items:center;cursor:pointer;font-family:Pretendard,system-ui,sans-serif';
        bar.innerHTML = '<span>새로운 내용이 있어요</span><b style="color:#e7d6ac">새로고침</b>';
        bar.onclick = __biReload;
        if(document.body) document.body.appendChild(bar);
      };
      var __biCheck = function(){
        __biGetTag(function(t){
          if(!t) return;
          if(__biTag === null){ __biTag = t; return; }   // 최초엔 기준값만 설정
          if(t !== __biTag){ __biTag = t; __biShowUpdate(); }
        });
      };
      window.addEventListener('load', function(){
        navigator.serviceWorker.register('/sw.js').then(function(reg){ try{ reg.update(); }catch(e){} }).catch(function(){});
        __biCheck();
      });
      // 앱을 다시 열거나 탭으로 돌아올 때마다 최신 여부 점검
      document.addEventListener('visibilitychange', function(){
        if(document.visibilityState === 'visible'){
          __biCheck();
          try{ navigator.serviceWorker.getRegistration().then(function(r){ if(r) r.update(); }).catch(function(){}); }catch(e){}
        }
      });
    }
  }catch(e){}

  // 후원 링크 — 가볍고 빠른 전용 후원 페이지로
  var SUP = 'support.html';

  // ===== 접근성·질문 플로팅 UI (모든 페이지) =====
  try{
    if(document.body && !document.getElementById('biblyFab')){
      var SIZES = ['15px','17px','19px','21px'];
      window.__biblyFont = function(d){
        var cur = document.documentElement.style.fontSize || '17px';
        var i = SIZES.indexOf(cur); if(i < 0) i = 1;
        i = Math.max(0, Math.min(SIZES.length - 1, i + d));
        document.documentElement.style.fontSize = SIZES[i];
        try{ localStorage.setItem('biblyFont', SIZES[i]); }catch(e){}
      };
      // 저장해 둔 글자 크기를 페이지에 들어올 때마다 복원한다.
      // (저장만 하고 복원이 없어 페이지를 옮기면 원래 크기로 돌아가던 문제 수정 2026-10-21)
      try{
        var __sv = localStorage.getItem('biblyFont');
        if(__sv && SIZES.indexOf(__sv) > -1) document.documentElement.style.fontSize = __sv;
      }catch(e){}
      var w = document.createElement('div'); w.id = 'biblyFab';
      w.innerHTML =
        '<div style="position:fixed;left:12px;bottom:calc(14px + env(safe-area-inset-bottom));z-index:60" class="flex items-center gap-0.5 bg-white/95 backdrop-blur border border-ink/10 rounded-full shadow-lg px-1.5 py-1">'
        // 휴대폰에선 「가±」 동그라미 하나로 접어 두고, 누르면 가−/가+ 가 펼쳐진다(2026-12-03 — 떠 있는 상자가 본문을 가린다는 점검)
        + '<button id="biblyFontTog" onclick="__biblyFontTog(true)" aria-label="글자 크기 조절 열기" class="rounded-full text-neutral-900 font-bold" style="display:none;width:44px;height:44px;font-size:17px;line-height:1">가<span style="font-size:13px">±</span></button>'
        + '<span style="font-size:12px" class="bfx text-neutral-900/45 px-1 select-none">글자</span>'
        + '<button onclick="__biblyFont(-1)" aria-label="글자 작게" class="bfx rounded-full hover:bg-ink/5 text-neutral-900/60" style="width:44px;height:44px;font-size:15px">가&minus;</button>'
        + '<button onclick="__biblyFont(1)" aria-label="글자 크게" class="bfx rounded-full hover:bg-ink/5 text-neutral-900 font-bold" style="width:44px;height:44px;font-size:20px">가&#43;</button>'
        + '</div>'
        + '<div style="position:fixed;right:14px;bottom:calc(18px + env(safe-area-inset-bottom));z-index:60" class="flex flex-col items-end gap-2.5">'
        + '<button id="installBtn" onclick="__biblyOpenInstall()" aria-label="앱 설치" class="inline-flex items-center gap-1.5 bg-ink text-white font-bold rounded-full shadow-xl hover:bg-navy transition" style="display:none;padding:11px 18px;font-size:15px"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><rect x="6" y="2.5" width="12" height="19" rx="2.5"/><path d="M12 7v7M9.2 11.2 12 14l2.8-2.8"/><path d="M10 18.5h4"/></svg>앱 설치</button>'
        + '<button onclick="__biblyChat()" aria-label="무엇이든 질문하기" class="inline-flex items-center gap-2 bg-gold text-white font-bold rounded-full shadow-xl hover:opacity-95 transition" style="border:none;cursor:pointer">'
        + '<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true" style="margin-left:16px"><path d="M21 11.5a8.5 8.5 0 0 1-12.4 7.6L3 21l1.9-5.6A8.5 8.5 0 1 1 21 11.5z"/><path d="M9.5 9.2a2.5 2.5 0 0 1 4.9.6c0 1.6-2.4 2-2.4 3.2"/><path d="M12 16.5h.01"/></svg>'
        + '<span class="hidden sm:inline" style="padding-right:20px;font-size:15px">무엇이든 물어보세요</span>'
        + '<span class="sm:hidden" style="padding-right:16px;font-size:14px">질문</span>'
        + '</button>'
        + '</div>';
      document.body.appendChild(w);

      // 휴대폰(768px 미만): 글자 상자는 접어 두고, 누르면 펼쳐졌다가 6초 동안 손대지 않으면 다시 접힌다
      (function(){
        var mq = window.matchMedia ? window.matchMedia('(max-width: 767px)') : null;
        var open = false, timer = null;
        function paint(){
          var narrow = !!(mq && mq.matches);
          var tog = document.getElementById('biblyFontTog');
          var xs = w.querySelectorAll('.bfx');
          var showFull = !narrow || open;
          if(tog) tog.style.display = showFull ? 'none' : 'inline-flex';
          for(var i = 0; i < xs.length; i++) xs[i].style.display = showFull ? '' : 'none';
          if(tog){ tog.style.alignItems = 'center'; tog.style.justifyContent = 'center'; }
        }
        function arm(){ clearTimeout(timer); if(open) timer = setTimeout(function(){ open = false; paint(); }, 6000); }
        window.__biblyFontTog = function(v){ open = !!v; paint(); arm(); };
        var box = w.firstElementChild;
        if(box) box.addEventListener('click', function(){ if(open) arm(); });
        if(mq){ if(mq.addEventListener) mq.addEventListener('change', paint); else if(mq.addListener) mq.addListener(paint); }
        paint();
      })();

      // ===== PWA 앱 설치 (모든 페이지 공통) =====
      if(!document.getElementById('installModal')){
        var im = document.createElement('div');
        im.id = 'installModal'; im.style.display = 'none';
        im.className = 'fixed inset-0 z-[120] items-center justify-center bg-black/60 p-4';
        im.innerHTML =
            '<div class="bg-white rounded-2xl p-6 max-w-sm w-full shadow-2xl" style="color:#1a1a1a">'
          + '<div class="flex items-center gap-3 mb-4"><img src="/images/icon-192.png?v=8" alt="BIBLY" style="width:46px;height:46px;border-radius:13px"/>'
          + '<div><h3 class="font-bold text-lg leading-tight">BIBLY 앱으로 설치</h3><p class="text-xs text-gray-500 mt-0.5">홈 화면에 추가하면 앱처럼 전체화면으로 열려요</p></div></div>'
          + '<div id="installAndroid" style="display:none"><p class="text-sm text-gray-600 mb-4">아래 버튼을 누르면 설치 창이 떠요. <b>‘설치’</b>를 선택하면 끝입니다!</p>'
          + '<button onclick="__biblyPwaInstall()" class="w-full py-3 rounded-xl font-semibold text-sm transition" style="background:#213a6b;color:#ffffff">지금 설치하기</button></div>'
          + '<div id="installAndroidManual" style="display:none"><ol class="text-sm text-gray-700 space-y-3">'
          + '<li class="flex gap-2"><span style="color:#171717;font-weight:700">1.</span><span>브라우저 오른쪽 위 <b>⋮ 메뉴</b>(점 3개)를 누르세요.</span></li>'
          + '<li class="flex gap-2"><span style="color:#171717;font-weight:700">2.</span><span><b>‘앱 설치’</b> 또는 <b>‘홈 화면에 추가’</b>를 누르세요.</span></li>'
          + '<li class="flex gap-2"><span style="color:#171717;font-weight:700">3.</span><span><b>‘설치’</b>를 누르면 완료 — 홈 화면에 BIBLY 앱이 생겨요!</span></li>'
          + '</ol><p class="text-xs text-gray-400 mt-3">※ 삼성 인터넷·크롬에서 진행해 주세요.</p></div>'
          + '<div id="installIOS" style="display:none">'
          + '<div id="installIOSSafari" style="display:none"><p class="text-sm" style="color:#8a4b00;background:#fff7e6;border:1px solid #ffd591;border-radius:12px;padding:10px 12px;margin:0 0 14px"><b>지금 브라우저에서는 설치할 수 없어요.</b><br/>카카오톡·네이버 앱 안에서 열린 화면이거나 크롬이면 ‘홈 화면에 추가’가 나오지 않습니다.<br/>오른쪽 아래 <b>⋯</b> 또는 <b>공유</b> → <b>‘다른 브라우저로 열기 / Safari로 열기’</b> 를 누른 뒤 아래 순서대로 하세요.</p></div>'
          + '<ol class="text-sm text-gray-700 space-y-3">'
          + '<li class="flex gap-2"><span style="color:#171717;font-weight:700">1.</span><span>화면 아래(또는 위)의 <b>공유 버튼</b>(네모 상자에서 위로 향한 <b>↑ 화살표</b> 모양)을 누르세요.</span></li>'
          + '<li class="flex gap-2"><span style="color:#171717;font-weight:700">2.</span><span>메뉴를 아래로 내려 <b>‘홈 화면에 추가’</b>를 누르세요.</span></li>'
          + '<li class="flex gap-2"><span style="color:#171717;font-weight:700">3.</span><span>오른쪽 위 <b>‘추가’</b>를 누르면 완료 — 홈 화면에 BIBLY 앱이 생겨요!</span></li>'
          + '</ol><p class="text-xs text-gray-400 mt-3">※ 아이폰은 반드시 <b>사파리(Safari)</b> 브라우저에서 진행해 주세요.</p></div>'
          + '<div id="installOther" style="display:none"><p class="text-sm text-gray-600">브라우저 주소창의 <b>설치 아이콘(⊕)</b>을 누르거나, 메뉴에서 <b>‘앱 설치 / 페이지를 앱으로 설치’</b>를 선택하세요.</p></div>'
          + '<button onclick="document.getElementById(\'installModal\').style.display=\'none\'" class="mt-5 w-full py-2.5 rounded-xl bg-gray-100 hover:bg-gray-200 font-semibold text-sm">닫기</button>'
          + '</div>';
        im.onclick = function(e){ if(e.target === im) im.style.display = 'none'; };
        document.body.appendChild(im);

        var biDP = null;
        var biStandalone = window.matchMedia('(display-mode: standalone)').matches || window.navigator.standalone === true;
        var biUA = navigator.userAgent;
        // 아이패드(iPadOS 13+)는 UA 를 'Macintosh' 로 보내므로 터치 지원 여부로 함께 걸러낸다.
        var biIOS = (/iphone|ipad|ipod/i.test(biUA) || (/Macintosh/.test(biUA) && navigator.maxTouchPoints > 1)) && !window.MSStream;
        // 아이폰은 사파리에서만 '홈 화면에 추가'가 있다. 카카오톡·네이버 등 앱 내 브라우저와 크롬은 불가.
        var biIOSNotSafari = biIOS && (/crios|fxios|edgios|opios/i.test(biUA) || /kakaotalk|naver|instagram|fban|fbav|line\//i.test(biUA) || !/safari/i.test(biUA));
        var biAndroid = /android/i.test(navigator.userAgent);
        // 휴대폰(768px 미만)에선 「앱 설치」를 처음 방문한 날(첫 세션)엔 모든 화면에, 그 뒤로는 홈 화면에서만 띄운다.
        // 떠 있는 단추 셋(글자·앱 설치·질문)이 본문을 가린다는 점검 반영(2026-12-03). PC 는 그대로.
        var biPhoneQuiet = (function(){
          try{
            if(!(window.matchMedia && matchMedia('(max-width: 767px)').matches)) return false;
            if(sessionStorage.getItem('bibly_inst_sess') === '1') return false;   // 첫 세션은 계속 보임
            if(!localStorage.getItem('bibly_inst_seen')){ localStorage.setItem('bibly_inst_seen', '1'); sessionStorage.setItem('bibly_inst_sess', '1'); return false; }
            var p = location.pathname.replace(/\/+$/, '').replace(/\.html$/, '');
            return !(p === '' || p === '/index');
          }catch(e){ return false; }
        })();
        var __biReveal = function(){ if(biStandalone || biPhoneQuiet) return; var b = document.getElementById('installBtn'); if(b) b.style.display = 'inline-flex'; };
        window.addEventListener('beforeinstallprompt', function(e){ e.preventDefault(); biDP = e; __biReveal(); });
        // 앱으로 실행 중(standalone)만 아니면 항상 '앱 설치' 버튼 노출
        // (UA 감지에 의존하지 않음 — 일부 모바일 환경에서 버튼이 안 뜨던 문제 해결)
        if(!biStandalone) __biReveal();
        window.__biblyOpenInstall = function(){
          document.getElementById('installAndroid').style.display = biDP ? 'block' : 'none';
          document.getElementById('installAndroidManual').style.display = (biAndroid && !biDP) ? 'block' : 'none';
          document.getElementById('installIOS').style.display = (biIOS && !biDP) ? 'block' : 'none';
          document.getElementById('installIOSSafari').style.display = (biIOS && !biDP && biIOSNotSafari) ? 'block' : 'none';
          document.getElementById('installOther').style.display = (!biDP && !biIOS && !biAndroid) ? 'block' : 'none';
          document.getElementById('installModal').style.display = 'flex';
        };
        window.__biblyPwaInstall = function(){
          if(!biDP) return;
          document.getElementById('installModal').style.display = 'none';
          biDP.prompt(); biDP.userChoice.then(function(){ biDP = null; var b = document.getElementById('installBtn'); if(b) b.style.display = 'none'; });
        };
        window.addEventListener('appinstalled', function(){ var b = document.getElementById('installBtn'); if(b) b.style.display = 'none'; var m = document.getElementById('installModal'); if(m) m.style.display = 'none'; });
      }

      // 스크롤 내릴 때 플로팅 버튼 숨김(콘텐츠 가림 방지), 올리거나 상단이면 표시
      (function(){
        var cols = w.children;   // [좌: 글자크기, 우: 설치/후원/질문]
        var lastY = window.pageYOffset || 0, hid = null;
        function setHid(h){
          if(h === hid) return; hid = h;
          for(var i = 0; i < cols.length; i++){
            var c = cols[i];
            c.style.transition = 'transform .28s ease, opacity .28s ease';
            c.style.transform = h ? 'translateY(170%)' : '';
            c.style.opacity = h ? '0' : '';
            c.style.pointerEvents = h ? 'none' : '';
          }
        }
        // 플로팅 버튼은 항상 표시 — 모바일에서 스크롤 시 후원·앱설치·질문 버튼이
        // 사라져 '안 보인다'는 피드백 반영. (작고 모서리에 있어 콘텐츠를 거의 가리지 않음)
        if(hid) setHid(false);
        void lastY; void biNarrow;
      })();
    }
  }catch(e){}

  var el = document.getElementById('authArea');
  if(!el) return;
  function readStored(){
    try{
      for(var i=0;i<localStorage.length;i++){
        var k = localStorage.key(i);
        if(!/auth-token/.test(k)) continue;
        var v = JSON.parse(localStorage.getItem(k));
        var s = (v && v.user) ? v : (v && v.currentSession) ? v.currentSession : null;
        if(s && s.user){ if(s.expires_at && s.expires_at*1000 < Date.now()) return null; return s; }
      }
    }catch(e){}
    return null;
  }
  window.__biblyLogout = function(){
    try{ for(var i=localStorage.length-1;i>=0;i--){ var k=localStorage.key(i); if(/-auth-token/.test(k)) localStorage.removeItem(k); } }catch(e){}
    location.reload();
  };
  function render(){
    var loggedIn = !!readStored();
    var support = '';  // 후원 진입은 상단바·헤더 배너로 일원화(2026-09-06)
    if(loggedIn){
      el.innerHTML =
        '<a href="mylearning.html" class="inline-flex items-center gap-1 bg-gold text-white font-semibold px-3 py-1.5 rounded-full hover:opacity-90 transition text-xs whitespace-nowrap">내 강의실</a>'
      + support
      + '<button onclick="__biblyLogout()" class="text-neutral-900/45 hover:text-gold text-sm whitespace-nowrap">로그아웃</button>';
    } else {
      el.innerHTML =
        '<a href="mylearning.html" class="inline-flex items-center gap-1 border border-gold/45 text-gold font-semibold px-3 py-1.5 rounded-full hover:bg-gold/10 transition text-xs whitespace-nowrap">내 강의실</a>'
      + support
      + '<a href="index.html" class="bg-gold text-white font-semibold px-3 py-1.5 rounded-full hover:opacity-90 transition text-xs whitespace-nowrap">로그인</a>';
    }
  }
  render();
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
