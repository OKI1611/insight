/* ios-login.js — 아이폰 앱(1.0.1 이상) 전용: 카카오·Apple 로그인을 앱의 기본 로그인 창으로 연결한다.
   - App Store 지침 4.8: 카카오 같은 외부 로그인을 쓰는 앱은 「Apple로 로그인」도 함께 둔다.
   - 앱(WebView.swift)이 문서 시작 때 window.BIBLY_NATIVE_LOGIN 을 심고 biblyLogin 다리를 연다.
     app-mode.js 는 그 표시가 있을 때만 이 파일을 (Supabase 라이브러리보다 먼저) 동기로 불러온다.
   - 웹 브라우저·안드로이드 앱·아이폰 1.0 에는 아무 영향이 없다.
   흐름: 카카오 버튼 → 앱이 애플 보안 로그인 창(ASWebAuthenticationSession)으로 Supabase 카카오 로그인 → 토큰을 돌려받아 여기서 setSession
         Apple 버튼  → 앱이 아이폰 기본 「Apple로 로그인」 → 신원 토큰을 돌려받아 여기서 signInWithIdToken */
(function(){
  var bridge = window.webkit && window.webkit.messageHandlers && window.webkit.messageHandlers.biblyLogin;
  if(!bridge || window.__biblyLogin) return;
  window.__biblyLogin = true;

  function ask(provider){ try{ bridge.postMessage({ provider: provider, redirect: location.href.split('#')[0] }); }catch(e){} }
  window.biblyNativeLogin = ask;

  // ① 페이지가 만드는 Supabase 클라이언트의 카카오 로그인(signInWithOAuth)을 앱 로그인 창으로 돌린다
  var real = null, wrapped = null, args = null;
  function wrap(v){
    if(!v || typeof v.createClient !== 'function') return v;
    var cc = v.createClient;
    var o = Object.create(v);   // 라이브러리 내보내기 값은 읽기 전용일 수 있어 덮어쓰지 않고 새 속성으로 얹는다
    Object.defineProperty(o, 'createClient', { configurable: true, value: function(){
      if(!args) args = [arguments[0], arguments[1]];
      var c = cc.apply(v, arguments);
      try{
        var orig = c.auth.signInWithOAuth.bind(c.auth);
        c.auth.signInWithOAuth = function(p){
          if(p && p.provider === 'kakao'){ ask('kakao'); return Promise.resolve({ data: { provider: 'kakao', url: null }, error: null }); }
          return orig(p);
        };
      }catch(e){}
      return c;
    } });
    return o;
  }
  try{
    var pre = window.supabase;
    Object.defineProperty(window, 'supabase', {
      configurable: true, enumerable: true,
      get: function(){ return wrapped; },
      set: function(v){ real = v; wrapped = wrap(v); }
    });
    if(pre) window.supabase = pre;
  }catch(e){}

  // ② 앱이 로그인 창을 마치고 부른다 — 세션을 저장소에 넣고 그 화면을 다시 연다
  function client(){
    if(!real || !args) return null;
    return real.createClient(args[0], args[1], { auth: {
      flowType: 'implicit', persistSession: true, autoRefreshToken: false, detectSessionInUrl: false,
      lock: function(_n, _t, fn){ return Promise.resolve().then(fn); } } });
  }
  function go(redirect){
    var base = (redirect || location.href).split('#')[0];
    if(base === location.href.split('#')[0]) location.reload(); else location.replace(base);
  }
  function fail(e){
    alert('로그인을 마치지 못했습니다. 잠시 뒤 다시 시도해 주세요.' + (e ? '\n(' + ((e && e.message) || e) + ')' : ''));
  }
  window.biblyNativeDone = function(r){
    if(!r) return;
    if(r.error){ fail(r.error); return; }
    var c = client();
    if(!c){ fail('화면을 새로 고친 뒤 다시 눌러 주세요'); return; }
    var job;
    if(r.kind === 'apple'){
      job = c.auth.signInWithIdToken({ provider: 'apple', token: r.token, nonce: r.nonce }).then(function(res){
        if(res && !res.error && r.name){
          var m = (res.data && res.data.user && res.data.user.user_metadata) || {};
          if(!m.full_name && !m.name) return c.auth.updateUser({ data: { full_name: r.name, name: r.name } }).then(function(){ return res; });
        }
        return res;
      });
    } else {
      job = c.auth.setSession({ access_token: r.access_token, refresh_token: r.refresh_token });
    }
    job.then(function(res){ if(res && res.error) throw res.error; go(r.redirect); }).catch(fail);
  };

  // ③ 카카오 로그인 버튼 바로 아래에 같은 크기의 「Apple로 로그인」 버튼
  var LOGO = '<svg viewBox="0 0 17 20" width="15" height="18" aria-hidden="true" style="display:inline-block;vertical-align:-3px;margin-right:6px">'
    + '<path fill="currentColor" d="M14.1 10.6c0-2.6 2.1-3.8 2.2-3.9-1.2-1.8-3.1-2-3.7-2-1.6-.2-3.1.9-3.9.9-.8 0-2-.9-3.4-.9C3.6 4.8 2 5.8 1.1 7.4c-1.9 3.2-.5 8 1.3 10.6.9 1.3 1.9 2.7 3.3 2.6 1.3-.1 1.8-.9 3.4-.9s2 .9 3.4.8c1.4 0 2.3-1.3 3.2-2.6 1-1.5 1.4-2.9 1.4-3-.1 0-2.9-1.1-3-4.3zM11.5 3c.7-.9 1.2-2.1 1.1-3.3-1 0-2.3.7-3 1.6-.7.8-1.3 2-1.1 3.2 1.1.1 2.3-.6 3-1.5z"/></svg>';
  function isKakao(b){
    var oc = (b.getAttribute('onclick') || '') + ' ' + (b.getAttribute('data-provider') || '');
    var t = (b.textContent || '').replace(/\s+/g, ' ').trim();
    return /kakao/i.test(oc) || (t.length < 40 && /카카오/.test(t) && /(로그인|시작|계속|가입)/.test(t));
  }
  function addApple(){
    try{
      document.querySelectorAll('button,a').forEach(function(b){
        if(b.__apple || b.hasAttribute('data-apple-login') || !b.parentNode || !isKakao(b)) return;
        b.__apple = 1;
        var a = document.createElement('button');
        a.type = 'button';
        a.className = b.className;
        a.setAttribute('data-apple-login', '');
        a.setAttribute('aria-label', 'Apple로 로그인');
        a.style.cssText = 'background:#000!important;color:#fff!important;border-color:#000!important';
        a.innerHTML = LOGO + '<span>Apple로 로그인</span>';
        a.addEventListener('click', function(e){ e.preventDefault(); e.stopPropagation(); ask('apple'); });
        b.parentNode.insertBefore(a, b.nextSibling);
      });
    }catch(e){}
  }
  var pending = false;
  function schedule(){ if(pending) return; pending = true; setTimeout(function(){ pending = false; addApple(); }, 60); }
  function start(){ addApple(); try{ new MutationObserver(schedule).observe(document.body, { childList: true, subtree: true }); }catch(e){} }
  if(document.readyState === 'loading') document.addEventListener('DOMContentLoaded', start); else start();
})();
