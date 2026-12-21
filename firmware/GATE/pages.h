/* ============================================================
 *  pages.h  —  web interface for GATE v1.0
 *  Web pages served by the access point, see radio.cpp.
 *
 *  The pages live here and not in the .ino on purpose. The Arduino IDE
 *  rewrites .ino files before compiling and trips over long raw string
 *  literals, which ends the string early and makes the compiler read the
 *  JavaScript as C++. Header files are passed through untouched.
 * ============================================================ */

#ifndef GATE_PAGES_H
#define GATE_PAGES_H

#include <Arduino.h>
#include <pgmspace.h>

static const char PAGE_MAIN[] PROGMEM = R"HTML(
<!doctype html><html lang="en"><head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover">
<title>GATE</title>
<style>
:root{--bg:#0d1117;--card:#161b22;--line:#272e38;--fg:#e6edf3;--dim:#8b949e;--ok:#3fb950;--warn:#d29922;--bad:#f85149;--acc:#58a6ff}
*{box-sizing:border-box;-webkit-tap-highlight-color:transparent}
body{margin:0;background:var(--bg);color:var(--fg);font:16px/1.4 -apple-system,system-ui,Roboto,sans-serif;
     min-height:100vh;display:flex;flex-direction:column;padding:env(safe-area-inset-top) 0 env(safe-area-inset-bottom)}
header{display:flex;justify-content:space-between;align-items:center;padding:14px 18px;border-bottom:1px solid var(--line)}
.brand{font-weight:700;letter-spacing:3px;font-size:15px}
.gear{color:var(--dim);text-decoration:none;font-size:22px;padding:4px 8px;
      background:none;border:0;font-family:inherit}
.gear.act{color:var(--warn)}
#ns{position:fixed;left:0;top:0;width:1px;height:1px;opacity:0;pointer-events:none}
.pills{display:flex;gap:8px;padding:10px 18px;flex-wrap:wrap}
.pill{font-size:11px;padding:4px 9px;border-radius:99px;border:1px solid var(--line);color:var(--dim)}
.pill.on{color:var(--ok);border-color:var(--ok)}
.pill.al{color:var(--bad);border-color:var(--bad)}
main{flex:1;display:flex;flex-direction:column;align-items:center;justify-content:center;padding:10px}
.spd{font-size:clamp(76px,30vw,150px);font-weight:200;line-height:1;font-variant-numeric:tabular-nums}
.unit{color:var(--dim);letter-spacing:5px;font-size:13px;margin-top:6px}
.fix{margin-top:16px;font-size:12px;color:var(--dim)}
.grid{display:grid;grid-template-columns:repeat(2,1fr);gap:10px;padding:14px 14px 20px}
.card{background:var(--card);border:1px solid var(--line);border-radius:14px;padding:14px}
.lab{font-size:10px;letter-spacing:1.5px;color:var(--dim);text-transform:uppercase}
.val{font-size:26px;font-weight:600;margin-top:4px;font-variant-numeric:tabular-nums}
.val small{font-size:13px;color:var(--dim);font-weight:400;margin-left:3px}
.bad{color:var(--bad)} .warn{color:var(--warn)} .ok{color:var(--ok)}
a.map{display:block;text-align:center;margin:0 14px 18px;padding:13px;border-radius:12px;
      background:var(--acc);color:#04121f;font-weight:600;text-decoration:none}
.off{opacity:.35}
[hidden]{display:none!important}
.sheet{position:fixed;inset:0;background:rgba(0,0,0,.6);display:flex;align-items:flex-end;
       z-index:50;animation:fade .15s ease}
@keyframes fade{from{opacity:0}to{opacity:1}}
.panel{width:100%;background:var(--card);border-top:1px solid var(--line);
       border-radius:18px 18px 0 0;padding:10px 10px calc(14px + env(safe-area-inset-bottom));
       animation:up .18s ease}
@keyframes up{from{transform:translateY(30px)}to{transform:translateY(0)}}
.panel a{display:flex;align-items:center;gap:12px;padding:16px 14px;color:var(--fg);
         text-decoration:none;border-bottom:1px solid var(--line);font-size:16px}
.panel a:last-of-type{border-bottom:0}
.panel a small{margin-left:auto;color:var(--dim);font-size:11px;text-align:right}
.mi{color:var(--acc);font-size:15px;width:18px;text-align:center}
.panel button{width:100%;margin-top:8px;padding:14px;border-radius:12px;border:1px solid var(--line);
              background:transparent;color:var(--dim);font-size:15px;font-family:inherit}
</style></head><body>
<header><span class="brand">G A T E</span>
 <span><button class="gear" id="awake" title="keep the screen on">&#9788;</button>
 <button class="gear" id="menu" title="menu">&#9776;</button></span></header>

<div id="sheet" class="sheet" hidden>
 <div class="panel" role="menu">
  <a href="/control"><span class="mi">&#9679;</span>Control<small>door, GNSS, alarm, buzzer</small></a>
  <a href="/log"><span class="mi">&#9776;</span>Log<small>live serial output</small></a>
  <a href="/settings"><span class="mi">&#9881;</span>Settings<small>numbers, Wi-Fi, alarm, firmware</small></a>
  <button id="close">Close</button>
 </div>
</div>
<div class="pills">
  <span class="pill" id="pIgn">IGN</span><span class="pill" id="pNet">NET</span>
  <span class="pill" id="pGps">GPS</span><span class="pill" id="pAl">ALARM</span>
</div>
<main>
  <div class="spd" id="spd">--</div>
  <div class="unit">KM / H</div>
  <div class="fix" id="fix">waiting for data</div>
</main>
<div class="grid">
  <div class="card"><div class="lab">Temperature</div><div class="val" id="tmp">--<small>&deg;C</small></div></div>
  <div class="card"><div class="lab">Humidity</div><div class="val" id="hum">--<small>%</small></div></div>
  <div class="card"><div class="lab">Satellites</div><div class="val" id="sat">--</div></div>
  <div class="card"><div class="lab">Battery</div><div class="val" id="bat">--<small>V</small></div></div>
</div>
<a class="map" id="map" href="#">Open in Maps</a>



<!-- A one second silent clip on endless repeat. Android keeps the screen
     awake while a video is playing, and unlike the Wake Lock API this
     also works over plain http, which is all an access point can offer. -->
<video id="ns" playsinline muted loop disableremoteplayback preload="auto">
<source type="video/webm" src="data:video/webm;base64,GkXfo59ChoEBQveBAULygQRC84EIQoKEd2VibUKHgQJChYECGFOAZwEAAAAAAAHoEU2bdLpNu4tTq4QVSalmU6yBoU27i1OrhBZUrmtTrIHYTbuMU6uEElTDZ1OsggEeTbuMU6uEHFO7a1OsggHS7AEAAAAAAABZAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAVSalmsirXsYMPQkBNgI1MYXZmNjAuMTYuMTAwV0GNTGF2ZjYwLjE2LjEwMESJiECPQAAAAAAAFlSua8GuAQAAAAAAADjXgQFzxYhhSmI+z/fJUpyBACK1nIN1bmSIgQCGhVZfVlA4g4EBI+ODhDuaygDgibCBQLqBQJqBAhJUw2f8c3OgY8CAZ8iaRaOHRU5DT0RFUkSHjUxhdmY2MC4xNi4xMDBzc9ZjwItjxYhhSmI+z/fJUmfIoUWjh0VOQ09ERVJEh5RMYXZjNjAuMzEuMTAyIGxpYnZweGfIoUWjiERVUkFUSU9ORIeTMDA6MDA6MDEuMDAwMDAwMDAwAB9DtnWu54EAo6mBAACA8AIAnQEqQABAAAJHCIWFiJmEiAyCAAZwPEJgCrIg9zAA/vxc0BxTu2uRu4+zgQC3iveBAfGCAZ/wgQM=">
<source type="video/mp4" src="data:video/mp4;base64,AAAAIGZ0eXBpc29tAAACAGlzb21pc28yYXZjMW1wNDEAAAMPbW9vdgAAAGxtdmhkAAAAAAAAAAAAAAAAAAAD6AAAA+gAAQAAAQAAAAAAAAAAAAAAAAEAAAAAAAAAAAAAAAAAAAABAAAAAAAAAAAAAAAAAABAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAgAAAjl0cmFrAAAAXHRraGQAAAADAAAAAAAAAAAAAAABAAAAAAAAA+gAAAAAAAAAAAAAAAAAAAAAAAEAAAAAAAAAAAAAAAAAAAABAAAAAAAAAAAAAAAAAABAAAAAAEAAAABAAAAAAAAkZWR0cwAAABxlbHN0AAAAAAAAAAEAAAPoAAAAAAABAAAAAAGxbWRpYQAAACBtZGhkAAAAAAAAAAAAAAAAAABAAAAAQABVxAAAAAAALWhkbHIAAAAAAAAAAHZpZGUAAAAAAAAAAAAAAABWaWRlb0hhbmRsZXIAAAABXG1pbmYAAAAUdm1oZAAAAAEAAAAAAAAAAAAAACRkaW5mAAAAHGRyZWYAAAAAAAAAAQAAAAx1cmwgAAAAAQAAARxzdGJsAAAAuHN0c2QAAAAAAAAAAQAAAKhhdmMxAAAAAAAAAAEAAAAAAAAAAAAAAAAAAAAAAEAAQABIAAAASAAAAAAAAAABFUxhdmM2MC4zMS4xMDIgbGlieDI2NAAAAAAAAAAAAAAAGP//AAAALmF2Y0MBQsAK/+EAF2dCwArZBCbARAAAAwAEAAADAAg8SJkgAQAEaMuMsgAAABBwYXNwAAAAAQAAAAEAAAAUYnRydAAAAAAAABTgAAAU4AAAABhzdHRzAAAAAAAAAAEAAAABAABAAAAAABxzdHNjAAAAAAAAAAEAAAABAAAAAQAAAAEAAAAUc3RzegAAAAAAAAKcAAAAAQAAABRzdGNvAAAAAAAAAAEAAAM/AAAAYnVkdGEAAABabWV0YQAAAAAAAAAhaGRscgAAAAAAAAAAbWRpcmFwcGwAAAAAAAAAAAAAAAAtaWxzdAAAACWpdG9vAAAAHWRhdGEAAAABAAAAAExhdmY2MC4xNi4xMDAAAAAIZnJlZQAAAqRtZGF0AAACfQYF//953EXpvebZSLeWLNgg2SPu73gyNjQgLSBjb3JlIDE2NCByMzEwOCAzMWUxOWY5IC0gSC4yNjQvTVBFRy00IEFWQyBjb2RlYyAtIENvcHlsZWZ0IDIwMDMtMjAyMyAtIGh0dHA6Ly93d3cudmlkZW9sYW4ub3JnL3gyNjQuaHRtbCAtIG9wdGlvbnM6IGNhYmFjPTAgcmVmPTMgZGVibG9jaz0xOjA6MCBhbmFseXNlPTB4MToweDExMSBtZT1oZXggc3VibWU9NyBwc3k9MSBwc3lfcmQ9MS4wMDowLjAwIG1peGVkX3JlZj0xIG1lX3JhbmdlPTE2IGNocm9tYV9tZT0xIHRyZWxsaXM9MSA4eDhkY3Q9MCBjcW09MCBkZWFkem9uZT0yMSwxMSBmYXN0X3Bza2lwPTEgY2hyb21hX3FwX29mZnNldD0tMiB0aHJlYWRzPTEgbG9va2FoZWFkX3RocmVhZHM9MSBzbGljZWRfdGhyZWFkcz0wIG5yPTAgZGVjaW1hdGU9MSBpbnRlcmxhY2VkPTAgYmx1cmF5X2NvbXBhdD0wIGNvbnN0cmFpbmVkX2ludHJhPTAgYmZyYW1lcz0wIHdlaWdodHA9MCBrZXlpbnQ9MjUwIGtleWludF9taW49MSBzY2VuZWN1dD00MCBpbnRyYV9yZWZyZXNoPTAgcmNfbG9va2FoZWFkPTQwIHJjPWFiciBtYnRyZWU9MSBiaXRyYXRlPTQgcmF0ZXRvbD0xLjAgcWNvbXA9MC42MCBxcG1pbj0wIHFwbWF4PTY5IHFwc3RlcD00IGlwX3JhdGlvPTEuNDAgYXE9MToxLjAwAIAAAAAXZYiEBbyYoAA7vycnJ1111111111114A=">
</video>

<script>
const $=i=>document.getElementById(i);
function pill(el,on,txt){el.textContent=txt;el.className='pill'+(on?' on':'');}
async function tick(){
 try{
  const d=await (await fetch('/api/data',{cache:'no-store'})).json();
  $('spd').textContent = d.fix ? Math.round(d.speed) : '--';
  $('tmp').innerHTML = (d.temp!==null? d.temp.toFixed(1):'--')+'<small>&deg;C</small>';
  $('hum').innerHTML = (d.hum!==null? Math.round(d.hum):'--')+'<small>%</small>';
  $('sat').textContent = d.sats;
  const bv=$('bat'); bv.innerHTML = d.batt.toFixed(2)+'<small>V</small>';
  bv.className='val'+(d.batt<d.battCrit?' bad':(d.batt<d.battLow?' warn':' ok'));
  pill($('pIgn'),d.ign,'IGN '+(d.ign?'ON':'off'));
  pill($('pNet'),d.net,'NET '+(d.net?d.rssi+' dBm':'--'));
  pill($('pGps'),d.fix,'GPS '+(d.gnss?(d.fix?'fix':'search'):'off'));
  const a=$('pAl'); a.textContent='ALARM '+(d.alarm?'ON':'off');
  a.className='pill'+(d.alarm?' al':'');
  $('fix').textContent = d.fix ? (d.lat.toFixed(5)+', '+d.lon.toFixed(5)+'  HDOP '+d.hdop.toFixed(1))
                               : (d.gnss?'searching for satellites':'GNSS is off');
  const m=$('map');
  if(d.fix){m.href='https://maps.google.com/?q='+d.lat.toFixed(6)+','+d.lon.toFixed(6);m.classList.remove('off');}
  else{m.href='#';m.classList.add('off');}
 }catch(e){$('fix').textContent='connection lost';}
}
tick();setInterval(tick,1000);

/* ---- menu sheet ---- */
const sheet=$('sheet');
function openMenu(o){
 sheet.hidden=!o;
 sheet.style.display = o ? 'flex' : 'none';   // belt and braces
}
openMenu(false);                              // start closed, whatever the markup says
$('menu').onclick=()=>openMenu(true);
$('close').onclick=()=>openMenu(false);
sheet.onclick=e=>{ if(e.target===sheet) openMenu(false); };
document.addEventListener('keydown',e=>{ if(e.key==='Escape') openMenu(false); });

/* ---- keep the phone screen on ---- */
let wl=null, awake=false;
async function keepOn(on){
 awake=on;
 $('awake').classList.toggle('act',on);
 try{localStorage.setItem('gateAwake',on?'1':'0');}catch(e){}
 if(on){
  try{ if('wakeLock' in navigator) wl=await navigator.wakeLock.request('screen'); }catch(e){}
  try{ await $('ns').play(); }catch(e){}
 }else{
  try{ if(wl){await wl.release(); wl=null;} }catch(e){}
  $('ns').pause();
 }
}
$('awake').onclick=()=>keepOn(!awake);

/* Chrome drops the wake lock and pauses the video when the tab goes to
   the background, so both are re-armed when it comes back. */
document.addEventListener('visibilitychange',()=>{
 if(document.visibilityState==='visible' && awake) keepOn(true);
});

/* On by default, and a first tap re-arms it in case autoplay was blocked. */
let want='1'; try{ want=localStorage.getItem('gateAwake') ?? '1'; }catch(e){}
keepOn(want==='1');
document.addEventListener('touchstart',function once(){
 if(awake) $('ns').play().catch(()=>{});
 document.removeEventListener('touchstart',once);
},{passive:true});
</script></body></html>
)HTML";

static const char PAGE_SET[] PROGMEM = R"HTML(
<!doctype html><html lang="en"><head>
<meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover">
<title>GATE settings</title>
<style>
:root{--bg:#0d1117;--card:#161b22;--line:#272e38;--fg:#e6edf3;--dim:#8b949e;--acc:#58a6ff;--bad:#f85149}
*{box-sizing:border-box}
body{margin:0;background:var(--bg);color:var(--fg);font:16px/1.4 -apple-system,system-ui,Roboto,sans-serif;
     padding:env(safe-area-inset-top) 0 40px}
header{display:flex;align-items:center;gap:12px;padding:14px 18px;border-bottom:1px solid var(--line)}
a.back{color:var(--dim);text-decoration:none;font-size:20px}
h1{font-size:15px;margin:0;letter-spacing:2px}
form{padding:14px}
fieldset{border:1px solid var(--line);border-radius:14px;background:var(--card);margin:0 0 14px;padding:14px}
legend{font-size:10px;letter-spacing:1.5px;color:var(--dim);text-transform:uppercase;padding:0 6px}
label{display:block;margin:12px 0 5px;font-size:12px;color:var(--dim)}
input[type=text],input[type=password],input[type=number]{width:100%;padding:12px;border-radius:10px;
  border:1px solid var(--line);background:#0b0f14;color:var(--fg);font-size:16px}
.row{display:flex;align-items:center;gap:10px;margin-top:14px}
.row input{width:22px;height:22px}
button{width:100%;padding:14px;border:0;border-radius:12px;background:var(--acc);color:#04121f;
  font-size:16px;font-weight:600;margin-top:6px}
button.sec{background:transparent;border:1px solid var(--bad);color:var(--bad);margin-top:10px}
.hint{font-size:11px;color:var(--dim);margin-top:6px}
#msg{text-align:center;padding:10px;font-size:13px;color:var(--acc)}
.bar{height:8px;border-radius:99px;background:#0b0f14;border:1px solid var(--line);margin-top:12px;overflow:hidden}
.fill{height:100%;width:0;background:var(--acc);transition:width .2s}
table{width:100%;border-collapse:collapse;font-size:13px}
td{padding:6px 0;border-bottom:1px solid var(--line)}
td:first-child{color:var(--dim)}
td:last-child{text-align:right;font-variant-numeric:tabular-nums}
</style></head><body>
<header><a class="back" href="/">&#8592;</a><h1>SETTINGS</h1>
 <a class="back" href="/control" style="margin-left:auto;font-size:13px">control</a>
 <a class="back" href="/log" style="font-size:13px">log</a></header>
<div id="msg"></div>
<form id="f">
 <fieldset><legend>Phone and SIM</legend>
  <label>Admin number, only this one may send commands</label>
  <input type="text" name="admin" id="admin" placeholder="+49...">
  <label>SIM PIN, leave empty if the card has none</label>
  <input type="text" name="pin" id="pin" inputmode="numeric">
 </fieldset>
 <fieldset><legend>Wi-Fi access point</legend>
  <label>Network name</label><input type="text" name="ssid" id="ssid">
  <label>Password, at least 8 characters</label>
  <input type="password" name="wpass" id="wpass">
  <div class="hint">Changing these takes effect after a restart.</div>
 </fieldset>
 <fieldset><legend>App (Bluetooth)</legend>
  <label>Pairing PIN, exactly 6 digits</label>
  <input type="text" name="blepin" id="blepin" inputmode="numeric" maxlength="6">
  <div class="hint">Takes effect after a restart. Phones that are already paired stay paired.</div>
 </fieldset>
 <fieldset><legend>Alarm</legend>
  <label>Shocks needed to trigger, 1 to 10</label>
  <input type="number" name="vibev" id="vibev" min="1" max="10">
  <label>Entry delay in seconds, 0 disables it</label>
  <input type="number" name="entry" id="entry" min="0" max="900">
  <label>Report interval while alarmed, minutes</label>
  <input type="number" name="asms" id="asms" min="1" max="60">
  <label>No alarm this long after the key goes off, minutes</label>
  <input type="number" name="armdel" id="armdel" min="0" max="240">
  <label>Alarm ends after this long without motion, minutes</label>
  <input type="number" name="aquiet" id="aquiet" min="1" max="240">
 </fieldset>
 <fieldset><legend>Power and door</legend>
  <label>Inbox check interval, minutes</label>
  <input type="number" name="check" id="check" min="15" max="720">
  <label>With bad coverage, try again after hours (0 = only when the bike moves)</label>
  <input type="number" name="covretry" id="covretry" min="0" max="168">
  <label>Low battery warning, volts</label>
  <input type="number" name="battlo" id="battlo" min="9" max="13" step="0.1">
  <label>Critical battery, volts</label>
  <input type="number" name="battcr" id="battcr" min="9" max="13" step="0.1">
  <div class="hint">Below the warning level GATE sends one SMS and then only wakes on motion or ignition, until the battery is charged.</div>
  <div class="row"><input type="checkbox" name="gauto" id="gauto"><span>Open the garage door automatically</span></div>
  <div class="row"><input type="checkbox" name="wifiign" id="wifiign"><span>Start Wi-Fi with the ignition</span></div>
 </fieldset>
 <button type="submit">Save</button>
</form>

<form id="u" style="padding:0 14px">
 <fieldset><legend>Firmware update</legend>
  <div class="hint" id="fwinfo">&nbsp;</div>
  <label>Select GATE_vX.Y.Z.bin from the release (not the _full image)</label>
  <input type="file" id="bin" accept=".bin" style="width:100%;margin-top:6px">
  <div class="bar" id="barwrap" style="display:none"><div class="fill" id="fill"></div></div>
  <button type="submit" id="ub">Upload and install</button>
  <div class="hint">The board restarts on its own. Do not switch it off during the upload.</div>
 </fieldset>
</form>

<div style="padding:0 14px 30px">
 <fieldset><legend>Device</legend>
  <table id="dev"></table>
 </fieldset>
 <button type="button" class="sec" id="rb">Restart the tracker</button>
</div>
<script>
const $=i=>document.getElementById(i);
const F=['admin','pin','ssid','wpass','blepin','vibev','entry','asms','check','covretry','battlo','battcr','armdel','aquiet'];
async function load(){
 const d=await (await fetch('/api/settings')).json();
 F.forEach(k=>{if($(k))$(k).value=d[k];});
 $('gauto').checked=d.gauto; $('wifiign').checked=d.wifiign;
 const ago=v=>v<0?'never':(v<60?v+' min ago':Math.round(v/60)+' h ago');
 $('dev').innerHTML =
  row('Serial number',d.serial)+row('Bluetooth name','GATE_'+d.serial)+
  row('Firmware',d.fw+' ('+d.hw+')')+row('CPU cores',d.cores)+
  row('Free heap',d.heap+' kB')+row('Sketch size',d.sketch+' kB')+
  row('Free for update',d.free+' kB')+row('Build',d.build)+
  row('Total runtime',Math.round(d.uptime/60)+' h')+
  row('Wakes timer / motion / key',d.wkTimer+' / '+d.wkMotion+' / '+d.wkIgn)+
  row('SMS received / sent',d.smsIn+' / '+d.smsOut)+
  row('Times without coverage',d.nonet)+
  row('Last registration',ago(d.lastNet))+
  row('Last message handled',ago(d.lastSms))+
  row('Coverage here',d.cov)+row('Low battery latch',d.lowBatt?'set':'no')+
  row('SMS waiting for coverage',d.outbox);
 $('fwinfo').textContent='Current build '+d.build;
}
function row(a,b){return '<tr><td>'+a+'</td><td>'+b+'</td></tr>';}
$('f').onsubmit=async e=>{
 e.preventDefault();
 const p=new URLSearchParams();
 F.forEach(k=>p.append(k,$(k).value));
 p.append('gauto',$('gauto').checked?'1':'0');
 p.append('wifiign',$('wifiign').checked?'1':'0');
 const r=await fetch('/api/settings',{method:'POST',body:p});
 let ok=false; try{ok=(await r.json()).ok;}catch(e){}
 $('msg').textContent = ok ? 'saved' : 'save failed (busy, try again)';
 setTimeout(()=>$('msg').textContent='',2500);
};
$('rb').onclick=async()=>{ if(confirm('Restart now?')){ await fetch('/api/reboot',{method:'POST'});
 $('msg').textContent='restarting'; } };

$('u').onsubmit=e=>{
 e.preventDefault();
 const f=$('bin').files[0];
 if(!f){$('msg').textContent='pick a .bin file first';return;}
 $('barwrap').style.display='block'; $('ub').disabled=true;
 const fd=new FormData(); fd.append('f',f,f.name);
 const x=new XMLHttpRequest();
 x.upload.onprogress=ev=>{ if(ev.lengthComputable)
   $('fill').style.width=Math.round(ev.loaded/ev.total*100)+'%'; };
 x.onload=()=>{
   let ok=false,m=''; try{const r=JSON.parse(x.responseText);ok=r.ok;m=r.msg||'';}catch(e){}
   $('msg').textContent = ok ? 'installed, the board is restarting' : 'update failed '+m;
   $('ub').disabled=false;
 };
 x.onerror=()=>{ $('msg').textContent='upload aborted'; $('ub').disabled=false; };
 x.open('POST','/api/update'); x.send(fd);
};
load();
</script></body></html>
)HTML";


static const char PAGE_LOG[] PROGMEM = R"HTML(
<!doctype html><html lang="en"><head>
<meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover">
<title>GATE log</title>
<style>
:root{--bg:#0d1117;--card:#161b22;--line:#272e38;--fg:#e6edf3;--dim:#8b949e;--acc:#58a6ff;
      --ok:#3fb950;--warn:#d29922;--bad:#f85149;--mag:#bc8cff;--blu:#6cb6ff}
*{box-sizing:border-box}
body{margin:0;background:var(--bg);color:var(--fg);font:16px/1.4 -apple-system,system-ui,Roboto,sans-serif;
     height:100vh;display:flex;flex-direction:column;padding-top:env(safe-area-inset-top)}
header{display:flex;align-items:center;gap:10px;padding:12px 14px;border-bottom:1px solid var(--line)}
a.back{color:var(--dim);text-decoration:none;font-size:20px}
h1{font-size:14px;margin:0;letter-spacing:2px;flex:1}
button{background:transparent;border:1px solid var(--line);color:var(--dim);border-radius:8px;
       padding:6px 10px;font-size:12px;font-family:inherit}
button.act{color:var(--acc);border-color:var(--acc)}
#f{display:flex;gap:6px;padding:8px 14px;overflow-x:auto}
#f button{white-space:nowrap}
pre{flex:1;margin:0;padding:10px 14px 30px;overflow:auto;font:12px/1.45 ui-monospace,Menlo,Consolas,monospace;
    white-space:pre-wrap;word-break:break-word;-webkit-overflow-scrolling:touch}
.l-OK{color:var(--ok)} .l-WARN{color:var(--warn)} .l-ERR{color:var(--bad)}
.l-SMS{color:var(--mag)} .l-GPS{color:var(--blu)} .l-VIB{color:var(--warn)}
.l-INFO{color:var(--fg)} .t{color:var(--dim)}
</style></head><body>
<header><a class="back" href="/">&#8592;</a><h1>LOG</h1>
 <a class="back" href="/control" style="font-size:13px">control</a>
 <button id="auto" class="act">auto</button><button id="clr">clear</button></header>
<div id="f">
 <button class="act" data-f="">all</button><button data-f="ERR">errors</button>
 <button data-f="WARN">warnings</button><button data-f="SMS">sms</button>
 <button data-f="GPS">gps</button><button data-f="VIB">motion</button>
</div>
<pre id="out">connecting</pre>
<script>
const $=i=>document.getElementById(i);
let from=0, auto=true, filt='', lines=[];
function render(){
 const out=$('out');
 const use=filt?lines.filter(l=>l.tag===filt):lines;
 out.innerHTML=use.map(l=>'<span class="t">'+l.time+'</span> <span class="l-'+l.tag+'">'
   +l.tag.padEnd(4)+'</span> '+l.msg.replace(/[<>&]/g,c=>({'<':'&lt;','>':'&gt;','&':'&amp;'}[c]))).join('\n')
   || 'nothing to show';
 if(auto) out.scrollTop=out.scrollHeight;
}
function parse(s){
 const m=s.match(/^(\S+)\s+(\S+)\s?(.*)$/);
 return m?{time:m[1],tag:m[2],msg:m[3]}:{time:'',tag:'INFO',msg:s};
}
let busy=false;
async function tick(){
 if(busy) return;                              // never two requests at once
 busy=true;
 try{
  const d=await (await fetch('/api/log?from='+from,{cache:'no-store'})).json();
  if(d.from>from && from!==0) lines=[];        // buffer wrapped, start over
  d.lines.forEach(s=>lines.push(parse(s)));
  if(lines.length>400) lines=lines.slice(-400);
  from=(d.next!==undefined)?d.next:d.head;
  if(d.lines.length) render();
 }catch(e){}
 busy=false;
}
$('auto').onclick=()=>{auto=!auto;$('auto').classList.toggle('act',auto);};
$('clr').onclick=()=>{lines=[];render();};
document.querySelectorAll('#f button').forEach(b=>b.onclick=()=>{
 document.querySelectorAll('#f button').forEach(x=>x.classList.remove('act'));
 b.classList.add('act'); filt=b.dataset.f; render();
});
tick();setInterval(tick,1200);
</script></body></html>
)HTML";


static const char PAGE_CTRL[] PROGMEM = R"HTML(
<!doctype html><html lang="en"><head>
<meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover">
<title>GATE control</title>
<style>
:root{--bg:#0d1117;--card:#161b22;--line:#272e38;--fg:#e6edf3;--dim:#8b949e;
      --acc:#58a6ff;--ok:#3fb950;--bad:#f85149;--warn:#d29922}
*{box-sizing:border-box;-webkit-tap-highlight-color:transparent}
body{margin:0;background:var(--bg);color:var(--fg);font:16px/1.4 -apple-system,system-ui,Roboto,sans-serif;
     padding:env(safe-area-inset-top) 0 40px}
header{display:flex;align-items:center;gap:12px;padding:14px 18px;border-bottom:1px solid var(--line)}
a.back{color:var(--dim);text-decoration:none;font-size:20px}
h1{font-size:14px;margin:0;letter-spacing:2px;flex:1}
.state{display:flex;gap:8px;padding:10px 14px;flex-wrap:wrap}
.pill{font-size:11px;padding:4px 9px;border-radius:99px;border:1px solid var(--line);color:var(--dim)}
.pill.on{color:var(--ok);border-color:var(--ok)}
.pill.al{color:var(--bad);border-color:var(--bad)}
section{padding:0 14px 6px}
.lab{font-size:10px;letter-spacing:1.5px;color:var(--dim);text-transform:uppercase;margin:16px 0 8px}
.grid{display:grid;grid-template-columns:repeat(2,1fr);gap:9px}
button{padding:14px 8px;border-radius:12px;border:1px solid var(--line);background:var(--card);
  color:var(--fg);font-size:14px;font-family:inherit}
button:active{border-color:var(--acc);color:var(--acc)}
button[disabled]{opacity:.4}
button.warn{border-color:#4a3a12;color:var(--warn)}
button.danger{border-color:#4a1f1f;color:var(--bad)}
.wide{grid-column:1 / -1}
#reply{text-align:center;font-size:13px;color:var(--acc);min-height:20px;padding:14px}
</style></head><body>
<header><a class="back" href="/">&#8592;</a><h1>CONTROL</h1>
 <a class="back" href="/log" style="font-size:13px">log</a>
 <a class="back" href="/settings" style="font-size:13px">settings</a></header>

<div class="state">
 <span class="pill" id="pIgn">IGN</span><span class="pill" id="pNet">NET</span>
 <span class="pill" id="pGps">GPS</span><span class="pill" id="pAl">ALARM</span>
 <span class="pill" id="pDoor">DOOR</span>
</div>

<section>
 <div class="lab">Garage door</div>
 <div class="grid">
  <button data-c="GATE">Single pulse</button>
  <button data-c="GATE AUTO">1 s pulse every 3 s</button>
  <button data-c="GATE STOP" class="wide">Stop repeating</button>
  <button data-c="SW2" class="wide">Second remote button</button>
 </div>

 <div class="lab">Position</div>
 <div class="grid">
  <button data-c="GPS ON">GNSS on</button>
  <button data-c="GPS OFF">GNSS off</button>
  <button data-c="LOCATE" class="wide">Wait for a fix, 30 s</button>
 </div>

 <div class="lab">Alarm</div>
 <div class="grid">
  <button data-c="ALARM ON" class="warn">Arm now</button>
  <button data-c="ALARM OFF">Disarm</button>
  <button data-c="BUZZER">Buzzer</button>
 </div>

 <div class="lab">Network</div>
 <div class="grid">
  <button data-c="MODEM ON">Start the modem</button>
  <button data-c="BALANCE">Check credit</button>
  <button data-c="TESTSMS" class="wide">Send a status SMS to the admin number</button>
 </div>

 <div class="lab">Power</div>
 <div class="grid">
  <button data-c="LOWBATT RESET">Clear low battery</button>
  <button data-c="COVERAGE RESET">Clear coverage state</button>
  <button data-c="BLE FORGET" class="wide danger">Remove all paired phones</button>
  <button data-c="SLEEP" class="danger">Sleep now</button>
  <button data-c="REBOOT" class="danger">Restart</button>
 </div>
</section>
<div id="reply">&nbsp;</div>

<script>
const $=i=>document.getElementById(i);
function pill(el,on,txt,cls){el.textContent=txt;el.className='pill'+(on?(cls||' on'):'');}
let lastReply='';
async function tick(){
 try{
  const d=await (await fetch('/api/data',{cache:'no-store'})).json();
  pill($('pIgn'),d.ign,'IGN '+(d.ign?'ON':'off'));
  pill($('pNet'),d.net,'NET '+(d.net?d.rssi+' dBm':'--'));
  pill($('pGps'),d.fix,'GPS '+(d.gnss?(d.fix?d.sats+' sat':'search'):'off'));
  pill($('pAl'),d.alarm,'ALARM '+(d.alarm?'ON':'off'),' al');
  pill($('pDoor'),d.gate,'DOOR '+(d.gate?'repeating':'idle'));
  if(d.reply && d.reply!==lastReply){ lastReply=d.reply; $('reply').textContent=d.reply; }
  document.querySelectorAll('button[data-c]').forEach(b=>b.disabled=d.busy);
 }catch(e){ $('reply').textContent='no connection'; }
}
document.querySelectorAll('button[data-c]').forEach(b=>b.onclick=async()=>{
 const c=b.dataset.c;
 if((c==='SLEEP'||c==='REBOOT'||c==='BLE FORGET') && !confirm(c+'?')) return;
 $('reply').textContent='sending '+c;
 document.querySelectorAll('button[data-c]').forEach(x=>x.disabled=true);
 try{
  const p=new URLSearchParams(); p.append('c',c);
  const r=await (await fetch('/api/cmd',{method:'POST',body:p})).json();
  if(!r.ok) $('reply').textContent=r.msg||'rejected';
 }catch(e){ $('reply').textContent='no connection'; }
 setTimeout(tick,600);
});
tick();setInterval(tick,1200);
</script></body></html>
)HTML";

#endif  // GATE_PAGES_H