import { supabase } from './supabase-client.js';
const esc=s=>String(s??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
function applyBranding(config){
  if(config?.site_name){
    const name=config.site_name.trim();
    document.querySelectorAll('.brand').forEach(brand=>{
      const label=brand.querySelector(':scope > span:last-child');if(!label)return;
      const split=name.indexOf(' '),first=split<0?name:name.slice(0,split),rest=split<0?'':name.slice(split+1);
      label.replaceChildren(document.createTextNode(first));
      if(rest){const light=document.createElement('span');light.className='brand-light';light.textContent=rest;label.append(light)}
    });
    const original=document.title;
    document.title=original.startsWith('Dead Message — ')?`${name} — ${original.slice('Dead Message — '.length)}`:original.includes('Dead Message')?original.replaceAll('Dead Message',name):`${original} — ${name}`;
  }
  if(config?.site_description){const meta=document.querySelector('meta[name="description"]');if(meta)meta.content=config.site_description}
  const google=document.querySelector('#googleAuthBtn'),divider=document.querySelector('.auth-divider');
  if(config?.google_login_enabled===false){google?.classList.add('hidden');divider?.classList.add('hidden')}
  if(config?.registration_enabled===false)document.querySelector('#authSwitch')?.classList.add('hidden');
}
async function loadNotice(){
  try {
    const {data,error}=await supabase.rpc('get_public_site_notice');
    if(error)return;
    applyBranding(data);
    const noticeText=data?.enabled&&data?.text?data.text:(!data?.registration_enabled?'Регистрация временно закрыта.':'');
    if(!noticeText)return;
    const key='dead-message-notice:'+noticeText;
    if(sessionStorage.getItem(key))return;
    const bar=document.createElement('aside');
    bar.className='global-announcement';bar.setAttribute('role','status');
    bar.innerHTML=`<span class="announcement-mark"><svg viewBox="0 0 24 24" aria-hidden="true"><path d="M12 2 9.7 9.7 2 12l7.7 2.3L12 22l2.3-7.7L22 12l-7.7-2.3Z"/></svg></span><span>${esc(noticeText)}</span><button type="button" aria-label="Скрыть объявление">×</button>`;
    bar.querySelector('button').onclick=()=>{sessionStorage.setItem(key,'1');bar.remove()};
    document.body.appendChild(bar);
  } catch(e) { console.warn('Site settings unavailable',e); }
}
loadNotice();
