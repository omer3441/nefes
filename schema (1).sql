-- ============================================================
-- Nefes Kod — Supabase şema kurulumu
-- Bu dosyanın tamamını Supabase Dashboard > SQL Editor içine
-- yapıştırıp "Run" ile çalıştır. auth.users tablosu Supabase
-- tarafından otomatik yönetilir, biz ona referans veren 4 tablo
-- ekliyoruz.
-- ============================================================

-- gen_random_uuid() için gerekli (çoğu Supabase projesinde zaten açık)
create extension if not exists pgcrypto;

-- ------------------------------------------------------------
-- 1) survey_responses — her anket denemesi (kullanıcı zamanla
--    tekrar anket yapıp gelişimini karşılaştırabilir)
-- ------------------------------------------------------------
create table if not exists public.survey_responses (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  answers jsonb not null,
  dimension_scores jsonb not null,
  overall_score int not null check (overall_score between 0 and 100),
  created_at timestamptz not null default now()
);

create index if not exists idx_survey_responses_user on public.survey_responses(user_id, created_at desc);

-- ------------------------------------------------------------
-- 2) enrollments — ödeme / erişim hakkı kayıtları
-- ------------------------------------------------------------
create table if not exists public.enrollments (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  product_id text not null default 'program_21_day',
  payment_status text not null default 'pending' check (payment_status in ('pending','paid','refunded','failed')),
  provider_ref text,
  amount numeric,
  purchased_at timestamptz,
  created_at timestamptz not null default now()
);

create index if not exists idx_enrollments_user on public.enrollments(user_id, payment_status);

-- ------------------------------------------------------------
-- 3) program_progress — günlük sabah/akşam tamamlanma durumu
-- ------------------------------------------------------------
create table if not exists public.program_progress (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  day_number int not null check (day_number between 1 and 21),
  morning_done boolean not null default false,
  evening_done boolean not null default false,
  completed_at timestamptz,
  unique (user_id, day_number)
);

-- ------------------------------------------------------------
-- 4) control_pause_logs — 15. ve 21. gün nefes tutma ölçümü
-- ------------------------------------------------------------
create table if not exists public.control_pause_logs (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  day_number int not null,
  session text not null check (session in ('morning','evening')),
  seconds int not null check (seconds >= 0),
  created_at timestamptz not null default now()
);

create index if not exists idx_cp_logs_user on public.control_pause_logs(user_id, day_number);

-- ============================================================
-- ROW LEVEL SECURITY
-- Her kullanıcı SADECE kendi verisini okuyabilir / yazabilir.
-- ============================================================

alter table public.survey_responses enable row level security;
alter table public.enrollments enable row level security;
alter table public.program_progress enable row level security;
alter table public.control_pause_logs enable row level security;

-- survey_responses policies
drop policy if exists "select own survey" on public.survey_responses;
create policy "select own survey" on public.survey_responses
  for select using (auth.uid() = user_id);
drop policy if exists "insert own survey" on public.survey_responses;
create policy "insert own survey" on public.survey_responses
  for insert with check (auth.uid() = user_id);
drop policy if exists "delete own survey" on public.survey_responses;
create policy "delete own survey" on public.survey_responses
  for delete using (auth.uid() = user_id);

-- enrollments policies
-- Not: gerçek ödeme entegrasyonunda payment_status güncellemesi
-- normalde bir sunucu tarafı (service role / webhook) üzerinden
-- yapılmalı, bu yüzden update için client-side policy bilerek
-- eklenmedi. Demo aşamasında insert ile 'paid' oluşturuyoruz.
drop policy if exists "select own enrollments" on public.enrollments;
create policy "select own enrollments" on public.enrollments
  for select using (auth.uid() = user_id);
drop policy if exists "insert own enrollments" on public.enrollments;
create policy "insert own enrollments" on public.enrollments
  for insert with check (auth.uid() = user_id);

-- program_progress policies
drop policy if exists "select own progress" on public.program_progress;
create policy "select own progress" on public.program_progress
  for select using (auth.uid() = user_id);
drop policy if exists "insert own progress" on public.program_progress;
create policy "insert own progress" on public.program_progress
  for insert with check (auth.uid() = user_id);
drop policy if exists "update own progress" on public.program_progress;
create policy "update own progress" on public.program_progress
  for update using (auth.uid() = user_id) with check (auth.uid() = user_id);

-- control_pause_logs policies
drop policy if exists "select own cp logs" on public.control_pause_logs;
create policy "select own cp logs" on public.control_pause_logs
  for select using (auth.uid() = user_id);
drop policy if exists "insert own cp logs" on public.control_pause_logs;
create policy "insert own cp logs" on public.control_pause_logs
  for insert with check (auth.uid() = user_id);
drop policy if exists "delete own cp logs" on public.control_pause_logs;
create policy "delete own cp logs" on public.control_pause_logs
  for delete using (auth.uid() = user_id);

-- ============================================================
-- KVKK / veri silme desteği:
-- Kullanıcı "verilerimi sil" dediğinde, auth.users satırını
-- Supabase Admin API (service role) ile silmek yeterli —
-- on delete cascade sayesinde yukarıdaki 4 tablodaki tüm
-- ilişkili satırlar da otomatik silinir. Bu işlem client-side
-- yapılamaz (admin yetkisi gerektirir), bir sonraki backend
-- fazında küçük bir Edge Function olarak eklenecek.
-- ============================================================
