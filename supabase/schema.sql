-- Rode no Supabase: SQL Editor > New query > Run

create table if not exists tracks (
  id bigint generated always as identity primary key,
  title text not null,
  album text,
  year int,
  url text,               -- link do Spotify / YouTube / Bandcamp
  position int default 0
);

create table if not exists shows (
  id bigint generated always as identity primary key,
  date date not null,
  venue text not null,
  city text not null,
  ticket_url text,
  sold_out boolean default false
);

create table if not exists messages (
  id bigint generated always as identity primary key,
  name text not null,
  email text not null,
  message text not null,
  created_at timestamptz default now()
);

alter table tracks   enable row level security;
alter table shows    enable row level security;
alter table messages enable row level security;

-- visitantes só leem músicas e shows
create policy "leitura publica tracks" on tracks for select using (true);
create policy "leitura publica shows"  on shows  for select using (true);

-- visitantes só enviam mensagens (não conseguem ler as dos outros)
create policy "envio publico messages" on messages for insert
  with check (char_length(message) between 1 and 2000);

-- exemplos
insert into tracks (title, album, year, url, position) values
  ('Primeira faixa', 'Ouroboros', 2026, 'https://open.spotify.com/', 1),
  ('Segunda faixa',  'Ouroboros', 2026, 'https://open.spotify.com/', 2);
insert into shows (date, venue, city, ticket_url) values
  ('2026-12-12', 'Nome da casa', 'Brasília, DF', 'https://exemplo.com/ingressos');
