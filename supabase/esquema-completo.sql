-- Histórias por viver: o banco inteiro, do jeito que está em 12/2026.
-- Serve para recriar o projeto do zero num Supabase novo (SQL Editor > Run).
-- Depois de rodar: crie o seu usuário em Authentication > Users, rode o editora.sql
-- e desligue "Allow new users to sign up" em Authentication > Sign In / Providers.

-- ---------- Tabelas ----------
create table if not exists public.lugares (
  id          text primary key,
  nome        text not null,
  tipo        text,
  bairro      text,
  endereco    text,
  lat         double precision,
  lng         double precision,
  preco       smallint,
  status      text not null default 'quero' check (status in ('quero', 'fui')),
  favorito    boolean not null default false,
  tiktok      text,
  porque      text,
  visita      jsonb,
  post        jsonb,
  criado      timestamptz not null default now(),
  atualizado  timestamptz not null default now()
);
alter table public.lugares add column if not exists favorito boolean not null default false;

create table if not exists public.editores (
  user_id uuid primary key references auth.users (id) on delete cascade
);

create table if not exists public.sugestoes (
  id          uuid primary key default gen_random_uuid(),
  nome        text not null check (char_length(nome) between 2 and 120),
  link        text check (link is null or char_length(link) <= 500),
  quem        text check (quem is null or char_length(quem) <= 60),
  comentario  text check (comentario is null or char_length(comentario) <= 600),
  criado      timestamptz not null default now()
);

alter table public.lugares   enable row level security;
alter table public.editores  enable row level security;
alter table public.sugestoes enable row level security;

-- ---------- Regras de acesso ----------
-- Lugares: todo mundo lê; só editores criam, mudam e tiram.
drop policy if exists "todos leem" on public.lugares;
create policy "todos leem" on public.lugares for select using (true);
drop policy if exists "editores criam" on public.lugares;
create policy "editores criam" on public.lugares for insert to authenticated
  with check (exists (select 1 from public.editores e where e.user_id = (select auth.uid())));
drop policy if exists "editores mudam" on public.lugares;
create policy "editores mudam" on public.lugares for update to authenticated
  using (exists (select 1 from public.editores e where e.user_id = (select auth.uid())))
  with check (exists (select 1 from public.editores e where e.user_id = (select auth.uid())));
drop policy if exists "editores tiram" on public.lugares;
create policy "editores tiram" on public.lugares for delete to authenticated
  using (exists (select 1 from public.editores e where e.user_id = (select auth.uid())));

-- Editores: cada pessoa só vê se ela mesma é editora.
drop policy if exists "ver a si mesmo" on public.editores;
create policy "ver a si mesmo" on public.editores for select to authenticated
  using (user_id = (select auth.uid()));

-- Sugestões: qualquer pessoa manda (com nome); só editores leem e apagam.
drop policy if exists "qualquer um sugere" on public.sugestoes;
create policy "qualquer um sugere" on public.sugestoes for insert to anon, authenticated
  with check (char_length(trim(nome)) between 2 and 120);
drop policy if exists "editores leem sugestoes" on public.sugestoes;
create policy "editores leem sugestoes" on public.sugestoes for select to authenticated
  using (exists (select 1 from public.editores e where e.user_id = (select auth.uid())));
drop policy if exists "editores apagam sugestoes" on public.sugestoes;
create policy "editores apagam sugestoes" on public.sugestoes for delete to authenticated
  using (exists (select 1 from public.editores e where e.user_id = (select auth.uid())));

-- ---------- Permissões das tabelas ----------
grant usage on schema public to anon, authenticated, service_role;
grant select on public.lugares to anon;
grant select, insert, update, delete on public.lugares to authenticated;
grant all on public.lugares to service_role;
grant select on public.editores to authenticated;
grant all on public.editores to service_role;
grant insert on public.sugestoes to anon, authenticated;
grant select, delete on public.sugestoes to authenticated;
grant all on public.sugestoes to service_role;

-- ---------- Data de mudança automática ----------
create or replace function public.marcar_atualizado() returns trigger
  language plpgsql set search_path = '' as $$
begin new.atualizado = now(); return new; end $$;
drop trigger if exists lugares_atualizado on public.lugares;
create trigger lugares_atualizado before update on public.lugares
  for each row execute function public.marcar_atualizado();
