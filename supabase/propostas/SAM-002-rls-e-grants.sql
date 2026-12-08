-- SAM-002 — Auditoria de RLS e permissões (grants)
-- PROPOSTA. Nada aqui foi executado no banco real. Rodar SÓ com aprovação do proprietário.
-- Testado em PostgreSQL 16 local, simulando os papéis anon/authenticated do Supabase (08/12/2026).
--
-- Contexto: o Supabase dá, por padrão, TODAS as permissões de tabela aos papéis anon e authenticated
-- e confia no RLS para barrar. Hoje o RLS barra corretamente (verificado em 08/12: leitura pública de
-- messages/subscribers/song_requests devolve 0 linhas). As revogações abaixo são uma segunda camada:
-- se algum dia alguém criar uma policy errada, a permissão já não existe.

-- =====================================================================================
-- PARTE A — DIAGNÓSTICO (somente leitura; pode rodar à vontade, não altera nada)
-- =====================================================================================

-- A1. RLS ligado em cada tabela?
select c.relname as tabela, c.relrowsecurity as rls_ligado, c.relforcerowsecurity as rls_forcado
from pg_class c join pg_namespace n on n.oid = c.relnamespace
where n.nspname = 'public' and c.relkind = 'r' order by 1;

-- A2. Policies existentes
select tablename as tabela, policyname as policy, cmd as operacao, roles, qual as usando, with_check
from pg_policies where schemaname = 'public' order by 1, 2;

-- A3. Permissões dos papéis públicos
select table_name as tabela, grantee as papel, string_agg(privilege_type, ', ' order by privilege_type) as permissoes
from information_schema.role_table_grants
where table_schema = 'public' and grantee in ('anon', 'authenticated')
group by 1, 2 order by 1, 2;

-- =====================================================================================
-- PARTE B — ENDURECIMENTO PROPOSTO (exige aprovação; não muda nada para o visitante)
-- Resultado esperado: o site continua lendo tracks/shows e enviando nos 3 formulários.
-- =====================================================================================

-- B1. Ninguém de fora altera nem apaga nada, em nenhuma tabela
revoke update, delete, truncate, references, trigger
  on tracks, shows, rehearsals, messages, song_requests, subscribers
  from anon, authenticated;

-- B2. Conteúdo público: só leitura (o cadastro é feito pelo painel, que usa papel administrativo)
revoke insert on tracks, shows, rehearsals from anon, authenticated;

-- B3. Envios do público: só inserir, nunca ler
revoke select on messages, song_requests, subscribers from anon, authenticated;

-- =====================================================================================
-- PARTE C — OPCIONAL (decisão SAM-014: ensaios fora do site). Só rodar se a banda quiser
-- que a agenda de ensaios deixe de ser legível pela API pública.
-- =====================================================================================
-- drop policy if exists "leitura publica rehearsals" on rehearsals;
-- revoke select on rehearsals from anon, authenticated;

-- Para desfazer B (voltar ao padrão do Supabase):
-- grant all on tracks, shows, rehearsals, messages, song_requests, subscribers to anon, authenticated;
