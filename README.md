# Samsara

Site oficial e press kit da banda Samsara: HTML, CSS e JavaScript puros, sem build. Os dados (repertório, shows e formulários) ficam no Supabase.

- **No ar:** https://samsara.walysonandradeeee.workers.dev/ (Cloudflare Workers, assets estáticos)
- **Banco:** Supabase, projeto `zdnnumafuttcoplolmrh`

## Estrutura

| Caminho | O que é |
|---|---|
| `index.html` | o site inteiro: topo com a logo animada, Sobre, Repertório, Shows, Galeria, Contato, com estilos e scripts embutidos |
| `presskit.html` | press kit para contratantes (`noindex`) |
| `assets/` | logos, fotos da banda, escamas, ícones e `og.jpg` |
| `assets/fonts/BreatheFire.woff2` | fonte do site (Breathe Fire, da Chequered Ink, com acentos do português acrescentados) |
| `supabase/schema.sql` | estrutura do banco e regras de acesso (RLS). Pode ser rodado de novo sem duplicar nada |
| `supabase/exemplos-desenvolvimento.sql` | dados fictícios. **Nunca rodar em produção** |
| `supabase/migracao-*.sql` | migrações antigas, já aplicadas |
| `supabase/functions/notificar-mensagem/` | Edge Function que avisa a banda por e-mail (Resend) quando chega um pedido de contratação |
| `supabase/gmail-aviso.gs` | alternativa de aviso por Gmail (Google Apps Script). Ver `supabase/NOTIFICACOES.md` |
| `supabase/propostas/` | SQL **proposto e ainda não aplicado** (permissões e anti-spam). Só rodar com aprovação |
| `wrangler.jsonc`, `.assetsignore` | configuração do Cloudflare. O `.assetsignore` impede a publicação do README, da pasta `supabase/` e das configurações |

## Publicar

O Cloudflare publica sozinho a cada push na branch `main` (deploy command `npx wrangler deploy`). A versão nova entra no ar em 1 a 2 minutos.

```
git add .
git commit -m "descrição da mudança"
git push
```

Fluxo recomendado: trabalhar numa branch, testar, e só então juntar na `main`. Detalhes em `CLAUDE.md` e nos documentos de contexto do projeto.

## Supabase

1. **Estrutura:** em SQL Editor > New query, rode `supabase/schema.sql`. Ele é seguro para rodar de novo.
2. **Chave:** a URL do projeto e a chave `publishable` (ou `anon public`) ficam nas constantes `SUPABASE_URL` e `SUPABASE_ANON_KEY`, no fim do `index.html`. Essa chave pode ficar no navegador, porque o acesso é limitado pelo RLS. **Nunca** use a chave `service_role` no site.
3. **Conteúdo:** cadastre músicas em Table Editor > `tracks` (`title`, `artist`) e shows em `shows` (`date`, `venue`, `city`, `ticket_url` opcional, `sold_out`).
   - O site só mostra shows de hoje em diante, pela data de Brasília.
   - Registros sem data, local ou cidade são ignorados.
   - O link de ingresso só aparece se começar com `http://` ou `https://`.
4. **Ensaios:** a tabela `rehearsals` existe, mas a seção saiu do site em 08/12/2026, por decisão da banda.
5. **Dados de exemplo:** o objeto `DEMO` do `index.html` só aparece rodando o site no próprio computador (`localhost` ou arquivo aberto direto). Nunca aparece no site publicado.

## Segurança

- Biblioteca do Supabase com versão fixa e verificação de integridade (SRI).
- Content-Security-Policy no `index.html` e no `presskit.html`: scripts só do próprio site e do jsDelivr, e envio de dados só para o Supabase da banda. Ao adicionar um serviço novo (por exemplo, um player), inclua o domínio dele na CSP.
- Formulários: armadilha anti-robô e intervalo mínimo entre envios no navegador. A proteção real no servidor está proposta em `supabase/propostas/SAM-004-antispam.sql`.

## Testes

Os testes desta fase (Playwright com o Supabase simulado, além de PostgreSQL local para o SQL) estão descritos nos commits e no backlog do projeto. Nenhum teste envia dados ao banco real.
