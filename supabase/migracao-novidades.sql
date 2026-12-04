-- Rode UMA vez no SQL Editor do Supabase (banco que já existe)

-- repertório de cover
alter table tracks add column if not exists artist text;

-- pedidos de música feitos pelo público (só enviar, ninguém lê pelo site)
create table if not exists song_requests (
  id bigint generated always as identity primary key,
  song text not null check (char_length(song) between 1 and 120),
  artist text check (artist is null or char_length(artist) <= 120),
  name text check (name is null or char_length(name) <= 80),
  created_at timestamptz default now()
);
alter table song_requests enable row level security;
drop policy if exists "envio publico pedidos" on song_requests;
create policy "envio publico pedidos" on song_requests for insert with check (true);

-- lista de avisos de shows (e-mail ou WhatsApp)
create table if not exists subscribers (
  id bigint generated always as identity primary key,
  contact text not null check (char_length(contact) between 5 and 150),
  created_at timestamptz default now()
);
alter table subscribers enable row level security;
drop policy if exists "envio publico avisos" on subscribers;
create policy "envio publico avisos" on subscribers for insert with check (true);
