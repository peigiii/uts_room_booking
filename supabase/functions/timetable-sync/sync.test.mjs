import {test} from 'node:test';
import assert from 'node:assert/strict';
import {parseRoom,PublicTimetableClient} from './parser.mjs';
import {createSyncHandler} from './handler.mjs';
const room='ROOM@BLOCK & LEVEL@UTS@CLASS';
const days=['Monday','Tuesday','Wednesday','Thursday','Friday','Saturday','Sunday'];
function html({semester='2026/27SEP',roomName=room,content=true}={}) {
 const header='<tr><th>DAY</th>'+Array.from({length:15},(_,i)=>`<th colspan="2">${String(8+i).padStart(2,'0')}:00<br>${String(9+i).padStart(2,'0')}:00</th>`).join('')+'</tr>';
 const rows=days.map((day,i)=>`<tr><td rowspan="1">${day}</td>${content && i===0?'<td colspan="2">ABC 1234 (G01)<br>STAFF PRIVATE LABEL</td><td colspan="28"></td>':'<td colspan="30"></td>'}</tr>`).join('');
 return `<select name="semester"><option value="${semester}" selected>${semester}</option></select><select name="room"><option value="${roomName.replaceAll('&','&amp;')}" selected>Room</option></select><table>${header}${rows}</table>`;
}
test('parses exact intervals and empty days without persisting staff labels',()=>{
 assert.deepEqual(parseRoom(html(),room,'2026/27SEP'),[{day_of_week:1,start_minute:480,end_minute:540,course_code:'ABC 1234',group_code:'G01'}]);
 assert.deepEqual(parseRoom(html({content:false}),room,'2026/27SEP'),[]);
 assert.equal(parseRoom(html({roomName:room+' '}),room+' ','2026/27SEP').length,1);
});
test('rejects changed semester, wrong room, failed pages and incomplete days',()=>{
 assert.throws(()=>parseRoom(html({semester:'2027FEB'}),room,'2026/27SEP'),/SEMESTER_CHANGED/);
 assert.throws(()=>parseRoom(html({roomName:'OTHER'}),room,'2026/27SEP'),/ROOM_MISMATCH/);
 assert.throws(()=>parseRoom('<html>Sign in</html>',room,'2026/27SEP'),/SOURCE_CONTROLS/);
 assert.throws(()=>parseRoom(html().replace('colspan="28"','colspan="27"'),room,'2026/27SEP'),/INCOMPLETE/);
 assert.throws(()=>parseRoom(html().replace('Sunday','Missing'),room,'2026/27SEP'),/TABLE_MISSING/);
});
test('preserves overlapping source rows',()=>{
 const page=html().replace('<td rowspan="1">Monday</td>','<td rowspan="2">Monday</td>').replace('</tr><tr><td rowspan="1">Tuesday','</tr><tr><td colspan="4">XYZ 9999 (G02)</td><td colspan="26"></td></tr><tr><td rowspan="1">Tuesday');
 assert.equal(parseRoom(page,room,'2026/27SEP').length,2);
});
test('guest cookies stay in memory and redirects cannot cross origins',async t=>{
 const seen=[];t.mock.method(globalThis,'fetch',async(url,init)=>{seen.push(init.headers.Cookie);return new Response('ok',{headers:{'set-cookie':'GuestSession=test-cookie; HttpOnly; Path=/'}});});
 const client=new PublicTimetableClient();await client.get('/');await client.get('/local/sis/public/timetable/room.php');
 assert.equal(seen[1],'GuestSession=test-cookie');await assert.rejects(()=>client.get('https://other.example/private'),/REDIRECT_INVALID/);
});
const token='a'.repeat(64);
const req=(value=token)=>new Request('https://test.invalid',{method:'POST',headers:{'x-sync-token':value}});
test('authentication occurs before source fetching',async()=>{
 let calls=0;const handler=createSyncHandler({rpc:async()=>{calls++;return {status:'unauthorized'};}});
 assert.equal((await handler(req('bad'))).status,401);assert.equal(calls,0);
 assert.equal((await handler(req())).status,401);assert.equal(calls,1);
});
test('publishes a fully fetched batch and skips completed runs',async()=>{
 const calls=[];const handler=createSyncHandler({rpc:async(name,args)=>{calls.push({name,args});return name==='claim_timetable_sync'?{status:'claimed',run_id:'run',lease_id:'lease',rooms:[room],semester:'2026/27SEP'}:{status:'staged'};},clientFactory:()=>({get:async()=>'',room:async()=>parseRoom(html(),room,'2026/27SEP')}),sleep:async()=>{}});
 assert.equal((await handler(req())).status,200);assert.equal(calls[1].args.p_rooms.length,1);assert.equal(calls[1].args.p_error,null);
 const idle=createSyncHandler({rpc:async()=>({status:'complete'}),clientFactory:()=>{throw Error('must not fetch');}});
 assert.equal((await (await idle(req())).json()).status,'complete');
});
test('failed batches never publish partial data or private error text',async()=>{
 const calls=[];const handler=createSyncHandler({rpc:async(name,args)=>{calls.push({name,args});return name==='claim_timetable_sync'?{status:'claimed',run_id:'run',lease_id:'lease',rooms:[room],semester:'2026/27SEP'}:{status:'retry'};},clientFactory:()=>({get:async()=>'',room:async()=>{throw Error('private cookie and staff data');}}),sleep:async()=>{}});
 const response=await handler(req());assert.equal(response.status,502);assert(!JSON.stringify(await response.json()).includes('private'));
 assert.deepEqual(calls[1].args.p_rooms,[]);assert.equal(calls[1].args.p_error,'SOURCE_FETCH_FAILED');
});
