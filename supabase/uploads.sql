-- Statement uploads (8 Dec 2026): the app's Money tab sends a file (bank statement etc.) as base64; Claude reads it from here.
create table if not exists public.sc_uploads (
  id bigint generated always as identity primary key,
  who text not null default '',
  name text not null,
  mime text not null default '',
  size int not null default 0,
  b64 text not null,
  status text not null default 'new' check (status in ('new','done')),
  note text not null default '',
  created_at timestamptz not null default now(),
  constraint sc_uploads_size check (length(b64) <= 7000000)
);
alter table public.sc_uploads enable row level security;

create or replace function public.sc_upload(p_code text, p_who text, p_name text, p_mime text, p_b64 text) returns bigint
language plpgsql security definer set search_path = public as $$
declare nid bigint;
begin
  if not sc_ok(p_code) then raise exception 'bad_code' using errcode = '28P01'; end if;
  if p_b64 is null or length(p_b64) = 0 then raise exception 'empty'; end if;
  if length(p_b64) > 7000000 then raise exception 'too_big'; end if;
  if (select count(*) from sc_uploads where status = 'new') >= 20 then raise exception 'full'; end if;
  insert into sc_uploads (who, name, mime, size, b64) values (left(coalesce(p_who,''),10), left(p_name,200), left(coalesce(p_mime,''),100), (length(p_b64)*3/4)::int, p_b64)
  returning id into nid;
  return nid;
end $$;

create or replace function public.sc_uploads_list(p_code text) returns jsonb
language plpgsql security definer set search_path = public as $$
begin
  if not sc_ok(p_code) then raise exception 'bad_code' using errcode = '28P01'; end if;
  return coalesce((select jsonb_agg(jsonb_build_object('id',id,'who',who,'name',name,'size',size,'status',status,'note',note,'at',created_at) order by created_at desc)
    from (select * from sc_uploads order by created_at desc limit 12) u), '[]'::jsonb);
end $$;

create or replace function public.sc_upload_del(p_code text, p_id bigint) returns boolean
language plpgsql security definer set search_path = public as $$
begin
  if not sc_ok(p_code) then raise exception 'bad_code' using errcode = '28P01'; end if;
  delete from sc_uploads where id = p_id;
  return found;
end $$;

grant execute on function public.sc_upload(text,text,text,text,text), public.sc_uploads_list(text), public.sc_upload_del(text,bigint) to anon, authenticated;
