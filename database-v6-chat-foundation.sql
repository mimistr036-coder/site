-- Dead Message v6: cloud drafts, saved messages, arbitrary Unicode reactions.

alter table public.user_settings
  add column if not exists drafts jsonb not null default '{}'::jsonb;

create table if not exists public.saved_messages (
  user_id uuid not null references auth.users(id) on delete cascade,
  message_id uuid not null references public.messages(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key(user_id,message_id)
);
create index if not exists saved_messages_user_created_idx on public.saved_messages(user_id,created_at desc);
alter table public.saved_messages enable row level security;
drop policy if exists saved_messages_read_self on public.saved_messages;
create policy saved_messages_read_self on public.saved_messages
  for select to authenticated using(user_id=auth.uid());
drop policy if exists saved_messages_add_self on public.saved_messages;
create policy saved_messages_add_self on public.saved_messages
  for insert to authenticated with check(
    user_id=auth.uid() and exists(
      select 1 from public.messages m
      where m.id=message_id and public.is_conversation_member(m.conversation_id)
    )
  );
drop policy if exists saved_messages_delete_self on public.saved_messages;
create policy saved_messages_delete_self on public.saved_messages
  for delete to authenticated using(user_id=auth.uid());
revoke all on public.saved_messages from public,anon,authenticated;
grant select,insert,delete on public.saved_messages to authenticated;

alter table public.message_reactions drop constraint if exists message_reactions_emoji_check;
alter table public.message_reactions add constraint message_reactions_emoji_check
  check(char_length(emoji) between 1 and 32);
