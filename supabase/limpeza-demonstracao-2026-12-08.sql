-- Limpeza dos dados de DEMONSTRAÇÃO encontrados na auditoria de 08/12/2026 (docs: 11_AUDITORIA_2026-12-08.md)
-- Autorizado pelo proprietário em 08/12/2026. Rodar UMA vez no Supabase: SQL Editor > New query.
--
-- O que existe hoje (leitura pública em 08/12/2026) e será apagado:
--   tracks:     "Primeira faixa" x2 e "Segunda faixa" x2 (artist vazio)            -> 4 linhas
--   shows:      12/12/2026, "Nome da casa", Brasília, DF, https://exemplo.com/...  -> 2 linhas
--   rehearsals: 10/12/2026, "Estúdio da banda", "Ensaio aberto, 19h"               -> 1 linha
-- Nenhuma outra tabela é tocada (messages, subscribers e song_requests ficam intactas).

-- PASSO 1: CONFERIR (rode só este bloco primeiro; devem aparecer 7 linhas)
select 'tracks' as tabela, id::text, title as descricao from tracks
 where title in ('Primeira faixa', 'Segunda faixa') and artist is null
union all
select 'shows', id::text, date || ' ' || venue from shows
 where date = '2026-12-12' and venue = 'Nome da casa' and city = 'Brasília, DF' and ticket_url = 'https://exemplo.com/ingressos'
union all
select 'rehearsals', id::text, date || ' ' || place from rehearsals
 where date = '2026-12-10' and place = 'Estúdio da banda' and notes = 'Ensaio aberto, 19h';

-- PASSO 2: APAGAR (rode depois de conferir)
-- Trava de segurança: se a quantidade apagada não for exatamente 4 + 2 + 1, tudo é desfeito e nada é apagado.
do $$
declare t int; s int; r int;
begin
  delete from tracks
   where title in ('Primeira faixa', 'Segunda faixa') and artist is null;
  get diagnostics t = row_count;

  delete from shows
   where date = '2026-12-12' and venue = 'Nome da casa' and city = 'Brasília, DF' and ticket_url = 'https://exemplo.com/ingressos';
  get diagnostics s = row_count;

  delete from rehearsals
   where date = '2026-12-10' and place = 'Estúdio da banda' and notes = 'Ensaio aberto, 19h';
  get diagnostics r = row_count;

  if t <> 4 or s <> 2 or r <> 1 then
    raise exception 'Quantidade diferente do esperado (tracks %, shows %, rehearsals %). Nada foi apagado.', t, s, r;
  end if;
  raise notice 'Pronto. Apagado: tracks %, shows %, rehearsals %.', t, s, r;
end $$;
