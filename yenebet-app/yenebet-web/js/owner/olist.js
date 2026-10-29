/* My listings (v155) */
(function(){
var K=window.OK, Y=K.Y, esc=K.esc, I=K.ICN, live=K.live();
var tab='all', q='', sort='new';
var ST=[['all','All'],['active','Active'],['rented','Rented'],['sold','Sold'],['paused','Paused'],['draft','Drafts']];
if(Y.flash){ setTimeout(function(){ K.toast(Y.flash); Y.flash=''; },200); }
function render(){
 var D=Y.get(), L=D.listings, cnt={all:L.length}; L.forEach(function(l){ cnt[l.status]=(cnt[l.status]||0)+1; });
 var h=K.hdr('Everything you have listed','My <span>listings</span>','<button class="b p" data-go="onew">+ List a property</button>');
 h+='<section class="card"><div class="row olbar"><div class="tabs">'+ST.filter(function(s){ return s[0]==='all'||cnt[s[0]]; }).map(function(s){ return '<button data-t="'+s[0]+'" aria-pressed="'+(tab===s[0])+'">'+s[1]+'<i>'+(cnt[s[0]]||0)+'</i></button>'; }).join('')+'</div>'
  +'<div class="olf"><input type="text" id="q" placeholder="Search your listings" value="'+esc(q)+'" aria-label="Search your listings" autocomplete="off"><select id="so" aria-label="Sort"><option value="new"'+(sort==='new'?' selected':'')+'>Newest first</option><option value="views"'+(sort==='views'?' selected':'')+'>Most views</option><option value="price"'+(sort==='price'?' selected':'')+'>Highest price</option></select></div></div>';
 var R=L.filter(function(l){ return tab==='all'||l.status===tab; });
 R.sort(function(a,b){ return sort==='views'?(+b.views||0)-(+a.views||0):sort==='price'?b.price-a.price:(b.created||0)-(a.created||0); });
 h+=R.length?'<div id="rows" style="margin-top:8px">'+R.map(row).join('')+'</div><div class="empty" id="nomatch" hidden>No listings match your search.</div>'
  :'<div class="empty"><b>Nothing here</b>'+(L.length?'No listings in this group.':'You have not listed a property yet.')+'<br><br><button class="b p" data-go="onew">+ List a property</button></div>';
 K.paint(h+'</section>');
 filter();
}
function warn(l){
 if(l.status!=='active'&&l.status!=='draft') return '';
 var n=l.photos||0, w=[];
 if(n<4) w.push(n?'Add '+K.plu(4-n,'more photo')+' to get more views':'Add photos: listings without photos get few views');
 if(!String(l.desc||'').trim()) w.push('Add a description');
 return w.length?'<span class="owarn">⚠ '+esc(w.join(' · '))+'</span>':'';
}
function row(l){
 var rent=l.mode==='rent', pm=K.etb(l.price)+(rent?' <span class="muted" style="font-weight:600">/ month</span>':'');
 var main='<button class="b sm p" data-a="edit" data-id="'+l.id+'">'+(l.status==='draft'?'Continue editing':'Edit')+'</button>';
 if(l.status==='active') main+='<button class="b sm" data-a="pause" data-id="'+l.id+'">Pause</button>';
 if(l.status==='paused') main+='<button class="b sm" data-a="resume" data-id="'+l.id+'">Resume</button>';
 if(l.status==='rented'||l.status==='sold') main+='<button class="b sm" data-a="relist" data-id="'+l.id+'">'+(rent?'Re-list':'Re-open')+'</button>';
 var menu=[];
 if(l.status!=='draft') menu.push('<button role="menuitem" data-a="view" data-id="'+l.id+'">View public page</button>');
 if(l.status==='active') menu.push('<button role="menuitem" data-a="close" data-id="'+l.id+'">'+(rent?'Mark as rented':'Mark as sold')+'</button>');
 menu.push('<button role="menuitem" class="d" data-a="del" data-id="'+l.id+'">Delete</button>');
 var stat=function(v,lab,tr){ return '<div><b style="display:block;font-size:18px;color:var(--tx)">'+(+v||0)+(tr||'')+'</b>'+lab+'</div>'; };
 var meta=[esc(l.area),esc(l.sub)].filter(Boolean).join(', ');
 if(l.type!=='Land'&&l.bd) meta+=' · '+l.bd+' bd'; if(l.type!=='Land'&&l.ba) meta+=' · '+l.ba+' ba'; if(l.size) meta+=' · '+l.size+' m²';
 return '<div class="item" data-id="'+l.id+'" data-q="'+esc((l.title+' '+l.area+' '+l.sub+' '+l.type).toLowerCase())+'">'
  +'<div class="thumb">'+(l.thumb?'<img alt="" src="'+esc(l.thumb)+'">':I.house)+'</div>'
  +'<div class="tx olx"><div class="row" style="gap:8px"><span class="chip '+l.status+'">'+l.status.charAt(0).toUpperCase()+l.status.slice(1)+'</span><span class="chip">'+(rent?'For rent':'For sale')+'</span></div>'
  +'<b style="margin-top:6px;font-size:15.5px">'+esc(l.title||'Untitled listing')+'</b><small>'+meta+' · '+K.plu(l.photos||0,'photo')+'</small><small style="margin-top:4px;color:var(--tx);font-weight:700">'+pm+'</small>'+warn(l)+'</div>'
  +(l.status==='draft'?'':'<div class="olst">'+(live?stat(l.views7,'views, 7 days',K.trend(l.views7,l.viewsPrev7)):stat(l.views,'views'))+stat(l.saves,'saves')+stat(l.inq,'inquiries')+'</div>')
  +'<div class="acts" style="flex-basis:100%;justify-content:flex-end;align-items:center">'+main+K.more(menu)+'</div></div>';
}
/* search hides rows instead of rebuilding the list, so typing never loses focus */
function filter(){
 var s=q.trim().toLowerCase(), shown=0;
 K.$$('#rows .item').forEach(function(r){ var ok=!s||r.getAttribute('data-q').indexOf(s)>-1; r.hidden=!ok; if(ok) shown++; });
 var nm=K.$('#nomatch'); if(nm) nm.hidden=!!shown;
}
function closeListing(l){
 if(l.mode!=='rent') return K.confirm('Mark as sold?','The listing is hidden from buyers. You can re-open it later.','Mark as sold').then(function(ok){ if(ok){ Y.upd(l.id,{status:'sold'}); K.toast('Marked as sold'); render(); } });
 return K.dialog({title:'Mark as rented?',text:'Record the tenant to track rent and contract dates, and let them pay rent in Yenebet.',ok:'Record the tenant',extra:{label:'Just mark as rented',value:'only'}})
  .then(function(v){ if(v.choice==='only'){ Y.upd(l.id,{status:'rented'}); K.toast('Marked as rented'); render(); return; } Y.tab.leads='tenants'; Y.addTenantFor=l.id; K.go('oleads'); },function(){});
}
document.addEventListener('click',function(e){
 var t=e.target.closest('[data-t]'); if(t){ tab=t.getAttribute('data-t'); return render(); }
 var b=e.target.closest('button'); if(!b) return;
 var g=b.getAttribute('data-go'); if(g){ if(g==='onew'){ Y.editId=null; Y.editStep=0; } return K.go(g); }
 var a=b.getAttribute('data-a'), id=+b.getAttribute('data-id'), l=Y.listing(id); if(!a||!l) return;
 if(a==='edit'){ Y.editId=id; Y.editStep=0; return K.go('onew'); }
 if(a==='view') return K.go('listing/'+id);
 if(a==='pause'){ Y.upd(id,{status:'paused'}); K.toast('Paused. Renters and buyers can no longer see it.'); }
 if(a==='resume'||a==='relist'){ Y.upd(id,{status:'active'}); K.toast('Listing is live'); }
 if(a==='close') return closeListing(l);
 if(a==='del') return K.confirm('Delete this listing?','“'+(l.title||'Untitled')+'” and its contacts are removed. You can undo this for a few seconds.','Delete',true).then(function(ok){
  if(!ok) return; Y.del(id); render(); K.toast('Listing deleted',function(){ if(Y.undoDel()){ render(); K.toast('Listing restored'); } }); });
 render();
});
document.addEventListener('input',function(e){ if(e.target.id==='q'){ q=e.target.value; filter(); } });
document.addEventListener('change',function(e){ if(e.target.id==='so'){ sort=e.target.value; render(); } });
render();
Y.refreshLive().then(function(ch){ if(ch&&!document.activeElement.matches('#q')) render(); });
})();
