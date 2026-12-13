const days = ['Monday','Tuesday','Wednesday','Thursday','Friday','Saturday','Sunday'];
function decode(html) {
  return html.replace(/&#(x[0-9a-f]+|\d+);/gi,(_,v)=>String.fromCodePoint(v[0].toLowerCase()==='x'?parseInt(v.slice(1),16):Number(v)))
    .replace(/&nbsp;/gi,' ').replace(/&amp;/gi,'&').replace(/&quot;/gi,'"').replace(/&#39;/gi,"'");
}
function plain(html) { return decode(html.replace(/<[^>]*>/g,' ')).replace(/\s+/g,' ').trim(); }
function selected(html,name) {
  const select=[...html.matchAll(/<select\b([^>]*)>([\s\S]*?)<\/select>/gi)].find(m=>new RegExp(`(?:name|id)=["']${name}["']`,'i').test(m[1]));
  if(!select) throw Error('SOURCE_CONTROLS_MISSING');
  const option=[...select[2].matchAll(/<option\b([^>]*)>([\s\S]*?)<\/option>/gi)].find(m=>/(?:^|\s)selected(?:\s|=|$)/i.test(m[1]));
  const value=option?.[1].match(/\bvalue=["']([^"']*)["']/i)?.[1];
  if(value==null) throw Error('SOURCE_SELECTION_MISSING');
  // Room IDs are exact source keys, including significant trailing spaces.
  return decode(value);
}
export function parseRoom(html,roomId,semester) {
  if(selected(html,'semester')!==semester) throw Error('SEMESTER_CHANGED');
  if(selected(html,'room')!==roomId) throw Error('ROOM_MISMATCH');
  const tables=[...html.matchAll(/<table\b[^>]*>([\s\S]*?)<\/table>/gi)].map(m=>m[1]).filter(t=>days.every(d=>t.includes(d)));
  if(tables.length!==1) throw Error('SOURCE_TABLE_MISSING');
  const rows=[...tables[0].matchAll(/<tr\b[^>]*>([\s\S]*?)<\/tr>/gi)].map(m=>[...m[1].matchAll(/<t[dh]\b([^>]*)>([\s\S]*?)<\/t[dh]>/gi)].map(c=>({
    text:plain(c[2]), span:Number(c[1].match(/\bcolspan=["']?(\d+)/i)?.[1]??1), rows:Number(c[1].match(/\browspan=["']?(\d+)/i)?.[1]??1)
  })));
  if(rows[0]?.length!==16 || rows[0][0].text!=='DAY') throw Error('SOURCE_HEADER_INVALID');
  for(let h=0;h<15;h++) {
    const times=rows[0][h+1].text.replace(/\s/g,'');
    if(rows[0][h+1].span!==2 || times!==`${String(8+h).padStart(2,'0')}:00${String(9+h).padStart(2,'0')}:00`) throw Error('SOURCE_HOURS_CHANGED');
  }
  let remaining=0,day=0;const seen=[],records=[];
  for(const row of rows.slice(1)) {
    let cells=row;
    if(remaining===0){
      const first=row[0]; day=days.indexOf(first?.text)+1;
      if(!day || first.span!==1 || first.rows<1 || first.rows>60) throw Error('SOURCE_DAY_INVALID');
      seen.push(first.text);remaining=first.rows;cells=row.slice(1);
    }
    let slot=0;
    for(const cell of cells){
      if(!Number.isInteger(cell.span)||cell.span<1||cell.rows!==1||slot+cell.span>30) throw Error('SOURCE_SPAN_INVALID');
      if(cell.text){
        const code=cell.text.match(/^([A-Z0-9 ]+?)\s*\((G[^)]+)\)/);
        if(!code) throw Error('SOURCE_COURSE_INVALID');
        // Store course/group only. Staff labels are never persisted.
        records.push({day_of_week:day,start_minute:480+slot*30,end_minute:480+(slot+cell.span)*30,course_code:code[1].trim(),group_code:code[2]});
      }
      slot+=cell.span;
    }
    if(slot!==30) throw Error('SOURCE_ROW_INCOMPLETE');
    remaining--;
  }
  if(remaining!==0 || seen.join()!==days.join()) throw Error('SOURCE_WEEK_INCOMPLETE');
  return records;
}

export class PublicTimetableClient {
  cookies=new Map();
  async get(path){
    let url=new URL(path,'https://uts.timetablehub.com/');
    for(let attempt=0;attempt<4;attempt++){
      if(url.origin!=='https://uts.timetablehub.com') throw Error('SOURCE_REDIRECT_INVALID');
      const response=await fetch(url,{redirect:'manual',headers:{Cookie:[...this.cookies].map(([k,v])=>`${k}=${v}`).join('; '),'User-Agent':'SmartRoom-TimetableSync/1.0'},signal:AbortSignal.timeout(15000)});
      const cookieHeaders=typeof response.headers.getSetCookie==='function'?response.headers.getSetCookie():[response.headers.get('set-cookie')??''];
      for(const c of cookieHeaders){const pair=c.split(';')[0];const i=pair.indexOf('=');if(i>0)this.cookies.set(pair.slice(0,i),pair.slice(i+1));}
      if(response.status>=300&&response.status<400){await response.body?.cancel();url=new URL(response.headers.get('location')??'/',url);continue;}
      if(!response.ok) {await response.body?.cancel();throw Error(`SOURCE_HTTP_${response.status}`);}
      const text=await response.text();if(text.length>2_000_000)throw Error('SOURCE_TOO_LARGE');return text;
    }
    throw Error('SOURCE_REDIRECT_LOOP');
  }
  async room(roomId,semester){
    const q=new URLSearchParams({semester,room:roomId,overlap:'N',department:'',empty_room_only:'N'});
    return parseRoom(await this.get(`/local/sis/public/timetable/room.php?${q}`),roomId,semester);
  }
}
