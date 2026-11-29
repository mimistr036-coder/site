import { supabase } from './supabase-client.js';
const $=s=>document.querySelector(s);
async function init(){
  const {data:{session}}=await supabase.auth.getSession();
  if(!session){location.replace('messages.html?auth=login');return}
  const {data:profile,error}=await supabase.from('profiles').select('*').eq('id',session.user.id).single();
  if(error){$('#profileError').textContent=error.message;return}
  const name=profile.display_name||profile.username;
  $('#signedUser').textContent='@'+profile.username;
  const {data:isAdmin}=await supabase.rpc('is_site_admin');if(isAdmin)$('#adminLink').classList.remove('hidden');
  $('#summaryName').textContent=name;
  $('#summaryUsername').textContent='@'+profile.username;
  $('#profileAvatar').textContent=name.trim().split(/\s+/).slice(0,2).map(x=>x[0]).join('').toUpperCase();
  $('#profileAvatar').style.background=`linear-gradient(145deg,${/^#[0-9a-f]{6}$/i.test(profile.avatar_color||'')?profile.avatar_color:'#8174e8'},#34364b)`;
  $('#profileName').value=profile.display_name||'';
  $('#profileUsername').value='@'+profile.username;
  $('#profileAbout').value=profile.about||'';
  $('#profileEmail').textContent=`Email аккаунта: ${session.user.email||'не указан'}`;
  $('#profileForm').addEventListener('submit',async e=>{
    e.preventDefault();$('#profileError').textContent='';
    const display_name=$('#profileName').value.trim(),about=$('#profileAbout').value.trim();
    if(!display_name){$('#profileError').textContent='Укажи имя для профиля.';return}
    const {data,error}=await supabase.from('profiles').update({display_name,about}).eq('id',session.user.id).select().single();
    if(error){$('#profileError').textContent=error.message;return}
    $('#summaryName').textContent=data.display_name;
    $('#profileAvatar').textContent=data.display_name.trim().split(/\s+/).slice(0,2).map(x=>x[0]).join('').toUpperCase();
    const btn=e.submitter;btn.innerHTML='Сохранено ✓';setTimeout(()=>btn.innerHTML='Сохранить изменения <span>↗</span>',1800);
  });
  $('#logoutButton').addEventListener('click',async()=>{await supabase.auth.signOut();location.href='index.html'});
}
init();
