-- Estrutura do banco do site Samsara (Supabase).
-- Pode ser rodado mais de uma vez sem erro e sem duplicar nada (SAM-018):
-- tabelas com "if not exists", colunas com "add column if not exists",
-- políticas recriadas com "drop policy if exists".
-- NÃO contém dados. Exemplos para desenvolvimento estão em exemplos-desenvolvimento.sql
-- (nunca rodar aquele arquivo no banco de produção).
--
-- Onde rodar: Supabase > SQL Editor > New query > Run.

-- ------------------------------------------------------------------
-- Conteúdo público
-- ------------------------------------------------------------------
create table if not exists tracks (
  id bigint generated always as identity primary key,
  title text not null,
  album text,
  artist text,            -- artista original (banda cover)
  year int,
  url text,               -- link do Spotify / YouTube / Bandcamp
  position int default 0
);
alter table tracks add column if not exists artist text;   -- bancos antigos (antes da migração do repertório)

create table if not exists shows (
  id bigint generated always as identity primary key,
  date date not null,
  venue text not null,
  city text not null,
  ticket_url text,
  sold_out boolean default false
);

create table if not exists rehearsals (
  id bigint generated always as identity primary key,
  date date not null,
  place text not null,
  notes text
);

-- ------------------------------------------------------------------
-- Envios do público (ninguém lê pelo site)
-- ------------------------------------------------------------------
create table if not exists messages (
  id bigint generated always as identity primary key,
  name text not null,
  email text not null,
  message text not null,
  created_at timestamptz default now()
);

create table if not exists song_requests (
  id bigint generated always as identity primary key,
  song text not null check (char_length(song) between 1 and 120),
  artist text check (artist is null or char_length(artist) <= 120),
  name text check (name is null or char_length(name) <= 80),
  created_at timestamptz default now()
);

create table if not exists subscribers (
  id bigint generated always as identity primary key,
  contact text not null check (char_length(contact) between 5 and 150),
  created_at timestamptz default now()
);

-- ------------------------------------------------------------------
-- Segurança: RLS ligado em todas as tabelas
-- ------------------------------------------------------------------
alter table tracks        enable row level security;
alter table shows         enable row level security;
alter table rehearsals    enable row level security;
alter table messages      enable row level security;
alter table song_requests enable row level security;
alter table subscribers   enable row level security;

-- visitantes só leem músicas e shows
drop policy if exists "leitura publica tracks" on tracks;
create policy "leitura publica tracks" on tracks for select using (true);
drop policy if exists "leitura publica shows" on shows;
create policy "leitura publica shows" on shows for select using (true);

-- ensaios: a seção saiu do site em 08/12/2026 (SAM-014). A leitura pública continua
-- como estava no banco; para fechá-la, ver supabase/propostas/SAM-002-rls-e-grants.sql
drop policy if exists "leitura publica rehearsals" on rehearsals;
create policy "leitura publica rehearsals" on rehearsals for select using (true);

-- visitantes só enviam (não conseguem ler o que outros enviaram)
drop policy if exists "envio publico messages" on messages;
create policy "envio publico messages" on messages for insert
  with check (char_length(message) between 1 and 2000);
drop policy if exists "envio publico pedidos" on song_requests;
create policy "envio publico pedidos" on song_requests for insert with check (true);
drop policy if exists "envio publico avisos" on subscribers;
create policy "envio publico avisos" on subscribers for insert with check (true);
