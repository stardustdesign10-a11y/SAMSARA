-- Rode no Supabase: SQL Editor > New query > Run

create table if not exists tracks (
  id bigint generated always as identity primary key,
  title text not null,
  album text,
  artist text,            -- artista original (banda cover)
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
insert into tracks (title, artist, position) values
  ('Nome da música', 'Artista original', 1),
  ('Outra música', 'Outro artista', 2);
insert into shows (date, venue, city, ticket_url) values
  ('2026-12-12', 'Nome da casa', 'Brasília, DF', 'https://exemplo.com/ingressos');

create table if not exists rehearsals (
  id bigint generated always as identity primary key,
  date date not null,
  place text not null,
  notes text
);
alter table rehearsals enable row level security;
create policy "leitura publica rehearsals" on rehearsals for select using (true);

-- pedidos de música do público e lista de avisos (só enviar)
create table if not exists song_requests (
  id bigint generated always as identity primary key,
  song text not null check (char_length(song) between 1 and 120),
  artist text check (artist is null or char_length(artist) <= 120),
  name text check (name is null or char_length(name) <= 80),
  created_at timestamptz default now()
);
alter table song_requests enable row level security;
create policy "envio publico pedidos" on song_requests for insert with check (true);

create table if not exists subscribers (
  id bigint generated always as identity primary key,
  contact text not null check (char_length(contact) between 5 and 150),
  created_at timestamptz default now()
);
alter table subscribers enable row level security;
create policy "envio publico avisos" on subscribers for insert with check (true);
