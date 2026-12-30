import {test} from 'node:test';
import assert from 'node:assert/strict';
import {available,mergeBusy} from '../docs/timetable_public/availability.mjs';
const room={room_id:'exact trailing ',room_type:'CLASS',is_physical:true,coverage_status:'parsed'};
const cls={room_id:room.room_id,day_of_week:1,start_minute:540,end_minute:600};
const query=(changes={})=>available({rooms:[room],schedules:[cls],date:'2026-12-07',start:600,end:660,...changes});
test('class blocks overlap; back-to-back is free',()=>{
 assert.equal(query().rooms.length,1);
 assert.equal(query({start:570}).rooms.length,0);
});
test('overlapping records count duration once',()=>assert.deepEqual(mergeBusy([[540,600],[570,660],[660,720]]),[[540,720]]));
test('empty Sunday is free',()=>assert.equal(query({date:'2026-12-13'}).rooms.length,1));
test('outside validity is unknown, custom range respected',()=>{
 assert.equal(query({date:'2026-12-14'}).status,'unknown');
 assert.equal(query({validTo:'2026-12-06'}).status,'unknown');
});
test('online rooms excluded even on empty days',()=>assert.equal(query({rooms:[{...room,is_physical:false,room_type:'ONLINE'}],schedules:[]}).rooms.length,0));
