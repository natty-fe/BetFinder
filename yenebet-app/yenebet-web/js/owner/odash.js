/* Owner dashboard (v155) */
(function(){
var K=window.OK, Y=K.Y, P=K.P, esc=K.esc, I=K.ICN;
var HIDE='yb_ostart_hide', tg=null;
function item(ic,t,s,a){ return '<div class="item"><span class="ic">'+ic+'</span><div class="tx"><b>'+t+'</b><small>'+s+'</small></div><div class="acts">'+a+'</div></div>'; }
function tile(k,v,n){ return '<div class="tile"><span class="k">'+k+'</span><span class="v">'+v+'</span><span class="n">'+n+'</span></div>'; }
function hidden(){ try{ return localStorage.getItem(HIDE)==='1'; }catch(e){ return false; } }

/* new owners: a short checklist instead of four tiles that all say 0 */
function start(D){
 var L=D.listings, live=K.live();
 var steps=[
  ['List your first property',L.length>0,'onew'],
  ['Add at least 4 photos to a listing',L.some(function(l){ return (l.photos||0)>=4; }),'olist'],
  ['Add a profile photo so renters recognise you',!!P.YB_PHOTO,'oprof']
 ];
 if(live) steps.push(['Connect Telegram to get alerts on your phone',tg===true,'oprof']);
 var left=steps.filter(function(s){ return !s[1]; }).length;
 if(!left||(L.length&&hidden())) return '';
 return '<section class="card" id="oStart"><div class="row"><h2>Get started</h2><span class="sp"></span><span class="chip">'+(steps.length-left)+' / '+steps.length+'</span>'+(L.length?'<button class="b sm" data-a="hidestart">Hide</button>':'')+'</div>'
  +'<div class="sub">A few steps that get your first renters and buyers to call.</div><ul class="ochk">'
  +steps.map(function(s){ return '<li class="'+(s[1]?'ok':'')+'">'+esc(s[0])+(s[1]?'':'<button class="b sm'+(s[2]==='onew'?' p':'')+'" data-go="'+s[2]+'">Go</button>')+'</li>'; }).join('')+'</ul></section>';
}
/* what homes ask on Yenebet right now, per area (public listings only) */
var mkMode='rent';
function market(){
 var rows=[]; try{ rows=(P.HOMES||[]).filter(function(h){ return h&&h.mode===mkMode&&+h.price>0; }); }catch(e){}
 var by={}; rows.forEach(function(h){ var a=h.sub||h.area||h.region; if(!a) return; (by[a]=by[a]||[]).push(+h.price); });
 var areas=Object.keys(by).map(function(a){ var p=by[a].sort(function(x,y){ return x-y; }), m=p.length%2?p[(p.length-1)/2]:(p[p.length/2-1]+p[p.length/2])/2; return {a:a,n:p.length,m:m,lo:p[0]}; })
  .sort(function(x,y){ return y.n-x.n||x.a.localeCompare(y.a); }).slice(0,8);
 if(!areas.length) return '';
 return '<section class="card" id="oMarket"><div class="row"><div><h2>What homes '+(mkMode==='rent'?'rent':'sell')+' for on Yenebet</h2><div class="sub">Typical asking prices by area, from public listings. Use them to price your home.</div></div><span class="sp"></span>'
  +'<div class="seg" role="group" aria-label="Rent or sale"><button type="button" data-mk="rent" aria-pressed="'+(mkMode==='rent')+'">Rent</button><button type="button" data-mk="sale" aria-pressed="'+(mkMode==='sale')+'">Sale</button></div></div>'
  +'<div class="omkt">'+areas.map(function(x,i){ return '<div class="omk" style="--i:'+i+'"><span class="muted">'+esc(x.a)+'</span><b>'+K.etb(Math.round(x.m))+(mkMode==='rent'?'<small> / month</small>':'')+'</b><small class="muted">'+K.plu(x.n,'listing')+' · from '+K.etb(x.lo)+'</small></div>'; }).join('')+'</div></section>';
}
/* a new owner gets a welcoming start: a photo banner, four clear steps and the local prices */
function fresh(first,D){
 var live=K.live(), L=D.listings;
 var steps=[
  {i:I.house,t:'List your first property',p:'Five short steps. Your progress is saved as you go.',done:L.length>0,go:'onew',b:'List a property',main:1},
  {i:I.photo,t:'Add 4 or more photos',p:'Homes with more photos get far more views and calls.',done:L.some(function(l){ return (l.photos||0)>=4; }),go:L.length?'olist':'onew',b:'Add photos'},
  {i:I.user,t:'Add a profile photo',p:'Renters reply faster when they can see who they are talking to.',done:!!P.YB_PHOTO,go:'oprof',b:'Add photo'}
 ];
 if(live) steps.push({i:I.bell,t:'Connect Telegram',p:'Get new contacts and rent reminders straight on your phone.',done:tg===true,go:'oprof',b:'Connect'});
 var done=steps.filter(function(s){ return s.done; }).length;
 return '<section class="ohero"><div class="ohero-tx"><div class="eb">Welcome, '+esc(first)+'</div><h2>Let’s get your first home in front of renters.</h2><p>It takes about five minutes. No broker and no fee: renters and buyers contact you directly.</p>'
  +'<div class="acts"><button class="b p" data-go="onew">+ List a property</button>'+(P.HOMES&&P.HOMES.length?'<button class="b ghost" data-a="tomarket">What do homes rent for?</button>':'')+'</div></div></section>'
  +'<section class="card" id="oStart"><div class="row"><h2>Your first steps</h2><span class="sp"></span><span class="chip">'+done+' / '+steps.length+' done</span></div>'
  +'<div class="osteps4">'+steps.map(function(s,i){ return '<div class="ostepc'+(s.done?' done':'')+'" style="--i:'+i+'"><span class="ic">'+(s.done?'✓':s.i)+'</span><b>'+esc(s.t)+'</b><small>'+esc(s.p)+'</small>'+(s.done?'<span class="chip active">Done</span>':'<button class="b sm'+(s.main?' p':'')+'" data-go="'+s.go+'">'+esc(s.b)+'</button>')+'</div>'; }).join('')+'</div></section>'
  +market();
}
function render(){
 var D=Y.get(), L=D.listings, u=K.user(), live=K.live();
 var first=String(u.fullName||u.name||'').trim().split(' ')[0]||'owner';
 if(!L.length){ K.paint(K.hdr('Your owner workspace','Your <span>dashboard</span>','')+fresh(first,D)); return; }
 var h=K.hdr('Welcome back, '+esc(first),'Your <span>dashboard</span>','<button class="b p" data-go="onew">+ List a property</button>');
 h+=start(D);
 var act=L.filter(function(l){ return l.status==='active'; }).length;
 var pend=D.leads.filter(function(x){ return x.status==='new'; });
 var ten=Y.activeTenants(), income=0, late=0;
 ten.forEach(function(t){ income+=+t.rent||0; if(Y.rentState(t).state==='overdue') late++; });
 var v7=0,vp=0,views=0; L.forEach(function(l){ v7+=+l.views7||0; vp+=+l.viewsPrev7||0; views+=+l.views||0; });
 h+='<section class="tiles">'
  +tile('Active listings',act,'of '+L.length+' total')
  +(live?tile('Views, last 7 days',v7.toLocaleString('en-US')+K.trend(v7,vp),views.toLocaleString('en-US')+' in total'):tile('Total views',views.toLocaleString('en-US'),'across all listings'))
  +tile('New contacts',pend.length,pend.length?'waiting for your reply':'none new')
  +tile('Monthly rent',K.etb(income),K.plu(ten.length,'active tenant')+(late?' · '+late+' overdue':''))
  +'</section>';
 /* what needs the owner today */
 var A='';
 pend.forEach(function(x){ A+=item(I.user,esc(x.name)+' contacted you about '+esc(K.T(Y.listing(x.lid))),Y.fd(x.created||x.when)+(x.note?' · “'+esc(x.note.slice(0,90))+'”':''),
  '<button class="b sm p" data-a="msg" data-id="'+x.id+'">Reply</button>'+(x.phone?'<button class="b sm" data-a="call" data-id="'+x.id+'">Call</button>':'')+'<button class="b sm" data-a="seen" data-id="'+x.id+'">Mark as seen</button>'); });
 ten.forEach(function(t){ var l=Y.listing(t.lid), r=Y.rentState(t);
  if(r.state!=='ok') A+=item(I.cash,r.days<0?'Rent is '+K.plu(-r.days,'day')+' overdue':(r.days===0?'Rent is due today':'Rent due in '+K.plu(r.days,'day')),esc(t.name)+' · '+esc(K.T(l))+' · '+K.etb(t.rent),
   '<button class="b sm p" data-a="pay" data-id="'+t.id+'">Record payment</button>'+(K.phone(t.phone)?'<button class="b sm" data-a="remind" data-id="'+t.id+'">Remind by SMS</button>':''));
  var ce=Y.daysTo(t.end);
  if(t.end&&ce<=60&&ce>=0) A+=item(I.doc,esc(t.name)+'’s contract ends in '+K.plu(ce,'day'),Y.fd(t.end,1)+' · '+esc(K.T(l)),'<button class="b sm" data-a="tenants">Renew or end</button>');
 });
 L.filter(function(l){ return l.status==='draft'; }).forEach(function(l){ A+=item(I.doc,'Finish your draft',esc(l.title||'Untitled listing'),'<button class="b sm" data-a="edit" data-id="'+l.id+'">Continue</button>'); });
 L.filter(function(l){ return l.status==='paused'; }).forEach(function(l){ A+=item(I.pause,'Listing is paused',esc(l.title)+' is hidden from renters and buyers','<button class="b sm" data-a="resume" data-id="'+l.id+'">Resume</button>'); });
 L.filter(function(l){ return l.status==='active'&&(l.photos||0)<4; }).forEach(function(l){ A+=item(I.photo,'Add more photos',esc(l.title)+' has '+K.plu(l.photos||0,'photo')+'. Listings with 4 or more get more views.','<button class="b sm" data-a="edit" data-id="'+l.id+'" data-step="2">Add photos</button>'); });
 h+='<div class="grid2"><section class="card" id="oAttention"><h2>Needs your attention</h2>'+(A?'<div style="margin-top:6px">'+A+'</div>':'<div class="empty"><b>You’re all caught up</b>No contacts, payments or contracts need you right now.</div>')+'</section>';
 /* performance */
 var key=live?'views7':'views', mx=1; L.forEach(function(l){ if((+l[key]||0)>mx) mx=+l[key]; });
 var perf=L.filter(function(l){ return l.status!=='draft'; }).sort(function(a,b){ return (+b[key]||0)-(+a[key]||0); }).slice(0,6).map(function(l){
  var v=+l[key]||0;
  return '<div style="margin-top:14px"><div class="row" style="gap:8px;flex-wrap:nowrap"><b style="font-size:13.5px;flex:1;min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap">'+esc(l.title)+'</b><span class="muted" style="font-size:12.5px;font-weight:700;white-space:nowrap">'+K.plu(v,'view')+(live?K.trend(l.views7,l.viewsPrev7):'')+'</span></div><div class="bar" style="margin-top:6px"><i style="width:'+Math.max(3,Math.round(v/mx*100))+'%"></i></div><div class="muted" style="font-size:12px;margin-top:4px">'+K.plu(+l.saves||0,'save')+' · '+K.plu(+l.inq||0,'inquiry').replace('inquirys','inquiries')+'</div></div>';
 }).join('');
 h+='<section class="card"><h2>Listing performance</h2><div class="sub">'+(live?'Views in the last 7 days, compared with the week before':'Views, saves and inquiries so far')+'</div>'+(perf||'<div class="empty">Publish a listing to see how it performs.</div>')+'</section></div>';
 /* upcoming viewings */
 var V=D.leads.filter(function(x){ return x.status==='viewing'&&Y.daysTo(x.when)>=0; }).sort(function(a,b){ return a.when-b.when; });
 h+='<section class="card"><div class="row"><h2>Upcoming viewings</h2><span class="sp"></span><button class="b sm" data-a="leads">See all contacts</button></div>'
  +(V.length?V.slice(0,5).map(function(x){ return item(I.cal,esc(x.name)+' · '+Y.fd(x.when)+' at '+esc(x.time),esc(K.T(Y.listing(x.lid)))+(x.phone?' · '+esc(x.phone):''),(x.phone?'<button class="b sm p" data-a="call" data-id="'+x.id+'">Call</button>':'')+'<button class="b sm" data-a="msg" data-id="'+x.id+'">Message</button>'); }).join('')
   :'<div class="empty"><b>No viewings booked</b>When a renter or buyer books a viewing, it shows up here. No approval is needed.</div>')+'</section>';
 K.paint(h);
}
document.addEventListener('click',function(e){
 var b=e.target.closest('button'); if(!b) return;
 var mk=b.getAttribute('data-mk'); if(mk){ mkMode=mk; return render(); }
 if(b.getAttribute('data-a')==='tomarket'){ var m=K.$('#oMarket'); if(m) m.scrollIntoView({behavior:'smooth',block:'start'}); return; }
 var g=b.getAttribute('data-go'); if(g){ if(g==='onew') Y.editId=null; return K.go(g); }
 var a=b.getAttribute('data-a'), id=+b.getAttribute('data-id'), D=Y.get(); if(!a) return;
 var x=Y.lead(id), t=D.tenants.filter(function(z){ return z.id===id; })[0];
 if(a==='hidestart'){ try{ localStorage.setItem(HIDE,'1'); }catch(er){} return render(); }
 if(a==='msg'&&x){ if(x.status==='new') Y.leadStatus(id,'seen'); return K.message(x); }
 if(a==='call'&&x) return K.call(x.phone,x.name);
 if(a==='seen'&&x){ Y.leadStatus(id,'seen'); K.toast('Moved to “In touch”'); }
 if(a==='pay'&&t) return K.payDialog(t).then(render);
 if(a==='remind'&&t){ var l=Y.listing(t.lid); if(K.sms(t.phone,'Hello '+t.name+', a friendly reminder that the rent of '+K.etb(t.rent)+' for '+K.T(l)+' is due on '+new Date(t.due).toLocaleDateString('en-GB')+'. Thank you.')){ t.remind=Date.now(); Y.save(); } return; }
 if(a==='tenants'){ Y.tab.leads='tenants'; return K.go('oleads'); }
 if(a==='leads'){ Y.tab.leads='leads'; return K.go('oleads'); }
 if(a==='edit'){ Y.editId=id; Y.editStep=+b.getAttribute('data-step')||0; return K.go('onew'); }
 if(a==='resume'){ Y.upd(id,{status:'active'}); K.toast('Listing is live again'); }
 render();
});
Y.localReminders();
render();
Y.refreshLive().then(function(ch){ if(ch) render(); });
if(K.live()&&P.YB_API.telegramStatus) P.YB_API.telegramStatus().then(function(s){ tg=!!(s&&s.connected); render(); },function(){});
})();
