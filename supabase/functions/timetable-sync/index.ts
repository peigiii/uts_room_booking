import {createSyncHandler} from './handler.mjs';
const base=Deno.env.get('SUPABASE_URL')!;
const serviceKey=Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;
async function rpc(name:string,args:Record<string,unknown>){
 const r=await fetch(`${base}/rest/v1/rpc/${name}`,{method:'POST',headers:{apikey:serviceKey,Authorization:`Bearer ${serviceKey}`,'Content-Type':'application/json'},body:JSON.stringify(args),signal:AbortSignal.timeout(20000)});
 if(!r.ok) throw Error(`DATABASE_${r.status}`);
 return r.json();
}
// Vault scheduler token is checked by the service-only claim RPC before fetching.
Deno.serve(createSyncHandler({rpc}));
