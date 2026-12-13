import {test} from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {available} from '../docs/timetable_public/availability.mjs';
const {metadata,occurrences}=JSON.parse(readFileSync(new URL('../docs/timetable_public/semester_projection.json',import.meta.url)));
const rooms=JSON.parse(readFileSync(new URL('../docs/timetable_public/rooms.json',import.meta.url)));
const schedules=JSON.parse(readFileSync(new URL('../docs/timetable_public/schedules.json',import.meta.url)));
const query=(date,start=480,end=540)=>available({rooms,schedules,date,start,end,projection:metadata});
test('future teaching days are explicitly projected and retain class conflicts',()=>{
 assert.equal(query('2026-12-14').status,'projected');
 assert(query('2026-12-14').rooms.some(r=>r.room_id.startsWith('DISCUSSION ROOM 2@')));
 assert(!query('2026-12-14',840,900).rooms.some(r=>r.room_id.startsWith('DISCUSSION ROOM 2@')));
 assert.equal(query('2027-01-12').status,'projected');
});
test('holidays, unapproved horizons and non-teaching dates remain unknown',()=>{
 for(const date of ['2026-12-25','2027-01-01','2027-01-13','2027-01-25','2026-12-06']) assert.equal(query(date).status,'unknown');
});
test('every dated occurrence is traceable to a published weekday interval without staff data',()=>{
 assert.equal(occurrences.length,metadata.projected_occurrences);
 assert(occurrences.length>2000);
 for(const record of occurrences){
  assert(!metadata.excluded_dates.includes(record.date));
  assert(record.date>='2026-12-14' && record.date<=metadata.projection_to);
  const weekday=new Date(`${record.date}T00:00:00Z`).getUTCDay()||7;
  assert(schedules.some(s=>s.room_id===record.room_id && s.day_of_week===weekday && s.start_minute===record.start_minute && s.end_minute===record.end_minute && s.course_code===record.course_code && s.group_code===record.group_code));
  assert(!('raw_label' in record));
  assert.equal(record.basis,'semester_weekly_projection');
 }
});
