/* Contacts & tenants (v155) */
(function(){
var K=window.OK, Y=K.Y, P=K.P, esc=K.esc, I=K.ICN, PS=P.ybSched;
var tab=Y.tab.leads||'leads'; Y.tab.leads=null;
var addFor=Y.addTenantFor||null; Y.addTenantFor=null; var addOpen=!!addFor; if(addFor) tab='tenants';
var LAB={new:['New','pending'],seen:['In touch','seen'],viewing:['Viewing booked','confirmed'],done:['Done','done']};
var openPays={};

function leadRow(x){
 var l=Y.listing(x.lid), lab=LAB[x.status]||LAB.done, A='<button class="b sm p" data-a="msg" data-id="'+x.id+'">Message</button>'+(x.phone?'<button class="b sm" data-a="call" data-id="'+x.id+'">Call</button>':'');
 if(x.status==='new') A+='<button class="b sm" data-a="seen" data-id="'+x.id+'">Mark as seen</button>';
 if(x.status==='seen'||x.status==='viewing') A+='<button class="b sm" data-a="done" data-id="'+x.id+'">Mark as done</button>';
 if(x.status==='done') A+='<button class="b sm" data-a="reopen" data-id="'+x.id+'">Reopen</button>';
 var when=x.status==='viewing'?'Viewing '+Y.fd(x.when)+' at '+esc(x.time):'Contacted you '+Y.fd(x.created||x.when);
 return '<div class="item"><span class="ic">'+I.user+'</span><div class="tx"><div class="row" style="gap:8px"><b style="display:inline">'+esc(x.name)+'</b><span class="chip '+lab[1]+'">'+lab[0]+'</span></div><small>'+when+' · '+esc(K.T(l))+'</small>'+(x.phone||x.note?'<small>'+esc(x.phone||'')+(x.note?(x.phone?' · ':'')+'“'+esc(x.note.slice(0,140))+'”':'')+'</small>':'')+'</div><div class="acts">'+A+'</div></div>';
}
function leads(D){
 var by=function(s){ return D.leads.filter(function(x){ return x.status===s; }).sort(function(a,b){ return s==='viewing'?a.when-b.when:(b.created||b.when)-(a.created||a.when); }); };
 var G=[['new','New contacts'],['viewing','Viewings booked'],['seen','In touch'],['done','Past contacts']].map(function(g){ var a=by(g[0]); return a.length?'<section class="card"><h2>'+g[1]+'</h2>'+a.map(leadRow).join('')+'</section>':''; }).join('');
 return G||'<section class="card"><div class="empty"><b>No contacts yet</b>When a renter or buyer messages you or books a viewing, they appear here automatically. You do not need to accept anyone.</div></section>';
}
function nextAlert(kind,ts,left){
 if(!PS) return null; var a=PS.list(kind,'o').filter(function(d){ return d<left; }); if(!a.length) return null;
 var t=new Date(ts); t.setDate(t.getDate()-a[0]); return {d:a[0],ts:t.getTime()};
}
function tenantCard(t,D){
 var l=Y.listing(t.lid), r=Y.rentState(t), ce=t.end?Y.daysTo(t.end):null, tot=Math.max(1,Math.round(((t.end||0)-(t.since||Y.day(0)))/864e5)), pc=ce==null?0:Math.min(100,Math.max(0,Math.round((tot-ce)/tot*100)));
 var lab=r.days<0?'Overdue by '+K.plu(-r.days,'day'):r.days===0?'Due today':'Next rent '+Y.fd(t.due);
 var na=D.prefs.rent&&r.days>=0?nextAlert('pay',t.due,r.days):null;
 var pays=(t.payments||[]).slice().reverse(), shown=openPays[t.id]?pays:pays.slice(0,2);
 var menu=['<button role="menuitem" data-a="editt" data-id="'+t.id+'">Edit tenant details</button>','<button role="menuitem" class="d" data-a="end" data-id="'+t.id+'">End tenancy</button>'];
 return '<section class="card"><div class="row" style="align-items:flex-start"><span class="ic">'+I.user+'</span><div class="tx"><b style="font-size:16px">'+esc(t.name)+'</b><small>'+esc(K.T(l))+(t.phone&&t.phone!=='–'?' · '+esc(t.phone):'')+'</small></div><span class="chip '+r.state+'">'+lab+'</span></div>'
  +'<div style="display:grid;grid-template-columns:1fr 1fr;gap:18px;margin-top:16px"><div><div class="lbl">Monthly rent</div><b style="font-size:20px">'+K.etb(t.rent)+'</b></div><div><div class="lbl">Contract ends</div><b style="font-size:20px">'+(t.end?Y.fd(t.end,1):'–')+'</b></div></div>'
  +(t.end?'<div class="bar" style="margin-top:14px"><i style="width:'+pc+'%;'+(ce<=60?'background:var(--warn)':'')+'"></i></div><div class="sub">'+(ce<0?'Contract ended '+K.plu(-ce,'day')+' ago':K.plu(ce,'day')+' left on the contract')+(t.remind?' · last SMS reminder '+Y.fd(t.remind):'')+'</div>':'')
  +(na?'<div class="sub">Next reminder to you: '+esc(PS.label('pay',na.d).toLowerCase())+' · '+Y.fd(na.ts)+'</div>':'')
  +(K.phone(t.phone)?'':'<div class="sub" style="color:var(--warn)">Add '+esc(t.name)+'’s phone number so they can pay rent in Yenebet and get SMS reminders.</div>')
  +(pays.length?'<div style="margin-top:14px"><div class="lbl">Payments</div>'+shown.map(function(p,i){ return '<div class="pay"><span>'+Y.fd(p.ts)+' · '+K.plu(p.months,'month')+(p.via==='chapa'?' · paid in Yenebet':'')+'</span><span><b style="color:var(--tx)">'+K.etb(p.amount)+'</b> <button class="lnk" data-a="receipt" data-id="'+t.id+'" data-p="'+(pays.length-1-i)+'">Receipt</button></span></div>'; }).join('')
   +(pays.length>2?'<button class="lnk" data-a="allpays" data-id="'+t.id+'">'+(openPays[t.id]?'Show less':'Show all '+pays.length+' payments')+'</button>':'')+'</div>':'')
  +'<div class="acts" style="margin-top:14px"><button class="b sm p" data-a="pay" data-id="'+t.id+'">Record payment</button>'+(K.phone(t.phone)?'<button class="b sm" data-a="remind" data-id="'+t.id+'">Remind by SMS</button>':'')+'<button class="b sm" data-a="renew" data-id="'+t.id+'">Renew contract</button>'+K.more(menu)+'</div></section>';
}
function addForm(D){
 var free=D.listings.filter(function(l){ return l.mode==='rent'&&l.status!=='draft'&&!Y.activeTenants().some(function(t){ return t.lid===l.id; }); });
 if(!free.length) return '<section class="card"><div class="empty">Every rental listing already has a tenant. Publish a rental listing first.</div></section>';
 var sel=addFor&&free.some(function(l){ return l.id===addFor; })?addFor:free[0].id, L=Y.listing(sel);
 return '<section class="card"><h2>Record a tenant</h2><div class="fgrid"><label class="f wide">Property<select id="t-l">'+free.map(function(l){ return '<option value="'+l.id+'"'+(l.id===sel?' selected':'')+'>'+esc(l.title)+'</option>'; }).join('')+'</select></label>'
  +'<label class="f" id="l-tn">Tenant’s name *<input type="text" id="t-n"></label><label class="f" id="l-tp">Phone<input type="tel" id="t-p" inputmode="tel" placeholder="0911 234 567"><small class="hint">They can pay rent in Yenebet with this number.</small></label>'
  +'<label class="f">Monthly rent (ETB) *<input type="number" id="t-r" min="1" inputmode="numeric" value="'+(L&&L.price||'')+'"></label><label class="f">First rent due *<input type="date" id="t-d"></label><label class="f">Contract ends *<input type="date" id="t-e"></label></div>'
  +'<div class="em" id="t-err" style="margin-top:8px"></div><div class="acts" style="margin-top:14px"><button class="b p" data-a="savet">Save tenant</button><button class="b" data-a="addt">Cancel</button></div></section>';
}
/* reminder schedule: saved as soon as it changes */
function schedule(D){
 if(!PS) return '';
 var SD=PS.read('o');
 function grp(kind,title,on){ return '<div class="lbl" style="margin-top:14px">'+title+'</div>'+(on?'':'<div class="sub">Turned off in Profile › Alerts.</div>')+SD[kind].map(function(x){ var bi=PS.DEF[kind].indexOf(x.d)>-1, lb=PS.label(kind,x.d);
   return '<label class="tog"><div class="tx" style="min-width:0"><b style="font-size:14px">'+esc(lb)+'</b></div>'+(bi?'':'<button type="button" class="b sm" data-sa="rm" data-k="'+kind+':'+x.d+'">Remove</button>')+'<span class="sw"><input type="checkbox" data-sd="'+kind+':'+x.d+'"'+(x.on?' checked':'')+(on?'':' disabled')+' aria-label="'+esc(lb)+'"><i></i></span></label>'; }).join('')
  +'<div class="row" style="margin-top:8px"><input type="number" min="1" max="'+PS.MAX[kind]+'" value="'+(kind==='pay'?5:45)+'" data-add="'+kind+'" style="max-width:110px" aria-label="Days"'+(on?'':' disabled')+'><span class="muted">days before</span><button type="button" class="b sm" data-sa="add" data-k="'+kind+'"'+(on?'':' disabled')+'>Add</button></div>'; }
 return '<details class="card" id="sched"><summary style="cursor:pointer;font-weight:800;font-size:16px">Reminder settings</summary><div class="sub">When you are reminded before rent is due and before a contract ends.'+(K.live()?' Reminders arrive in Notifications every morning, and on Telegram if connected.':'')+'</div>'
  +grp('pay','Rent due',D.prefs.rent)+grp('con','Contract ends',D.prefs.contract)+'<div class="row" style="margin-top:12px"><button type="button" class="b sm" data-sa="reset">Reset to default</button></div></details>';
}
function tenants(D){
 var h='<div class="row"><span class="sub" style="margin:0">Track rent and contract dates. Rent becomes due again by itself each month.</span><span class="sp"></span><button class="b p sm" data-a="addt">'+(addOpen?'Close':'+ Record a tenant')+'</button></div>';
 if(addOpen) h+=addForm(D);
 var T=D.tenants.slice().sort(function(a,b){ return (a.due||0)-(b.due||0); });
 h+=T.length?T.map(function(t){ return tenantCard(t,D); }).join(''):'<section class="card"><div class="empty"><b>No tenants recorded</b>Record a tenant to track rent and contract dates. Tenants with a Yenebet account can then pay rent in the app.</div></section>';
 return h+schedule(D);
}
function render(){
 var D=Y.get(), pend=D.leads.filter(function(x){ return x.status==='new'; }).length;
 var h=K.hdr('People who contact you, and the people living in your homes','Contacts &amp; <span>tenants</span>');
 h+='<div class="tabs" id="oTabs"><button data-t="leads" aria-pressed="'+(tab==='leads')+'">Contacts<i>'+(pend?pend+' new':D.leads.length)+'</i></button><button data-t="tenants" aria-pressed="'+(tab==='tenants')+'">Tenants &amp; rent<i>'+D.tenants.length+'</i></button></div>';
 var open=K.$('#sched')&&K.$('#sched').open;
 K.paint(h+(tab==='leads'?leads(D):tenants(D)));
 if(open&&K.$('#sched')) K.$('#sched').open=true;
 var dd=K.$('#t-d'), de=K.$('#t-e');
 if(dd&&!dd.value) dd.value=iso(Y.addMonths(Y.day(0),1)); if(de&&!de.value) de.value=iso(Y.addMonths(Y.day(0),12));
 try{ P.ybEC.attach(dd); P.ybEC.attach(de); }catch(e){}
}
function iso(ts){ var d=new Date(ts); return d.getFullYear()+'-'+('0'+(d.getMonth()+1)).slice(-2)+'-'+('0'+d.getDate()).slice(-2); }
function ts(v){ return new Date(v+'T00:00:00').getTime(); }
function saveSched(SD){ var r=PS.write(SD,'o'); if(!r){ K.toast('Could not save. Please try again.'); return; } render(); if(r===2) K.toast('Saved for this visit only. Your browser is blocking storage.'); else Y.commit().then(function(){ K.toast('Reminder settings saved'); },function(){ K.toast('Not saved. Check your connection and try again.'); }); }
document.addEventListener('click',function(e){
 var tb=e.target.closest('[data-t]'); if(tb){ tab=tb.getAttribute('data-t'); addOpen=false; return render(); }
 var b=e.target.closest('button'); if(!b) return;
 var sa=b.getAttribute('data-sa');
 if(sa&&PS){ var SD=PS.read('o'), k=b.getAttribute('data-k')||'';
  if(sa==='reset') return saveSched(PS.def());
  if(sa==='rm'){ var p=k.split(':'); SD[p[0]]=SD[p[0]].filter(function(z){ return z.d!==+p[1]; }); return saveSched(SD); }
  if(sa==='add'){ var inp=K.$('[data-add="'+k+'"]'), v=Math.round(+inp.value); if(!(v>=1&&v<=PS.MAX[k])){ K.toast('Enter a whole number of days from 1 to '+PS.MAX[k]+'.'); return; } if(!SD[k].some(function(z){ return z.d===v; })) SD[k].push({d:v,on:true}); SD=PS.norm(SD); return saveSched(SD); }
 }
 var a=b.getAttribute('data-a'), id=+b.getAttribute('data-id'), D=Y.get(); if(!a) return;
 var x=Y.lead(id), t=D.tenants.filter(function(z){ return z.id===id; })[0];
 if(a==='msg'&&x){ if(x.status==='new') Y.leadStatus(id,'seen'); return K.message(x); }
 if(a==='call'&&x) return K.call(x.phone,x.name);
 if(a==='seen'&&x){ Y.leadStatus(id,'seen'); K.toast('Moved to “In touch”'); return render(); }
 if(a==='done'&&x){ Y.leadStatus(id,'done'); K.toast('Moved to past contacts'); return render(); }
 if(a==='reopen'&&x){ Y.leadStatus(id,'seen'); return render(); }
 if(a==='addt'){ addOpen=!addOpen; addFor=null; return render(); }
 if(a==='pay'&&t) return K.payDialog(t).then(render);
 if(a==='receipt'&&t){ var p0=(t.payments||[])[+b.getAttribute('data-p')]; if(p0) K.receipt(t,p0); return; }
 if(a==='allpays'&&t){ openPays[t.id]=!openPays[t.id]; return render(); }
 if(a==='remind'&&t){ var l=Y.listing(t.lid); if(K.sms(t.phone,'Hello '+t.name+', a friendly reminder that the rent of '+K.etb(t.rent)+' for '+K.T(l)+' is due on '+new Date(t.due).toLocaleDateString('en-GB')+'. Thank you.')){ t.remind=Date.now(); Y.save(); render(); } return; }
 if(a==='renew'&&t) return K.dialog({title:'Renew '+t.name+'’s contract',text:'Set the new end date and rent. This changes your records; tell your tenant too.',ok:'Save renewal',
   fields:[{id:'e',label:'New contract end',type:'date',value:iso(Y.addMonths(t.end||Y.day(0),12))},{id:'r',label:'Monthly rent (ETB)',type:'number',value:t.rent,min:1},{id:'s',label:'Send the offer to '+t.name+' by SMS',type:'checkbox',value:!!K.phone(t.phone)}],
   check:function(v){ return !v.e?'Choose the new end date.':(+v.r>0?'':'Enter the rent.'); }})
  .then(function(v){ t.end=ts(v.e); t.rent=+v.r; Y.save(); render(); K.toast('Contract renewed until '+Y.fd(t.end,1));
   if(v.s) K.sms(t.phone,'Hello '+t.name+', I would like to renew your contract for '+K.T(Y.listing(t.lid))+' until '+new Date(t.end).toLocaleDateString('en-GB')+' at '+K.etb(t.rent)+' a month. Please let me know.'); },function(){});
 if(a==='editt'&&t) return K.dialog({title:'Edit tenant details',ok:'Save',fields:[{id:'n',label:'Name',value:t.name},{id:'p',label:'Phone',type:'tel',value:t.phone==='–'?'':t.phone},{id:'r',label:'Monthly rent (ETB)',type:'number',value:t.rent,min:1},{id:'d',label:'Next rent due',type:'date',value:iso(t.due)},{id:'e',label:'Contract ends',type:'date',value:iso(t.end)}],
   check:function(v){ if(!v.n.trim()) return 'Enter the tenant’s name.'; if(v.p&&!K.phone(v.p)) return 'Enter a valid Ethiopian mobile number, like 0911 234 567.'; return +v.r>0?'':'Enter the rent.'; }})
  .then(function(v){ t.name=v.n.trim(); t.phone=K.phone(v.p)||''; t.rent=+v.r; if(v.d) t.due=ts(v.d); if(v.e) t.end=ts(v.e); Y.save(); render(); K.toast('Tenant updated'); },function(){});
 if(a==='end'&&t) return K.confirm('End '+t.name+'’s tenancy?','Their record and payment history are removed and the listing goes back on the market.','End tenancy',true).then(function(ok){
  if(!ok) return; D.tenants=D.tenants.filter(function(z){ return z.id!==id; }); Y.upd(t.lid,{status:'active'}); Y.save(); render(); K.toast('Tenancy ended. The listing is live again.'); });
 if(a==='savet'){
  var n=K.$('#t-n').value.trim(), ph=K.$('#t-p').value.trim(), r=+K.$('#t-r').value, due=K.$('#t-d').value, en=K.$('#t-e').value, ln=+K.$('#t-l').value, er=K.$('#t-err');
  if(!n||!(r>0)||!due||!en){ er.textContent='Enter the tenant’s name, rent, first due date and contract end date.'; return; }
  if(ph&&!K.phone(ph)){ er.textContent='Enter a valid Ethiopian mobile number, like 0911 234 567, or leave it empty.'; return; }
  if(ts(due)>ts(en)){ er.textContent='The first rent due date must be on or before the contract end date.'; return; }
  D.tenants.push({id:D.next++,name:n,phone:K.phone(ph)||'',lid:ln,rent:r,due:ts(due),since:Y.day(0),end:ts(en),remind:0,payments:[]});
  Y.upd(ln,{status:'rented'}); Y.save(); addOpen=false; addFor=null; render(); K.toast('Tenant recorded. The listing is marked as rented.');
 }
});
document.addEventListener('change',function(e){
 var k=e.target.getAttribute&&e.target.getAttribute('data-sd'); if(k&&PS){ var p=k.split(':'), SD=PS.read('o'), x=SD[p[0]].filter(function(z){ return z.d===+p[1]; })[0]; if(x){ x.on=e.target.checked; saveSched(SD); } return; }
 if(e.target.id==='t-l'){ var L=Y.listing(+e.target.value), r=K.$('#t-r'); if(L&&r) r.value=L.price||''; }
});
Y.localReminders();
render();
Y.refreshLive().then(function(ch){ if(ch&&tab==='leads') render(); });
})();
