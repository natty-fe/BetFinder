/* Owner notifications (v155): only the list. Each one opens what it is about.
   Alert settings live in Profile, the reminder schedule in Contacts & tenants. */
(function(){
var K=window.OK, Y=K.Y, P=K.P, esc=K.esc, I=K.ICN, N=P.ybOwnerNotes, only='all', loading=true;
var ICO={lead:I.cal,property_viewing:I.cal,viewing_reminder:I.cal,rent:I.cash,rent_due:I.cash,rent_overdue:I.cash,rent_paid:I.cash,contract:I.doc,contract_end:I.doc,msg:I.msg,chat_message:I.msg,listing:I.house};
function ago(ts){ var m=Math.round((Date.now()-ts)/6e4); if(m<1) return 'Just now'; if(m<60) return m+' min ago'; var h=Math.round(m/60); if(h<24) return h+' h ago'; var d=Math.round(h/24); return d===1?'Yesterday':d+' days ago'; }
function render(){
 var all=N.items(), un=all.filter(function(n){ return !n.read; }).length, list=only==='unread'?all.filter(function(n){ return !n.read; }):all;
 var h=K.hdr('Rent, payments, contracts, viewings and messages','Your <span>notifications</span>','<div class="acts"><button class="b" data-a="prefs">Alert settings</button><button class="b" data-a="all"'+(un?'':' disabled style="opacity:.5"')+'>Mark all as read</button></div>');
 h+='<div class="tabs"><button data-f="all" aria-pressed="'+(only==='all')+'">All<i>'+all.length+'</i></button><button data-f="unread" aria-pressed="'+(only==='unread')+'">Unread<i>'+un+'</i></button></div>';
 h+='<section class="card">'+(list.length?list.map(function(n,i){
  return '<button type="button" class="nrow'+(n.read?'':' unread')+'" data-i="'+all.indexOf(n)+'"><span class="ic">'+(ICO[n.type]||I.bell)+'</span><span class="tx"><b style="font-weight:'+(n.read?600:800)+'">'+esc(n.title)+'</b>'+(n.body?'<small>'+esc(n.body)+'</small>':'')+'<small>'+ago(n.ts)+'</small></span>'+(n.read?'':'<span class="dot" aria-label="Unread"></span>')+'</button>';
 }).join(''):(loading&&N.live()?'<div class="empty">Loading…</div>':'<div class="empty"><b>'+(only==='unread'?'No unread notifications':'No notifications yet')+'</b>Rent reminders, payments, contract endings, viewings and messages show up here.</div>'))+'</section>';
 K.paint(h);
}
document.addEventListener('click',function(e){
 var f=e.target.closest('[data-f]'); if(f){ only=f.getAttribute('data-f'); return render(); }
 var r=e.target.closest('[data-i]'); if(r){ return N.open(N.items()[+r.getAttribute('data-i')]); }
 var b=e.target.closest('button'); if(!b) return; var a=b.getAttribute('data-a');
 if(a==='prefs'){ Y.tab.prof='alerts'; return K.go('oprof'); }
 if(a==='all') N.markAll().then(render,function(er){ K.toast(er.message||'Could not update notifications'); });
});
Y.localReminders();
render();
N.load().then(function(){ loading=false; render(); },function(){ loading=false; render(); K.toast('Notifications could not be loaded. Check your connection.'); });
setInterval(function(){ N.load().then(render,function(){}); },30000);
})();
