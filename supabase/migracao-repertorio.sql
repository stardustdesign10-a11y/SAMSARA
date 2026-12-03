-- Rode UMA vez no SQL Editor do Supabase (banco que já existe)
alter table tracks add column if not exists artist text;

-- Cadastre o repertório assim (ou pelo Table Editor > tracks):
-- insert into tracks (title, artist, position) values
--   ('Nome da música', 'Artista original', 1);
