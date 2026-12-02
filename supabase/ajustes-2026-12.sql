-- Ajustes de 12/2026: resolve os avisos de segurança e desempenho do Supabase.
-- Pode rodar mais de uma vez sem estragar nada.

-- 1) Função que atualiza a data: caminho de busca fixo (aviso "Function Search Path Mutable").
create or replace function public.marcar_atualizado() returns trigger
  language plpgsql set search_path = '' as $$
begin new.atualizado = now(); return new; end $$;

-- 2) Regras de acesso: auth.uid() dentro de (select ...) para ser calculado uma vez por consulta,
--    e não uma vez por linha (aviso "Auth RLS Initialization Plan").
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

drop policy if exists "ver a si mesmo" on public.editores;
create policy "ver a si mesmo" on public.editores for select to authenticated
  using (user_id = (select auth.uid()));

drop policy if exists "editores leem sugestoes" on public.sugestoes;
create policy "editores leem sugestoes" on public.sugestoes for select to authenticated
  using (exists (select 1 from public.editores e where e.user_id = (select auth.uid())));
drop policy if exists "editores apagam sugestoes" on public.sugestoes;
create policy "editores apagam sugestoes" on public.sugestoes for delete to authenticated
  using (exists (select 1 from public.editores e where e.user_id = (select auth.uid())));

-- 3) Sugestões: qualquer pessoa ainda pode mandar, mas só com o nome preenchido
--    (aviso "RLS Policy Always True").
drop policy if exists "qualquer um sugere" on public.sugestoes;
create policy "qualquer um sugere" on public.sugestoes for insert to anon, authenticated
  with check (char_length(trim(nome)) between 2 and 120);

-- 4) Sem índice extra: o site ordena a lista sozinho, e o Supabase avisa que índice sem uso é desperdício.
drop index if exists public.lugares_nome_idx;
