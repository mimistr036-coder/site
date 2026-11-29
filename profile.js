import { supabase } from './supabase-client.js';
const $=s=>document.querySelector(s);
async function init(){
  const {data:{session}}=await supabase.auth.getSession();
  if(!session){location.replace('messages.html?auth=login');return}
  const {data:profile,error}=await supabase.from('profiles').select('*').eq('id',session.user.id).single();
  if(error){$('#profileError').textContent=error.message;return}
  const name=profile.display_name||profile.username;
  const signedUser=$('#signedUser');if(signedUser)signedUser.textContent='@'+profile.username;
  const {data:isAdmin}=await supabase.rpc('is_site_admin');if(isAdmin)$('#adminLink')?.classList.remove('hidden');
  const initials=name.trim().split(/\s+/).slice(0,2).map(x=>x[0]).join('').toUpperCase();
  const avatarColor=`linear-gradient(145deg,${/^#[0-9a-f]{6}$/i.test(profile.avatar_color||'')?profile.avatar_color:'#3988e8'},#243957)`;
  ['profileAvatar','profileAvatarLarge'].forEach(id=>{const el=$('#'+id);if(el){el.textContent=initials;el.style.background=avatarColor}});
  ['summaryName','profileCardName'].forEach(id=>{const el=$('#'+id);if(el)el.textContent=name});
  ['summaryUsername','profileCardUsername'].forEach(id=>{const el=$('#'+id);if(el)el.textContent='@'+profile.username});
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
    const initials=data.display_name.trim().split(/\s+/).slice(0,2).map(x=>x[0]).join('').toUpperCase();
    ['summaryName','profileCardName'].forEach(id=>{const el=$('#'+id);if(el)el.textContent=data.display_name});
    ['profileAvatar','profileAvatarLarge'].forEach(id=>{const el=$('#'+id);if(el)el.textContent=initials});
    const btn=e.submitter;btn.innerHTML='Сохранено <svg class="ui-icon"><use href="icons.svg?v=2#i-check"/></svg>';setTimeout(()=>btn.innerHTML='Сохранить изменения <svg class="ui-icon"><use href="icons.svg?v=2#i-check"/></svg>',1800);
  });
  $('#logoutButton').addEventListener('click',async()=>{await supabase.auth.signOut();location.href='index.html'});
}
init();
