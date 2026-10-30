/* Owner workspace kit (v155): helpers every owner page shares, loaded before the page's own script. */
(function(){
var P=window.parent, Y=P.YBO, K={P:P,Y:Y};
K.$=function(s,r){ return (r||document).querySelector(s); };
K.$$=function(s,r){ return [].slice.call((r||document).querySelectorAll(s)); };
K.esc=function(s){ return String(s==null?'':s).replace(/[&<>"']/g,function(c){ return {'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]; }); };
K.go=function(r){ try{ P.go(r); }catch(e){} };
K.live=function(){ try{ return !!(P.YB_API&&P.YB_API.live); }catch(e){ return false; } };
K.user=function(){ try{ return P.ybUserNow()||{}; }catch(e){ return {}; } };
K.plu=function(n,w){ return n+' '+w+(n===1?'':'s'); };
K.T=function(l){ return l?l.title:'(removed listing)'; };
K.etb=function(n){ return Y.etb(n); };
K.hdr=function(eb,h1,right){ return '<header class="hd"><div><div class="eb">'+eb+'</div><h1>'+h1+'</h1></div>'+(right||'')+'</header>'; };
/* the first paint of a page plays a short entrance; later re-renders do not */
var entered=false;
K.paint=function(h){ var a=K.$('#app'); a.innerHTML=h;
 if(entered) return; entered=true;
 [].forEach.call(a.children,function(c,i){ c.style.setProperty('--i',i); });
 [].forEach.call(a.querySelectorAll('.tile,.item'),function(c,i){ if(!c.style.getPropertyValue('--i')) c.style.setProperty('--i',Math.min(i,8)); });
 a.classList.add('enter'); setTimeout(function(){ a.classList.remove('enter'); },1800);
};
/* Ethiopian numbers: 09xxxxxxxx or 07xxxxxxxx, with or without +251 */
K.phone=function(v){ var d=String(v||'').replace(/\D/g,''); if(/^251[79]\d{8}$/.test(d)) d='0'+d.slice(3); else if(/^[79]\d{8}$/.test(d)) d='0'+d; return /^0[79]\d{8}$/.test(d)?d:''; };
K.trend=function(now,prev){ now=+now||0; prev=+prev||0; if(!now&&!prev) return ''; if(now===prev) return '<span class="trend flat" title="Same as the 7 days before">=</span>';
 var up=now>prev, pc=prev?Math.round(Math.abs(now-prev)/prev*100):100; return '<span class="trend '+(up?'up':'down')+'" title="Compared with the 7 days before">'+(up?'↑':'↓')+' '+pc+'%</span>'; };
K.ICN={
 house:'<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linejoin="round" stroke-linecap="round"><path d="M5 21V4h9v17M14 9h5v12M8 8h3M8 12h3M8 16h3"/></svg>',
 bell:'<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M6 17V11a6 6 0 0 1 12 0v6l2 2H4z"/><path d="M10 21h4"/></svg>',
 cal:'<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="5" width="18" height="16" rx="2"/><path d="M16 3v4M8 3v4M3 10h18"/></svg>',
 cash:'<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="2" y="6" width="20" height="12" rx="2"/><circle cx="12" cy="12" r="3"/></svg>',
 doc:'<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14 3H6a2 2 0 0 0-2 2v14a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V9z"/><path d="M14 3v6h6M8 13h8M8 17h5"/></svg>',
 msg:'<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linejoin="round"><path d="M4 5h16v11H9l-5 4z"/></svg>',
 pause:'<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"><path d="M9 5v14M15 5v14"/></svg>',
 user:'<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"><circle cx="12" cy="8" r="4"/><path d="M4 21a8 8 0 0 1 16 0"/></svg>',
 photo:'<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="5" width="18" height="15" rx="2"/><circle cx="12" cy="12.5" r="3.5"/><path d="M8 5l1.5-2h5L16 5"/></svg>',
 star:'<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linejoin="round"><path d="M12 3l2.7 5.6 6.1.9-4.4 4.3 1 6.1L12 17l-5.4 2.9 1-6.1-4.4-4.3 6.1-.9z"/></svg>'
};
K.ICN.listing=K.ICN.house; K.ICN.lead=K.ICN.cal; K.ICN.rent=K.ICN.cash; K.ICN.contract=K.ICN.doc;

/* toast, kept outside #app so a re-render never removes it */
var tt=0;
function toastEl(){ var t=document.getElementById('ybOToast'); if(!t){ t=document.createElement('div'); t.id='ybOToast'; t.className='yb-otoast'; t.setAttribute('role','status'); t.setAttribute('aria-live','polite'); document.body.appendChild(t); } return t; }
K.toast=function(m,undo){ var t=toastEl();
 /* v168: a failure seen again is shown as the banner that says who to contact */
 if(!undo&&/went wrong|could ?n.?o?t|failed|not saved|try again/i.test(String(m))&&P.ybIssue&&P.ybNote){ try{ var nn=P.ybIssue(String(m),'owner'); if(nn>=2){ try{ var c=JSON.parse(P.sessionStorage.getItem('yb_issues')||'{}'), kk=String(m).toLowerCase().replace(/\d+/g,'#').slice(0,120); c[kk]=nn-1; P.sessionStorage.setItem('yb_issues',JSON.stringify(c)); }catch(x){} P.ybNote(m); return; } }catch(x){} }
 t.textContent=m; clearTimeout(tt);
 if(undo){ var b=document.createElement('button'); b.type='button'; b.textContent='Undo'; b.onclick=function(){ t.classList.remove('on'); undo(); }; t.appendChild(b); }
 t.classList.add('on'); tt=setTimeout(function(){ t.classList.remove('on'); },undo?7000:2800); };

/* one dialog for every confirmation and small form.
   opts: {title, text, fields:[{id,label,type,value,options:[[v,label]],min,placeholder,check}], ok, cancel, danger, extra:{label,value}}
   resolves with the field values (plus .choice when the extra button was used), rejects when cancelled */
K.dialog=function(o){
 return new Promise(function(resolve,reject){
  var d=document.createElement('div'); d.className='odlg'; d.setAttribute('role','dialog'); d.setAttribute('aria-modal','true');
  var f=document.createElement('form'); f.noValidate=true; d.appendChild(f);
  var h='<h3>'+K.esc(o.title)+'</h3>'+(o.text?'<p>'+K.esc(o.text)+'</p>':'')+(o.html||'');
  (o.fields||[]).forEach(function(x){
   if(x.type==='checkbox'){ h+='<label class="ck"><input type="checkbox" name="'+x.id+'"'+(x.value?' checked':'')+'> '+K.esc(x.label)+'</label>'; return; }
   if(x.type==='textarea'){ h+='<label>'+K.esc(x.label)+'<textarea name="'+x.id+'" rows="'+(x.rows||4)+'"'+(x.placeholder?' placeholder="'+K.esc(x.placeholder)+'"':'')+' style="width:100%;resize:vertical;font:inherit">'+K.esc(x.value==null?'':x.value)+'</textarea></label>'; return; }
   h+='<label>'+K.esc(x.label)+(x.type==='select'?'<select name="'+x.id+'">'+x.options.map(function(op){ return '<option value="'+K.esc(op[0])+'"'+(String(op[0])===String(x.value)?' selected':'')+'>'+K.esc(op[1])+'</option>'; }).join('')+'</select>'
    :'<input name="'+x.id+'" type="'+(x.type||'text')+'" value="'+K.esc(x.value==null?'':x.value)+'"'+(x.min!=null?' min="'+x.min+'"':'')+(x.placeholder?' placeholder="'+K.esc(x.placeholder)+'"':'')+(x.mode?' inputmode="'+x.mode+'"':'')+'>')+'</label>';
  });
  h+='<div class="err" role="alert"></div><div class="row"><button type="button" data-x>'+K.esc(o.cancel||'Cancel')+'</button>'+(o.extra?'<button type="button" data-extra>'+K.esc(o.extra.label)+'</button>':'')+'<button type="submit" class="'+(o.danger?'d':'p')+'">'+K.esc(o.ok||'OK')+'</button></div>';
  f.innerHTML=h; document.body.appendChild(d);
  try{ P.ybEC&&f.querySelectorAll('input[type=date]').forEach(function(i){ P.ybEC.attach(i); }); }catch(e){}
  var last=document.activeElement;
  function vals(){ var v={}; (o.fields||[]).forEach(function(x){ var i=f.elements[x.id]; v[x.id]=x.type==='checkbox'?i.checked:i.value; }); return v; }
  function close(){ d.remove(); try{ last&&last.focus(); }catch(e){} document.removeEventListener('keydown',esc); }
  function esc(e){ if(e.key==='Escape'){ close(); reject(new Error('cancelled')); } }
  document.addEventListener('keydown',esc);
  if(o.onInput) f.addEventListener('input',function(){ o.onInput(f,vals()); });
  if(o.onInput) f.addEventListener('change',function(){ o.onInput(f,vals()); });
  f.querySelector('[data-x]').onclick=function(){ close(); reject(new Error('cancelled')); };
  if(o.extra) f.querySelector('[data-extra]').onclick=function(){ var v=vals(); v.choice=o.extra.value; close(); resolve(v); };
  d.addEventListener('mousedown',function(e){ if(e.target===d){ close(); reject(new Error('cancelled')); } });
  f.addEventListener('submit',function(e){ e.preventDefault(); var v=vals(), bad=o.check?o.check(v):''; if(bad){ f.querySelector('.err').textContent=bad; return; } close(); resolve(v); });
  setTimeout(function(){ var first=f.querySelector('input,select,textarea'); (first||f.querySelector('button[type=submit]')).focus(); },30);
 });
};
K.confirm=function(title,text,ok,danger){ return K.dialog({title:title,text:text,ok:ok,danger:danger}).then(function(){ return true; },function(){ return false; }); };

/* "..." menus: <div class="omore"><button data-more>...</button><div class="omenu" hidden>...</div></div> */
document.addEventListener('click',function(e){
 var m=e.target.closest&&e.target.closest('[data-more]');
 K.$$('.omenu').forEach(function(x){ if(!m||x!==m.nextElementSibling) x.hidden=true; });
 if(m){ var menu=m.nextElementSibling; menu.hidden=!menu.hidden; m.setAttribute('aria-expanded',String(!menu.hidden)); if(!menu.hidden){ var f=menu.querySelector('button'); if(f) f.focus(); } }
},true);
document.addEventListener('keydown',function(e){ if(e.key==='Escape') K.$$('.omenu').forEach(function(x){ x.hidden=true; }); });
K.more=function(items){ return '<div class="omore"><button type="button" class="b sm" data-more aria-haspopup="menu" aria-expanded="false" aria-label="More actions" title="More actions">⋯</button><div class="omenu" role="menu" hidden>'+items.join('')+'</div></div>'; };

/* reminders sent by the owner's own phone: honest about what happens */
K.sms=function(phone,text){ var p=K.phone(phone); if(!p) return false; try{ window.top.location.href='sms:'+p+'?body='+encodeURIComponent(text); }catch(e){ location.href='sms:'+p+'?body='+encodeURIComponent(text); } return true; };
K.call=function(phone,name){ var p=String(phone||'').replace(/[^\d+]/g,''); if(!p){ K.toast('No phone number saved for '+(name||'this person')); return; } try{ window.top.location.href='tel:'+p; }catch(e){ location.href='tel:'+p; } };
K.message=function(lead){ if(lead&&lead.threadId&&P.YB_LIVE&&P.YB_LIVE.openThread) return P.YB_LIVE.openThread(lead.threadId); P.CHAT_OPEN=0; K.go('chat'); };

/* record a rent payment (same rules on every page) */
K.payDialog=function(t){
 var opts=[1,2,3,6,12].map(function(m){ return [m,K.plu(m,'month')]; });
 return K.dialog({title:'Record a rent payment',text:t.name+' · '+K.etb(t.rent)+' a month. The next due date moves forward by the months paid.',ok:'Record payment',
  fields:[{id:'m',label:'Months paid',type:'select',options:opts,value:1},{id:'a',label:'Amount received (ETB)',type:'number',value:t.rent,min:1,mode:'numeric'}],
  onInput:function(f,v){ if(document.activeElement===f.elements.m) f.elements.a.value=t.rent*(+v.m||1); },
  check:function(v){ return +v.a>0?'':'Enter the amount you received.'; }
 }).then(function(v){ var x=Y.payRent(t.id,+v.m,+v.a,'manual'); K.toast('Payment recorded. Next rent is due '+Y.fd(x.due)); return x; },function(){ return null; });
};
/* printable receipt for one payment */
K.receipt=function(t,p){
 var l=Y.listing(t.lid), u=K.user(), w=window.open('','_blank'); if(!w){ K.toast('Allow pop-ups to print the receipt'); return; }
 var f=function(ts){ return new Date(ts).toLocaleDateString('en-GB',{day:'numeric',month:'long',year:'numeric'}); };
 w.document.write('<!doctype html><html><head><meta charset="utf-8"><title>Rent receipt</title><style>body{font:15px/1.6 Arial,sans-serif;color:#16211f;max-width:560px;margin:40px auto;padding:0 20px}h1{font-size:22px;margin:0 0 4px}table{width:100%;border-collapse:collapse;margin:20px 0}td{padding:8px 0;border-bottom:1px solid #ddd}td:last-child{text-align:right;font-weight:700}.m{color:#5b6b7a;font-size:13px}@media print{button{display:none}}</style></head><body>'
  +'<h1>Rent receipt</h1><div class="m">Yenebet · '+K.esc(f(p.ts))+(p.ref?' · Ref '+K.esc(p.ref):'')+'</div><table>'
  +'<tr><td>Received from</td><td>'+K.esc(t.name)+'</td></tr><tr><td>Property</td><td>'+K.esc(K.T(l))+'</td></tr>'
  +'<tr><td>Period</td><td>'+K.esc(f(p.from))+' – '+K.esc(f(p.to))+' ('+K.plu(p.months,'month')+')</td></tr>'
  +'<tr><td>Amount</td><td>'+K.esc(K.etb(p.amount))+'</td></tr><tr><td>Paid by</td><td>'+(p.via==='chapa'?'Online':'Cash / transfer recorded by the owner')+'</td></tr>'
  +'<tr><td>Received by</td><td>'+K.esc(u.fullName||u.name||'Owner')+'</td></tr></table><button onclick="print()">Print</button></body></html>');
 w.document.close();
};
window.OK=K;
})();
