/* ugc-guard.js — 아이폰 앱(BiblyIOS)용 「신고 · 차단」 (2026-12-07, 앱스토어 심사 지침 1.2 대비)
   - app-mode.js 가 아이폰 앱일 때만 불러온다(웹·안드로이드 화면은 그대로).
   - 회원이 쓴 글·댓글마다 작은 「신고·차단」 단추를 붙인다.
       신고 → POST /api/report → 강사 카카오톡·contact@ 메일로 알림(worker/notify.js notifyReport), 그 글은 이 기기에서 바로 숨김
       차단 → 그 회원의 글·댓글을 이 기기에서 모두 숨김(localStorage bibly_blocked_users) · 「차단 모두 풀기」로 되돌림
   - 페이지마다 글을 그리는 코드가 다르므로, 데이터 쪽(Supabase 응답)에서 행을 가로채 거르고,
     화면에서는 글 본문 앞부분이 들어 있는 카드를 찾아 단추를 붙인다.
   - 본인 글, 강사 글(is_admin·is_instructor)에는 단추를 달지 않는다. */
(function(){
  if(window.__biblyUgc) return; window.__biblyUgc = true;
  var SB = 'https://bmxkndkwefdgsomlznoo.supabase.co';
  var AK = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImJteGtuZGt3ZWZkZ3NvbWx6bm9vIiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODA1NzAwODIsImV4cCI6MjA5NjE0NjA4Mn0.l1yHhMVYwMqYSL8ub9PtrJPOl7CYr7yqstG2AER1EaU';
  var TABLES = { community_posts: 1, community_comments: 1, qna_comments: 1, lecture_questions: 1, lecture_replies: 1,
    column_comments: 1, resource_comments: 1, preacher_comments: 1, meditation_comments: 1 };
  var AUTH = { community_posts: 'author_id', community_comments: 'author_id' };   // 나머지 표는 user_id
  var STAFF = /^(오광일|관리자|강사)$/;
  var KB = 'bibly_blocked_users', KH = 'bibly_hidden_items';
  function load(k){ try{ return JSON.parse(localStorage.getItem(k) || '{}') || {}; }catch(e){ return {}; } }
  function save(k, v){ try{ localStorage.setItem(k, JSON.stringify(v)); }catch(e){} }
  var blocked = load(KB), hidden = load(KH);
  function myId(){ try{ var t = JSON.parse(localStorage.getItem('sb-bmxkndkwefdgsomlznoo-auth-token') || 'null'); return t && t.user && t.user.id || ''; }catch(e){ return ''; } }
  function authorOf(r){ return r.user_id || r.author_id || ''; }
  function plain(h){ return String(h || '').replace(/<br\s*\/?>/gi, ' ').replace(/<\/(p|div|li|h\d)>/gi, ' ').replace(/<[^>]+>/g, '')
    .replace(/&nbsp;/g, ' ').replace(/&lt;/g, '<').replace(/&gt;/g, '>').replace(/&quot;/g, '"').replace(/&#39;/g, "'").replace(/&amp;/g, '&'); }
  function norm(s){ return String(s || '').replace(/\s+/g, ' ').trim(); }

  /* ── 1) 데이터 쪽: Supabase 응답에서 차단·숨김 행을 빼고, 화면에 붙일 행을 모아 둔다 ── */
  var rows = {};   // key(table:id) → { table, id, author, name, snip }
  function take(table, res){
    if(!res || !Array.isArray(res.data)) return;
    var me = myId();
    res.data = res.data.filter(function(r){
      if(!r || typeof r !== 'object') return true;
      var a = authorOf(r);
      if(r.id && hidden[table + ':' + r.id]) return false;
      if(a && blocked[a]) return false;
      return true;
    });
    res.data.forEach(function(r){
      if(!r || !r.id || r.content == null) return;
      var a = authorOf(r);
      if(!a || a === me || r.is_admin || r.is_instructor || STAFF.test(String(r.author_name || '').trim())) return;
      var snip = norm(plain(r.content).replace(/^\s*\[[^\]]{1,20}\]\s*/, '')).slice(0, 18);
      if(snip.length < 4) return;
      rows[table + ':' + r.id] = { table: table, id: r.id, author: a, name: r.author_name || '회원', snip: snip };
    });
    schedule();
  }
  /* 앱 화면들은 Supabase 라이브러리 없이 fetch 로 REST 를 직접 부른다 → fetch 를 감싸서
     (a) 고른 열(select=)에 id·글쓴이 열이 없으면 덧붙이고 (b) 응답에서 차단·숨김 행을 뺀다 */
  var REST = SB + '/rest/v1/', ofetch = window.fetch;
  if(ofetch && !ofetch.__ugc){
    var wrapped = function(input, init){
      try{
        var url = typeof input === 'string' ? input : (input && input.url) || '';
        var method = String((init && init.method) || (input && typeof input !== 'string' && input.method) || 'GET').toUpperCase();
        var m = method === 'GET' && url.indexOf(REST) === 0 && url.slice(REST.length).match(/^([a-z_]+)(\?|$)/);
        if(m && TABLES[m[1]]){
          var t = m[1], u = new URL(url), sel = u.searchParams.get('select');
          if(sel && sel.indexOf('*') < 0 && sel.indexOf('(') < 0){
            var cols = sel.split(','), add = ['id', AUTH[t] || 'user_id'].filter(function(c){ return cols.indexOf(c) < 0; });
            if(add.length){ u.searchParams.set('select', sel + ',' + add.join(',')); url = u.toString();
              input = typeof input === 'string' ? url : new Request(url, input); }
          }
          return ofetch.call(window, input, init).then(function(res){
            if(!res.ok) return res;
            return res.clone().json().then(function(data){
              if(!Array.isArray(data)) return res;
              var box = { data: data }; take(t, box);
              var h = new Headers(res.headers); h.delete('content-length'); h.delete('content-encoding');
              return new Response(JSON.stringify(box.data), { status: res.status, statusText: res.statusText, headers: h });
            }).catch(function(){ return res; });
          });
        }
      }catch(e){}
      return ofetch.apply(window, arguments);
    };
    wrapped.__ugc = true; window.fetch = wrapped;
  }
  function patch(){
    var lib = window.supabase;
    if(!lib || !lib.createClient) return false;
    try{
      var probe = lib.createClient(SB, AK, { auth: { persistSession: false, autoRefreshToken: false, detectSessionInUrl: false, storageKey: 'bibly-ugc-probe' } }).from('community_posts').select('id');
      var proto = Object.getPrototypeOf(probe);
      while(proto && !Object.prototype.hasOwnProperty.call(proto, 'then')) proto = Object.getPrototypeOf(proto);
      if(!proto || proto.__ugc) return true;
      var orig = proto.then; proto.__ugc = true;
      proto.then = function(ok, bad){
        var self = this;
        return orig.call(this, function(res){
          try{
            var m = self.url && String(self.url.pathname || self.url).match(/\/rest\/v1\/([a-z_]+)/);
            if(m && TABLES[m[1]] && (self.method || 'GET') === 'GET') take(m[1], res);
          }catch(e){}
          return ok ? ok(res) : res;
        }, bad);
      };
    }catch(e){}
    return true;
  }
  (function wait(n){ if(patch() || n > 100) return; setTimeout(function(){ wait(n + 1); }, 150); })(0);

  /* ── 2) 화면 쪽: 본문 앞부분이 든 카드를 찾아 「신고·차단」 단추를 붙인다 ── */
  var css = document.createElement('style');
  css.textContent = '.ugc-btn{display:inline-flex;align-items:center;gap:3px;margin:6px 0 0;padding:4px 9px;border:1px solid rgba(0,0,0,.1);border-radius:999px;background:#fff;color:#8a8f98;font-family:inherit;font-size:12px;font-weight:600;line-height:1.2;cursor:pointer}'
    + '.ugc-btn svg{width:12px;height:12px}'
    + '.ugc-sh{position:fixed;inset:0;z-index:2147483000;background:rgba(15,23,42,.45);display:flex;align-items:flex-end;justify-content:center}'
    + '.ugc-pn{width:100%;max-width:520px;background:#fff;border-radius:18px 18px 0 0;padding:18px 18px calc(18px + env(safe-area-inset-bottom,0px));font-family:inherit;color:#1f2937}'
    + '.ugc-pn h4{margin:0 0 4px;font-size:17px}.ugc-pn p{margin:0 0 14px;font-size:13.5px;color:#6b7280;line-height:1.5}'
    + '.ugc-pn button{display:block;width:100%;margin:8px 0 0;padding:13px;border-radius:12px;border:1px solid #e5e7eb;background:#fff;font-family:inherit;font-size:15px;font-weight:600;color:#1f2937;text-align:left}'
    + '.ugc-pn button.red{color:#b42318}.ugc-pn button.mut{color:#6b7280;text-align:center;border:0;background:#f3f4f6}'
    + '.ugc-pn .rs{display:grid;grid-template-columns:1fr 1fr;gap:8px}.ugc-pn .rs button{margin:0;text-align:center;font-size:14px}';
  (document.head || document.documentElement).appendChild(css);

  var timer = 0;
  function schedule(){ if(timer) return; timer = setTimeout(function(){ timer = 0; attach(); }, 350); }
  function attach(){
    if(!document.body) return;
    var keys = Object.keys(rows); if(!keys.length) return;
    var els = document.body.querySelectorAll('p,div,span,a,li,h3,h4,blockquote,article,section,td');
    keys.forEach(function(k){
      var r = rows[k], best = null, bestLen = 1e9;
      for(var i = 0; i < els.length; i++){
        var e = els[i];
        if(e.closest('.ugc-sh,#appIntro')) continue;
        var t = e.textContent; if(t.length < r.snip.length || t.length >= bestLen) continue;
        if(norm(t).indexOf(r.snip) >= 0){ best = e; bestLen = t.length; }
      }
      if(!best) return;
      var card = best.closest('[class*="rounded"],li,article') || best.parentElement;
      if(!card || card === document.body || card.textContent.length > bestLen + 1500) card = best.parentElement || best;
      if(card.getAttribute('data-ugc') || card.querySelector(':scope > .ugc-btn')) return;   // 같은 카드에 두 번 붙이지 않음(안쪽 답글 카드는 따로)
      card.setAttribute('data-ugc', k);
      var host = card;   // 카드가 가로 줄(flex row)이면 글 칸 아래에 붙여 제목이 눌리지 않게
      try{ var cs = getComputedStyle(card); if(/flex/.test(cs.display) && !/column/.test(cs.flexDirection)){ var c = best; while(c.parentElement && c.parentElement !== card) c = c.parentElement; if(c !== card) host = c; } }catch(e){}
      var b = document.createElement('button'); b.type = 'button'; b.className = 'ugc-btn'; b.setAttribute('data-k', k);
      b.innerHTML = '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round"><path d="M5 21V4h11l-1.5 4L16 12H5"/></svg>신고·차단';
      b.addEventListener('click', function(ev){ ev.preventDefault(); ev.stopPropagation(); sheet(r); }, true);
      host.appendChild(b);
    });
  }
  new MutationObserver(function(ms){
    for(var i = 0; i < ms.length; i++){ var t = ms[i].target; if(t && t.closest && t.closest('.ugc-sh')) continue; schedule(); return; }
  }).observe(document.documentElement, { childList: true, subtree: true });

  /* ── 3) 신고·차단 시트 ── */
  function close(){ var s = document.querySelector('.ugc-sh'); if(s) s.remove(); }
  function panel(html){
    close();
    var sh = document.createElement('div'); sh.className = 'ugc-sh';
    sh.innerHTML = '<div class="ugc-pn" role="dialog" aria-modal="true">' + html + '</div>';
    sh.addEventListener('click', function(e){ if(e.target === sh) close(); });
    document.body.appendChild(sh); return sh;
  }
  function esc(s){ return String(s).replace(/[&<>"']/g, function(c){ return { '&':'&amp;', '<':'&lt;', '>':'&gt;', '"':'&quot;', "'":'&#39;' }[c]; }); }
  function sheet(r){
    var nb = Object.keys(blocked).length;
    var sh = panel('<h4>' + esc(r.name) + ' 님의 글</h4><p>불쾌하거나 부적절한 글은 신고해 주세요. 강사가 24시간 안에 확인해 지침에 어긋나면 삭제합니다.</p>'
      + '<button data-a="report" class="red">이 글 신고하기</button>'
      + '<button data-a="block">이 회원 차단하기 <span style="font-weight:500;color:#6b7280">— 이 회원의 글·댓글을 더는 보지 않기</span></button>'
      + (nb ? '<button data-a="unblock" style="font-weight:500;color:#6b7280">차단한 회원 ' + nb + '명 모두 풀기</button>' : '')
      + '<button data-a="x" class="mut">닫기</button>');
    sh.addEventListener('click', function(e){
      var a = e.target.closest('button') && e.target.closest('button').getAttribute('data-a'); if(!a) return;
      if(a === 'x') close();
      else if(a === 'report') reasons(r);
      else if(a === 'block'){ blocked[r.author] = { name: r.name, at: Date.now() }; save(KB, blocked); done('차단했습니다', esc(r.name) + ' 님의 글과 댓글이 이 앱에서 더는 보이지 않습니다.'); }
      else if(a === 'unblock'){ blocked = {}; save(KB, blocked); done('차단을 모두 풀었습니다', '차단했던 회원의 글이 다시 보입니다.'); }
    });
  }
  function reasons(r){
    var sh = panel('<h4>신고 사유를 골라 주세요</h4><p>' + esc(r.name) + ' 님의 글 「' + esc(r.snip) + '…」</p><div class="rs">'
      + ['욕설·비방', '음란·불쾌한 내용', '스팸·광고', '거짓·이단 선전', '개인정보 노출', '기타'].map(function(x){ return '<button data-r="' + x + '">' + x + '</button>'; }).join('')
      + '</div><button data-r="" class="mut">취소</button>');
    sh.addEventListener('click', function(e){
      var b = e.target.closest('button'); if(!b) return;
      var reason = b.getAttribute('data-r'); if(!reason){ close(); return; }
      b.disabled = true;
      fetch('/api/report', { method: 'POST', headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ table: r.table, id: r.id, reason: reason, page: location.href.split('#')[0] }) })
        .catch(function(){}).then(function(){
          hidden[r.table + ':' + r.id] = Date.now(); save(KH, hidden);
          done('신고가 접수되었습니다', '알려 주셔서 감사합니다. 강사가 24시간 안에 확인합니다. 이 글은 이 기기에서 바로 숨겼습니다.');
        });
    });
  }
  /* MY › 「차단한 회원 관리」(mylearning.html) */
  window.biblyBlocks = function(){
    var ids = Object.keys(blocked);
    var sh = panel('<h4>차단한 회원</h4><p>' + (ids.length ? '차단을 풀면 그 회원의 글·댓글이 다시 보입니다.' : '차단한 회원이 없습니다. 글·댓글의 「신고·차단」 단추로 차단할 수 있습니다.') + '</p>'
      + ids.map(function(id){ return '<button data-u="' + esc(id) + '">' + esc(blocked[id].name || '회원') + ' <span style="float:right;color:#0b7d53">차단 풀기</span></button>'; }).join('')
      + '<button data-u="" class="mut">닫기</button>');
    sh.addEventListener('click', function(e){
      var b = e.target.closest('button'); if(!b) return;
      var u = b.getAttribute('data-u'); if(!u){ close(); return; }
      delete blocked[u]; save(KB, blocked); window.biblyBlocks();
    });
  };
  function reveal(){ document.querySelectorAll('[data-ios-only]').forEach(function(e){ e.style.display = ''; }); }
  if(document.readyState === 'loading') document.addEventListener('DOMContentLoaded', reveal); else reveal();
  function done(t, m){
    var sh = panel('<h4>' + t + '</h4><p>' + m + '</p><button data-a="ok" class="mut">확인</button>');
    sh.addEventListener('click', function(e){ if(e.target.closest('button')){ close(); location.reload(); } });
  }
})();
