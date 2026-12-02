-- Favoritos da casa: marca os lugares que você mais gosta (aparece para todos).
-- Cole no SQL Editor do Supabase e clique em Run.
alter table public.lugares add column if not exists favorito boolean not null default false;
