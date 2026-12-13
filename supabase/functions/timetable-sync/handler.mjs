import {PublicTimetableClient} from './parser.mjs';
export function createSyncHandler({rpc,clientFactory=()=>new PublicTimetableClient(),sleep=ms=>new Promise(r=>setTimeout(r,ms))}) {
 return async req=>{
  if(req.method!=='POST')return new Response('Method not allowed',{status:405});
  const token=req.headers.get('x-sync-token')??'';
  if(!/^[a-f0-9]{64}$/.test(token))return new Response('Unauthorized',{status:401});
  let claim;
  try{
   claim=await rpc('claim_timetable_sync',{p_token:token});
   if(claim.status==='unauthorized')return new Response('Unauthorized',{status:401});
   if(claim.status!=='claimed')return Response.json({status:claim.status});
   const client=clientFactory();await client.get('/');const rooms=[];
   for(const room of claim.rooms){await sleep(1500);rooms.push({room_id:room,records:await client.room(room,claim.semester)});}
   return Response.json(await rpc('finish_timetable_sync',{p_token:token,p_run:claim.run_id,p_lease:claim.lease_id,p_rooms:rooms,p_error:null}));
  }catch(error){
   const raw=error instanceof Error?error.message:'';
   const code=/^(SOURCE_[A-Z_0-9]+|SEMESTER_CHANGED|ROOM_MISMATCH|DATABASE_\d+)$/.test(raw)?raw:'SOURCE_FETCH_FAILED';
   if(claim?.run_id)try{await rpc('finish_timetable_sync',{p_token:token,p_run:claim.run_id,p_lease:claim.lease_id,p_rooms:[],p_error:code});}catch{}
   return Response.json({status:'retry',code},{status:502});
  }
 };
}
