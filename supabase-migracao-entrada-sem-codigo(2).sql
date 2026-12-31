-- Medbulandos: migração para entrada apenas com nome + correção de permissões
-- Execute no SQL Editor do MESMO projeto Supabase já utilizado.
-- Não apaga participantes nem lançamentos existentes.

create extension if not exists pgcrypto;

-- Permissões SQL necessárias além das políticas RLS.
grant usage on schema public to authenticated;
grant select on public.members, public.study_days, public.special_events, public.app_settings to authenticated;
grant insert, update, delete on public.study_days to authenticated;
grant update (name, photo) on public.members to authenticated;
grant insert, update, delete on public.special_events to authenticated;
grant update (bonus_from) on public.app_settings to authenticated;

-- Mantém as políticas de segurança: cada participante só altera os próprios estudos/perfil;
-- ações administrativas continuam limitadas a quem já possui is_admin=true.

create or replace function public.join_medbulandos(p_name text)
returns void
language plpgsql
security definer
set search_path = public, extensions
as $$
begin
  if auth.uid() is null then
    raise exception 'Sessão anônima não encontrada.';
  end if;
  if length(trim(coalesce(p_name, ''))) < 1 or length(trim(p_name)) > 40 then
    raise exception 'Nome inválido. Use de 1 a 40 caracteres.';
  end if;
  insert into public.members(user_id, name)
  values (auth.uid(), trim(p_name))
  on conflict (user_id) do update set name = excluded.name;
end;
$$;

revoke all on function public.join_medbulandos(text) from public;
grant execute on function public.join_medbulandos(text) to authenticated;

-- Garante a linha de configurações exigida pelo ranking, sem sobrescrever dados existentes.
insert into public.app_settings(id) values (1) on conflict (id) do nothing;
