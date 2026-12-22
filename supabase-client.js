/* Supabase browser client: set URL + anon key in supabase-config.js. Never use service_role key here. */
(function(){
  const cfg=window.SUPABASE_CONFIG||{};
  window.sbReady=!!(cfg.url&&cfg.anonKey&&!cfg.url.includes('YOUR_PROJECT')&&!cfg.anonKey.includes('YOUR_SUPABASE'));
  window.sb=null;
  window.sbUser=null;
  window.sbProfile=null;
  window.sbInit=async function(){
    if(!window.sbReady){return {ok:false,message:'supabase-config.js-এ Project URL ও anon/public key বসান'};}
    if(!window.supabase?.createClient){return {ok:false,message:'Supabase SDK লোড হয়নি; ইন্টারনেট সংযোগ পরীক্ষা করুন'};}
    window.sb=window.supabase.createClient(cfg.url,cfg.anonKey);
    const {data,error}=await window.sb.auth.getSession();
    if(error) return {ok:false,message:error.message};
    window.sbUser=data.session?.user||null;
    if(window.sbUser){const p=await window.sb.from('users').select('*').eq('id',window.sbUser.id).maybeSingle();window.sbProfile=p.data||null;}
    return {ok:true,user:window.sbUser,profile:window.sbProfile};
  };
  window.sbLogin=async function(email,password){if(!window.sb){let i=await window.sbInit();if(!i.ok)throw Error(i.message)}const r=await window.sb.auth.signInWithPassword({email,password});if(r.error)throw r.error;window.sbUser=r.data.user;const p=await window.sb.from('users').select('*').eq('id',window.sbUser.id).maybeSingle();window.sbProfile=p.data||null;return r.data;};
  window.sbLogout=async function(){if(window.sb)await window.sb.auth.signOut();window.sbUser=null;window.sbProfile=null;};
  window.sbSubmitComplaint=async function(c){if(!window.sb)throw Error('Supabase সংযোগ নেই');const row={tracking_id:c.id,applicant_name:c.name,mobile:c.phone,ward_id:+c.ward,category:c.type,details:c.details,location_text:c.location||null,applicant_user:window.sbUser?.id||null};const r=await window.sb.from('complaints').insert(row);if(r.error)throw r.error;return true;};
  window.sbFetchNotices=async function(){if(!window.sb)throw Error('Supabase সংযোগ নেই');const r=await window.sb.from('notices').select('id,title,body,ward_id,created_at').eq('published',true).order('created_at',{ascending:false});if(r.error)throw r.error;return r.data||[];};
  window.sbPublishNotice=async function(n){if(!window.sbUser||!window.sbProfile||!['admin','chairman'].includes(window.sbProfile.role))throw Error('Admin/Chairman অনুমতি দরকার');const r=await window.sb.from('notices').insert({title:n.title,body:n.body,ward_id:n.ward_id,published:true});if(r.error)throw r.error;return true;};
  window.sbUploadVoters=async function(rows){if(!window.sbUser||!window.sbProfile||!['admin','chairman'].includes(window.sbProfile.role))throw Error('Admin/Chairman অনুমতি দরকার');for(let i=0;i<rows.length;i+=500){const chunk=rows.slice(i,i+500).map(x=>({name:x.name,ward_id:+x.ward,serial:String(x.serial),center:x.center,gender:x.gender}));const r=await window.sb.from('voters').insert(chunk);if(r.error)throw r.error;}return true;};
  window.sbSearchVoters=async function(name,ward){if(!window.sb)throw Error('Supabase সংযোগ নেই');const r=await window.sb.from('voters').select('name,ward_id,serial,center,gender').eq('ward_id',+ward).ilike('name','%'+name+'%').limit(20);if(r.error)throw r.error;return (r.data||[]).map(x=>({name:x.name,ward:x.ward_id,serial:x.serial,center:x.center,gender:x.gender}));};
})();
