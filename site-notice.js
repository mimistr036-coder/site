import { supabase } from './supabase-client.js';
async function loadNotice(){
  try {
    const {data,error}=await supabase.rpc('get_public_site_notice');
    if(error)return;
    const noticeText=data?.enabled&&data?.text?data.text:(!data?.registration_enabled?'Регистрация временно закрыта.':'');
    if(!noticeText)return;
    const key='dead-message-notice:'+noticeText;
    if(sessionStorage.getItem(key))return;
    const bar=document.createElement('aside');
    bar.className='global-announcement';bar.setAttribute('role','status');
    bar.innerHTML=`<span class="announcement-mark">✦</span><span>${String(noticeText).replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]))}</span><button type="button" aria-label="Скрыть объявление">×</button>`;
    bar.querySelector('button').onclick=()=>{sessionStorage.setItem(key,'1');bar.remove()};
    document.body.appendChild(bar);
  } catch(e) { console.warn('Site notice unavailable',e); }
}
loadNotice();
