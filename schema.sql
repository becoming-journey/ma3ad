-- ====== ميعاد: مخطط قاعدة البيانات ======
create table if not exists public.priests (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null,
  code text not null unique,
  whatsapp text,
  created_at timestamptz not null default now()
);
alter table public.priests enable row level security;

create policy "priest full access own row" on public.priests
  for all to authenticated
  using (auth.uid() = id) with check (auth.uid() = id);

create table if not exists public.availability (
  id bigint generated always as identity primary key,
  priest_id uuid not null references public.priests(id) on delete cascade,
  weekday smallint not null check (weekday between 0 and 6),
  start_time time not null,
  end_time time not null,
  check (end_time > start_time)
);
alter table public.availability enable row level security;

create policy "owner manages availability" on public.availability
  for all to authenticated
  using (auth.uid() = priest_id) with check (auth.uid() = priest_id);

create table if not exists public.bookings (
  id bigint generated always as identity primary key,
  priest_id uuid not null references public.priests(id) on delete cascade,
  booking_date date not null,
  start_time time not null,
  end_time time not null,
  visitor_name text not null,
  created_at timestamptz not null default now()
);
alter table public.bookings enable row level security;

create policy "owner reads bookings" on public.bookings
  for select to authenticated using (auth.uid() = priest_id);
create policy "owner deletes bookings" on public.bookings
  for delete to authenticated using (auth.uid() = priest_id);

-- ====== دوال عامة (security definer) ======
create or replace function public.get_priest_profile(p_code text)
returns json language plpgsql security definer set search_path = public as $$
declare r record;
begin
  select display_name, code into r from priests where code = upper(p_code);
  if not found then return null; end if;
  return json_build_object('display_name', r.display_name, 'code', r.code);
end $$;

create or replace function public.get_priest_schedule(p_code text)
returns json language plpgsql security definer set search_path = public as $$
declare pid uuid;
begin
  select id into pid from priests where code = upper(p_code);
  if not found then return null; end if;
  return json_build_object(
    'windows', coalesce((select json_agg(json_build_object(
        'weekday', a.weekday, 'start_time', to_char(a.start_time,'HH24:MI'),
        'end_time', to_char(a.end_time,'HH24:MI')))
      from availability a where a.priest_id = pid), '[]'::json),
    'bookings', coalesce((select json_agg(json_build_object(
        'booking_date', to_char(b.booking_date,'YYYY-MM-DD'),
        'start_time', to_char(b.start_time,'HH24:MI'),
        'end_time', to_char(b.end_time,'HH24:MI')))
      from bookings b where b.priest_id = pid
        and b.booking_date >= current_date
        and b.booking_date <= current_date + 60), '[]'::json)
  );
end $$;

create or replace function public.create_booking(
  p_code text, p_date date, p_start time, p_end time, p_name text)
returns json language plpgsql security definer set search_path = public as $$
declare pid uuid; wa text;
begin
  if p_name is null or length(trim(p_name)) < 2 or length(p_name) > 100 then
    return json_build_object('ok', false, 'error', 'اكتب اسمك بشكل صحيح'); end if;
  if p_end <= p_start then
    return json_build_object('ok', false, 'error', 'وقت غير صحيح'); end if;
  if p_date < current_date or p_date > current_date + 60 then
    return json_build_object('ok', false, 'error', 'التاريخ خارج المدة المتاحة للحجز'); end if;

  select id, whatsapp into pid, wa from priests where code = upper(p_code);
  if not found then
    return json_build_object('ok', false, 'error', 'كود غير صحيح'); end if;

  -- يجب أن يقع الوقت داخل نافذة متاحة لنفس اليوم الأسبوعي
  if not exists (select 1 from availability a
    where a.priest_id = pid and a.weekday = extract(dow from p_date)::smallint
      and a.start_time <= p_start and a.end_time >= p_end) then
    return json_build_object('ok', false, 'error', 'هذا الوقت خارج المواعيد المتاحة'); end if;

  -- منع التداخل مع حجز موجود
  if exists (select 1 from bookings b
    where b.priest_id = pid and b.booking_date = p_date
      and p_start < b.end_time and p_end > b.start_time) then
    return json_build_object('ok', false, 'error', 'هذا الوقت محجوز بالفعل، اختر وقتًا آخر'); end if;

  insert into bookings (priest_id, booking_date, start_time, end_time, visitor_name)
  values (pid, p_date, p_start, p_end, trim(p_name));

  return json_build_object('ok', true, 'whatsapp', wa);
end $$;

grant execute on function public.get_priest_profile(text) to anon, authenticated;
grant execute on function public.get_priest_schedule(text) to anon, authenticated;
grant execute on function public.create_booking(text, date, time, time, text) to anon, authenticated;

-- table privileges for the API roles (RLS still restricts rows)
grant usage on schema public to anon, authenticated;
grant select, insert, update, delete on public.priests to authenticated;
grant select, insert, update, delete on public.availability to authenticated;
grant select, delete on public.bookings to authenticated;
