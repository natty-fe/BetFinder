/* Admin console (v164): oversee and act on everything. Talks only to /v1/admin/* (admins only on the server). */
(function(){
var K=window.OK, P=K.P, esc=K.esc, I=K.ICN;
var API=function(method,path,body){ return P.YB_API.request(method,'/admin'+path,body); };
var tab=(P.YB_ADMIN_TAB)||'overview', cache={}, busy={}, filters={users:'all',listings:'all',reports:'open',issues:'all'}, q={users:'',listings:''}, ownerFilter=null;
var TABS=[['overview','Overview'],['issues','Issues'],['users','Users'],['listings','Listings'],['reports','Reports'],['payments','Payments'],['announce','Announce'],['policies','Policies'],['log','Activity log']];
var SEV={high:'Urgent',medium:'Soon',low:'Minor'};
var etb=function(n){ return 'ETB '+Math.round(Number(n)||0).toLocaleString('en-US'); };
var num=function(n){ return n==null?'0':Number(n).toLocaleString('en-US'); };
function when(ts){ if(!ts) return 'never'; var d=new Date(ts), m=Math.round((Date.now()-d)/6e4); if(m<1) return 'just now'; if(m<60) return m+' min ago'; var h=Math.round(m/60); if(h<24) return h+' h ago'; var dd=Math.round(h/24); if(dd<30) return dd+' days ago'; return d.toLocaleDateString('en-GB',{day:'numeric',month:'short',year:'numeric'}); }
function load(key,path,force){
 if(cache[key]&&!force) return Promise.resolve(cache[key]);
 if(busy[key]) return busy[key];
 busy[key]=API('GET',path).then(function(r){ cache[key]=r; busy[key]=null; return r; },function(e){ busy[key]=null; throw e; });
 return busy[key];
}
function refresh(){ cache={}; render(); }
function shell(inner){
 var openIssues=cache.issues?cache.issues.items.length:null, openReports=cache.overview?cache.overview.stats.openReports:null;
 var h=K.hdr('Yenebet control room','Admin <span>console</span>','<div class="acts"><button class="b" data-a="refresh">↻ Refresh</button><button class="b" data-a="site">Back to the app</button></div>');
 h+='<nav class="tabs ad-tabs" role="tablist">'+TABS.map(function(t){ var badge=t[0]==='issues'&&openIssues?openIssues:(t[0]==='reports'&&openReports?openReports:''); return '<button role="tab" data-t="'+t[0]+'" aria-pressed="'+(tab===t[0])+'">'+t[1]+(badge?'<i>'+badge+'</i>':'')+'</button>'; }).join('')+'</nav>';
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
   +tile('Contacts',num(s.leads7),'renters reaching owners, 7 days')+tile('Viewings',num(s.viewings),'booked and upcoming')+tile('Messages',num(s.messages7),'sent in 7 days')+tile('Rent paid',etb(s.rentPaid30),'in the app, 30 days'+(s.paymentsFailed30?' · '+s.paymentsFailed30+' failed':''))+'</section>';
  var svc=function(name,on,fix){ return '<div class="ad-svc"><span class="ad-dot '+(on?'ok':'bad')+'"></span><b>'+name+'</b><small>'+(on?'Working':esc(fix))+'</small></div>'; };
  var tw=hl.telegramWebhook;
  h+='<div class="grid2"><section class="card"><h2>System health</h2><div class="sub">What is switched on, and what still needs setting up.</div><div class="ad-svcs">'
   +svc('Database updates',hl.migrations,'Run "supabase db push" in yenebet-app')+svc('AI assistant',hl.ai,'Add the AI keys in Vercel')+svc('Rent payments (Chapa)',hl.payments,'Add the Chapa settings in Vercel')
   +svc('Telegram bot',hl.telegram&&(!tw||!tw.lastError||tw.lastErrorAt<Date.now()-864e5),hl.telegram?(tw&&tw.lastError?'Last error: '+tw.lastError:'Webhook not set'):'Add TELEGRAM_BOT_TOKEN in Vercel')
   +svc('Email',hl.email,'Add the Brevo settings in Vercel')+svc('Daily reminders',hl.dailyJob,'Add CRON_SECRET in Vercel')+svc('Google sign-in',hl.googleSignIn,'Enable Google sign-in in Vercel')+'</div></section>';
  h+='<section class="card"><div class="row"><h2>Needs attention</h2><span class="sp"></span><button class="b sm" data-t="issues">See all issues</button></div><div id="adTop"><div class="empty">Checking…</div></div></section></div>';
  h+='<div class="grid2"><section class="card"><h2>Newest people</h2>'+o.recentUsers.map(function(u){ return '<div class="item"><span class="ic">'+I.user+'</span><div class="tx"><b>'+esc(u.name)+'</b><small>'+esc(u.role)+' · joined '+when(u.created)+'</small></div></div>'; }).join('')+'</section>'
   +'<section class="card"><h2>Newest listings</h2>'+o.recentListings.map(function(l){ return '<div class="item"><span class="ic">'+I.house+'</span><div class="tx"><b>'+esc(l.title)+'</b><small>'+esc(l.owner)+' · '+when(l.created)+'</small></div>'+chip(l.live?'Live':'Not live',l.live?'active':'paused')+'<button class="b sm" data-open="'+l.id+'">Open</button></div>'; }).join('')+'</section></div>';
  shell(h);
  load('issues','/issues').then(function(r){ var top=document.getElementById('adTop'); if(!top) return; top.innerHTML=r.items.length?r.items.slice(0,5).map(issueRow).join(''):'<div class="empty"><b>Nothing needs you</b>No open problems right now.</div>'; var tb=document.querySelector('.ad-tabs [data-t=issues]'); if(tb&&r.items.length&&!tb.querySelector('i')) tb.insertAdjacentHTML('beforeend','<i>'+r.items.length+'</i>'); },function(){});
 },failed);
}
/* ---------- issues ---------- */
function issueRow(i){
 var A=(i.actions||[]).map(function(a){
  if(a==='open') return '<button class="b sm" data-open="'+i.listingId+'">Open</button>';
  if(a==='hide') return '<button class="b sm" data-lact="hide" data-id="'+i.listingId+'">Hide listing</button>';
  if(a==='delete') return '<button class="b sm d" data-lact="delete" data-id="'+i.listingId+'">Delete</button>';
  if(a==='dismiss') return '<button class="b sm" data-dismiss="'+i.listingId+'">Dismiss reports</button>';
  if(a==='retry_post') return '<button class="b sm" data-retry="'+i.listingId+'">Retry post</button>';
  if(a==='payments') return '<button class="b sm" data-t="payments">See payments</button>';
  if(a==='resolve_incident') return '<button class="b sm p" data-resolve="'+i.incidentId+'">Mark fixed</button>';
  return '';
 }).join('');
 return '<div class="item ad-issue sev-'+i.severity+'"><span class="ad-sev">'+SEV[i.severity]+'</span><div class="tx"><b>'+esc(i.title)+'</b><small>'+esc(i.detail||'')+(i.owner&&String(i.detail||'').indexOf(i.owner)<0?' · '+esc(i.owner):'')+'</small></div><div class="acts">'+A+'</div></div>';
}
function issues(){
 load('issues','/issues').then(function(r){
  var kinds={all:'All',incident:'Problems',report:'Reports',contact:'Contact details',payment:'Payments',telegram:'Telegram',price:'Prices',duplicate:'Duplicates',quality:'No photos',system:'System'};
  var present={}; r.items.forEach(function(i){ present[i.kind]=(present[i.kind]||0)+1; });
  var list=r.items.filter(function(i){ return filters.issues==='all'||i.kind===filters.issues; });
  var h='<section class="card"><div class="row"><div><h2>Issues</h2><div class="sub">Found automatically across listings, payments, Telegram and setup. Urgent first.</div></div></div>'
   +'<div class="tabs" style="margin-top:12px">'+Object.keys(kinds).filter(function(k){ return k==='all'||present[k]; }).map(function(k){ return '<button data-if="'+k+'" aria-pressed="'+(filters.issues===k)+'">'+kinds[k]+'<i>'+(k==='all'?r.items.length:present[k])+'</i></button>'; }).join('')+'</div>'
   +(list.length?list.map(issueRow).join(''):'<div class="empty"><b>All clear</b>Nothing here needs you.</div>')+'</section>';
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
      +(u.self||u.role==='admin'?'':'<button class="b sm '+(u.suspended?'p':'d')+'" data-suspend="'+u.id+'" data-on="'+(!u.suspended)+'" data-name="'+esc(u.name)+'">'+(u.suspended?'Restore':'Suspend')+'</button>');
     return '<div class="item"><span class="ic">'+esc((u.name||'?').charAt(0).toUpperCase())+'</span><div class="tx"><div class="row" style="gap:6px"><b style="display:inline">'+esc(u.name)+'</b>'+chip(u.role==='customer'?'renter':u.role,u.role==='admin'?'confirmed':'')+(u.verified?chip('Verified','active'):'')+(u.suspended?chip('Suspended','overdue'):'')+(u.self?chip('You',''):'')+'</div>'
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
     var A='<button class="b sm" data-open="'+l.id+'">Open</button>'+(l.deleted?'':(l.hidden?'<button class="b sm p" data-lact="restore" data-id="'+l.id+'">Restore</button>':'<button class="b sm" data-lact="hide" data-id="'+l.id+'">Hide</button>')+'<button class="b sm d" data-lact="delete" data-id="'+l.id+'">Delete</button>');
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
      +'<div class="acts"><button class="b sm" data-open="'+x.listingId+'">Open</button>'+(x.resolved?'':'<button class="b sm" data-rep="hide" data-id="'+x.id+'" data-reason="'+esc(x.reason)+'">Hide listing</button><button class="b sm" data-rep="dismiss" data-id="'+x.id+'">Dismiss</button>')+'</div></div>';
    }).join(''):'<div class="empty"><b>'+(filters.reports==='open'?'No open reports':'Nothing resolved yet')+'</b></div>')+'</section>';
  shell(h);
 },failed);
}
/* ---------- payments ---------- */
function payments(){
 load('payments','/payments').then(function(r){
  var t=r.totals, h='<section class="tiles ad-tiles" style="grid-template-columns:repeat(3,1fr)"><div class="tile"><span class="k">Paid</span><span class="v">'+etb(t.paid)+'</span><span class="n">last 300 payments</span></div><div class="tile"><span class="k">Waiting</span><span class="v">'+etb(t.pending)+'</span><span class="n">not confirmed by Chapa yet</span></div><div class="tile"><span class="k">Failed</span><span class="v">'+etb(t.failed)+'</span><span class="n">no money taken</span></div></section>';
  h+='<section class="card"><h2>Rent payments</h2><div class="sub">Every payment made through Yenebet (Chapa).</div>'+(r.items.length?r.items.map(function(p){
    return '<div class="item"><span class="ic">'+I.cash+'</span><div class="tx"><div class="row" style="gap:6px"><b style="display:inline">'+etb(p.amount)+'</b>'+chip(p.status,p.status==='paid'?'active':p.status==='failed'?'overdue':'due')+'</div><small>'+esc(p.renter)+' → '+esc(p.owner)+(p.listing?' · '+esc(p.listing):'')+' · '+K.plu(p.months,'month')+'</small><small>'+esc(p.ref)+' · '+when(p.paid||p.created)+'</small></div></div>';
   }).join(''):'<div class="empty"><b>No payments yet</b>Payments appear here once Chapa is set up and renters pay.</div>')+'</section>';
  shell(h);
 },failed);
}
/* ---------- announcements ---------- */
function announce(){
 shell('<section class="card" style="max-width:760px"><h2>Send an announcement</h2><div class="sub">Appears in Notifications for everyone you choose. Use it for important news only.</div>'
  +'<div class="fgrid"><label class="f">Who gets it<select id="adAud"><option value="all">Everyone</option><option value="owners">Owners</option><option value="renters">Renters and buyers</option></select></label>'
  +'<label class="f wide">Title<input type="text" id="adTitle" maxlength="80" placeholder="e.g. New: pay rent in the app"></label>'
  +'<label class="f wide">Message<textarea id="adBody" maxlength="500" placeholder="Keep it short and useful."></textarea></label>'
  +'<label class="f wide" style="flex-direction:row;align-items:center;gap:10px"><input type="checkbox" id="adTg" style="width:20px;min-height:20px">Also send on Telegram to people who connected it (up to 150 per send)</label></div>'
  +'<div class="acts" style="margin-top:14px"><button class="b p" data-a="send">Send announcement</button></div></section>');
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
/* ---------- activity log ---------- */
function log(){
 load('log','/log').then(function(r){
  var words={edit_policy:'edited a policy',reset_policy:'reset a policy',resolve_incident:'marked a problem fixed',hide_listing:'hid a listing',restore_listing:'restored a listing',delete_listing:'deleted a listing',verify_owner:'verified an owner',unverify_owner:'removed a verified badge',suspend_user:'suspended an account',restore_user:'restored an account',report_dismiss:'dismissed a report',report_hide_listing:'hid a reported listing',broadcast:'sent an announcement',retry_telegram_post:'retried a Telegram post'};
  shell('<section class="card"><h2>Activity log</h2><div class="sub">Everything admins changed, newest first.</div>'+(r.needsMigration?'<div class="empty"><b>Not recording yet</b>Run "supabase db push" in yenebet-app to start the log.</div>':r.items.length?r.items.map(function(a){
    var d=a.details||{}, extra=[d.title,d.reason,d.recipients!=null?d.recipients+' people':''].filter(Boolean).join(' · ');
    return '<div class="item"><span class="ic">'+I.doc+'</span><div class="tx"><b>'+esc(a.admin)+' '+esc(words[a.action]||a.action)+'</b><small>'+esc(a.targetType)+(a.targetId?' '+esc(a.targetId):'')+(extra?' · '+esc(extra):'')+' · '+when(a.created)+'</small></div></div>';
   }).join(''):'<div class="empty"><b>Nothing yet</b>Admin actions appear here.</div>')+'</section>');
 },failed);
}
function render(){ loading(); ({overview:overview,issues:issues,users:users,listings:listings,reports:reports,payments:payments,announce:announce,policies:policies,log:log})[tab](); }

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
 var b=e.target.closest&&e.target.closest('button'); if(!b) return;
 var t=b.getAttribute('data-t'); if(t){ tab=t; window.scrollTo(0,0); return render(); }
 var a=b.getAttribute('data-a');
 if(a==='refresh') return refresh();
 if(a==='site') return K.go(P.ybIsOwner()?'odash':'home');
 if(a==='clearowner'){ ownerFilter=null; return render(); }
 if(a==='send'){
  var aud=document.getElementById('adAud').value, title=document.getElementById('adTitle').value.trim(), body=document.getElementById('adBody').value.trim(), tg=document.getElementById('adTg').checked;
  if(title.length<3||body.length<5){ K.toast('Write a title and a message first.'); return; }
  var who={all:'everyone',owners:'all owners',renters:'all renters and buyers'}[aud];
  return K.confirm('Send to '+who+'?','“'+title+'” will appear in their notifications'+(tg?' and on Telegram':'')+'. This cannot be undone.','Send now').then(function(ok){ if(!ok) return;
   API('POST','/broadcast',{title:title,body:body,audience:aud,telegram:tg}).then(function(r){ K.toast('Sent to '+r.recipients+' people'+(tg?' ('+r.telegram+' on Telegram)':'')); delete cache.log; document.getElementById('adTitle').value=''; document.getElementById('adBody').value=''; },oops); });
 }
 var rs=b.getAttribute('data-resolve'); if(rs){ b.disabled=true; return API('POST','/incidents/'+rs+'/resolve').then(function(){ done('Marked fixed. If it happens again you will be told.'); },oops); }
 var pv=b.getAttribute('data-polview'); if(pv){ try{ P.ybPolicy(pv); }catch(x){} return; }
 var ps=b.getAttribute('data-polsave'), pr=b.getAttribute('data-polreset');
 if(ps||pr){ var card=document.querySelector('[data-polcard="'+(ps||pr)+'"]'), en=card.querySelector('[data-polen]').value, am=card.querySelector('[data-polam]').value;
  var go2=function(){ b.disabled=true; return API('PUT','/policies/'+(ps||pr),pr?{en:'',am:'',reset:true}:{en:en,am:am}).then(function(){ done(pr?'Back to the built in text.':'Saved. The website and the bot use it now.',['policies']); },function(e){ b.disabled=false; oops(e); }); };
  if(pr) return K.confirm('Go back to the built in text?','Your edits to '+POL[pr]+' are replaced.','Go back').then(function(ok){ if(ok) go2(); });
  return go2(); }
 var open=b.getAttribute('data-open'); if(open){ try{ P.YB_OPEN=+open; }catch(x){} return K.go('listing/'+open); }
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
 var sp=b.getAttribute('data-suspend'); if(sp){
  var son=b.getAttribute('data-on')==='true', nm=b.getAttribute('data-name');
  return K.dialog(son?{title:'Suspend '+nm+'?',text:'They are signed out and cannot sign in, and their listings go offline. You can restore them later.',ok:'Suspend',danger:true,fields:[{id:'reason',label:'Reason (for the activity log)',value:''}]}:{title:'Restore '+nm+'?',text:'They can sign in again, and listings hidden because of the suspension come back.',ok:'Restore'})
   .then(function(v){ return API('POST','/users/'+sp+'/suspend',{suspended:son,reason:(v&&v.reason)||undefined}).then(function(){ done(son?'Account suspended.':'Account restored.',['users','listings']); },oops); },function(){});
 }
 var ul=b.getAttribute('data-ulist'); if(ul){ ownerFilter={id:ul,name:b.getAttribute('data-name')}; filters.listings='all'; tab='listings'; return render(); }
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
if(!(K.user()||{}).isAdmin){ K.paint(K.hdr('Admins only','Admin <span>console</span>','')+'<section class="card"><div class="empty"><b>This page is for Yenebet admins</b><br><button class="b" data-a="site">Back to the app</button></div></section>'); return; }
render();
})();
