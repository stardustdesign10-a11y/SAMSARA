# Samsara

Site de portfólio da banda Samsara (HTML, CSS e JavaScript puros), com dados no Supabase e hospedagem no Netlify.

## Estrutura

- `index.html`: o site inteiro (logo animada, sobre, músicas, shows, galeria e contato)
- `assets/`: logos e fotos da banda
- `supabase/schema.sql`: tabelas e regras de acesso do banco

## Configurar o Supabase

1. No Supabase, abra o SQL Editor e rode o conteúdo de `supabase/schema.sql`.
2. Em Project Settings > API, copie a URL do projeto e a chave `anon public` (ou `publishable`).
3. Cole os dois valores nas constantes `SUPABASE_URL` e `SUPABASE_ANON_KEY`, no final do `index.html`.

A chave `anon` pode ficar no navegador: o acesso é limitado pelas regras (RLS) do `schema.sql`. Nunca use a chave `service_role` aqui.

## Publicar no Netlify

Conecte este repositório ao Netlify (Add new site > Import from Git). Não há build: deixe o comando vazio e a pasta de publicação como `/`.
