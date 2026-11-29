import { supabase } from './supabase-client.js';
const icon=(name)=>`<svg class="ui-icon" aria-hidden="true"><use href="icons.svg?v=3#i-${name}"></use></svg>`;
const buttons=[...document.querySelectorAll('.theme-toggle')];let theme='light',user=null;
function apply(value){theme=value==='dark'?'dark':'light';document.body.classList.toggle('chat-dark',theme==='dark');localStorage.setItem('dead-message-theme',theme);buttons.forEach(button=>{button.innerHTML=icon(theme==='dark'?'sun':'moon');button.title=theme==='dark'?'Светлая тема':'Тёмная тема';button.setAttribute('aria-label',button.title)})}
buttons.forEach(button=>button.addEventListener('click',async()=>{const next=theme==='dark'?'light':'dark';apply(next);if(user)await supabase.from('user_settings').upsert({user_id:user.id,theme:next,updated_at:new Date().toISOString()},{onConflict:'user_id'});else localStorage.setItem('dead-message-theme',next)}));
const {data:{session}}=await supabase.auth.getSession();user=session?.user||null;
if(user){const {data}=await supabase.from('user_settings').select('theme').eq('user_id',user.id).maybeSingle();apply(data?.theme||'light')}else{apply(localStorage.getItem('dead-message-theme')||'light')}
supabase.auth.onAuthStateChange(async(_event,session)=>{user=session?.user||null;if(user){const {data}=await supabase.from('user_settings').select('theme').eq('user_id',user.id).maybeSingle();apply(data?.theme||theme)}else localStorage.setItem('dead-message-theme',theme)});
