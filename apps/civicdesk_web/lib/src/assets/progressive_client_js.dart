/// Ultra-compact, strict-CSP, zero-storage external progressive enhancement JS.
///
/// Powers:
/// 1. Strictly scoped Quick Exit (`weather.gov` + triple-Shift + DOM wipe)
/// 2. RAM-only Theme Switcher (`System` | `Solar Auto` via offline NOAA math | `Light` | `Dark`)
/// 3. Local RFC 5545 `.ics` Deadline Calculator with split OregonStatutoryCalendar
///    (ORS 187.010 + ORS 174.120 Friday-after-Thanksgiving variance) & FederalPostalCalendar
/// 4. Print hardening (`beforeprint` / `afterprint` drawer expansion)
/// 5. Local clipboard copy for Printable Legal Cover Slips
/// 6. WAI-ARIA Tablist Branch Switcher on single-URL safety routes
library;

/// Tiny (~270B raw) synchronous `<head>` init script loaded via strict CSP
/// (`script-src 'self'`, zero inline `<script>`). Restores the current tab's
/// ephemeral `window.name` theme token before first paint (zero FOUC, zero
/// `localStorage`/`sessionStorage`/cookies).
const String themeInitClientJs = r'''(function(){
"use strict";
try{
document.documentElement.setAttribute("data-cd-js","true");
var n=window.name||"",t=n==="cd-theme:dark"||n==="cd-theme:solar:dark"?"dark":n==="cd-theme:light"||n==="cd-theme:solar:light"?"light":"";
if(!t)return;
document.documentElement.setAttribute("data-theme",t);
var m=document.querySelector('meta[name="color-scheme"]');
if(m)m.setAttribute("content",t);
}catch(_e){}
})();
''';

