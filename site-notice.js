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
    bar.innerHTML=`<span class="announcement-mark"><svg viewBox="0 0 24 24" aria-hidden="true"><path d="M12 2 9.7 9.7 2 12l7.7 2.3L12 22l2.3-7.7L22 12l-7.7-2.3Z"/></svg></span><span>${String(noticeText).replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]))}</span><button type="button" aria-label="Скрыть объявление">×</button>`;
    bar.querySelector('button').onclick=()=>{sessionStorage.setItem(key,'1');bar.remove()};
    document.body.appendChild(bar);
  } catch(e) { console.warn('Site notice unavailable',e); }
}
loadNotice();
