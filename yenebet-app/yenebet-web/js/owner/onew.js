/* List / edit a property (v155): six short steps, only the fields that fit the property type, photos in storage, autosaved progress */
(function(){
var K=window.OK, Y=K.Y, P=K.P, esc=K.esc, I=K.ICN, live=K.live();
var MAXP=live?15:8;
var TYPES=['Apartment','Condominium','Villa','House','Studio','Commercial space','Land'];
var AM_GROUPS=[['Water and power',['Water 24h','Water tank','Hot water','Generator','Solar power','Internet ready']],['Safety',['Security guard','CCTV cameras','Gated compound']],['Inside the home',['Modern kitchen','Air conditioning','Laundry area','Storage room','Built-in wardrobes']],['Building and outside',['Parking','Elevator','Balcony','Garden','Servant quarters','Wheelchair access','Pets allowed']]];
var AM_ALL=AM_GROUPS.reduce(function(all,g){ return all.concat(g[1]); },[]);
/* which fields make sense for each type */
var TF={
 'Apartment':{bd:1,ba:1,floor:1,parking:1,furn:1,cond:1,built:1,amen:AM_ALL},
 'Condominium':{bd:1,ba:1,floor:1,parking:1,furn:1,cond:1,built:1,amen:AM_ALL},
 'Villa':{bd:1,ba:1,parking:1,furn:1,cond:1,built:1,amen:AM_ALL},
 'House':{bd:1,ba:1,parking:1,furn:1,cond:1,built:1,amen:AM_ALL},
 'Studio':{ba:1,floor:1,parking:1,furn:1,cond:1,built:1,amen:AM_ALL},
 'Commercial space':{ba:'Toilets',floor:1,parking:1,cond:1,built:1,amen:['Water 24h','Water tank','Generator','Solar power','Internet ready','Security guard','CCTV cameras','Gated compound','Air conditioning','Storage room','Parking','Elevator','Wheelchair access']},
 'Land':{amen:[]}
};
var STEPS=['Property','Location','Photos','Price','Extras','Review'];
var edit=Y.editId?Y.listing(Y.editId):null, step=Math.min(Y.editStep||0,STEPS.length-1); Y.editStep=0;
var u=K.user(), AKEY='yb_onew_auto:'+(u.id||u.email||u.phone||'me')+':'+(edit?edit.id:'new');
var S=edit?JSON.parse(JSON.stringify(edit)):{mode:'rent',type:'Apartment',title:'',region:'',sub:'',area:'',price:'',bd:2,ba:1,size:'',furn:'Unfurnished',cond:'Good',deposit:2,advance:1,utilities:false,docs:'Title deed ready',bankDebt:'paid',debtLeft:'',negotiable:false,amen:[],built:'',floor:'',parking:0,avail:'',desc:'',contactPref:'Chat and phone',phone:u.phone||''};
if(/^semi.?furnished$/i.test(S.furn||'')) S.furn='Semi-furnished';
S.amen=S.amen||[];
var ph=edit?(edit.photoUrls&&edit.photoUrls.length?edit.photoUrls.slice():(edit.thumb?[edit.thumb]:[])):[];
var uploading=0, tried={}, restored=null, picker=null;
/* bring back what was typed last time */
try{ var a=JSON.parse(localStorage.getItem(AKEY)||'null'); if(a&&a.S){ S=a.S; S.amen=S.amen||[]; ph=a.ph||ph; step=a.step||0; restored=a.ts; } }catch(e){}
function autosave(){ try{ localStorage.setItem(AKEY,JSON.stringify({S:S,ph:ph,step:step,ts:Date.now()})); }catch(e){ try{ localStorage.setItem(AKEY,JSON.stringify({S:S,ph:ph.filter(function(p){ return !/^data:/.test(p); }),step:step,ts:Date.now()})); }catch(x){} } }
function clearAuto(){ try{ localStorage.removeItem(AKEY); }catch(e){} }

function tf(){ return TF[S.type]||TF.Apartment; }
function opts(arr,sel){ return arr.map(function(o){ var v=Array.isArray(o)?o[0]:o, l=Array.isArray(o)?o[1]:o; return '<option value="'+esc(v)+'"'+(String(v)===String(sel)?' selected':'')+'>'+esc(l)+'</option>'; }).join(''); }
function dateVal(ts){ if(!ts) return ''; var d=new Date(ts); return d.getFullYear()+'-'+('0'+(d.getMonth()+1)).slice(-2)+'-'+('0'+d.getDate()).slice(-2); }
function floorOpts(){ var L=[['','Select floor'],'Basement','Ground floor']; for(var i=1;i<=30;i++) L.push('Floor '+i); L.push('Top floor'); return opts(L,S.floor||''); }
/* the star is its own text so the label still matches its translation */
function fld(id,label,input,req,cls){ return '<label class="f'+(cls?' '+cls:'')+'" id="l-'+id+'"><span><span>'+label+'</span>'+(req?'<span aria-hidden="true"> *</span>':'')+'</span>'+input+'<span class="em" id="e-'+id+'"></span></label>'; }

/* what is still missing; "need" blocks publishing, "rec" is only advice */
function check(){
 var need=[], rec=[];
 if(!String(S.title||'').trim()) need.push(['title','A title',0]);
 if(!(+S.size>0)) need.push(['size','The size',0]);
 if(!S.sub) need.push(['sub','The area',1]);
 if(!String(S.area||'').trim()) need.push(['area','The neighbourhood or a landmark',1]);
 if(!ph.length) need.push(['ph','At least one photo',2]);
 if(!(+S.price>0)) need.push(['price','The price',3]);
 if(S.mode==='sale'&&S.type==='Condominium'&&S.bankDebt==='owed'&&!(+S.debtLeft>0)) need.push(['debtLeft','The bank debt still owed',3]);
 if(S.contactPref!=='Chat only'&&!K.phone(S.phone)) need.push(['phone','A valid phone number',5]);
 if(ph.length<4) rec.push(['ph','4 or more photos (you have '+ph.length+')',2]);
 if(!String(S.desc||'').trim()) rec.push(['desc','A short description',2]);
 return {need:need,rec:rec};
}
function stepMissing(i){ return check().need.some(function(n){ return n[2]===i; }); }

function form(){
 var rent=S.mode==='rent', f=tf(), c=check();
 var h=K.hdr(edit?'Update what renters and buyers see':'Reach renters and buyers directly. No broker, no fee',edit?'Edit <span>listing</span>':'List a <span>property</span>','<button class="b" data-a="cancel">'+(edit?'Back to my listings':'Cancel')+'</button>');
 if(restored) h+='<section class="card" style="padding:14px 18px"><div class="row"><span>We kept what you entered on '+esc(Y.fd(restored))+'.</span><span class="sp"></span><button class="b sm" data-a="restart">'+(edit?'Discard changes':'Start over')+'</button></div></section>';
 h+='<nav class="osteps" id="oSteps" aria-label="Steps">'+STEPS.map(function(s,i){ var miss=i<step&&stepMissing(i), done=i<step&&!miss; return '<button type="button" data-step="'+i+'"'+(i===step?' aria-current="step"':'')+' class="'+(done?'done':'')+(miss?' miss':'')+'"><i>'+(done?'✓':i+1)+'</i><span>'+s+'</span></button>'; }).join('')+'</nav>';
 h+='<div class="grid2" style="grid-template-columns:1.5fr 1fr"><div style="display:flex;flex-direction:column;gap:20px">';
 /* 1 property */
 h+='<section class="card ostep" data-s="0"'+(step===0?'':' hidden')+'><h2>What are you offering?</h2>'
  +'<div class="row" style="margin-top:14px"><div class="seg" role="group" aria-label="Listing purpose"><button type="button" data-mode="rent" aria-pressed="'+rent+'">For rent</button><button type="button" data-mode="sale" aria-pressed="'+!rent+'">For sale</button></div></div>'
  +'<div class="fgrid">'+fld('type','Property type','<select id="type">'+opts(TYPES,S.type)+'</select>')
  +(f.bd?fld('bd','Bedrooms','<select id="bd">'+opts(['1','2','3','4','5','6','7+'],String(S.bd||1))+'</select>'):'')
  +(f.ba?fld('ba',f.ba===1?'Bathrooms':f.ba,'<select id="ba">'+opts(['1','2','3','4','5+'],String(S.ba||1))+'</select>'):'')
  +fld('size',S.type==='Land'?'Plot size (m²)':'Size (m²)','<input type="number" id="size" min="1" inputmode="numeric" value="'+esc(S.size)+'">',1)
  +fld('title','Listing title','<input type="text" id="title" maxlength="80" placeholder="e.g. Bright 2-bedroom apartment near Bole Medhanialem" value="'+esc(S.title)+'"><small class="hint" id="tcnt">'+String(S.title||'').length+' / 80</small>',1,'wide')
  +'</div></section>';
 /* 2 location */
 h+='<section class="card ostep" data-s="1"'+(step===1?'':' hidden')+'><h2>Where is it?</h2><div class="sub">If you are at the property now, detect it automatically. Otherwise choose the area, or tap the exact spot on the map.</div>'
  +'<div id="locpick" style="margin-top:14px"></div><span class="em" id="e-sub"></span>'
  +'<div class="fgrid">'+fld('area','Neighbourhood or landmark','<input type="text" id="area" placeholder="e.g. Bole Medhanialem, behind the church" value="'+esc(S.area)+'">',1,'wide')+'</div></section>';
 /* 3 photos */
 h+='<section class="card ostep" data-s="2"'+(step===2?'':' hidden')+'><h2>Photos and description</h2><div class="sub">Add clear photos of the main rooms and the outside. The first photo is the cover. Listings with 4 or more photos get more views.</div>'
  +'<div id="pv" class="ophotos"></div><span class="em" id="e-ph"></span>'
  +'<label class="f" style="margin-top:16px" id="l-desc">Description<textarea id="desc" maxlength="600" placeholder="What makes it a good home? The neighbourhood, transport, water and power, anything a renter or buyer should know.">'+esc(S.desc)+'</textarea><small class="hint" id="dc" style="text-align:right">'+String(S.desc||'').length+' / 600</small></label></section>';
 /* 4 price */
 h+='<section class="card ostep" data-s="3"'+(step===3?'':' hidden')+'><h2>Price and terms</h2><div class="fgrid">'
  +fld('price',rent?'Monthly rent (ETB)':'Asking price (ETB)','<input type="number" id="price" min="1" inputmode="numeric" value="'+esc(S.price)+'"><small class="hint" id="ppm"></small>',1)
  +(rent?fld('deposit','Deposit','<select id="deposit">'+opts([1,2,3,4,5,6].map(function(n){ return [n,K.plu(n,'month')]; }),S.deposit||2)+'</select>')
    +fld('advance','Rent paid in advance','<select id="advance">'+opts([[1,'Monthly'],[3,'3 months'],[6,'6 months'],[12,'12 months']],S.advance||1)+'</select>')
   :fld('docs','Ownership documents','<select id="docs">'+opts(['Title deed ready','Mortgage possible','Condominium house card','Other'],S.docs)+'</select>'))
  +fld('avail',rent?'Available from':'Ready to move in from','<input type="date" id="avail" value="'+dateVal(S.avail)+'">')
  +(!rent&&S.type==='Condominium'?fld('bankDebt','Bank debt on this condominium','<select id="bankDebt">'+opts([['paid','Fully paid, no bank debt'],['owed','Bank debt still left to pay']],S.bankDebt==='owed'?'owed':'paid')+'</select>')
    +(S.bankDebt==='owed'?fld('debtLeft','Unpaid bank debt (ETB)','<input type="number" id="debtLeft" min="1" inputmode="numeric" value="'+esc(S.debtLeft)+'">',1):''):'')
  +(rent?'<label class="f wide" style="flex-direction:row;align-items:center;gap:10px"><input type="checkbox" id="utilities" style="width:20px;min-height:20px"'+(S.utilities?' checked':'')+'>Water and electricity are included in the rent</label>'
   :'<label class="f wide" style="flex-direction:row;align-items:center;gap:10px"><input type="checkbox" id="neg" style="width:20px;min-height:20px"'+(S.negotiable?' checked':'')+'>The price is negotiable</label>')
  +'</div>'+(rent?'':'<div class="sub" style="margin-top:12px">Yenebet does not handle sale payments. The buyer pays and the transfer is registered through the official process (document authentication and the city land administration office). Never accept money before the buyer has checked the title deed.</div>')+'</section>';
 /* 5 extras (optional) */
 var ex=(f.furn?fld('furn','Furnishing','<select id="furn">'+opts(['Furnished','Semi-furnished','Unfurnished'],S.furn)+'</select>'):'')
  +(f.cond?fld('cond','Condition','<select id="cond">'+opts(['Brand new','Excellent','Good','Fair'],S.cond)+'</select>'):'')
  +(f.floor?fld('floor','Floor','<select id="floor">'+floorOpts()+'</select>'):'')
  +(f.parking?fld('parking','Parking spaces','<select id="parking">'+opts(['0','1','2','3+'],String(S.parking||0))+'</select>'):'')
  +(f.built?fld('built','Year built','<input type="number" id="built" min="1900" max="2100" inputmode="numeric" value="'+esc(S.built)+'">'):'');
 h+='<section class="card ostep" data-s="4"'+(step===4?'':' hidden')+'><h2>Extras <span class="muted" style="font-weight:700;font-size:14px">(optional)</span></h2><div class="sub">These help renters and buyers decide faster. Skip anything you are not sure about.</div>'
  +(ex?'<div class="fgrid">'+ex+'</div>':'<div class="empty" style="padding:16px 0">Nothing extra is needed for land.</div>')
  +(f.amen.length?'<div class="lbl" style="margin-top:16px">What’s included</div><div class="hint" style="margin-top:2px">Tap everything this property has.</div>'+AM_GROUPS.map(function(g){ var on=g[1].filter(function(a){ return f.amen.indexOf(a)>-1; }); return on.length?'<div class="hint" style="margin-top:12px;font-weight:700">'+esc(g[0])+'</div><div class="tabs" style="margin-top:6px">'+on.map(function(a){ return '<button type="button" data-am="'+esc(a)+'" aria-pressed="'+(S.amen.indexOf(a)>-1)+'">'+esc(a)+'</button>'; }).join('')+'</div>':''; }).join(''):'')+'</section>';
 /* 6 review */
 h+='<section class="card ostep" data-s="5"'+(step===5?'':' hidden')+'><h2>How should people reach you?</h2><div class="fgrid">'
  +fld('cp','Contact preference','<select id="cp">'+opts(['Chat and phone','Chat only'],S.contactPref||'Chat and phone')+'</select>')
  +(S.contactPref==='Chat only'?'':fld('phone','Phone number','<input type="tel" id="phone" inputmode="tel" placeholder="0911 234 567" value="'+esc(S.phone)+'">',1))+'</div>'
  +'<h2 style="margin-top:20px">Before you publish</h2><ul class="ochk" id="miss"></ul></section>';
 h+='<div class="ofoot">'+(step>0?'<button class="b" data-a="back">Back</button>':'')+'<span class="sp" style="flex:1"></span>'
  +(step<STEPS.length-1?'<button class="b" data-a="draft">Save as draft</button><button class="b p" data-a="next">Next: '+STEPS[step+1]+'</button>'
   :'<button class="b" data-a="draft">Save as draft</button><button class="b p" data-a="pub">'+(edit&&edit.status!=='draft'?'Save changes':'Publish listing')+'</button>')+'</div>';
 h+='</div>';
 /* preview */
 h+='<aside style="position:sticky;top:90px;display:flex;flex-direction:column;gap:14px"><section class="card" id="pvw"></section><section class="card"><div class="row"><h2>Ready to publish</h2><span class="sp"></span><b id="pct">0%</b></div><div class="bar" style="margin-top:10px"><i id="pbar" style="width:0"></i></div><div class="sub" id="pmiss"></div></section></aside></div>';
 K.paint(h);
 try{ P.ybEC.attach(K.$('#avail')); }catch(e){}
 mountLoc(); paintPhotos(); preview();
}
function mountLoc(){
 var host=K.$('#locpick'); if(!host||!P.ybLoc) return;
 picker=P.ybLoc.mount(document,host,{here:false,onChange:function(v){ S.region=v&&v.region||''; S.sub=v&&v.sub||''; S.lat=v&&v.lat!=null?v.lat:null; S.lng=v&&v.lng!=null?v.lng:null; var e=K.$('#e-sub'); if(e&&S.sub) e.textContent=''; preview(); autosave(); }});
 if(S.region&&S.sub) picker.set({region:S.region,sub:S.sub,label:P.ybLoc.label(S.region,S.sub),lat:S.lat,lng:S.lng,via:S.lat!=null?'map':'dd'},true);
}
function read(){
 var g=function(i){ var e=K.$('#'+i); return e?e.value:null; };
 var v;
 if((v=g('type'))!==null) S.type=v; if((v=g('title'))!==null) S.title=v.replace(/[\r\n]+/g,' ');
 if((v=g('area'))!==null) S.area=v; if((v=g('bd'))!==null) S.bd=v; if((v=g('ba'))!==null) S.ba=v; if((v=g('size'))!==null) S.size=v;
 if((v=g('floor'))!==null) S.floor=v; if((v=g('built'))!==null) S.built=v; if((v=g('parking'))!==null) S.parking=v; if((v=g('furn'))!==null) S.furn=v; if((v=g('cond'))!==null) S.cond=v;
 if((v=g('avail'))!==null) S.avail=v?new Date(v+'T00:00:00').getTime():0;
 if((v=g('price'))!==null) S.price=v; if((v=g('deposit'))!==null) S.deposit=+v; if((v=g('advance'))!==null) S.advance=+v; if((v=g('docs'))!==null) S.docs=v;
 if((v=g('bankDebt'))!==null) S.bankDebt=v; if((v=g('debtLeft'))!==null) S.debtLeft=v;
 var n=K.$('#neg'); if(n) S.negotiable=n.checked; var ut=K.$('#utilities'); if(ut) S.utilities=ut.checked;
 if((v=g('desc'))!==null) S.desc=v; if((v=g('cp'))!==null) S.contactPref=v; if((v=g('phone'))!==null) S.phone=v;
}
function preview(){
 var rent=S.mode==='rent', pr=+S.price>0?K.etb(+S.price)+(rent?' <span class="muted" style="font-weight:600;font-size:13px">/ month</span>':''):'<span class="muted">Add a price</span>';
 var facts=[]; if(tf().bd&&S.bd) facts.push(S.bd+' bd'); if(tf().ba&&S.ba) facts.push(S.ba+' ba'); facts.push((S.size||'–')+' m²');
 var pv=K.$('#pvw'); if(pv) pv.innerHTML='<div class="lbl" style="margin:0 0 10px">How renters and buyers see it</div><div class="thumb" style="width:100%;height:150px;border-radius:14px">'+(ph[0]?'<img alt="" src="'+esc(ph[0])+'">':I.house)+'</div>'
  +'<div class="row" style="gap:6px;margin-top:12px"><span class="chip active">'+(rent?'For rent':'For sale')+'</span><span class="chip">'+esc(S.type)+'</span></div><div style="font-size:20px;font-weight:800;margin-top:8px">'+pr+'</div>'
  +'<div style="font-weight:700;margin-top:4px">'+(esc(S.title)||'<span class="muted">Your listing title</span>')+'</div><div class="sub">'+(S.area||S.sub?esc([S.area,S.sub].filter(Boolean).join(', ')):'Location')+'</div><div class="sub">'+facts.join(' · ')+'</div>';
 var c=check(), total=8, pct=Math.round((total-c.need.length)/total*100);
 var pe=K.$('#pct'); if(pe){ pe.textContent=pct+'%'; K.$('#pbar').style.width=pct+'%'; }
 /* every item is its own text node so each one is translated */
 var sp=function(t){ return '<span>'+esc(t)+'</span>'; };
 var pm=K.$('#pmiss'); if(pm) pm.innerHTML=c.need.length?sp('Still needed:')+' '+c.need.map(function(n){ return sp(n[1]); }).join(', '):(c.rec.length?sp('Ready to publish. Tip:')+' '+c.rec.map(function(n){ return sp(n[1]); }).join(', '):sp('Everything is filled in.'));
 var mi=K.$('#miss'); if(mi) mi.innerHTML=c.need.map(function(n){ return '<li>'+esc(n[1])+'<button type="button" class="b sm" data-step="'+n[2]+'">Fix</button></li>'; }).join('')+c.rec.map(function(n){ return '<li>'+esc(n[1])+' <span class="hint">(recommended)</span><button type="button" class="b sm" data-step="'+n[2]+'">Add</button></li>'; }).join('')+(c.need.length||c.rec.length?'':'<li class="ok">Everything is filled in</li>');
 var pp=K.$('#ppm'); if(pp) pp.textContent=S.mode==='sale'&&+S.price>0&&+S.size>0?'≈ '+K.etb(Math.round(S.price/S.size))+' per m²':'';
}
function paintPhotos(){
 var pv=K.$('#pv'); if(!pv) return;
 var h=ph.map(function(p,i){ return '<div class="ophoto">'+'<img alt="Photo '+(i+1)+'" src="'+esc(p)+'">'+(i===0?'<span class="cv">Cover</span>':'')
  +'<div class="pa"><button type="button" data-mv="'+i+'" data-d="-1" aria-label="Move left"'+(i===0?' disabled':'')+'>←</button>'
  +(i?'<button type="button" data-cover="'+i+'" aria-label="Make cover">★</button>':'')
  +'<button type="button" data-mv="'+i+'" data-d="1" aria-label="Move right"'+(i===ph.length-1?' disabled':'')+'>→</button><button type="button" data-rm="'+i+'" aria-label="Remove photo">×</button></div></div>'; }).join('');
 for(var i=0;i<uploading;i++) h+='<div class="ophoto up">Uploading…</div>';
 if(ph.length+uploading<MAXP) h+='<label class="oadd">+ Add photos<br><small class="hint">'+(ph.length+uploading)+' / '+MAXP+'</small><input type="file" id="ph" accept="image/jpeg,image/png,image/webp" multiple></label>';
 pv.innerHTML=h;
}
function resize(file,max,q){
 return new Promise(function(res,rej){ var fr=new FileReader(); fr.onerror=rej; fr.onload=function(){ var im=new Image(); im.onerror=rej; im.onload=function(){
  var k=Math.min(1,max/Math.max(im.width,im.height)), c=document.createElement('canvas'); c.width=Math.round(im.width*k); c.height=Math.round(im.height*k);
  c.getContext('2d').drawImage(im,0,0,c.width,c.height); res(c.toDataURL('image/jpeg',q)); }; im.src=fr.result; }; fr.readAsDataURL(file); });
}
function addFiles(list){
 var files=[].slice.call(list).filter(function(f){ return /^image\//.test(f.type); }).slice(0,Math.max(0,MAXP-ph.length-uploading));
 if(!files.length){ K.toast('You can add up to '+MAXP+' photos'); return; }
 uploading+=files.length; paintPhotos();
 files.forEach(function(f){
  resize(f,live?1600:960,live?.82:.72).then(function(d){ return live?P.YB_API.uploadPhoto(d):d; })
   .then(function(url){ ph.push(url); },function(er){ K.toast((er&&er.message)||'A photo could not be added'); })
   .then(function(){ uploading--; paintPhotos(); preview(); autosave(); var e=K.$('#e-ph'); if(e&&ph.length) e.textContent=''; });
 });
}
function showErrors(list){
 K.$$('label.f.err').forEach(function(x){ x.classList.remove('err'); }); K.$$('.em').forEach(function(x){ x.textContent=''; });
 list.forEach(function(n){ var e=K.$('#e-'+n[0]); if(e) e.textContent=n[1]+' is needed'; var l=K.$('#l-'+n[0]); if(l) l.classList.add('err'); });
}
function go(i,stay){ read(); step=Math.max(0,Math.min(STEPS.length-1,i)); autosave(); form(); if(!stay&&window.scrollY>0) window.scrollTo({top:0,behavior:'smooth'}); }
function save(status){
 read();
 if(!P.ybIsOwner()){ K.toast('Switch to owner mode before saving a property.'); return; }
 if(uploading){ K.toast('Wait for the photos to finish uploading.'); return; }
 if(P.YB_API&&P.YB_API.live&&!Y.isReady()){ K.toast('Loading your listings. Please wait.'); Y.hydrate().then(function(){ save(status); },function(){ K.toast('Your listings could not be loaded. Please refresh and try again.'); }); return; }
 if(status==='active'){
  var c=check().need;
  if(c.length){ step=c[0][2]; form(); showErrors(c.filter(function(n){ return n[2]===step; })); K.toast('Still needed: '+c.map(function(n){ return n[1].toLowerCase(); }).join(', ')); return; }
 }else if(!String(S.title||'').trim()){ step=0; form(); showErrors([['title','A title']]); K.toast('Give the draft a title so you can find it'); return; }
 var f=tf(), rent=S.mode==='rent', condo=!rent&&S.type==='Condominium';
 var rec={mode:S.mode,type:S.type,title:S.title.trim(),region:S.region,sub:S.sub,area:String(S.area||'').trim(),lat:S.lat!=null?+S.lat:null,lng:S.lng!=null?+S.lng:null,price:+S.price||0,status:status,
  bd:f.bd?(parseInt(S.bd,10)||0):0,ba:f.ba?(parseInt(S.ba,10)||1):0,size:+S.size||0,furn:f.furn?S.furn:'',cond:f.cond?S.cond:'',
  deposit:rent?S.deposit:'',advance:rent?(+S.advance||1):'',utilities:rent?!!S.utilities:false,docs:rent?'':S.docs,negotiable:!rent&&!!S.negotiable,
  bankDebt:condo?(S.bankDebt==='owed'?'owed':'paid'):'',debtLeft:condo&&S.bankDebt==='owed'?(+S.debtLeft||0):0,
  amen:S.amen.filter(function(a){ return f.amen.indexOf(a)>-1; }),built:f.built?(+S.built||''):'',floor:f.floor?S.floor:'',parking:f.parking?(parseInt(S.parking,10)||0):0,
  avail:S.avail||0,desc:String(S.desc||'').trim(),contactPref:S.contactPref,phone:S.contactPref==='Chat only'?'':K.phone(S.phone),
  photoUrls:ph.slice(),photos:ph.length,thumb:ph[0]||''};
 if(edit){ if(edit.status!=='draft'&&status==='active') rec.status=edit.status==='paused'?'paused':edit.status; Y.upd(edit.id,rec); Y.flash=status==='draft'?'Draft saved':'Changes saved'; }
 else{ rec.views=0; rec.saves=0; rec.inq=0; rec.created=Date.now(); Y.add(rec); Y.flash=status==='draft'?'Draft saved':'Your listing is live. Renters and buyers can now find and message you.'; if(status==='active') Y.note('listing','“'+rec.title+'” is now live'); }
 clearAuto(); Y.editId=null; K.go('olist');
}
document.addEventListener('click',function(e){
 var b=e.target.closest('button'); if(!b||b.closest('.yl')) return; /* the location picker handles its own buttons */
 var st=b.getAttribute('data-step'); if(st!==null&&!b.closest('.ophoto')) return go(+st,!!b.closest('#oSteps'));
 var md=b.getAttribute('data-mode'); if(md){ read(); S.mode=md; autosave(); return form(); }
 var am=b.getAttribute('data-am'); if(am){ var i=S.amen.indexOf(am); if(i>-1) S.amen.splice(i,1); else S.amen.push(am); b.setAttribute('aria-pressed',String(i===-1)); autosave(); return; }
 var rm=b.getAttribute('data-rm'); if(rm!==null){ ph.splice(+rm,1); paintPhotos(); preview(); autosave(); return; }
 var mv=b.getAttribute('data-mv'); if(mv!==null){ var a=+mv, z=a+(+b.getAttribute('data-d')); if(z<0||z>=ph.length) return; var t=ph[a]; ph[a]=ph[z]; ph[z]=t; paintPhotos(); preview(); autosave(); return; }
 var cv=b.getAttribute('data-cover'); if(cv!==null){ ph.unshift(ph.splice(+cv,1)[0]); paintPhotos(); preview(); autosave(); K.toast('Cover photo changed'); return; }
 var a2=b.getAttribute('data-a');
 if(a2==='cancel'){ read(); Y.editId=null; if(!edit&&(S.title||ph.length)) K.toast('Your progress is kept. Open “List a property” to continue.'); return K.go('olist'); }
 if(a2==='restart') return K.confirm(edit?'Discard your changes?':'Start over?',edit?'The listing goes back to how it was last saved.':'Everything you entered for this new listing is cleared.',edit?'Discard':'Start over',true).then(function(ok){ if(!ok) return; clearAuto(); Y.editStep=0; K.go('onew'); });
 if(a2==='back') return go(step-1);
 if(a2==='next'){ read(); var miss=check().need.filter(function(n){ return n[2]===step; }); if(miss.length){ showErrors(miss); return; } return go(step+1); }
 if(a2==='pub') return save('active');
 if(a2==='draft') return save('draft');
});
document.addEventListener('change',function(e){
 var t=e.target;
 if(t.id==='ph'){ addFiles(t.files); t.value=''; return; }
 if(t.id==='type'||t.id==='bankDebt'||t.id==='cp'){ read(); autosave(); return form(); }
 read(); preview(); autosave();
});
document.addEventListener('input',function(e){
 if(!e.target.closest||!e.target.closest('.card')) return;
 read(); preview();
 if(e.target.id==='title'){ var c=K.$('#tcnt'); if(c) c.textContent=e.target.value.length+' / 80'; }
 if(e.target.id==='desc'){ var d=K.$('#dc'); if(d) d.textContent=e.target.value.length+' / 600'; }
 clearTimeout(window.__ybAuto); window.__ybAuto=setTimeout(autosave,400);
 var l=e.target.closest('label.f'); if(l&&l.classList.contains('err')){ l.classList.remove('err'); var em=l.querySelector('.em'); if(em) em.textContent=''; }
});
form();
})();