const String progressiveClientJs = r'''(function(){
"use strict";
document.documentElement.setAttribute("data-cd-js","true");
function wipeVaultDom(){
if(window.__cdVaultWipe)try{window.__cdVaultWipe();}catch(_e){}
document.querySelectorAll("[data-cd-packet] input,[data-cd-packet] textarea,[data-cd-packet] select,[data-cd-date-input]").forEach(function(el){
if(el.type==="checkbox")el.checked=false;else el.value="";
});
}
window.addEventListener("pageshow",function(ev){if(ev&&ev.persisted)wipeVaultDom();});
var exitLinks=Array.prototype.slice.call(document.querySelectorAll("[data-cd-exit]"));
if(exitLinks.length>0){
var dest=exitLinks[0].getAttribute("href")||"https://www.weather.gov";
var triggerExit=function(ev){
if(ev)ev.preventDefault();
wipeVaultDom();
if(navigator.clipboard&&navigator.clipboard.writeText)try{navigator.clipboard.writeText("").catch(function(){});}catch(_e){}
try{window.name="";}catch(_e){}
try{history.replaceState(null,"","/");}catch(_e){}
document.title="Weather";
if(document.body)document.body.textContent="";
window.location.replace(dest);
};
exitLinks.forEach(function(el){el.addEventListener("click",triggerExit);});
window.addEventListener("pagehide",wipeVaultDom);
window.addEventListener("pageshow",wipeVaultDom);
var shiftTimes=[];
window.addEventListener("keydown",function(ev){
if(ev.key!=="Shift"){shiftTimes=[];return;}
if(ev.repeat)return;
var now=Date.now();
shiftTimes=shiftTimes.filter(function(t){return now-t<1500;});
shiftTimes.push(now);
if(shiftTimes.length>=3)triggerExit();
});
}
var TZ_COORDS={
"America/Los_Angeles":[44.9429,-123.0351],
"America/Boise":[43.6150,-116.2023],
"America/Denver":[39.7392,-104.9903],
"America/Phoenix":[33.4484,-112.0740],
"America/Chicago":[41.8781,-87.6298],
"America/New_York":[40.7128,-74.0060],
"America/Anchorage":[61.2181,-149.9003],
"Pacific/Honolulu":[21.3069,-157.8583],
"America/Puerto_Rico":[18.4655,-66.1057],
"America/Vancouver":[49.2827,-123.1207],
"America/Toronto":[43.6532,-79.3832],
"Europe/London":[51.5072,-0.1276],
"Europe/Berlin":[52.5200,13.4050],
"Asia/Tokyo":[35.6762,139.6503],
"Australia/Sydney":[-33.8688,151.2093]
};
function resolveSolarCoords(latFallback,lonFallback){
try{
var tz=Intl.DateTimeFormat().resolvedOptions().timeZone;
if(tz&&TZ_COORDS[tz])return TZ_COORDS[tz];
}catch(_e){}
var offsetMin=-new Date().getTimezoneOffset();
if(isFinite(offsetMin)){
var lon=Math.max(-180,Math.min(180,offsetMin/4));
return [latFallback,lon];
}
return [latFallback,lonFallback];
}
function computeSunUtcForDay(y,m,d,lat,lon){
var dayStart=Date.UTC(y,m,d);
var jan1=Date.UTC(y,0,1);
var doy=Math.floor((dayStart-jan1)/86400000)+1;
var g=(2*Math.PI/365)*(doy-1);
var eq=229.18*(0.000075+0.001868*Math.cos(g)-0.032077*Math.sin(g)-0.014615*Math.cos(2*g)-0.040849*Math.sin(2*g));
var decl=0.006918-0.399912*Math.cos(g)+0.070257*Math.sin(g)-0.006758*Math.cos(2*g)+0.000907*Math.sin(2*g)-0.002697*Math.cos(3*g)+0.00148*Math.sin(3*g);
var rad=Math.PI/180;
var latR=lat*rad;
var cosHa=(Math.cos(90.833*rad)/(Math.cos(latR)*Math.cos(decl)))-Math.tan(latR)*Math.tan(decl);
if(cosHa>1)return {sunrise:null,sunset:null,polarNight:true};
if(cosHa<-1)return {sunrise:null,sunset:null,polarNight:false};
var ha=Math.acos(cosHa)/rad;
var riseMin=720-4*(lon+ha)-eq;
var setMin=720-4*(lon-ha)-eq;
return {sunrise:dayStart+Math.round(riseMin*60000),sunset:dayStart+Math.round(setMin*60000),polarNight:false};
}
function evaluateSolarNow(nowMs,lat,lon){
var localApprox=new Date(nowMs+Math.round(lon*4)*60000);
var y=localApprox.getUTCFullYear(),m=localApprox.getUTCMonth(),d=localApprox.getUTCDate();
var sun=computeSunUtcForDay(y,m,d,lat,lon);
if(sun.sunrise===null||sun.sunset===null){
return {isNight:sun.polarNight,nextMs:nowMs+21600000,sunrise:null,sunset:null};
}
var isDay=nowMs>=sun.sunrise&&nowMs<sun.sunset;
var nextMs;
if(nowMs<sun.sunrise){nextMs=sun.sunrise;}
else if(nowMs<sun.sunset){nextMs=sun.sunset;}
else{
var nextDay=new Date(Date.UTC(y,m,d+1));
var tom=computeSunUtcForDay(nextDay.getUTCFullYear(),nextDay.getUTCMonth(),nextDay.getUTCDate(),lat,lon);
nextMs=tom.sunrise!==null?tom.sunrise:nowMs+43200000;
}
return {isNight:!isDay,nextMs:nextMs,sunrise:sun.sunrise,sunset:sun.sunset};
}
function formatLocalClock(ms){
try{
return new Intl.DateTimeFormat("en-US",{hour:"numeric",minute:"2-digit"}).format(new Date(ms));
}catch(_e){
return new Date(ms).toTimeString().slice(0,5);
}
}
function readTabThemeMode(){
try{
var n=window.name||"";
if(n==="cd-theme:light")return "light";
if(n==="cd-theme:dark")return "dark";
if(n==="cd-theme:solar:light"||n==="cd-theme:solar:dark")return "solar";
}catch(_e){}
return "system";
}
function writeTabThemeState(mode,applied){
try{
if(mode==="system"){
if((window.name||"").indexOf("cd-theme:")===0)window.name="";
}else if(mode==="light"||mode==="dark"){
window.name="cd-theme:"+mode;
}else if(mode==="solar"){
window.name="cd-theme:solar:"+(applied==="dark"?"dark":"light");
}
}catch(_e){}
}
var themeMenu=document.querySelector("[data-cd-theme-menu]");
if(themeMenu){
var themeLabelEl=themeMenu.querySelector("[data-cd-theme-label]");
var themeStatusEl=themeMenu.querySelector("[data-cd-theme-status]");
var themeButtons=Array.prototype.slice.call(themeMenu.querySelectorAll("[data-cd-theme-choice]"));
var metaCs=document.querySelector('meta[name="color-scheme"]');
var defaultLat=parseFloat(themeMenu.getAttribute("data-cd-solar-lat")||"44.9429");
var defaultLon=parseFloat(themeMenu.getAttribute("data-cd-solar-lon")||"-123.0351");
var activeMode="system";
var solarTimer=null;
function clearSolarTimer(){if(solarTimer!==null){clearTimeout(solarTimer);solarTimer=null;}}
function setSchemeMeta(val){if(metaCs)metaCs.setAttribute("content",val);}
function applyThemeMode(mode){
activeMode=mode;
clearSolarTimer();
var root=document.documentElement;
if(mode==="system"){
root.removeAttribute("data-theme");
setSchemeMeta("light dark");
writeTabThemeState("system","");
if(themeLabelEl)themeLabelEl.textContent="Theme: System";
if(themeStatusEl)themeStatusEl.textContent="Following device setting (not saved).";
}else if(mode==="light"){
root.setAttribute("data-theme","light");
setSchemeMeta("light");
writeTabThemeState("light","light");
if(themeLabelEl)themeLabelEl.textContent="Theme: Light";
if(themeStatusEl)themeStatusEl.textContent="Light mode for this tab only (not saved).";
}else if(mode==="dark"){
root.setAttribute("data-theme","dark");
setSchemeMeta("dark");
writeTabThemeState("dark","dark");
if(themeLabelEl)themeLabelEl.textContent="Theme: Dark";
if(themeStatusEl)themeStatusEl.textContent="Dark mode for this tab only (not saved).";
}else if(mode==="solar"){
var coords=resolveSolarCoords(defaultLat,defaultLon);
var nowMs=Date.now();
var snap=evaluateSolarNow(nowMs,coords[0],coords[1]);
var applied=snap.isNight?"dark":"light";
root.setAttribute("data-theme",applied);
setSchemeMeta(applied);
writeTabThemeState("solar",applied);
if(themeLabelEl)themeLabelEl.textContent="Theme: Solar";
if(themeStatusEl){
var nextLabel=snap.isNight?"Sunrise":"Sunset";
themeStatusEl.textContent="Solar Auto ("+(snap.isNight?"Dark":"Light")+" · "+nextLabel+" "+formatLocalClock(snap.nextMs)+", not saved).";
}
var delay=Math.max(1000,Math.min(86400000,(snap.nextMs-nowMs)+1000));
solarTimer=setTimeout(function(){if(activeMode==="solar")applyThemeMode("solar");},delay);
}
themeButtons.forEach(function(b){
b.setAttribute("aria-pressed",b.getAttribute("data-cd-theme-choice")===mode?"true":"false");
});
}
var initialMode=readTabThemeMode();
if(initialMode!=="system")applyThemeMode(initialMode);
themeButtons.forEach(function(btn){
btn.addEventListener("click",function(){
applyThemeMode(btn.getAttribute("data-cd-theme-choice")||"system");
themeMenu.open=false;
var trig=themeMenu.querySelector("summary");
if(trig)trig.focus();
});
});
document.addEventListener("keydown",function(ev){
if(ev.key==="Escape"&&themeMenu.open){
themeMenu.open=false;
var trig=themeMenu.querySelector("summary");
if(trig)trig.focus();
}
});
document.addEventListener("click",function(ev){
if(themeMenu.open&&!themeMenu.contains(ev.target))themeMenu.open=false;
});
document.addEventListener("visibilitychange",function(){
if(!document.hidden&&activeMode==="solar")applyThemeMode("solar");
});
window.addEventListener("pageshow",function(){
var tabMode=readTabThemeMode();
if(tabMode!==activeMode||tabMode==="solar")applyThemeMode(tabMode);
});
themeMenu.setAttribute("data-cd-theme-enhanced","true");
}
function formatIcsDate(d){
return ""+d.getUTCFullYear()+String(d.getUTCMonth()+1).padStart(2,"0")+String(d.getUTCDate()).padStart(2,"0");
}
function formatUtcTimestamp(d){
return d.toISOString().replace(/[-:]/g,"").replace(/\.\d+Z$/,"Z");
}
function formatLocalInputDate(d){
return d.getFullYear()+"-"+String(d.getMonth()+1).padStart(2,"0")+"-"+String(d.getDate()).padStart(2,"0");
}
function parseInputDateUtc(val){
if(!val)return null;
var parts=val.split("-");
if(parts.length!==3)return null;
var y=Number(parts[0]),m=Number(parts[1]),day=Number(parts[2]);
if(!y||!m||!day)return null;
var dt=new Date(Date.UTC(y,m-1,day));
if(dt.getUTCFullYear()!==y||dt.getUTCMonth()!==m-1||dt.getUTCDate()!==day)return null;
return dt;
}
function isDateOutOfBounds(baseDate){
var diffDays=(baseDate.getTime()-Date.now())/86400000;
return diffDays<-366||diffDays>1826;
}
function nthWeekdayUtc(year,monthZero,weekday,nth){
var first=new Date(Date.UTC(year,monthZero,1));
var offset=(weekday-first.getUTCDay()+7)%7;
return 1+offset+(nth-1)*7;
}
function lastMondayOfMayUtc(year){
var last=new Date(Date.UTC(year,4,31));
return 31-((last.getUTCDay()-1+7)%7);
}
function observedFixedDay(year,monthZero,day){
var dt=new Date(Date.UTC(year,monthZero,day));
var wd=dt.getUTCDay();
if(wd===6)dt.setUTCDate(dt.getUTCDate()-1);
else if(wd===0)dt.setUTCDate(dt.getUTCDate()+1);
return dt;
}
function sameUtcDay(a,b){
return a.getUTCFullYear()===b.getUTCFullYear()&&a.getUTCMonth()===b.getUTCMonth()&&a.getUTCDate()===b.getUTCDate();
}
function isObservedFixed(d,monthZero,day){
var y=d.getUTCFullYear();
if(sameUtcDay(d,observedFixedDay(y,monthZero,day)))return true;
if(monthZero===0&&day===1&&sameUtcDay(d,observedFixedDay(y+1,0,1)))return true;
if(monthZero===11&&day===25&&sameUtcDay(d,observedFixedDay(y-1,11,25)))return true;
return false;
}
function isSharedTenHolidayUtc(d){
var y=d.getUTCFullYear(),m=d.getUTCMonth(),day=d.getUTCDate();
if(isObservedFixed(d,0,1)||isObservedFixed(d,5,19)||isObservedFixed(d,6,4)||isObservedFixed(d,10,11)||isObservedFixed(d,11,25))return true;
if(m===0&&day===nthWeekdayUtc(y,0,1,3))return true;
if(m===1&&day===nthWeekdayUtc(y,1,1,3))return true;
if(m===4&&day===lastMondayOfMayUtc(y))return true;
if(m===8&&day===nthWeekdayUtc(y,8,1,1))return true;
if(m===10&&day===nthWeekdayUtc(y,10,4,4))return true;
return false;
}
function isFridayAfterThanksgivingUtc(d){
return d.getUTCMonth()===10&&d.getUTCDate()===nthWeekdayUtc(d.getUTCFullYear(),10,4,4)+1;
}
function isColumbusDayUtc(d){
return d.getUTCMonth()===9&&d.getUTCDate()===nthWeekdayUtc(d.getUTCFullYear(),9,1,2);
}
function isStateHolidayUtc(d,jur){
if(isSharedTenHolidayUtc(d))return true;
if(jur==="us-wa")return isFridayAfterThanksgivingUtc(d);
if(jur==="us-ut")return isObservedFixed(d,6,24)||isColumbusDayUtc(d);
return false;
}
function isPostalHolidayUtc(d){
return isSharedTenHolidayUtc(d)||isColumbusDayUtc(d);
}
function addCalendarDays(baseDate,days){
var d=new Date(baseDate.getTime());
d.setUTCDate(d.getUTCDate()+days);
return d;
}
function addWorkingDays(baseDate,days,jur){
var d=new Date(baseDate.getTime());
var added=0;
while(added<days){
d.setUTCDate(d.getUTCDate()+1);
var wd=d.getUTCDay();
if(wd===0||wd===6)continue;
if(jur&&isStateHolidayUtc(d,jur))continue;
added++;
}
return d;
}
function checkedDaysRadio(id){
return id?document.querySelector('input[data-cd-days-radio="'+id+'"]:checked'):null;
}
function rollToCourtDay(d,jur){
var c=new Date(d.getTime());
while(c.getUTCDay()===0||c.getUTCDay()===6||isStateHolidayUtc(c,jur||"us-or"))c.setUTCDate(c.getUTCDate()+1);
return c;
}
function rollToNightBeforeCourtDay(d,jur){
var c=new Date(d.getTime());
var wd=c.getUTCDay();
if(wd!==0&&wd!==6&&!isStateHolidayUtc(c,jur||"us-or"))return c;
var nextCourt=rollToCourtDay(c,jur);
return addCalendarDays(nextCourt,-1);
}
function computeCalendarCourtTarget(base,days,mailExtra,jur){
if((jur||"us-or")==="us-or"&&days>0&&days<7){
var b=addWorkingDays(base,days,jur);
return mailExtra>0?rollToCourtDay(addCalendarDays(b,mailExtra),jur):b;
}
return rollToCourtDay(addCalendarDays(base,days+mailExtra),jur);
}
function computeTargetDate(inputEl,overrideDays,overrideUnit){
var base=parseInputDateUtc(inputEl.value);
if(!base)return {error:"missing",target:null};
if(isDateOutOfBounds(base))return {error:"bounds",target:null};
var id=inputEl.id;
var jur=inputEl.getAttribute("data-cd-jurisdiction")||"us-or";
var days=parseInt(overrideDays||inputEl.getAttribute("data-ics-days")||"10",10);
var radioEl=checkedDaysRadio(id);
if(radioEl&&radioEl.value)days=parseInt(radioEl.value,10)||days;
var mailEl=id?document.querySelector('[data-cd-mail-extra-for="'+id+'"]'):null;
var mailExtra=mailEl&&mailEl.checked?parseInt(mailEl.getAttribute("data-mail-days")||"0",10):0;
var totalDays=days+mailExtra;
var unit=overrideUnit||inputEl.getAttribute("data-ics-unit")||"calendar";
var target=unit==="judicial"?addWorkingDays(base,totalDays,jur):unit==="business"?addWorkingDays(base,totalDays,""):unit==="calendar_court"?computeCalendarCourtTarget(base,days,mailExtra,jur):unit==="calendar_before_court"?rollToNightBeforeCourtDay(addCalendarDays(base,totalDays),jur):addCalendarDays(base,totalDays);
var advisory="";
if(jur==="us-or"&&isFridayAfterThanksgivingUtc(target)){
advisory=" Note: Friday after Thanksgiving. Oregon offices and courts may be closed (ORS 174.120).";
}else if(mailExtra>0&&isPostalHolidayUtc(target)){
advisory=" Note: USPS postal holiday (no mail delivery).";
}
return {error:null,target:target,totalDays:totalDays,advisory:advisory};
}
function escapeIcsText(str){
return String(str||"").replace(/\\/g,"\\\\").replace(/;/g,"\\;").replace(/,/g,"\\,").replace(/\r?\n/g,"\\n");
}
function foldIcsLine(line){
var enc=typeof TextEncoder!=="undefined"?new TextEncoder():null;
if(!enc||enc.encode(line).length<=75)return line;
var out="",chunk="",chunkBytes=0;
for(var i=0;i<line.length;i++){
var ch=line[i],bLen=enc.encode(ch).length,limit=out.length===0?75:74;
if(chunkBytes+bLen>limit){out+=(out.length===0?"":"\r\n ")+chunk;chunk=ch;chunkBytes=bLen;}
else{chunk+=ch;chunkBytes+=bLen;}
}
if(chunk.length>0)out+=(out.length===0?"":"\r\n ")+chunk;
return out;
}
var _cdShortDays=["Sun","Mon","Tue","Wed","Thu","Fri","Sat"];
var _cdShortMonths=["Jan","Feb","Mar","Apr","May","Jun","Jul","Aug","Sep","Oct","Nov","Dec"];
function formatReadableUtc(d){
return _cdShortDays[d.getUTCDay()]+", "+_cdShortMonths[d.getUTCMonth()]+" "+d.getUTCDate()+", "+d.getUTCFullYear();
}
function getDeadlinePreviews(id){
return id?Array.prototype.slice.call(document.querySelectorAll('[data-cd-deadline-preview="'+id+'"]')):[];
}
function getDeadlineCells(id){
return id?Array.prototype.slice.call(document.querySelectorAll('[data-cd-deadline-cell="'+id+'"]')):[];
}
function resetDeadlineCells(id){
var r=checkedDaysRadio(id);
var altLabel=r&&r.getAttribute("data-alt")==="true"?r.getAttribute("data-days-label"):null;
getDeadlineCells(id).forEach(function(cell){
var def=cell.getAttribute("data-default-label");
if(altLabel){cell.textContent=altLabel;}else if(def!==null){cell.textContent=def;}
});
}
function updateDeadlineCell(id,pDays,txt){
getDeadlineCells(id).forEach(function(cell){
var cDays=cell.getAttribute("data-ics-days");
if(!pDays||!cDays||pDays===cDays)cell.textContent=txt;
});
}
function isPastLocalToday(targetUtc){
var now=new Date();
var todayUtc=Date.UTC(now.getFullYear(),now.getMonth(),now.getDate());
return targetUtc.getTime()<todayUtc;
}
function syncPastLeadStep(el,leadOrder,pastActive){
var passEl=el&&el.closest?el.closest(".cd-pass"):null;
if(!passEl)return;
var ol=passEl.querySelector("ol.cd-steps");
if(!ol)return;
var items=Array.prototype.slice.call(ol.querySelectorAll(":scope > li.cd-step-item"));
if(items.length<2)return;
items.sort(function(a,b){
return parseInt(a.getAttribute("data-cd-orig-idx")||"0",10)-parseInt(b.getAttribute("data-cd-orig-idx")||"0",10);
});
items.forEach(function(li){
li.classList.remove("is-lead-step","is-past-step");
var oldTag=li.querySelector(".cd-step-lead-tag");
if(oldTag&&oldTag.parentNode)oldTag.parentNode.removeChild(oldTag);
ol.appendChild(li);
});
if(pastActive&&leadOrder){
var targetLi=items.filter(function(li){return li.getAttribute("data-cd-step-order")===String(leadOrder);})[0]||null;
if(targetLi){
ol.insertBefore(targetLi,ol.firstChild);
targetLi.classList.add("is-lead-step");
var body=targetLi.querySelector(".cd-step-body");
if(body){
var tag=document.createElement("span");
tag.className="cd-step-lead-tag";
tag.textContent="Start here (deadline passed)";
body.insertBefore(tag,body.firstChild);
}
items.forEach(function(li){
if(li!==targetLi&&li.getAttribute("data-cd-orig-idx")==="1")li.classList.add("is-past-step");
});
}
}
Array.prototype.slice.call(ol.querySelectorAll(":scope > li.cd-step-item")).forEach(function(li,idx){
var numEl=li.querySelector(".cd-step-num");
if(numEl)numEl.textContent=(idx+1)+".";
});
}
function updateDeadlinePreview(inputEl){
if(!inputEl)return null;
var id=inputEl.id;
var previews=getDeadlinePreviews(id);
if(!inputEl.value){
previews.forEach(function(previewEl){
previewEl.textContent="";
previewEl.classList.remove("is-warning","is-saved");
syncPastLeadStep(previewEl,previewEl.getAttribute("data-past-lead-step"),false);
});
resetDeadlineCells(id);
return null;
}
var firstTarget=null;
previews.forEach(function(previewEl){
var pDays=previewEl.getAttribute("data-ics-days");
var pUnit=previewEl.getAttribute("data-ics-unit");
var pastNote=previewEl.getAttribute("data-past-note");
var leadStep=previewEl.getAttribute("data-past-lead-step");
var calc=computeTargetDate(inputEl,pDays,pUnit);
if(calc.error==="bounds"||!calc.target){
previewEl.classList.remove("is-saved");
previewEl.classList.add("is-warning");
previewEl.textContent=calc.error==="bounds"?"Check the year: enter a start date within the past year or next 5 years.":"Enter a valid start date to calculate your deadline.";
resetDeadlineCells(id);
syncPastLeadStep(previewEl,leadStep,false);
return;
}
if(!firstTarget)firstTarget=calc.target;
var formatted=formatReadableUtc(calc.target);
var isPast=Boolean(pastNote)&&isPastLocalToday(calc.target);
updateDeadlineCell(id,pDays,isPast?formatted+" (passed)":formatted);
previewEl.classList.remove("is-warning","is-saved");
if(isPast){
previewEl.classList.add("is-warning");
previewEl.textContent="Deadline passed: "+formatted+" (+"+calc.totalDays+" days). "+pastNote+(calc.advisory||"");
syncPastLeadStep(previewEl,leadStep,true);
}else{
previewEl.textContent="Calculated deadline: "+formatted+" (+"+calc.totalDays+" days; .ics alert appears 2 days early in your calendar app)."+(calc.advisory||"");
syncPastLeadStep(previewEl,leadStep,false);
}
});
return firstTarget;
}
document.querySelectorAll("[data-cd-date-input]").forEach(function(inputEl){
var onChange=function(){updateDeadlinePreview(inputEl);};
inputEl.addEventListener("input",onChange);
inputEl.addEventListener("change",onChange);
var id=inputEl.id;
if(id){
document.querySelectorAll('[data-cd-days-radio="'+id+'"]').forEach(function(r){r.addEventListener("change",onChange);});
var m=document.querySelector('[data-cd-mail-extra-for="'+id+'"]');
if(m)m.addEventListener("change",onChange);
}
});
document.querySelectorAll("[data-cd-use-today]").forEach(function(todayBtn){
todayBtn.addEventListener("click",function(){
var targetId=todayBtn.getAttribute("data-cd-use-today");
var inputEl=targetId?document.getElementById(targetId):null;
if(!inputEl)return;
inputEl.value=formatLocalInputDate(new Date());
updateDeadlinePreview(inputEl);
inputEl.focus();
});
});
document.querySelectorAll("[data-cd-ics-btn]").forEach(function(btn){
btn.addEventListener("click",function(){
var title=btn.getAttribute("data-ics-title")||"CivicDesk Deadline";
var note=btn.getAttribute("data-ics-note")||"";
var btnDays=btn.getAttribute("data-ics-days");
var btnUnit=btn.getAttribute("data-ics-unit");
var wfSlug=(btn.getAttribute("data-ics-slug")||"civicdesk").replace(/[^a-z0-9-]+/gi,"-").toLowerCase();
var dateInputId=btn.getAttribute("data-date-input");
var inputEl=dateInputId?document.getElementById(dateInputId):null;
var previews=getDeadlinePreviews(dateInputId);
var previewEl=previews.filter(function(p){
var pDays=p.getAttribute("data-ics-days");
return !pDays||!btnDays||pDays===btnDays;
})[0]||previews[0]||null;
if(!inputEl||!inputEl.value){
if(previewEl){previewEl.classList.remove("is-saved");previewEl.classList.add("is-warning");previewEl.textContent="Enter the start date first (or tap 'Today') so we calculate the right deadline.";}
if(inputEl)inputEl.focus();
return;
}
var calc=computeTargetDate(inputEl,btnDays,btnUnit);
if(!calc.target){updateDeadlinePreview(inputEl);inputEl.focus();return;}
var target=calc.target,endDay=addCalendarDays(target,1),stamp=formatUtcTimestamp(new Date()),ymd=formatIcsDate(target);
var isSafetyIcs=btn.getAttribute("data-ics-safety")==="true";
var fileName=isSafetyIcs?"reminder-"+ymd+".ics":"deadline-"+wfSlug+"-"+ymd+".ics";
var lines=["BEGIN:VCALENDAR","VERSION:2.0","PRODID:-//CivicDesk//Local Reminder//EN","BEGIN:VEVENT","UID:civicdesk-"+Date.now()+"-"+ymd+"@civicdesk.net","DTSTAMP:"+stamp,"DTSTART;VALUE=DATE:"+ymd,"DTEND;VALUE=DATE:"+formatIcsDate(endDay),"SUMMARY:"+escapeIcsText(title),"DESCRIPTION:"+escapeIcsText(note),"BEGIN:VALARM","ACTION:DISPLAY","TRIGGER:-P2D","DESCRIPTION:"+escapeIcsText("2 days until "+title),"END:VALARM","END:VEVENT","END:VCALENDAR"].map(foldIcsLine);
var blob=new Blob([lines.join("\r\n")+"\r\n"],{type:"text/calendar;charset=utf-8"});
var url=URL.createObjectURL(blob);
var a=document.createElement("a");
a.href=url;a.download=fileName;
document.body.appendChild(a);a.click();document.body.removeChild(a);
setTimeout(function(){URL.revokeObjectURL(url);},1000);
if(previewEl){previewEl.classList.remove("is-warning");previewEl.classList.add("is-saved");previewEl.textContent="Saved "+fileName+" for "+formatReadableUtc(target)+". Open it to add a 2-day-early alert to your calendar app.";}
});
});
function openDrawersForPrint(){
document.querySelectorAll("[data-cd-print-open],[data-cd-cover-details]").forEach(function(det){
var pb=det.closest(".cd-branch-details");
if(pb&&(pb.hidden||!pb.open))return;
if(!det.open){det.setAttribute("data-cd-temp-open","true");det.open=true;}
});
}
function restoreDrawersAfterPrint(){
document.querySelectorAll('[data-cd-temp-open="true"]').forEach(function(det){det.open=false;det.removeAttribute("data-cd-temp-open");});
document.querySelectorAll('[data-cd-print-target="true"]').forEach(function(el){el.removeAttribute("data-cd-print-target");});
document.body.removeAttribute("data-cd-printing-card");
}
window.addEventListener("beforeprint",openDrawersForPrint);
window.addEventListener("afterprint",restoreDrawersAfterPrint);
document.querySelectorAll("[data-cd-print]").forEach(function(btn){
btn.addEventListener("click",function(){
if(btn.getAttribute("data-cd-print-scope")==="card"){var card=btn.closest("[data-cd-print-card]");if(card){card.setAttribute("data-cd-print-target","true");document.body.setAttribute("data-cd-printing-card","true");}}
openDrawersForPrint();window.print();});
});
function copyTextLocal(text){
if(navigator.clipboard&&typeof navigator.clipboard.writeText==="function")return navigator.clipboard.writeText(text);
return new Promise(function(resolve,reject){
try{
var ta=document.createElement("textarea");ta.value=text;ta.setAttribute("readonly","");ta.className="cd-sr-only";
document.body.appendChild(ta);ta.select();
var ok=document.execCommand&&document.execCommand("copy");
document.body.removeChild(ta);
if(ok)resolve();else reject(new Error("copy_unavailable"));
}catch(err){reject(err);}
});
}
document.querySelectorAll("[data-cd-copy-slip]").forEach(function(btn){
btn.addEventListener("click",function(){
var container=btn.closest(".cd-details-body");
var slip=container?container.querySelector(".cd-cover-slip"):null;
var statusEl=container?container.querySelector("[data-cd-copy-status]"):null;
if(!slip)return;
var parts=Array.prototype.slice.call(slip.querySelectorAll("p:not(.cd-slip-blanks):not(.cd-slip-heading)")).map(function(p){return (p.textContent||"").trim();}).filter(Boolean);
copyTextLocal(parts.join("\n\n")).then(function(){if(statusEl)statusEl.textContent="Copied cover slip text.";}).catch(function(){if(statusEl)statusEl.textContent="Select and copy the text above.";});
});
});
document.querySelectorAll("[data-cd-slip-bilingual]").forEach(function(btn){
btn.addEventListener("click",function(){
var container=btn.closest(".cd-details-body");
var slip=container?container.querySelector(".cd-cover-slip"):null;
if(!slip)return;
var headEl=slip.querySelector(".cd-slip-heading strong");
var blanksEl=slip.querySelector(".cd-slip-blanks");
var bodyEls=slip.querySelectorAll("p:not(.cd-slip-blanks):not(.cd-slip-heading)");
var bodyEl=bodyEls[0];
if(!bodyEl||!headEl||!blanksEl)return;
if(!slip.hasAttribute("data-orig-head")){
var enEl=bodyEl.querySelector(".cd-slip-en");
slip.setAttribute("data-orig-head",headEl.textContent||"");
slip.setAttribute("data-orig-body",bodyEl.textContent||"");
slip.setAttribute("data-orig-en",enEl?(enEl.textContent||""):(bodyEl.textContent||""));
slip.setAttribute("data-orig-blanks",blanksEl.textContent||"");
}
var nextOn=btn.getAttribute("aria-pressed")!=="true";
btn.setAttribute("aria-pressed",nextOn?"true":"false");
if(nextOn){
var cites=slip.getAttribute("data-cd-slip-cites")||"applicable law";
headEl.textContent="Hoja de portada legal biling\u00FCe / Bilingual legal cover slip:";
bodyEl.textContent="Espa\u00F1ol (resumen para usted): Presento esta solicitud o constancia escrita conforme a "+cites+"; solicito confirmaci\u00F3n escrita y aviso de mis derechos de apelaci\u00F3n o audiencia. / English (for clerk or agency): "+(slip.getAttribute("data-orig-en")||"");
blanksEl.textContent="Nombre / Name: __________________ \u00A0 Fecha / Date: ____________ \u00A0 Caso / Case #: ______________";
}else{
headEl.textContent=slip.getAttribute("data-orig-head")||"";
bodyEl.textContent=slip.getAttribute("data-orig-body")||"";
blanksEl.textContent=slip.getAttribute("data-orig-blanks")||"";
}
});
});
document.querySelectorAll("[data-cd-branch-group]").forEach(function(group,gIdx){
var items=Array.prototype.slice.call(group.querySelectorAll(":scope > [data-cd-branch-item]"));
if(items.length<2)return;
var qRaw=group.getAttribute("data-cd-questions");
var questions=null;
if(qRaw){try{questions=JSON.parse(qRaw);}catch(_e){questions=null;}}
var syncing=false;
if(questions&&questions.length>0){
var state={};
try{state=JSON.parse(items[0].getAttribute("data-branch-answers")||"{}");}catch(_e){state={};}
var stack=document.createElement("div");
stack.className="cd-seg-stack cd-no-print";
var groupWidgets=questions.map(function(q,qIdx){
var qWrap=document.createElement("div");
qWrap.className="cd-seg-group";
var controlWrap=document.createElement("div");
controlWrap.className="cd-seg-controls";
controlWrap.setAttribute("data-seg-controls",q.id);
var lbl=document.createElement("p");
lbl.className="cd-seg-prompt";
lbl.id="cd-seg-lbl-"+gIdx+"-"+qIdx;
lbl.textContent=q.prompt;
controlWrap.appendChild(lbl);
if(q.scopeNote){
var scopeEl=document.createElement("p");
scopeEl.className="cd-seg-note";
scopeEl.textContent=q.scopeNote;
controlWrap.appendChild(scopeEl);
}
var track=document.createElement("div");
track.className="cd-seg-track";
track.setAttribute("role","radiogroup");
track.setAttribute("aria-labelledby",lbl.id);
var opts=q.options||[];
if(!state[q.id]&&opts[0])state[q.id]=opts[0].value;
var radios=opts.map(function(opt,oIdx){
var btn=document.createElement("button");
btn.type="button";
btn.className="cd-seg-btn";
btn.setAttribute("role","radio");
btn.setAttribute("data-seg-q",q.id);
btn.setAttribute("data-seg-val",opt.value);
btn.textContent=opt.label;
btn.addEventListener("click",function(){
state[q.id]=opt.value;
syncQuestionBranches(false);
});
btn.addEventListener("keydown",function(ev){
var next=null;
if(ev.key==="ArrowRight"||ev.key==="ArrowDown")next=(oIdx+1)%opts.length;
else if(ev.key==="ArrowLeft"||ev.key==="ArrowUp")next=(oIdx-1+opts.length)%opts.length;
else if(ev.key==="Home")next=0;
else if(ev.key==="End")next=opts.length-1;
if(next!==null){
ev.preventDefault();
state[q.id]=opts[next].value;
syncQuestionBranches(radios[next]);
}
});
track.appendChild(btn);
return btn;
});
controlWrap.appendChild(track);
qWrap.appendChild(controlWrap);
var hiddenEl=null;
if(q.hiddenNote){
hiddenEl=document.createElement("p");
hiddenEl.className="cd-seg-note";
hiddenEl.setAttribute("data-seg-hidden-note",q.id);
hiddenEl.textContent=q.hiddenNote;
hiddenEl.hidden=true;
qWrap.appendChild(hiddenEl);
}
stack.appendChild(qWrap);
return {q:q,wrap:qWrap,controls:controlWrap,hiddenEl:hiddenEl,radios:radios};
});
function isQVisible(q){
if(!q.visibleWhen)return true;
return Object.keys(q.visibleWhen).every(function(k){var want=q.visibleWhen[k];return Array.isArray(want)?want.indexOf(state[k])!==-1:state[k]===want;});
}
function syncQuestionBranches(focusBtn){
syncing=true;
groupWidgets.forEach(function(w){
var vis=isQVisible(w.q);
if(vis){
w.wrap.hidden=false;
w.controls.hidden=false;
if(w.hiddenEl)w.hiddenEl.hidden=true;
}else if(w.hiddenEl){
w.wrap.hidden=false;
w.controls.hidden=true;
w.hiddenEl.hidden=false;
}else{
w.wrap.hidden=true;
}
w.radios.forEach(function(r){
var isSel=r.getAttribute("data-seg-val")===state[w.q.id];
r.setAttribute("aria-checked",isSel?"true":"false");
r.setAttribute("tabindex",isSel?"0":"-1");
});
});
var matchIdx=0;
for(var i=0;i<items.length;i++){
var ans={};
try{ans=JSON.parse(items[i].getAttribute("data-branch-answers")||"{}");}catch(_e){ans={};}
var matches=groupWidgets.every(function(w){
return !isQVisible(w.q)||ans[w.q.id]===state[w.q.id];
});
if(matches){matchIdx=i;break;}
}
items.forEach(function(det,idx){
var active=idx===matchIdx;
det.hidden=!active;
det.open=active;
});
syncing=false;
if(focusBtn)focusBtn.focus();
}
group.parentNode.insertBefore(stack,group);
group.setAttribute("data-cd-branch-enhanced","true");
syncQuestionBranches(null);
return;
}
var bar=document.createElement("div");
bar.className="cd-seg-track cd-seg-track-standalone cd-no-print";
bar.setAttribute("role","radiogroup");
bar.setAttribute("aria-label","Choose your situation");
var buttons=items.map(function(det,idx){
var optId="cd-seg-"+gIdx+"-"+idx,panelId="cd-panel-"+gIdx+"-"+idx;
var bodyEl=det.querySelector(":scope > .cd-details-body");
if(bodyEl)bodyEl.id=panelId;
var btn=document.createElement("button");
btn.type="button";btn.id=optId;btn.className="cd-seg-btn";
btn.setAttribute("role","radio");
btn.textContent=det.getAttribute("data-branch-label")||("Option "+(idx+1));
btn.setAttribute("aria-checked",idx===0?"true":"false");
btn.setAttribute("tabindex",idx===0?"0":"-1");
btn.addEventListener("click",function(){selectBranch(idx,false);});
btn.addEventListener("keydown",function(ev){
var t=null;
if(ev.key==="ArrowRight"||ev.key==="ArrowDown")t=(idx+1)%items.length;
else if(ev.key==="ArrowLeft"||ev.key==="ArrowUp")t=(idx-1+items.length)%items.length;
else if(ev.key==="Home")t=0;
else if(ev.key==="End")t=items.length-1;
if(t!==null){ev.preventDefault();selectBranch(t,true);}
});
det.addEventListener("toggle",function(){if(!syncing&&det.open)selectBranch(idx,false);});
bar.appendChild(btn);
return btn;
});
function selectBranch(activeIdx,moveFocus){
syncing=true;
items.forEach(function(det,idx){
var isActive=idx===activeIdx;
det.hidden=!isActive;
det.open=isActive;
buttons[idx].setAttribute("aria-checked",isActive?"true":"false");
buttons[idx].setAttribute("tabindex",isActive?"0":"-1");
});
syncing=false;
if(moveFocus&&buttons[activeIdx])buttons[activeIdx].focus();
}
group.parentNode.insertBefore(bar,group);
group.setAttribute("data-cd-branch-enhanced","true");
selectBranch(0,false);
});
document.addEventListener("toggle",function(ev){
var det=ev.target;
if(!det||!det.hasAttribute||!det.hasAttribute("data-cd-packet")||!det.open)return;
var mainEl=document.querySelector("[data-packet-module]");
var modUrl=mainEl?mainEl.getAttribute("data-packet-module"):"";
if(!modUrl)return;
import(modUrl).then(function(m){if(m&&m.mountPacketPanel)m.mountPacketPanel(det);}).catch(function(){});
},true);
})();
''';
