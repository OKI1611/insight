(function(){
const W=[280,320,344,360,384,412,600,673,768,884];
const sleep=ms=>new Promise(r=>setTimeout(r,ms));
function vis(w,e){const c=w.getComputedStyle(e);return c.display!=='none'&&c.visibility!=='hidden'&&+c.opacity>0.02}
function sel(e){let s=e.tagName.toLowerCase();if(e.id)s+='#'+e.id;const c=(typeof e.className==='string'?e.className:'').trim().split(/\s+/).slice(0,5).join('.');return s+(c?'.'+c:'')}
function measure(w){const d=w.document,vw=d.documentElement.clientWidth,out=[];
  const ds=Math.max(d.documentElement.scrollWidth,d.body.scrollWidth)-vw;
  const els=[...d.body.querySelectorAll('*')];let bad=[],clip=[],thin=[],minL=1e9,maxR=-1e9;
  for(const e of els){ if(/^(SCRIPT|STYLE|BR|OPTION|PATH|G|USE|DEFS)$/i.test(e.tagName)||(e.ownerSVGElement))continue;
    const r=e.getBoundingClientRect(); if(r.width<1||r.height<1)continue;
    const own=[...e.childNodes].some(n=>n.nodeType===3&&n.textContent.trim().length>0);
    let a=e,cl=false,fx=false;while(a&&a!==d.body&&a!==d.documentElement){const c=w.getComputedStyle(a);if(c.position==='fixed')fx=true;if(a!==e&&c.overflowX!=='visible'){cl=true;}a=a.parentElement}
    if(!vis(w,e))continue;
    if(!cl&&(r.right>vw+1.5||r.left<-1.5)&&(own||e.children.length||/IMG|INPUT|BUTTON|IFRAME|TABLE|SELECT|TEXTAREA/.test(e.tagName))){
      if(!(fx&&(r.left>=vw||r.right<=0)))bad.push([e,Math.round(r.left),Math.round(r.right)])}
    const cs=w.getComputedStyle(e);
    if(own&&cs.overflowX==='hidden'&&cs.textOverflow!=='ellipsis'&&e.scrollWidth>e.clientWidth+3&&cs.webkitLineClamp==='none')clip.push([e,e.scrollWidth-e.clientWidth]);
    if(!cl&&!own&&cs.overflowX==='hidden'&&e.scrollWidth>e.clientWidth+6&&e.clientWidth>100&&cs.position!=='fixed'){const t=[...e.querySelectorAll('p,span,a,button,h1,h2,h3,b,div')].find(x=>{const q=x.getBoundingClientRect();return q.width>0&&q.right>r.right+6&&q.left<r.right&&[...x.childNodes].some(n=>n.nodeType===3&&n.textContent.trim())&&vis(w,x)});if(t)clip.push([t,Math.round(t.getBoundingClientRect().right-r.right)])}
    const tx=own?e.textContent.trim():'';
    if(own&&tx.length>=8&&r.width<52&&r.height>90)thin.push([e,Math.round(r.width),Math.round(r.height)]);
    if(!fx&&(own||e.tagName==='IMG')){minL=Math.min(minL,Math.max(0,r.left));maxR=Math.max(maxR,Math.min(vw,r.right))}
  }
  bad=bad.filter(b=>!bad.some(o=>o!==b&&o[0].contains(b[0])&&o[2]>=b[2]-1&&o[1]<=b[1]+1));
  return {ds,bad:bad.slice(0,4).map(b=>sel(b[0])+' ['+b[1]+'~'+b[2]+'] "'+b[0].textContent.trim().replace(/\s+/g,' ').slice(0,24)+'"'),clip:clip.slice(0,3).map(b=>sel(b[0])+' +'+b[1]+' "'+b[0].textContent.trim().slice(0,20)+'"'),thin:thin.slice(0,3).map(b=>sel(b[0])+' '+b[1]+'x'+b[2]+' "'+b[0].textContent.trim().slice(0,20)+'"'),gap:maxR>0?[Math.round(minL),Math.round(vw-maxR)]:null}}
window.runAudit=async function(pages,opt){opt=opt||{};const res={},q=pages.slice();const ws=opt.widths||W;
  async function one(){while(q.length){const p=q.shift();const f=document.createElement('iframe');f.style.cssText='position:fixed;left:0;top:0;border:0;height:780px;z-index:9999;width:'+(opt.start||360)+'px';document.body.appendChild(f);
    try{await new Promise(r=>{f.onload=r;f.src=p;setTimeout(r,9000)});await sleep(opt.wait||2200);
      const w=f.contentWindow;if(opt.fs)w.document.documentElement.style.setProperty('font-size',opt.fs,'important');
      const rr={};for(const x of ws){f.style.width=x+'px';await sleep(130);const m=measure(w);if(m.ds>1||m.bad.length||m.clip.length||m.thin.length||(m.gap&&(m.gap[0]>x*.14||m.gap[1]>x*.14)))rr[x]=m}
      res[p]={url:w.location.pathname+w.location.search,app:w.document.documentElement.classList.contains('app'),rr}
    }catch(e){res[p]={err:String(e)}}
    f.remove()}}
  await Promise.all(Array.from({length:opt.conc||6},one));return res};
window.brief=function(res){const L=[];for(const p in res){const r=res[p];if(r.err){L.push(p+' ERR '+r.err);continue}const ks=Object.keys(r.rr);if(!ks.length)continue;const seen={};for(const k of ks){const m=r.rr[k];for(const t of['bad','clip','thin'])for(const s of m[t]){const key=t+' '+s.replace(/\[.*?\]|\+\d+|\d+x\d+/,'');(seen[key]=seen[key]||{w:[],s}).w.push(k)}if(m.ds>1)(seen['scroll']=seen['scroll']||{w:[],s:''}).w.push(k+':+'+m.ds);if(m.gap&&(m.gap[0]>k*.14||m.gap[1]>k*.14))(seen['gap']=seen['gap']||{w:[],s:''}).w.push(k+':'+m.gap)}L.push('## '+p+(r.app?' (app)':''));for(const k in seen)L.push('  '+k.split(' ')[0]+' '+seen[k].s+' @'+seen[k].w.join(','))}return L.join('\n')};
})();
