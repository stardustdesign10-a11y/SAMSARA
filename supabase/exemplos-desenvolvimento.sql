-- ⚠ SOMENTE PARA DESENVOLVIMENTO / TESTE. NUNCA RODAR NO BANCO DE PRODUÇÃO.
-- Estes dados são fictícios. Em 08/12/2026 eles estavam no banco real, duplicados,
-- e apareciam no site como se fossem oficiais (ver docs 11_AUDITORIA_2026-12-08.md).
-- Antes ficavam dentro do schema.sql; foram separados em SAM-018.

insert into tracks (title, artist, position) values
  ('Nome da música', 'Artista original', 1),
  ('Outra música', 'Outro artista', 2);

insert into shows (date, venue, city, ticket_url) values
  ('2026-12-12', 'Nome da casa', 'Brasília, DF', 'https://exemplo.com/ingressos');
