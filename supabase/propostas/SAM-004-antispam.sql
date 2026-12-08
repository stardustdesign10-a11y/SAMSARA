-- SAM-004 — Proteção contra spam no servidor
-- PROPOSTA. Nada aqui foi executado no banco real. Rodar SÓ com aprovação do proprietário,
-- de preferência primeiro num projeto Supabase de teste.
-- Testado em PostgreSQL 16 local simulando o Supabase/PostgREST (08/12/2026).
--
-- Por quê: o limite atual do site fica no navegador (localStorage) e qualquer script ignora.
-- O que faz:
--   1) limites de tamanho e formato em messages (as outras duas tabelas já têm);
--   2) limite de envios por origem e por tabela, aplicado pelo próprio banco.
-- Privacidade (LGPD): o IP não é guardado. Guarda-se só um resumo (hash) com sal, numa tabela
-- separada que ninguém de fora lê, apagado automaticamente depois de 24 horas.

-- -------------------------------------------------------------------------------------
-- 1) Regras de tamanho/formato em messages
--    "not valid" = vale para novos envios sem reprovar mensagens antigas que já estejam no banco.
-- -------------------------------------------------------------------------------------
alter table messages drop constraint if exists messages_nome_tamanho;
alter table messages add constraint messages_nome_tamanho
  check (char_length(btrim(name)) between 1 and 100) not valid;
alter table messages drop constraint if exists messages_email_formato;
alter table messages add constraint messages_email_formato
  check (char_length(email) <= 150 and email ~ '^[^[:space:]@]+@[^[:space:]@]+\.[^[:space:]@]+$') not valid;

-- -------------------------------------------------------------------------------------
-- 2) Limite de envios
-- -------------------------------------------------------------------------------------
create table if not exists envios_recentes (
  id bigint generated always as identity primary key,
  tabela text not null,
  origem text,                     -- hash do IP (nunca o IP)
  criado timestamptz not null default now()
);
create index if not exists envios_recentes_busca on envios_recentes (tabela, origem, criado);
alter table envios_recentes enable row level security;   -- sem policies: invisível pela API pública
revoke all on envios_recentes from anon, authenticated;

create or replace function limitar_envios() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  cab json := nullif(current_setting('request.headers', true), '')::json;
  ip text := btrim(split_part(coalesce(cab ->> 'cf-connecting-ip', cab ->> 'x-forwarded-for', ''), ',', 1));
  v_origem text := case when ip = '' then null
                      else encode(sha256(convert_to('samsara:' || ip, 'UTF8')), 'hex') end;
  por_origem int := case tg_table_name when 'messages' then 3 else 5 end;   -- por 10 minutos
  total_hora int := case tg_table_name when 'messages' then 30 else 60 end; -- de todo mundo, por hora
begin
  -- sem cabeçalhos = inserção feita pelo painel/SQL Editor: não limita
  if cab is null then return new; end if;

  delete from envios_recentes e where e.criado < now() - interval '24 hours';

  if v_origem is not null and (select count(*) from envios_recentes e
       where e.tabela = tg_table_name and e.origem = v_origem and e.criado > now() - interval '10 minutes') >= por_origem then
    raise exception 'limite de envios atingido' using errcode = 'P0001', hint = 'tente de novo em alguns minutos';
  end if;
  if (select count(*) from envios_recentes e
       where e.tabela = tg_table_name and e.criado > now() - interval '1 hour') >= total_hora then
    raise exception 'limite geral de envios atingido' using errcode = 'P0001';
  end if;

  insert into envios_recentes (tabela, origem) values (tg_table_name, v_origem);
  return new;
end $$;
revoke all on function limitar_envios() from public, anon, authenticated;

drop trigger if exists limitar_envios on messages;
create trigger limitar_envios before insert on messages for each row execute function limitar_envios();
drop trigger if exists limitar_envios on song_requests;
create trigger limitar_envios before insert on song_requests for each row execute function limitar_envios();
drop trigger if exists limitar_envios on subscribers;
create trigger limitar_envios before insert on subscribers for each row execute function limitar_envios();

-- Para desfazer:
-- drop trigger if exists limitar_envios on messages; drop trigger if exists limitar_envios on song_requests;
-- drop trigger if exists limitar_envios on subscribers; drop function if exists limitar_envios();
-- drop table if exists envios_recentes;
-- alter table messages drop constraint if exists messages_nome_tamanho;
-- alter table messages drop constraint if exists messages_email_formato;
