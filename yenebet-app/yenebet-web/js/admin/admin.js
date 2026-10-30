/* Admin console (v164): oversee and act on everything. Talks only to /v1/admin/* (admins only on the server). */
(function(){
var K=window.OK, P=K.P, esc=K.esc, I=K.ICN;
var API=function(method,path,body){ return P.YB_API.request(method,'/admin'+path,body); };
var tab=(P.YB_ADMIN_TAB)||'overview', back=P.YB_ADMIN_BACK||[], cache={}, busy={}, supUser=null, filters={users:'all',listings:'all',reports:'open',issues:'all',verify:'pending',escalations:'open'}, q={users:'',listings:''}, ownerFilter=null;
var STAFF=((K.user()||{}).isAdmin)?'admin':(((K.user()||{}).staff)==='moderator'?'moderator':null), MOD=STAFF==='moderator';
var TABS=[['overview','Overview'],['ai','Ask AI'],['issues','Issues'],['escalations','Escalations'],['verify','Verifications'],['support','Support'],['users','Users'],['listings','Listings'],['reports','Reports'],['announce','Announce'],['policies','Policies'],['log','Activity log'],['settings','Settings']];
/* moderators: issues, escalations to an admin, reports and support between owners and renters, and hiding a listing */
if(MOD) TABS=TABS.filter(function(t){ return ['overview','ai','issues','escalations','support','listings','reports','settings'].indexOf(t[0])>-1; });
/* the place and the way back survive a visit to a listing, but never carry a tab this person cannot open */
var canOpen=function(t){ return TABS.some(function(x){ return x[0]===t; }); };
if(!canOpen(tab)) tab='overview';
back=back.filter(canOpen);
function openTab(t){ if(t!==tab){ back.push(tab); if(back.length>20) back.shift(); } tab=P.YB_ADMIN_TAB=t; P.YB_ADMIN_BACK=back; }
var SEV={high:'Urgent',medium:'Soon',low:'Minor'};
/* v184: one meaning per colour across the console, and a key that explains them */
try{ document.getElementById('app').classList.add('adm'); }catch(e){}
var SW=function(c){ return '<span class="ad-sw" style="background:'+c+'"></span>'; };
function legend(){
 var COL={Green:'#1A9A66',Yellow:'#B97C00',Red:'#D64545',Grey:'#64748B',Blue:'#1D9BF0'};
 var row=function(sw,name,text,eg){ return '<div class="ad-lg-row">'+sw+'<div><b style="color:'+COL[name]+'">'+name+'</b> '+text+(eg?'<small>'+eg+'</small>':'')+'</div></div>'; };
 return '<section class="card ad-legend"><div class="row"><div><h2>What the colours mean</h2><div class="sub">Every colour means the same thing everywhere in this console.</div></div></div><div class="ad-lg">'
  +row(SW('#1FA971'),'Green','Good. Working, live or done. Nothing to do.','Live listing · Working service · Approved')
  +row(SW('#E0A030'),'Yellow','Needs attention soon, or not set up yet. Yenebet still works.','Waiting for review · Soon · A service to switch on · A report to look at')
  +row(SW('#E5604F'),'Red','A problem to fix now, or something you blocked.','Urgent · Hidden listing · Suspended · Rejected · Deleted')
  +row(SW('#94A3B8'),'Grey','Minor or switched off. No rush.','Minor · Not live · Paused')
  +row((P.YB_VBADGE||SW('#1D9BF0')).replace('width="16" height="16"','width="18" height="18"'),'Blue','A verified owner (checked Fayda ID).','')
  +'</div></section>';
}
var SEVKEY='<div class="ad-sevkey">'+SW('#E5604F')+'<b style="color:#D64545">Urgent</b> fix today '+SW('#E0A030')+'<b style="color:#B97C00">Soon</b> fix this week '+SW('#94A3B8')+'<b style="color:#64748B">Minor</b> when you can</div>';
var etb=function(n){ return 'ETB '+Math.round(Number(n)||0).toLocaleString('en-US'); };
var num=function(n){ return n==null?'0':Number(n).toLocaleString('en-US'); };
function when(ts){ if(!ts) return 'never'; var d=new Date(ts), m=Math.round((Date.now()-d)/6e4); if(m<1) return 'just now'; if(m<60) return m+' min ago'; var h=Math.round(m/60); if(h<24) return h+' h ago'; var dd=Math.round(h/24); if(dd<30) return dd+' days ago'; return d.toLocaleDateString('en-GB',{day:'numeric',month:'short',year:'numeric'}); }
function load(key,path,force){
 var at=tab, p;
 if(cache[key]&&!force) p=Promise.resolve(cache[key]);
 else if(busy[key]) p=busy[key];
 else p=busy[key]=API('GET',path).then(function(r){ cache[key]=r; busy[key]=null; return r; },function(e){ busy[key]=null; throw e; });
 /* a page that finishes loading after you moved to another tab must not draw over it */
 var stale=function(){ return at!==tab; };
 return p.then(function(r){ return stale()?new Promise(function(){}):r; },function(e){ if(stale()) return new Promise(function(){}); throw e; });
}
function refresh(){ cache={}; render(); }
function shell(inner){
 var openIssues=cache.issues?cache.issues.items.length:null, openReports=cache.overview?cache.overview.stats.openReports:null;
 var h=K.hdr(MOD?'Owners and renters, kept safe':'Yenebet control room',(MOD?'Moderator':'Admin')+' <span>console</span>','<div class="acts">'+(back.length||supUser||tab!=='overview'?'<button class="b" data-a="back">← Back</button>':'')+'<button class="b" data-a="refresh">↻ Refresh</button></div>');
 h+='<nav class="tabs ad-tabs" role="tablist">'+TABS.map(function(t){ var waitV=cache['verify:pending']?cache['verify:pending'].items.length:0, unreadS=cache.support?cache.support.items.reduce(function(n,x){ return n+(x.unread||0); },0):0;
  var openEsc=!MOD&&cache['escalations:open']?cache['escalations:open'].items.length:0; var badge=t[0]==='escalations'&&openEsc?openEsc:t[0]==='issues'&&openIssues?openIssues:(t[0]==='reports'&&openReports?openReports:(t[0]==='verify'&&waitV?waitV:(t[0]==='support'&&unreadS?unreadS:''))); return '<button role="tab" data-t="'+t[0]+'" aria-pressed="'+(tab===t[0])+'">'+t[1]+(badge?'<i>'+badge+'</i>':'')+'</button>'; }).join('')+'</nav>';
 K.paint(h+inner);
}
function loading(){ shell('<section class="card"><div class="empty">Loading…</div></section>'); }
function failed(e){ shell('<section class="card"><div class="empty"><b>Could not load this</b>'+esc(e&&e.message||'Please try again.')+'<br><br><button class="b" data-a="refresh">Try again</button></div></section>'); }
function chip(text,kind){ return '<span class="chip '+(kind||'')+'">'+esc(text)+'</span>'; }

/* ---------- overview ---------- */
function overview(){
 load('overview','/overview').then(function(o){
  var s=o.stats, hl=o.health;
  var tile=function(k,v,n){ return '<div class="tile"><span class="k">'+k+'</span><span class="v">'+v+'</span><span class="n">'+n+'</span></div>'; };
  var h='<section class="tiles ad-tiles">'+tile('People',num(s.users),'+'+num(s.users7)+' this week')+tile('Owners',num(s.owners),'can list homes')+tile('Live listings',num(s.live),'of '+num(s.listings)+' listed')+tile('New listings',num(s.listings7),'this week')
   +tile('Contacts',num(s.leads7),'renters reaching owners, 7 days')+tile('Viewings',num(s.viewings),'booked and upcoming')+tile('Messages',num(s.messages7),'sent in 7 days')+tile('Open reports',num(s.openReports),'listings people flagged')+'</section>';
  var svc=function(name,on,fix){ return '<div class="ad-svc"><span class="ad-dot '+(on?'ok':'bad')+'"></span><b>'+name+'</b><small>'+(on?'Working':esc(fix))+'</small></div>'; };
  var tw=hl&&hl.telegramWebhook;
  /* system health and setup steps are for full admins only */
  if(!MOD&&hl) h+='<div class="grid2"><section class="card"><h2>System health</h2><div class="sub">What is switched on, and what still needs setting up.</div><div class="ad-svcs">'
   +svc('Database updates',hl.migrations,'Run "supabase db push" in yenebet-app')+svc('AI assistant',hl.ai,'Add the AI keys in Vercel')
   +svc('Telegram bot',hl.telegram&&(!tw||!tw.lastError||tw.lastErrorAt<Date.now()-864e5),hl.telegram?(tw&&tw.lastError?'Last error: '+tw.lastError:'Webhook not set'):'Add TELEGRAM_BOT_TOKEN in Vercel')
   +svc('Email',hl.email,'Add the Brevo settings in Vercel')+svc('Daily reminders',hl.dailyJob,'Add CRON_SECRET in Vercel')+svc('Google sign-in',hl.googleSignIn,'Enable Google sign-in in Vercel')+'</div></section>';
  h+=(!MOD&&hl?'':'<div>')+'<section class="card"><div class="row"><h2>Needs attention</h2><span class="sp"></span><button class="b sm" data-t="issues">See all issues</button></div><div id="adTop"><div class="empty">Checking…</div></div></section></div>';
  h+=legend();
  h+='<div class="grid2"><section class="card"><h2>Newest people</h2>'+o.recentUsers.map(function(u){ return '<div class="item"><span class="ic">'+I.user+'</span><div class="tx"><b>'+esc(u.name)+'</b><small>'+esc(u.role)+' · joined '+when(u.created)+'</small></div></div>'; }).join('')+'</section>'
   +'<section class="card"><h2>Newest listings</h2>'+o.recentListings.map(function(l){ return '<div class="item"><span class="ic">'+I.house+'</span><div class="tx"><b>'+esc(l.title)+'</b><small>'+esc(l.owner)+' · '+when(l.created)+'</small></div>'+chip(l.live?'Live':'Not live',l.live?'active':'paused')+'<button class="b sm" data-open="'+l.id+'">Open</button></div>'; }).join('')+'</section></div>';
  shell(h);
  if(!MOD) load('verify:pending','/verifications?status=pending').then(function(r){ var tb=document.querySelector('.ad-tabs [data-t=verify]'); if(tb&&r.items.length&&!tb.querySelector('i')) tb.insertAdjacentHTML('beforeend','<i>'+r.items.length+'</i>'); },function(){});
  if(!MOD) load('escalations:open','/escalations?status=open').then(function(r){ var tb=document.querySelector('.ad-tabs [data-t=escalations]'); if(tb&&r.items.length&&!tb.querySelector('i')) tb.insertAdjacentHTML('beforeend','<i>'+r.items.length+'</i>'); },function(){});
  load('support','/support').then(function(r){ var n=r.items.reduce(function(s,x){ return s+(x.unread||0); },0), tb=document.querySelector('.ad-tabs [data-t=support]'); if(tb&&n&&!tb.querySelector('i')) tb.insertAdjacentHTML('beforeend','<i>'+n+'</i>'); },function(){});
  load('issues','/issues').then(function(r){ var top=document.getElementById('adTop'); if(!top) return; top.innerHTML=r.items.length?r.items.slice(0,5).map(issueRow).join(''):'<div class="empty"><b>Nothing needs you</b>No open problems right now.</div>'; var tb=document.querySelector('.ad-tabs [data-t=issues]'); if(tb&&r.items.length&&!tb.querySelector('i')) tb.insertAdjacentHTML('beforeend','<i>'+r.items.length+'</i>'); },function(){});
 },failed);
}
/* ---------- message or warn someone (admins and moderators) ---------- */
var WARN_PRESETS=[['','Write my own'],
 ['Your listing has wrong or misleading details (price, photos or area). Please correct it within 3 days or it will be hidden.','Misleading listing'],
 ['Please do not ask for payment or deposits before a viewing. Repeating this can lead to suspension.','Asking for money early'],
 ['We received complaints about rude or unsafe behaviour. Please keep every conversation respectful.','Rude or unsafe behaviour'],
 ['Please do not share phone numbers or links in listing text. Use Yenebet chat instead.','Contact details in listing'],
 ['This listing looks like a duplicate of another one. Please remove the extra copy.','Duplicate listing'],
 ['Please do not send spam or repeated messages to other people.','Spam']];
function contactPerson(id,name,about,kind){
 name=name||'this person';
 return API('GET','/contact/'+id).catch(function(){ return {warnings:0}; }).then(function(info){
  var n=+info.warnings||0, role=info.role==='customer'?'renter':(info.role||'');
  var html='<p style="margin:0 0 10px;font-size:13.5px">'+(role?chip(role,''):'')+' '+(n?chip(n+' earlier warning'+(n===1?'':'s'),n>1?'overdue':'due'):chip('No earlier warnings','active'))+'</p>'
   +(about?'<p class="muted" style="margin:0 0 10px;font-size:13px">About: '+esc(about)+'</p>':'')
   +'<p class="muted" style="margin:0 0 10px;font-size:13px">It appears in their “Contact the admin” conversation, and on Telegram if they connected it. They can reply there.</p>';
  return K.dialog({title:'Contact '+name,html:html,ok:kind==='warning'?'Send warning':'Send message',
   fields:[{id:'kind',label:'Type',type:'select',value:kind,options:[['message','Message (a friendly note or question)'],['warning','Warning (a rule was broken)']]},
    {id:'preset',label:'Common warnings',type:'select',value:'',options:WARN_PRESETS},
    {id:'text',label:'What they will read',type:'textarea',rows:5,value:'',placeholder:'Hello, this is the Yenebet team.'}],
   onInput:contactSync,
   check:function(v){ return v.text.trim().length<5?'Write what they should know or do.':''; }})
  .then(function(v){ return API('POST','/contact/'+id,{kind:v.kind,text:v.text.trim(),about:about?about.slice(0,160):undefined}).then(function(r){
    done(v.kind==='warning'?'Warning sent to '+name+'. They now have '+r.warnings+' warning'+(r.warnings===1?'':'s')+'.':'Message sent to '+name+'.',['support','log']); },oops); },function(){});
 });
}
function contactSync(f,v){ var pl=f.elements.preset.closest('label'); if(pl) pl.style.display=v.kind==='warning'?'':'none';
 if(f.__preset!==v.preset){ f.__preset=v.preset; if(v.preset) f.elements.text.value=v.preset; }
 f.querySelector('button[type=submit]').textContent=v.kind==='warning'?'Send warning':'Send message'; }
/* the dialog opens with the right fields showing */
new MutationObserver(function(){ var f=document.querySelector('.odlg form'); if(f&&f.elements.preset&&f.elements.kind&&!f.__init){ f.__init=1; contactSync(f,{kind:f.elements.kind.value,preset:f.elements.preset.value}); } }).observe(document.body,{childList:true});
/* ---------- escalations: moderators pass anything they cannot handle to an admin ---------- */
function escBtn(type,id,title,note){ return MOD?'<button class="b sm" data-esc="'+type+'" data-id="'+esc(String(id==null?'':id))+'" data-title="'+esc(String(title||'').slice(0,150))+'" data-note="'+esc(String(note||'').slice(0,1500))+'">Escalate to admin</button>':''; }
function escalate(type,id,title,note,sev){
 K.dialog({title:'Send to an admin',text:'The admins are told right away, in the console and on Telegram. Their answer shows under Escalations.',ok:'Send to admin',
  fields:[{id:'title',label:'What is it about',value:title||''},{id:'severity',label:'How urgent',type:'select',value:sev||'medium',options:[['high','Urgent: needs an admin today'],['medium','Soon: this week'],['low','When they can']]},{id:'note',label:'What happened, and what you need an admin to do',type:'textarea',rows:5,value:note||''}],
  check:function(v){ return v.title.trim().length<3?'Write a short title.':v.note.trim().length<5?'Say what the admin should look at.':''; }})
 .then(function(v){ return API('POST','/escalations',{title:v.title.trim().slice(0,160),note:v.note.trim().slice(0,2000),severity:v.severity,targetType:type||'other',targetId:id?String(id).slice(0,80):undefined}).then(function(){ done('Sent to the admins. Their answer will show under Escalations.',['escalations']); },oops); },function(){});
}
function escalations(){
 var st=filters.escalations;
 load('escalations:'+st,'/escalations'+(st==='all'?'':'?status='+st)).then(function(r){
  var h='<section class="card"><div class="row"><div><h2>'+(MOD?'Sent to an admin':'Moderators asking for help')+'</h2><div class="sub">'+(MOD?'Anything you cannot handle yourself goes to the admins. Their answer shows here.':'Moderators sent these because they need a full admin. Answer to close them; the moderator is told.')+'</div></div><span class="sp"></span>'+(MOD?'<button class="b p sm" data-esc="other">Send something to an admin</button>':'')+'</div>'
   +'<div class="tabs" style="margin-top:12px">'+[['open','Open'],['resolved','Answered'],['all','All']].map(function(f){ return '<button data-ef="'+f[0]+'" aria-pressed="'+(st===f[0])+'">'+f[1]+'</button>'; }).join('')+'</div>'
   +(r.needsMigration?'<div class="empty"><b>Not switched on yet</b>Run "supabase db push" in yenebet-app to turn on escalations.</div>':r.items.length?r.items.map(function(e){
     var open=e.status==='open', acts=(e.targetType==='listing'&&e.targetId?'<button class="b sm" data-open="'+esc(e.targetId)+'">Open listing</button>':'')
      +(!MOD&&open?(e.byId?'<button class="b sm" data-contact="'+esc(e.byId)+'" data-name="'+esc(e.by)+'" data-about="'+esc(e.title)+'">Message '+esc(e.by)+'</button>':'')+'<button class="b sm p" data-escres="'+e.id+'">Reply and mark done</button>':chip(open?'Waiting for an admin':'Answered',open?'due':'active'));
     return '<div class="item ad-issue sev-'+esc(e.severity)+'"><span class="ad-sev">'+SEV[e.severity]+'</span><div class="tx"><b>'+esc(e.title)+'</b><small>'+(MOD?'':esc(e.by)+' · ')+when(e.created)+(e.targetType!=='other'?' · '+esc(e.targetType)+(e.targetId?' '+esc(e.targetId):''):'')+'</small><div style="white-space:pre-wrap;margin-top:6px">'+esc(e.note)+'</div>'
      +(e.reply?'<div style="margin-top:8px;padding:8px 12px;border-radius:12px;background:rgba(31,169,113,.12)"><b>'+esc(e.resolvedBy||'An admin')+' answered</b> · '+when(e.resolved)+'<div style="white-space:pre-wrap">'+esc(e.reply)+'</div></div>':'')+'</div><div class="acts">'+acts+'</div></div>';
    }).join(''):'<div class="empty"><b>'+(st==='open'?'Nothing open':'Nothing here yet')+'</b>'+(MOD?'Use “Escalate to admin” on an issue, report, listing or support message, or ask the AI.':'No moderator has asked for help.')+'</div>')+'</section>';
  shell(h);
 },failed);
}
/* ---------- settings: your own account and how Yenebet looks for you (v196) ---------- */
var ACCENTS=[['mint','Emerald','#12A072'],['ocean','Ocean','#1E7FE0'],['sunset','Coral','#EA5244'],['violet','Indigo','#5A64E8'],['rose','Teal','#0EA0A5'],['brown','Brown','#8B5A2B']];
var SET_CSS='.ys{display:grid;grid-template-columns:minmax(260px,320px) 1fr;gap:18px;align-items:start}.ys .card{margin:0}.ys-col{display:flex;flex-direction:column;gap:18px;min-width:0}'
 +'@media (max-width:880px){.ys{grid-template-columns:1fr}}'
 +'.ys-prof{display:flex;flex-direction:column;align-items:center;text-align:center;gap:6px;padding-top:28px!important}'
 +'.ys-avw{position:relative;width:108px;height:108px;margin-bottom:8px}'
 +'.ys-av{width:100%;height:100%;border-radius:50%;overflow:hidden;display:flex;align-items:center;justify-content:center;background:var(--ac);color:#fff;font:800 42px/1 Manrope,system-ui,sans-serif;box-shadow:0 0 0 4px rgba(var(--acr),.22)}.ys-av img{width:100%;height:100%;object-fit:cover}'
 +'.ys-cam{position:absolute;right:0;bottom:0;width:36px;height:36px;border-radius:50%;display:flex;align-items:center;justify-content:center;background:var(--tx);color:var(--s2,#111);border:3px solid var(--s2,#111);cursor:pointer}.ys-cam svg{width:16px;height:16px;fill:none;stroke:currentColor;stroke-width:2;stroke-linecap:round;stroke-linejoin:round}'
 +'.ys-name{font-size:20px;font-weight:800;color:var(--tx);margin:0}.ys-mail{font-size:13.5px;color:var(--mu);word-break:break-all}'
 +'.ys-role{display:inline-flex;align-items:center;gap:6px;height:26px;padding:0 12px;border-radius:999px;background:rgba(var(--acr),.14);color:var(--act,var(--ac));font-size:12.5px;font-weight:800;margin-top:4px}'
 +'.ys-lnk{background:none;border:0;padding:4px;color:var(--mu);font:700 13px Manrope,system-ui,sans-serif;text-decoration:underline;cursor:pointer}'
 +'.ys-id{width:100%;margin-top:16px;padding-top:16px;border-top:1px solid var(--bd);text-align:left}.ys-id span{display:block;font-size:12.5px;font-weight:800;color:var(--mu);margin-bottom:6px}'
 +'.ys-idrow{display:flex;gap:8px}.ys-idrow .ys-in{font:600 12.5px ui-monospace,Consolas,monospace;height:40px;color:var(--mu)}'
 +'.ys-h{margin:0;font-size:17px}.ys-sub{color:var(--mu);font-size:13.5px;margin-top:2px}'
 +'.ys-grid{display:grid;grid-template-columns:1fr 1fr;gap:14px;margin-top:16px}@media (max-width:620px){.ys-grid{grid-template-columns:1fr}}'
 +'.ys-f{display:flex;flex-direction:column;gap:6px;font-size:13px;font-weight:800;color:var(--mu)}'
 +'.ys-in{width:100%;box-sizing:border-box;height:46px;padding:0 14px;border-radius:12px;border:1px solid var(--bd);background:rgba(127,127,127,.08);color:var(--tx);font:600 15px Manrope,system-ui,sans-serif;outline:none;transition:border-color .15s,box-shadow .15s}'
 +'.ys-in:focus{border-color:var(--ac);box-shadow:0 0 0 3px rgba(var(--acr),.22)}.ys-in[readonly]{cursor:default}'
 +'.ys-foot{display:flex;align-items:center;justify-content:flex-end;gap:12px;margin-top:16px}.ys-foot small{color:var(--mu);margin-right:auto}'
 +'.ys-row{display:flex;align-items:center;justify-content:space-between;gap:16px;padding:16px 0;border-top:1px solid var(--bd)}.ys-row:first-of-type{border-top:0;padding-top:12px}'
 +'.ys-row b{display:block;font-size:15px;color:var(--tx)}.ys-row small{display:block;color:var(--mu);font-size:13px;margin-top:2px}'
 +'@media (max-width:620px){.ys-row{flex-direction:column;align-items:flex-start}}'
 +'.ys-seg{display:inline-flex;gap:2px;padding:4px;border-radius:999px;border:1px solid var(--bd);background:rgba(127,127,127,.08);flex:none}'
 +'.ys-seg button{height:36px;padding:0 16px;border:0;border-radius:999px;background:none;color:var(--mu);font:700 14px Manrope,system-ui,sans-serif;cursor:pointer;white-space:nowrap}'
 +'.ys-seg button[aria-pressed=true]{background:var(--ac);color:#fff;box-shadow:0 4px 12px -6px rgba(var(--acr),.8)}'
 +'.ys-sw{display:flex;flex-wrap:wrap;gap:10px;flex:none}'
 +'.ys-sw>button,.ys-sw>label{position:relative;width:32px;height:32px;border-radius:50%;border:0;padding:0;cursor:pointer;transition:transform .15s}.ys-sw>button:hover,.ys-sw>label:hover{transform:scale(1.08)}'
 +'.ys-sw [aria-pressed=true]{box-shadow:0 0 0 2px var(--s2,#fff),0 0 0 4px var(--tx)}'
 +'.ys-sw>label{background:conic-gradient(#e5484d,#f5a524,#46a758,#0ea5e9,#6e56cf,#e5484d)}.ys-sw>label input{position:absolute;inset:0;width:100%;height:100%;opacity:0;cursor:pointer;border:0;padding:0}'
 +'.ys-out .b{flex:none}';
function settings(){
 if(!document.getElementById('ys-css')){ var st=document.createElement('style'); st.id='ys-css'; st.textContent=SET_CSS; document.head.appendChild(st); }
 var u=K.user(), ph=null, acc='brown', hex='', theme='light', lang='en', cal='ec';
 try{ ph=P.YB_PHOTO; acc=P.ACCENT; hex=P.CUSTOM_HEX||''; theme=P.THEME; lang=P.LANG; cal=P.ybEC.pref(); }catch(e){}
 var seg=function(name,cur,opts){ return '<div class="ys-seg" role="group">'+opts.map(function(o){ return '<button type="button" data-set="'+name+'" data-v="'+o[0]+'" aria-pressed="'+(cur===o[0])+'">'+esc(o[1])+'</button>'; }).join('')+'</div>'; };
 var row=function(t,sub,ctl,cls){ return '<div class="ys-row'+(cls?' '+cls:'')+'"><div><b>'+t+'</b>'+(sub?'<small>'+sub+'</small>':'')+'</div>'+ctl+'</div>'; };
 var cam='<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M14.5 4h-5L7 7H4a2 2 0 0 0-2 2v9a2 2 0 0 0 2 2h16a2 2 0 0 0 2-2V9a2 2 0 0 0-2-2h-3z"/><circle cx="12" cy="13" r="3.5"/></svg>';
 var h='<div class="ys">'
  // left: who you are
  +'<section class="card ys-prof"><div class="ys-avw"><div class="ys-av">'+(ph?'<img alt="" src="'+esc(ph)+'">':esc(String(u.fullName||u.name||'?').charAt(0).toUpperCase()))+'</div>'
  +'<label class="ys-cam" title="Change photo" aria-label="Change photo">'+cam+'<input type="file" id="adPhoto" accept="image/*" hidden></label></div>'
  +'<h2 class="ys-name">'+esc(u.fullName||u.name||'')+'</h2>'+(u.email?'<div class="ys-mail">'+esc(u.email)+'</div>':'')
  +'<span class="ys-role">'+(MOD?'Moderator':'Admin')+'</span>'+(ph?'<button class="ys-lnk" data-a="photorm">Remove photo</button>':'')
  +'<div class="ys-id"><span>Account ID</span><div class="ys-idrow"><input class="ys-in" readonly value="'+esc(u.id||'')+'" aria-label="Account ID"><button class="b sm" data-a="copyid">Copy</button></div></div></section>'
  // right: details, look, region
  +'<div class="ys-col">'
  +'<section class="card"><h2 class="ys-h">Personal details</h2><div class="ys-sub">Your name is what people see when you message them.</div>'
  +'<div class="ys-grid"><label class="ys-f">Full name<input class="ys-in" id="adName" maxlength="120" value="'+esc(u.fullName||'')+'" autocomplete="name"></label>'
  +'<label class="ys-f">Phone number<input class="ys-in" id="adPhone" type="tel" inputmode="tel" maxlength="20" value="'+esc(u.phone||'')+'" placeholder="0911 234 567" autocomplete="tel"></label></div>'
  +'<div class="ys-foot"><small id="adSetHint"></small><button class="b p" data-a="saveme" id="adSave" disabled>Save changes</button></div></section>'
  +'<section class="card"><h2 class="ys-h">Appearance</h2><div class="ys-sub">Saved on this device.</div>'
  +row('Accent colour','Buttons, links and highlights.','<div class="ys-sw">'+ACCENTS.map(function(a){ return '<button type="button" data-acc="'+a[0]+'" aria-label="'+a[1]+'" title="'+a[1]+'" aria-pressed="'+(acc===a[0])+'" style="background:'+a[2]+'"></button>'; }).join('')
   +'<label title="Pick any colour" aria-pressed="'+(acc==='custom')+'"'+(acc==='custom'&&/^#[0-9a-f]{6}$/i.test(hex)?' style="background:'+esc(hex)+'"':'')+'><input type="color" id="adAccHex" aria-label="Pick any colour" value="'+esc(/^#[0-9a-f]{6}$/i.test(hex)?hex:'#8b5a2b')+'"></label></div>')
  +row('Theme','Light or dark screens.',seg('theme',theme,[['light','Light'],['dark','Dark']]))+'</section>'
  +'<section class="card"><h2 class="ys-h">Language and calendar</h2><div class="ys-sub">How Yenebet talks to you and shows dates.</div>'
  +row('Language','',seg('lang',lang,[['en','English'],['am','አማርኛ']]))
  +row('Calendar','Used for every date you see and pick.',seg('cal',cal,[['ec','Ethiopian'],['gc','Gregorian']]))+'</section>'
  +'<section class="card">'+row('Sign out','You will be asked before you are signed out.','<button class="b d" data-a="signout">Sign out</button>','ys-out')+'</section>'
  +'</div></div>';
 shell(h);
 var f=document.getElementById('adPhoto'); if(f) f.addEventListener('change',function(){ setPhotoFile(f.files&&f.files[0]); });
 var c=document.getElementById('adAccHex'); if(c){ c.addEventListener('input',function(){ try{ P.setCustomAccent(c.value); c.parentNode.style.background=c.value; }catch(e){} }); c.addEventListener('change',function(){ settings(); }); }
 /* Save is only on when something changed */
 var nm=document.getElementById('adName'), pn=document.getElementById('adPhone'), sv=document.getElementById('adSave'), hint=document.getElementById('adSetHint');
 var dirty=function(){ var ch=nm.value.trim()!==(u.fullName||'')||pn.value.trim()!==(u.phone||''); sv.disabled=!ch; hint.textContent=ch?'You have unsaved changes.':''; };
 nm.addEventListener('input',dirty); pn.addEventListener('input',dirty);
}
/* a square 256 px photo, like the renter and owner profile */
function setPhotoFile(file){
 if(!file) return; if(!/^image\//.test(file.type)){ K.toast('Choose an image file.'); return; }
 var rd=new FileReader(); rd.onload=function(){ var im=new Image(); im.onerror=function(){ K.toast('Could not read that image.'); };
  im.onload=function(){ var S=256, s=Math.min(im.naturalWidth,im.naturalHeight), cv=document.createElement('canvas'); cv.width=cv.height=S; var cx=cv.getContext('2d'); cx.imageSmoothingQuality='high'; cx.drawImage(im,(im.naturalWidth-s)/2,(im.naturalHeight-s)/2,s,s,0,0,S,S);
   try{ P.setPhoto(cv.toDataURL('image/jpeg',.88)); }catch(e){} K.toast('Photo updated.'); settings(); };
  im.src=rd.result; }; rd.readAsDataURL(file);
}
/* ---------- issues ---------- */
function issueRow(i){
 var A=(i.actions||[]).map(function(a){
  if(a==='open') return '<button class="b sm" data-open="'+i.listingId+'">Open</button>';
  if(a==='hide') return '<button class="b sm" data-lact="hide" data-id="'+i.listingId+'">Hide listing</button>';
  if(a==='delete') return MOD?'':'<button class="b sm d" data-lact="delete" data-id="'+i.listingId+'">Delete</button>';
  if(a==='dismiss') return '<button class="b sm" data-dismiss="'+i.listingId+'">Dismiss reports</button>';
  if(a==='retry_post') return '<button class="b sm" data-retry="'+i.listingId+'">Retry post</button>';
  if(a==='resolve_incident') return '<button class="b sm p" data-resolve="'+i.incidentId+'">Mark fixed</button>';
  if(a==='resolve_escalation') return '<button class="b sm p" data-escres="'+i.escalationId+'">Reply and mark done</button>';
  return '';
 }).join('')+(i.ownerId?'<button class="b sm" data-contact="'+i.ownerId+'" data-name="'+esc(i.owner||'the owner')+'" data-about="'+esc(i.title||'')+'">Contact owner</button>':'')+escBtn(i.listingId?'listing':'issue',i.listingId||i.id,i.title,i.detail);
 return '<div class="item ad-issue sev-'+i.severity+'"><span class="ad-sev">'+SEV[i.severity]+'</span><div class="tx"><b>'+esc(i.title)+'</b><small>'+esc(i.detail||'')+(i.owner&&String(i.detail||'').indexOf(i.owner)<0?' · '+esc(i.owner):'')+'</small></div><div class="acts">'+A+'</div></div>';
}
function issues(){
 load('issues','/issues').then(function(r){
  var kinds={all:'All',incident:'Problems',report:'Reports',contact:'Contact details',telegram:'Telegram',price:'Prices',duplicate:'Duplicates',quality:'No photos',system:'System'};
  var present={}; r.items.forEach(function(i){ present[i.kind]=(present[i.kind]||0)+1; });
  var list=r.items.filter(function(i){ return filters.issues==='all'||i.kind===filters.issues; });
  var h='<section class="card"><div class="row"><div><h2>Issues</h2><div class="sub">Found automatically across listings, reports, Telegram, errors and setup. Urgent first.</div></div></div>'
   +'<div class="tabs" style="margin-top:12px">'+Object.keys(kinds).filter(function(k){ return k==='all'||present[k]; }).map(function(k){ return '<button data-if="'+k+'" aria-pressed="'+(filters.issues===k)+'">'+kinds[k]+'<i>'+(k==='all'?r.items.length:present[k])+'</i></button>'; }).join('')+'</div>'
   +SEVKEY+(list.length?list.map(issueRow).join(''):'<div class="empty"><b>All clear</b>Nothing here needs you.</div>')+'</section>';
  shell(h);
 },failed);
}
/* ---------- users ---------- */
function users(){
 var key='users:'+filters.users+':'+q.users;
 load(key,'/users?filter='+filters.users+'&q='+encodeURIComponent(q.users)).then(function(r){
  var F=[['all','Everyone'],['owners','Owners'],['admins','Admins'],['suspended','Suspended']];
  var h='<section class="card"><div class="row"><div><h2>People</h2><div class="sub">Search by name, email or phone. Verify owners, or suspend accounts that break the rules.</div></div></div>'
   +'<div class="row" style="margin-top:12px"><div class="tabs">'+F.map(function(f){ return '<button data-uf="'+f[0]+'" aria-pressed="'+(filters.users===f[0])+'">'+f[1]+'</button>'; }).join('')+'</div><span class="sp"></span><input type="text" id="adUserQ" placeholder="Search people" value="'+esc(q.users)+'" style="max-width:280px" autocomplete="off"></div>'
   +(r.items.length?r.items.map(function(u){
     var owner=u.role==='owner'||u.role==='admin';
     var A='<button class="b sm" data-ulist="'+u.id+'" data-name="'+esc(u.name)+'">Listings ('+u.listings.live+'/'+u.listings.all+')</button>'
      +(owner?'<button class="b sm" data-verify="'+u.id+'" data-on="'+(!u.verified)+'">'+(u.verified?'Remove badge':'Verify owner')+'</button>':'')
      +(u.self?'':'<button class="b sm" data-contact="'+u.id+'" data-name="'+esc(u.name)+'" data-about="'+esc('')+'">Message</button>'+(u.role==='admin'?'':'<button class="b sm" data-contact="'+u.id+'" data-name="'+esc(u.name)+'" data-about="'+esc('')+'" data-kind="warning">Warn</button>'))
      +(u.self||u.role==='admin'?'':'<button class="b sm d" data-udel="'+u.id+'" data-name="'+esc(u.name)+'" data-n="'+u.listings.all+'">Remove</button>')+(u.self||u.role==='admin'?'':'<button class="b sm '+(u.suspended?'p':'d')+'" data-suspend="'+u.id+'" data-on="'+(!u.suspended)+'" data-name="'+esc(u.name)+'">'+(u.suspended?'Restore':'Suspend')+'</button>');
     return '<div class="item"><span class="ic">'+esc((u.name||'?').charAt(0).toUpperCase())+'</span><div class="tx"><div class="row" style="gap:6px"><b style="display:inline">'+esc(u.name)+'</b>'+chip(u.role==='customer'?'renter':u.role,u.role==='admin'?'confirmed':'')+(u.verified?chip('Verified','active'):'')+(u.suspended?chip(u.suspendedUntil?'Suspended until '+new Date(u.suspendedUntil).toLocaleDateString('en-GB',{day:'numeric',month:'short'}):'Suspended','overdue'):'')+(u.self?chip('You',''):'')+'</div>'
      +'<small>'+esc([u.email,u.phone].filter(Boolean).join(' · ')||'No contact details')+'</small><small>Joined '+when(u.created)+' · last sign-in '+when(u.lastSeen)+(u.providers.length?' · '+esc(u.providers.join(', ')):'')+'</small></div><div class="acts">'+A+'</div></div>';
    }).join(''):'<div class="empty"><b>No one found</b>Try another name, email or phone.</div>')+'</section>';
  shell(h);
  var qi=document.getElementById('adUserQ'); if(qi&&window.__adFocus==='u'){ qi.focus(); qi.setSelectionRange(qi.value.length,qi.value.length); }
 },failed);
}
/* ---------- listings ---------- */
function listings(){
 var key='listings:'+filters.listings+':'+(ownerFilter?ownerFilter.id:'');
 load(key,'/listings?filter='+filters.listings+(ownerFilter?'&owner='+ownerFilter.id:'')).then(function(r){
  var F=[['all','All'],['live','Live'],['hidden','Hidden by admin'],['reported','Reported'],['nophoto','No photos'],['deleted','Deleted']];
  var s=q.listings.toLowerCase(), list=r.items.filter(function(l){ return !s||(l.title+' '+l.place+' '+l.owner+' '+l.id).toLowerCase().indexOf(s)>-1; });
  var h='<section class="card"><div class="row"><div><h2>Listings'+(ownerFilter?' by '+esc(ownerFilter.name)+' <button class="lnk" data-a="clearowner">show all</button>':'')+'</h2><div class="sub">Hidden listings stay hidden even if the owner tries to republish them.</div></div></div>'
   +'<div class="row" style="margin-top:12px"><div class="tabs">'+F.map(function(f){ return '<button data-lf="'+f[0]+'" aria-pressed="'+(filters.listings===f[0])+'">'+f[1]+'</button>'; }).join('')+'</div><span class="sp"></span><input type="text" id="adListQ" placeholder="Search title, area, owner or #id" value="'+esc(q.listings)+'" style="max-width:280px" autocomplete="off"></div>'
   +(list.length?list.map(function(l){
     var A='<button class="b sm" data-open="'+l.id+'">Open</button>'+(l.ownerId?'<button class="b sm" data-contact="'+l.ownerId+'" data-name="'+esc(l.owner)+'" data-about="'+esc('Listing #'+l.id+' '+l.title)+'">Contact owner</button>':'')+(l.deleted?'':(l.hidden?'<button class="b sm p" data-lact="restore" data-id="'+l.id+'">Restore</button>':'<button class="b sm" data-lact="hide" data-id="'+l.id+'">Hide</button>')+(MOD?'':'<button class="b sm d" data-lact="delete" data-id="'+l.id+'">Delete</button>'))+escBtn('listing',l.id,'Listing #'+l.id+': '+l.title,'');
     return '<div class="item"><div class="thumb">'+(l.thumb?'<img alt="" src="'+esc(l.thumb)+'">':I.house)+'</div><div class="tx"><div class="row" style="gap:6px">'+chip(l.deleted?'Deleted':l.hidden?'Hidden':l.live?'Live':l.status,l.deleted||l.hidden?'overdue':l.live?'active':'paused')+(l.reports?chip(l.reports+' report'+(l.reports===1?'':'s'),'due'):'')+'<span class="muted" style="font-size:12px">#'+l.id+'</span></div>'
      +'<b style="margin-top:4px">'+esc(l.title)+'</b><small>'+esc(l.place||'No area')+' · '+etb(l.price)+(l.mode==='rent'?' / month':'')+' · '+l.photos+' photos · '+l.views+' views</small><small>'+esc(l.owner)+' · listed '+when(l.created)+(l.hidden?' · hidden: '+esc(l.hiddenReason):'')+'</small></div><div class="acts">'+A+'</div></div>';
    }).join(''):'<div class="empty"><b>No listings here</b></div>')+'</section>';
  shell(h);
  var qi=document.getElementById('adListQ'); if(qi&&window.__adFocus==='l'){ qi.focus(); qi.setSelectionRange(qi.value.length,qi.value.length); }
 },failed);
}
/* ---------- reports ---------- */
function reports(){
 load('reports:'+filters.reports,'/reports?status='+filters.reports).then(function(r){
  var h='<section class="card"><div class="row"><div><h2>Reports</h2><div class="sub">What renters and buyers flagged. Hide the listing, or dismiss the report.</div></div><span class="sp"></span><div class="tabs"><button data-rf="open" aria-pressed="'+(filters.reports==='open')+'">Open</button><button data-rf="resolved" aria-pressed="'+(filters.reports==='resolved')+'">Resolved</button></div></div>'
   +(r.items.length?r.items.map(function(x){
     return '<div class="item"><span class="ic">'+I.doc+'</span><div class="tx"><b>'+esc(x.title)+'</b><small>“'+esc(x.reason)+'” · '+esc(x.reporter)+' · '+when(x.created)+'</small><small>Owner: '+esc(x.owner)+(x.hidden?' · listing hidden':x.live?' · listing live':'')+(x.resolution?' · '+esc(x.resolution.replace('_',' ')):'')+'</small></div>'
      +'<div class="acts"><button class="b sm" data-open="'+x.listingId+'">Open</button>'+(x.ownerId?'<button class="b sm" data-contact="'+x.ownerId+'" data-name="'+esc(x.owner)+'" data-about="'+esc('Reported listing: '+x.title)+'">Contact owner</button>':'')+(x.reporterId?'<button class="b sm" data-contact="'+x.reporterId+'" data-name="'+esc(x.reporter)+'" data-about="'+esc('Your report about '+x.title)+'">Contact reporter</button>':'')+(x.resolved?'':'<button class="b sm" data-rep="hide" data-id="'+x.id+'" data-reason="'+esc(x.reason)+'">Hide listing</button><button class="b sm" data-rep="dismiss" data-id="'+x.id+'">Dismiss</button>')+escBtn('report',x.listingId,'Report about '+x.title,'Report: “'+x.reason+'” by '+x.reporter+'.')+'</div></div>';
    }).join(''):'<div class="empty"><b>'+(filters.reports==='open'?'No open reports':'Nothing resolved yet')+'</b></div>')+'</section>';
  shell(h);
 },failed);
}
/* ---------- announcements ---------- */
function announce(){
 shell('<section class="card" style="max-width:760px"><h2>Send an announcement</h2><div class="sub">Appears in Notifications for everyone you choose. Use it for important news only.</div>'
  +'<div class="fgrid"><label class="f">Who gets it<select id="adAud"><option value="all">Everyone</option><option value="owners">Owners</option><option value="renters">Renters and buyers</option></select></label>'
  +'<label class="f wide">Title<input type="text" id="adTitle" maxlength="80" placeholder="e.g. New: get rent reminders on Telegram"></label>'
  +'<label class="f wide">Message<textarea id="adBody" maxlength="500" placeholder="Keep it short and useful."></textarea></label>'
  +'<label class="f wide" style="flex-direction:row;align-items:center;gap:10px"><input type="checkbox" id="adTg" style="width:20px;min-height:20px">Also send on Telegram to people who connected it (up to 150 per send)</label></div>'
  +'<div class="acts" style="margin-top:14px"><button class="b p" data-a="send">Send announcement</button></div></section>');
}
/* ---------- owner verification (Fayda ID) ---------- */
var BLUE='<span style="display:inline-flex;align-items:center;gap:5px;color:#1D9BF0;font-weight:800">'+(P.YB_VBADGE||'')+'Verified</span>';
function verify(){
 var f=filters.verify;
 load('verify:'+f,'/verifications?status='+f).then(function(r){
  var F=[['pending','Waiting'],['approved','Approved'],['rejected','Rejected']];
  var h='<section class="card"><div class="row"><div><h2>Owner verification</h2><div class="sub">Check that the photo on the Fayda ID matches the selfie, the name matches the account, and the number looks right. Approving gives the blue badge.</div></div></div>'
   +'<div class="tabs" style="margin-top:12px">'+F.map(function(x){ return '<button data-vf="'+x[0]+'" aria-pressed="'+(f===x[0])+'">'+x[1]+'</button>'; }).join('')+'</div></section>';
  if(r.needsMigration) h+='<section class="card"><div class="empty"><b>Not switched on yet</b>Run "supabase db push" in yenebet-app.</div></section>';
  else if(!r.items.length) h+='<section class="card"><div class="empty"><b>'+(f==='pending'?'Nothing waiting':'Nothing here yet')+'</b>'+(f==='pending'?'New requests appear here, and you are told in Notifications and on Telegram.':'')+'</div></section>';
  r.items.forEach(function(v){
   var ph=function(k,label){ return v.photos[k]?'<a href="#" data-view="'+esc(v.photos[k])+'" data-set="'+v.id+'" style="display:block;text-decoration:none;color:inherit;cursor:zoom-in"><img src="'+esc(v.photos[k])+'" alt="'+label+'" style="width:100%;height:170px;object-fit:cover;border-radius:12px;border:1px solid var(--bd);background:var(--s2)"><small class="muted">'+label+' (tap to enlarge)</small></a>':''; };
   var match=v.accountName&&v.nameOnId&&v.accountName.toLowerCase().split(' ')[0]===v.nameOnId.toLowerCase().split(' ')[0];
   h+='<section class="card"><div class="row" style="gap:10px"><div><h2 style="margin:0">'+esc(v.nameOnId)+'</h2><div class="sub">Account: '+esc(v.accountName||'No name')+(match?'':' <b style="color:#d64545">(name differs)</b>')+' · '+esc(v.phone||'no phone')+' · '+esc(v.email||'no email')+' · joined '+when(v.joined)+'</div></div><span class="sp"></span>'+(v.status==='approved'?BLUE:v.status==='rejected'?chip('Rejected','overdue'):chip('Waiting','due'))+'</div>'
    +'<div style="margin:10px 0 12px;font-size:15px">Fayda number: <b style="letter-spacing:.08em">'+esc(String(v.fayda).replace(/(\d{4})(?=\d)/g,'$1 '))+'</b> <small class="muted">('+(String(v.fayda).length===16?'FAN, 16 digits':'FIN, 12 digits')+') · sent '+when(v.created)+'</small></div>'
    +'<div style="display:grid;grid-template-columns:repeat(auto-fill,minmax(180px,1fr));gap:12px">'+ph('front','ID front')+ph('back','ID back')+ph('selfie','Selfie with ID')+ph('ownership','Proof of ownership')+'</div>'
    +(v.status==='pending'?'<div class="acts" style="margin-top:14px"><button class="b p" data-vact="approve" data-id="'+v.id+'" data-name="'+esc(v.nameOnId)+'">Approve and give the badge</button><button class="b d" data-vact="reject" data-id="'+v.id+'" data-name="'+esc(v.nameOnId)+'">Reject</button></div>':(v.note?'<div class="sub" style="margin-top:10px">Note: '+esc(v.note)+'</div>':''))+'</section>';
  });
  shell(h);
 },failed);
}
/* ---------- contact the admin: inbox ---------- */
function support(){
 if(supUser) return supportThread();
 load('support','/support').then(function(r){
  var h='<section class="card"><h2>Support inbox</h2><div class="sub">Messages owners and renters send from the ? button, their profile or Telegram (/support). Your reply reaches them in the app, in Notifications and on Telegram.</div>'
   +(r.needsMigration?'<div class="empty"><b>Not switched on yet</b>Run "supabase db push" in yenebet-app.</div>':r.items.length?r.items.map(function(t){
     return '<div class="item"><span class="ic">'+esc((t.name||'?').charAt(0).toUpperCase())+'</span><div class="tx"><div class="row" style="gap:6px"><b style="display:inline">'+esc(t.name)+'</b>'+chip(t.role==='customer'?'renter':t.role||'user','')+(t.unread?chip(t.unread+' new','due'):'')+'</div><small>'+(t.lastFrom==='admin'?'You: ':'')+esc(String(t.last).slice(0,140))+'</small><small>'+esc([t.phone,t.email].filter(Boolean).join(' · '))+' · '+when(t.at)+'</small></div><div class="acts"><button class="b sm p" data-sup="'+t.userId+'" data-name="'+esc(t.name)+'">Open</button></div></div>';
    }).join(''):'<div class="empty"><b>No messages yet</b>When someone writes to the team, it shows up here.</div>')+'</section>';
  shell(h);
 },failed);
}
function supportThread(){
 load('sup:'+supUser.id,'/support/'+supUser.id,true).then(function(r){
  var h='<section class="card" style="max-width:820px"><div class="row"><button class="b sm" data-a="supback">← All messages</button><span class="sp"></span><h2 style="margin:0">'+esc(supUser.name)+'</h2></div>'
   +'<div id="adSupList" style="display:flex;flex-direction:column;gap:8px;margin-top:14px;max-height:55vh;overflow:auto;padding:12px;border-radius:16px;background:var(--s2)">'
   +(r.items.length?r.items.map(function(m){ var me=m.from==='admin';
     return '<div style="align-self:'+(me?'flex-end':'flex-start')+';max-width:80%;padding:9px 13px;border-radius:16px;'+(me?'background:#1D9BF0;color:#fff':'background:var(--s1);border:1px solid var(--bd)')+'"><div style="font-size:11.5px;font-weight:800;opacity:.8">'+(me?'Yenebet team':esc(supUser.name))+' · '+when(m.at)+'</div><div style="white-space:pre-wrap">'+esc(m.text)+'</div></div>'; }).join(''):'<div class="muted">No messages.</div>')
   +'</div><label class="f wide" style="margin-top:12px">Your reply<textarea id="adSupMsg" maxlength="2000" placeholder="Write a reply"></textarea></label><div class="acts" style="margin-top:10px"><button class="b p" data-a="supsend">Send reply</button>'+escBtn('support',supUser.id,'Support message from '+supUser.name,'')+'</div></section>';
  shell(h); var l=document.getElementById('adSupList'); if(l) l.scrollTop=l.scrollHeight;
 },failed);
}

/* ---------- safety tips, terms, privacy ---------- */
var POL={safety:'Safety tips',terms:'Terms of service',privacy:'Privacy policy'};
function policies(){
 load('policies','/policies').then(function(r){
  var h='<section class="card"><h2>Policies</h2><div class="sub">These texts open from the footer of every page and from the Telegram bot (/safety, /terms, /privacy). Start a line with "# " for a heading and "• " for a bullet.</div></section>';
  r.items.forEach(function(p){
   h+='<section class="card" data-polcard="'+p.key+'"><div class="row"><div><h2>'+POL[p.key]+'</h2><div class="sub">'+(p.custom?'Edited '+when(p.updatedAt):'Using the built in text')+'</div></div><span class="sp"></span><button class="b sm" data-polview="'+p.key+'">Preview</button></div>'
    +'<div class="fgrid" style="margin-top:12px"><label class="f wide">English<textarea data-polen rows="12" style="min-height:240px;font:500 14px/1.6 Manrope,system-ui,sans-serif">'+esc(p.en)+'</textarea></label>'
    +'<label class="f wide">Amharic<textarea data-polam rows="12" style="min-height:240px;font:500 14px/1.6 Manrope,\'Noto Sans Ethiopic\',system-ui,sans-serif">'+esc(p.am)+'</textarea></label></div>'
    +'<div class="acts" style="margin-top:12px"><button class="b p" data-polsave="'+p.key+'">Save</button>'+(p.custom?'<button class="b" data-polreset="'+p.key+'">Go back to the built in text</button>':'')+'</div></section>';
  });
  shell(h);
 },failed);
}
/* ---------- Ask AI: questions about everything in Yenebet (v188) ---------- */
var aiMsgs=[], aiBusy=false, ESCRE=/\[\[escalate:\s*([^|\]]+?)\s*(?:\|\s*(high|medium|low)\s*)?\]\]/i;
var AI_Q=MOD?['What needs my attention today?','Summarise the open reports','Any support messages waiting?','Which owners have the most reports?','What should I send to an admin?']
 :['What needs my attention today?','Did a moderator ask for help?','Is everything in the system working?','Summarise the open reports and support messages','Who should I warn or suspend, and why?','How did this week go?'];
function aiFmt(t){ return esc(String(t).replace(/^s*[*-]s+/gm,'• ')).replace(/\*\*([^*]+)\*\*/g,'<b>$1</b>').replace(/(^|\s)#(\d{1,7})\b/g,'$1<button class="lnk" data-open="$2">#$2</button>').replace(/\n/g,'<br>'); }
function aiTab(){
 var h='<section class="card ad-ai"><div class="row"><div><h2>Ask AI</h2><div class="sub">'+(MOD?'Ask about owners, renters, listings, reports, viewings, reviews and support. It reads the database for each question and tells you when something should go to an admin.':'Ask about anything in Yenebet. It reads every table in the database for each question: people, listings, chats, payments, verifications, system health and what staff did.')+' Name a person, email, phone or listing number (like #12) to look them up. It can read, but it cannot change anything.</div></div><span class="sp"></span>'+(aiMsgs.length?'<button class="b sm" data-a="aiclear">New chat</button>':'')+'</div>'
  +'<div id="adAiList" class="ad-ai-list">'+(aiMsgs.length?aiMsgs.map(function(m,i){ if(m.role==='user') return '<div class="ad-ai-m me">'+esc(m.text).replace(/\n/g,'<br>')+'</div>';
   var x=ESCRE.exec(m.text), t=m.text.replace(ESCRE,'').trim(), q=(aiMsgs[i-1]||{}).text||'';
   return '<div class="ad-ai-m bot'+(m.err?' err':'')+'">'+aiFmt(t)+(x&&MOD?'<div style="margin-top:8px"><button class="b sm p" data-esc="other" data-title="'+esc(x[1].slice(0,150))+'" data-sev="'+esc((x[2]||'medium').toLowerCase())+'" data-note="'+esc(('Asked the AI: '+q+'\n\nAI answer: '+t).slice(0,1500))+'">Send to an admin</button></div>':'')+'</div>'; }).join(''):'<div class="ad-ai-empty"><b>What would you like to know?</b><div class="ad-ai-sug">'+AI_Q.map(function(x){ return '<button class="b sm" data-aiq="'+esc(x)+'">'+esc(x)+'</button>'; }).join('')+'</div></div>')
  +(aiBusy?'<div class="ad-ai-m bot typing"><i></i><i></i><i></i></div>':'')+'</div>'
  +'<div class="ad-ai-box"><textarea id="adAiQ" rows="2" placeholder="Ask about a person, a listing, reports or the system" '+(aiBusy?'disabled':'')+'></textarea><button class="b p" data-a="aisend" '+(aiBusy?'disabled':'')+'>Ask</button></div>'
  +'<div class="sub" style="margin-top:8px;font-size:12.5px">'+(MOD?'Not available to moderators: system details and settings, Fayda ID data, private chats and payments. Contact details are partly hidden.':'Never available to anyone: passwords, keys and login codes.')+'</div></section>';
 shell(h);
 var l=document.getElementById('adAiList'); if(l) l.scrollTop=l.scrollHeight;
 var q=document.getElementById('adAiQ'); if(q&&!aiBusy){ q.focus(); q.addEventListener('keydown',function(e){ if(e.key==='Enter'&&!e.shiftKey){ e.preventDefault(); aiAsk(q.value); } }); }
}
function aiAsk(text){
 text=String(text||'').trim(); if(!text||aiBusy) return;
 aiMsgs.push({role:'user',text:text}); aiBusy=true; aiTab();
 var send=aiMsgs.filter(function(m){ return !m.err; }).slice(-12).map(function(m){ return {role:m.role,text:m.text.slice(0,3000)}; });
 API('POST','/ai',{messages:send}).then(function(r){ aiMsgs.push({role:'assistant',text:r.text||'No answer.'}); },function(e){ aiMsgs.push({role:'assistant',text:(e&&e.message)||'Could not get an answer. Please try again.',err:true}); })
  .then(function(){ aiBusy=false; if(tab==='ai') aiTab(); });
}
/* ---------- activity log ---------- */
function log(){
 load('log','/log').then(function(r){
  var words={delete_user:'removed an account',warn_user:'warned someone',message_user:'messaged someone',approve_verification:'verified an owner',reject_verification:'rejected a verification',support_reply:'answered a support message',edit_policy:'edited a policy',reset_policy:'reset a policy',resolve_incident:'marked a problem fixed',hide_listing:'hid a listing',restore_listing:'restored a listing',delete_listing:'deleted a listing',verify_owner:'verified an owner',unverify_owner:'removed a verified badge',suspend_user:'suspended an account',restore_user:'restored an account',report_dismiss:'dismissed a report',report_hide_listing:'hid a reported listing',broadcast:'sent an announcement',retry_telegram_post:'retried a Telegram post'};
  shell('<section class="card"><h2>Activity log</h2><div class="sub">Everything admins changed, newest first.</div>'+(r.needsMigration?'<div class="empty"><b>Not recording yet</b>Run "supabase db push" in yenebet-app to start the log.</div>':r.items.length?r.items.map(function(a){
    var d=a.details||{}, extra=[d.title,d.reason,d.recipients!=null?d.recipients+' people':''].filter(Boolean).join(' · ');
    return '<div class="item"><span class="ic">'+I.doc+'</span><div class="tx"><b>'+esc(a.admin)+' '+esc(words[a.action]||a.action)+'</b><small>'+esc(a.targetType)+(a.targetId?' '+esc(a.targetId):'')+(extra?' · '+esc(extra):'')+' · '+when(a.created)+'</small></div></div>';
   }).join(''):'<div class="empty"><b>Nothing yet</b>Admin actions appear here.</div>')+'</section>');
 },failed);
}
function render(){ loading(); ({overview:overview,issues:issues,users:users,listings:listings,reports:reports,announce:announce,policies:policies,verify:verify,support:support,log:log,ai:aiTab,escalations:escalations,settings:settings})[tab](); }

/* ---------- actions ---------- */
function done(msg,keys){ K.toast(msg); (keys||[]).forEach(function(k){ Object.keys(cache).forEach(function(c){ if(c===k||c.indexOf(k+':')===0) delete cache[c]; }); }); delete cache.overview; delete cache.issues; render(); }
function oops(e){ K.toast((e&&e.message)||'That did not work. Please try again.'); }
function listingAction(action,id){
 var cfg={hide:{title:'Hide this listing?',text:'It disappears for renters and buyers right away, and the owner is told why. The owner cannot republish it until you restore it.',ok:'Hide listing',danger:false,fields:[{id:'reason',label:'Reason shown to the owner',value:'It does not follow the Yenebet rules'}]},
  restore:{title:'Restore this listing?',text:'It becomes visible again if the owner has it switched on, and the owner is told.',ok:'Restore'},
  delete:{title:'Delete this listing?',text:'It is removed for good from Yenebet and from the owner’s list. Use Hide if you are not sure.',ok:'Delete',danger:true,fields:[{id:'reason',label:'Reason shown to the owner',value:''}]}}[action];
 K.dialog(cfg).then(function(v){ return API('POST','/listings/'+id,{action:action,reason:(v&&v.reason)||undefined}).then(function(){ done(action==='hide'?'Listing hidden. The owner was told.':action==='restore'?'Listing restored.':'Listing deleted.',['listings','reports']); },oops); },function(){});
}
document.addEventListener('click',function(e){
 var pic=e.target.closest&&e.target.closest('[data-view]'); if(pic){ e.preventDefault(); var set=pic.getAttribute('data-set'); var all=[].map.call(document.querySelectorAll('[data-view][data-set="'+set+'"]'),function(x){ return x.getAttribute('data-view'); }); try{ P.ybViewImage(pic.getAttribute('data-view'),all); }catch(x){} return; }
 var b=e.target.closest&&e.target.closest('button'); if(!b) return;
 var t=b.getAttribute('data-t'); if(t){ openTab(t); window.scrollTo(0,0); return render(); }
 var a=b.getAttribute('data-a');
 if(a==='refresh') return refresh();
 if(a==='back'){ if(supUser){ supUser=null; delete cache.support; } else { ownerFilter=null; tab=P.YB_ADMIN_TAB=back.pop()||'overview'; } window.scrollTo(0,0); return render(); }
 if(a==='site') return K.go(P.ybIsOwner()?'odash':'home');
 if(a==='clearowner'){ ownerFilter=null; return render(); }
 if(a==='send'){
  var aud=document.getElementById('adAud').value, title=document.getElementById('adTitle').value.trim(), body=document.getElementById('adBody').value.trim(), tg=document.getElementById('adTg').checked;
  if(title.length<3||body.length<5){ K.toast('Write a title and a message first.'); return; }
  var who={all:'everyone',owners:'all owners',renters:'all renters and buyers'}[aud];
  return K.confirm('Send to '+who+'?','“'+title+'” will appear in their notifications'+(tg?' and on Telegram':'')+'. This cannot be undone.','Send now').then(function(ok){ if(!ok) return;
   API('POST','/broadcast',{title:title,body:body,audience:aud,telegram:tg}).then(function(r){ K.toast('Sent to '+r.recipients+' people'+(tg?' ('+r.telegram+' on Telegram)':'')); delete cache.log; document.getElementById('adTitle').value=''; document.getElementById('adBody').value=''; },oops); });
 }
 var vf2=b.getAttribute('data-vf'); if(vf2){ filters.verify=vf2; return render(); }
 var va=b.getAttribute('data-vact'); if(va){ var vid=b.getAttribute('data-id'), vn=b.getAttribute('data-name');
  if(va==='approve') return K.confirm('Verify '+vn+'?','They get the blue verified badge next to their name and listings, and are told right away.','Approve').then(function(ok){ if(!ok) return; API('POST','/verifications/'+vid,{action:'approve'}).then(function(){ done(vn+' is verified.',['verify','users']); },oops); });
  return K.dialog({title:'Reject '+vn+'?',text:'Tell them what to fix. They see this and can send it again.',ok:'Reject',danger:true,fields:[{id:'note',label:'What is wrong',value:'The selfie does not clearly show the same person as the ID photo'}],check:function(v){ return v.note.trim().length<5?'Write a short reason.':''; }})
   .then(function(v){ return API('POST','/verifications/'+vid,{action:'reject',note:v.note.trim()}).then(function(){ done('Rejected. They were told why.',['verify']); },oops); },function(){}); }
 var su=b.getAttribute('data-sup'); if(su){ supUser={id:su,name:b.getAttribute('data-name')}; return render(); }
 if(a==='supback'){ supUser=null; delete cache.support; return render(); }
 if(a==='supsend'){ var tx=(document.getElementById('adSupMsg')||{}).value||''; if(!tx.trim()){ K.toast('Write a reply first.'); return; } b.disabled=true; return API('POST','/support/'+supUser.id,{text:tx.trim()}).then(function(){ K.toast('Reply sent.'); delete cache['sup:'+supUser.id]; delete cache.support; render(); },function(e){ b.disabled=false; oops(e); }); }
 var rs=b.getAttribute('data-resolve'); if(rs){ b.disabled=true; return API('POST','/incidents/'+rs+'/resolve').then(function(){ done('Marked fixed. If it happens again you will be told.'); },oops); }
 var pv=b.getAttribute('data-polview'); if(pv){ try{ P.ybPolicy(pv); }catch(x){} return; }
 var ps=b.getAttribute('data-polsave'), pr=b.getAttribute('data-polreset');
 if(ps||pr){ var card=document.querySelector('[data-polcard="'+(ps||pr)+'"]'), en=card.querySelector('[data-polen]').value, am=card.querySelector('[data-polam]').value;
  var go2=function(){ b.disabled=true; return API('PUT','/policies/'+(ps||pr),pr?{en:'',am:'',reset:true}:{en:en,am:am}).then(function(){ done(pr?'Back to the built in text.':'Saved. The website and the bot use it now.',['policies']); },function(e){ b.disabled=false; oops(e); }); };
  if(pr) return K.confirm('Go back to the built in text?','Your edits to '+POL[pr]+' are replaced.','Go back').then(function(ok){ if(ok) go2(); });
  return go2(); }
 var acc=b.getAttribute('data-acc'); if(acc){ try{ P.setAccent(acc); }catch(x){} return settings(); }
 var sg=b.getAttribute('data-set'); if(sg){ var sv=b.getAttribute('data-v');
  try{ if(sg==='theme') P.setTheme(sv); else if(sg==='lang') P.setLang(sv); else if(sg==='cal'){ P.ybEC.setPref(sv); P.YB_API.profileGet().then(function(p){ return P.YB_API.profilePut(Object.assign({},p||{},{calendar:sv})); }).catch(function(){}); } }catch(x){}
  return settings(); }
 if(a==='photorm'){ try{ P.setPhoto(null); }catch(x){} K.toast('Photo removed.'); return settings(); }
 if(a==='copyid'){ var uid=K.user().id||''; try{ navigator.clipboard.writeText(uid).then(function(){ K.toast('ID copied.'); },function(){ K.toast(uid); }); }catch(x){ K.toast(uid); } return; }
 if(a==='signout'){ try{ P.ybSignOut(); }catch(x){} return; }
 if(a==='saveme'){ var nm=(document.getElementById('adName')||{}).value||'', pn=(document.getElementById('adPhone')||{}).value||'', me=K.user();
  if(nm.trim().length<2){ K.toast('Write your full name.'); return; }
  var patch={}; if(nm.trim()!==(me.fullName||'')) patch.fullName=nm.trim(); if(pn.trim()&&pn.trim()!==(me.phone||'')) patch.phone=pn.trim();
  if(!Object.keys(patch).length){ K.toast('Nothing changed.'); return; }
  b.disabled=true; return P.YB_API.patchMe(patch).then(function(r){ try{ P.ybSetUser(P.ybMapUser(r)); }catch(x){} K.toast('Saved.'); settings(); },function(e){ b.disabled=false; oops(e); }); }
 var es=b.getAttribute('data-esc'); if(es) return escalate(es,b.getAttribute('data-id'),b.getAttribute('data-title'),b.getAttribute('data-note'),b.getAttribute('data-sev'));
 var ef=b.getAttribute('data-ef'); if(ef){ filters.escalations=ef; return render(); }
 var er=b.getAttribute('data-escres'); if(er) return K.dialog({title:'Answer the moderator',text:'Say what you did, or what they should do. They are told right away and this is closed.',ok:'Send and mark done',fields:[{id:'reply',label:'Your answer',type:'textarea',rows:4,value:''}],check:function(v){ return v.reply.trim().length<2?'Write a short answer.':''; }})
  .then(function(v){ return API('POST','/escalations/'+er,{reply:v.reply.trim()}).then(function(){ done('Answered. The moderator was told.',['escalations']); },oops); },function(){});
 var open=b.getAttribute('data-open'); if(open){ try{ P.YB_OPEN=+open; }catch(x){} return K.go('listing/'+open); }
 var aq=b.getAttribute('data-aiq'); if(aq) return aiAsk(aq);
 if(b.getAttribute('data-a')==='aisend') return aiAsk((document.getElementById('adAiQ')||{}).value);
 if(b.getAttribute('data-a')==='aiclear'){ aiMsgs=[]; return aiTab(); }
 var ct=b.getAttribute('data-contact'); if(ct) return contactPerson(ct,b.getAttribute('data-name'),b.getAttribute('data-about')||'',b.getAttribute('data-kind')||'message');
 var la=b.getAttribute('data-lact'); if(la) return listingAction(la,b.getAttribute('data-id'));
 var dis=b.getAttribute('data-dismiss'); if(dis){
  return load('reports:open','/reports?status=open',true).then(function(r){ var mine=r.items.filter(function(x){ return String(x.listingId)===dis; }); return Promise.all(mine.map(function(x){ return API('POST','/reports/'+x.id,{action:'dismiss'}); })); }).then(function(){ done('Reports dismissed.',['reports']); },oops);
 }
 var rt=b.getAttribute('data-retry'); if(rt){ b.disabled=true; return API('POST','/telegram/retry/'+rt).then(function(r){ done(r.status==='sent'?'Posted to the channel.':'Still failing: '+(r.error||'unknown')); },oops); }
 var rep=b.getAttribute('data-rep'); if(rep){
  if(rep==='dismiss') return API('POST','/reports/'+b.getAttribute('data-id'),{action:'dismiss'}).then(function(){ done('Report dismissed.',['reports']); },oops);
  return K.dialog({title:'Hide the reported listing?',text:'The owner is told why. All open reports for it are closed.',ok:'Hide listing',fields:[{id:'reason',label:'Reason shown to the owner',value:b.getAttribute('data-reason')||''}]}).then(function(v){ return API('POST','/reports/'+b.getAttribute('data-id'),{action:'hide',reason:v.reason}).then(function(){ done('Listing hidden. The owner was told.',['reports','listings']); },oops); },function(){});
 }
 var vf=b.getAttribute('data-verify'); if(vf){ var on=b.getAttribute('data-on')==='true'; return API('POST','/users/'+vf+'/verify',{verified:on}).then(function(){ done(on?'Owner verified. They were told.':'Badge removed.',['users']); },oops); }
 var ud=b.getAttribute('data-udel'); if(ud){
  var un=b.getAttribute('data-name'), ln=+b.getAttribute('data-n')||0;
  return K.dialog({title:'Remove '+un+' completely?',text:'Their account is deleted for good: they cannot sign in again with it, '+(ln?'their '+ln+' listing'+(ln===1?'':'s')+' come'+(ln===1?'s':'')+' off Yenebet and the Telegram channel, ':'')+'and their verification photos are deleted. This cannot be undone. To stop someone for a while instead, use Suspend.',ok:'Remove for good',danger:true,
    fields:[{id:'reason',label:'Reason (for the activity log)',value:''},{id:'confirm',label:'Type DELETE to confirm',value:'',placeholder:'DELETE'}],check:function(v){ return v.confirm.trim()!=='DELETE'?'Type DELETE in capital letters to confirm.':''; }})
   .then(function(v){ return API('POST','/users/'+ud+'/delete',{confirm:'DELETE',reason:v.reason||undefined}).then(function(r){ done(un+' was removed'+(r.listings?' along with '+r.listings+' listing'+(r.listings===1?'':'s'):'')+'.',['users','listings']); },oops); },function(){});
 }
 var sp=b.getAttribute('data-suspend'); if(sp){
  var son=b.getAttribute('data-on')==='true', nm=b.getAttribute('data-name');
  return K.dialog(son?{title:'Suspend '+nm+'?',text:'They are signed out and cannot sign in, and their listings go offline. When the time ends, they can sign in again and their listings come back by themselves.',ok:'Suspend',danger:true,fields:[{id:'hours',label:'For how long',type:'select',value:'72',options:[['24','1 day'],['72','3 days'],['168','1 week'],['720','30 days'],['','Until I restore it']]},{id:'reason',label:'Reason (they see it on Telegram, and it goes in the activity log)',value:''}]}:{title:'Restore '+nm+'?',text:'They can sign in again, and listings hidden because of the suspension come back.',ok:'Restore'})
   .then(function(v){ return API('POST','/users/'+sp+'/suspend',{suspended:son,reason:(v&&v.reason)||undefined,hours:son&&v&&v.hours?+v.hours:null}).then(function(){ done(son?'Account suspended.':'Account restored.',['users','listings']); },oops); },function(){});
 }
 var ul=b.getAttribute('data-ulist'); if(ul){ ownerFilter={id:ul,name:b.getAttribute('data-name')}; filters.listings='all'; openTab('listings'); return render(); }
 var f;
 if((f=b.getAttribute('data-if'))){ filters.issues=f; return render(); }
 if((f=b.getAttribute('data-uf'))){ filters.users=f; return render(); }
 if((f=b.getAttribute('data-lf'))){ filters.listings=f; return render(); }
 if((f=b.getAttribute('data-rf'))){ filters.reports=f; return render(); }
});
var qt=0;
document.addEventListener('input',function(e){
 if(e.target.id==='adUserQ'){ q.users=e.target.value; window.__adFocus='u'; clearTimeout(qt); qt=setTimeout(render,350); }
 if(e.target.id==='adListQ'){ q.listings=e.target.value; window.__adFocus='l'; clearTimeout(qt); qt=setTimeout(render,250); }
});
/* only admins get here (the server also refuses everyone else) */
if(!STAFF){ K.paint(K.hdr('Admins only','Admin <span>console</span>','')+'<section class="card"><div class="empty"><b>This page is for Yenebet admins</b><br><button class="b" data-a="site">Back to the app</button></div></section>'); return; }
render();
})();
