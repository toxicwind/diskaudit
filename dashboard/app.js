(function(){
  var TAGS={
    "/dev/sda":["R:","SanDisk"],
    "/dev/sdb":["E:","1TB"],
    "/dev/sdc":["F:","980 PRO"],
    "/dev/sdd":["I:","Inland"],
    "/dev/sde":["J:","Inland"],
    "/dev/sdf":["C:","960 EVO"],
    "/dev/sdg":["D:","WD HDD"]
  };

  /* drive health cards */
  function renderHealth(){
    fetch('health.json?cb='+Date.now()).then(function(r){return r.json()}).then(function(d){
      var el=document.getElementById('health'); if(!el)return;
      el.innerHTML='';
      d.forEach(function(h){
        var m=TAGS[h.dev]; if(!m)return;
        var warn=+h.realloc>0;
        var c=document.createElement('div');
        c.className='hc'+(warn?' warn':'');
        c.innerHTML='<div class="ttl"><span>'+m[1]+'</span><span>'+m[0]+'</span></div>'+
          '<div class="row"><span>Health</span><b style="color:var(--green)">'+h.health+'</b></div>'+
          '<div class="row"><span>Temp</span><b>'+(h.tempC?h.tempC+'°C':'—')+'</b></div>'+
          '<div class="row"><span>Wear</span><b>'+(h.wearPct?h.wearPct+'%':'—')+'</b></div>'+
          '<div class="row"><span>Hours</span><b>'+h.hours+'</b></div>'+
          (warn?'<div class="row" style="color:var(--amber)"><span>⚠ '+h.realloc+' realloc</span></div>':'');
        el.appendChild(c);
      });
    });
  }

  /* live video move — animated per-folder progress */
  function renderLive(){
    fetch('status.json?cb='+Date.now()).then(function(r){return r.json()}).then(function(s){
      var el=document.getElementById('livesum'), bar=document.getElementById('livefill'),
          tail=document.getElementById('livetail'), folders=document.getElementById('livefolders');
      if(!s||!s.entries){el.textContent='startup…';return;}
      var tot=0, fls=0, totGB=0;
      s.entries.forEach(function(e){tot+=e.mb;fls+=e.files;totGB+=e.total_gb;});
      var pct=totGB?Math.min(100,(tot/1024/totGB)*100):0;
      el.textContent='⬤ '+ (tot/1024).toFixed(1)+' / '+totGB+' GB moved · '+fls+' files';
      bar.style.width=pct+'%';
      tail.textContent=(s.tail||'');
      if(folders){
        var h='';
        s.entries.forEach(function(e){
          var p=e.total_gb?Math.min(100,(e.mb/1024/e.total_gb)*100):0;
          var done=p>=99.9;
          h+='<div style="margin-bottom:10px">'+
            '<div style="display:flex;justify-content:space-between;font-size:12px;margin-bottom:4px">'+
              '<span style="color:var(--t)">'+(done?'✅':'⏳')+' '+e.name+'</span>'+
              '<span class="mono" style="color:var(--tm)">'+(e.mb/1024).toFixed(1)+' / '+e.total_gb+' GB · '+e.files+' files</span>'+
            '</div>'+
            '<div style="height:8px;border-radius:99px;background:var(--mut);overflow:hidden">'+
              '<i style="display:block;height:100%;width:'+p+'%;background:'+(done?'var(--green)':'var(--blue)')+';transition:width .5s"></i>'+
            '</div>'+
          '</div>';
        });
        folders.innerHTML=h;
      }
    }).catch(function(){});
  }

  /* goals from todo.json */
  function renderTodo(){
    fetch('todo.json?cb='+Date.now()).then(function(r){return r.json()}).then(function(d){
      var el=document.getElementById('todo'); if(!el)return;
      var groups={};
      d.forEach(function(g){ (groups[g.group]=groups[g.group]||[]).push(g); });
      var html='';
      Object.keys(groups).forEach(function(gr){
        html+='<div style="margin-bottom:14px"><h3 style="font-size:11px;text-transform:uppercase;letter-spacing:.06em;color:var(--tm);margin-bottom:6px">'+gr+'</h3>';
        groups[gr].forEach(function(g){
          var c=g.state==='DONE'?'tg-green':(g.state==='OPEN'?'tg-amber':(g.state==='BLOCKED'?'tg-red':'tg-blue'));
          html+='<div style="display:flex;gap:10px;align-items:baseline;padding:6px 0;border-bottom:1px solid var(--bds)">'+
            '<span class="tag '+c+'">'+g.state+'</span>'+
            '<b style="flex:0 0 30px;color:var(--blue)">'+g.id+'</b>'+
            '<span style="flex:1">'+g.title+'</span>'+
            '<span style="color:var(--tm);font-size:11px;max-width:36%;overflow:hidden;text-overflow:ellipsis;white-space:nowrap">'+g.success+'</span>'+
          '</div>';
        });
        html+='</div>';
      });
      el.innerHTML=html;
    }).catch(function(){});
  }

  /* hot reload: data files re-render live (no full reload); static files (html/css/js) → full reload */
  function startReload(){
    var lastStatic=0;
    (function poll(){
      fetch('/_mtime?cb='+Date.now()).then(function(r){return r.json()}).then(function(j){
        if(lastStatic && j.static!==lastStatic){location.reload();return;}
        if(!lastStatic)lastStatic=j.static;
      }).catch(function(){}).then(function(){setTimeout(poll,1200)});
    })();
  }

  renderHealth(); renderLive(); renderTodo(); startReload();
  setInterval(renderLive,2000);
  setInterval(renderTodo,5000);
})();