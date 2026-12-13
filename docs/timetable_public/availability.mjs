// Local campus date; recurring teaching week, half-open intervals.
export function mergeBusy(intervals) {
  const result = [];
  for (const [a,b] of intervals.toSorted((x,y)=>x[0]-y[0])) {
    const last = result.at(-1);
    if (last && a <= last[1]) last[1] = Math.max(last[1],b);
    else result.push([a,b]);
  }
  return result;
}
export function available({rooms,schedules,date,start,end,validFrom='2026-12-07',validTo='2026-12-13',projection=null}) {
  if(projection) {
    if(projection.coverage_mode!=='semester_weekly_projection') return {status:'unknown',rooms:[]};
    validFrom=projection.projection_from; validTo=projection.projection_to;
    if(!validFrom || !validTo || !projection.teaching_from || !projection.teaching_to || date<projection.teaching_from || date>projection.teaching_to || projection.excluded_dates?.includes(date)) return {status:'unknown',rooms:[]};
  }
  if(date<validFrom || date>validTo || start<480 || end>1380) return {status:'unknown',rooms:[]};
  if(start>=end) throw Error('Invalid interval');
  const day = new Date(date+'T00:00:00Z').getUTCDay() || 7;
  return {status:projection?'projected':'known',rooms:rooms.filter(r=>r.is_physical && ['CLASS','DR','THEATHER','COMP LAB'].includes(r.room_type) && r.coverage_status==='parsed' && !schedules.some(s=>s.room_id===r.room_id && s.day_of_week===day && s.start_minute<end && s.end_minute>start))};
}
