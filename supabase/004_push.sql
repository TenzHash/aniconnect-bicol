-- AniConnect Bicol - migration 004: push notification device tokens
-- Run after 003_chat_reviews.sql.

create table device_tokens (
  token text primary key,
  user_id uuid not null references profiles(id) on delete cascade,
  platform text not null default 'android',
  updated_at timestamptz not null default now()
);
create index device_tokens_user on device_tokens (user_id);

alter table device_tokens enable row level security;
create policy tokens_read_own on device_tokens for select to authenticated using (user_id = auth.uid());
create policy tokens_delete_own on device_tokens for delete to authenticated using (user_id = auth.uid());

-- Upsert that also works when the same phone was used by a different account before.
create or replace function register_device_token(t text) returns void
language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is null then raise exception 'Not signed in'; end if;
  insert into device_tokens (token, user_id) values (t, auth.uid())
  on conflict (token) do update set user_id = auth.uid(), updated_at = now();
end $$;
grant execute on function register_device_token(text) to authenticated;

-- After deploying the send-push edge function, create a Database Webhook in the Supabase
-- dashboard (Database > Webhooks): table "notifications", event INSERT, type "Supabase Edge
-- Functions", function "send-push", with HTTP header  x-webhook-secret: <your WEBHOOK_SECRET>.
