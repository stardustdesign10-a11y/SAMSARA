# Aviso de novos pedidos de contratação (SAM-003 / SAM-016)

Quando alguém envia o formulário "Contrate a banda", a mensagem é gravada na tabela `messages`. Para a banda saber na hora, o repositório traz **duas alternativas**. Só uma deve estar ligada.

## Estado real (confirmado em 08/12/2026)

**Ligada: Opção 2, Google Apps Script + Gmail.** Em Supabase > Integrations > Database Webhooks existe um único webhook, `avisar-contato`: tabela `messages`, evento `INSERT`, `POST` para `https://script.google.com/macros/s/…`.

**Não publicada: Opção 1.** O código da Edge Function fica no repositório como alternativa. Nenhum webhook aponta para ela.

## Opção 2 — Google Apps Script + Gmail (em uso)

Arquivo: `supabase/gmail-aviso.gs`

**Fluxo:** INSERT em `messages` → webhook `avisar-contato` → URL do "App da Web" com `?token=SEGREDO` → `GmailApp.sendEmail` para o endereço da propriedade `DESTINO` (ou, sem ela, para a conta Google que publicou o script), com "responder para" o e-mail do contratante.

**Versão endurecida (08/12/2026, 18/18 testes simulados em Node):**
- o segredo sai do código e vai para as Propriedades do script (`SEGREDO`, no mínimo 16 caracteres);
- o token é comparado sem parar no primeiro caractere diferente;
- aceita só JSON de até 20 KB, com evento `INSERT` da tabela `messages`;
- valida e corta os campos (nome 100, e-mail 150, mensagem 5000) e tira as quebras de linha do assunto;
- se o e-mail do contratante for inválido, ainda avisa a banda (só não preenche o "responder para");
- confere a cota diária do Gmail antes de enviar;
- `try/catch` em tudo; os registros de erro não contêm dados pessoais.

**Para aplicar** (no editor do Apps Script, conta que publicou o script):
1. Propriedades do script: criar `SEGREDO` com o mesmo valor que está depois de `?token=` na URL do webhook, e `DESTINO` com o e-mail que recebe os avisos (`thesamsarabandtt@gmail.com`).
2. Substituir o código pelo de `supabase/gmail-aviso.gs` e salvar.
3. Rodar `testar` uma vez. O Google pode pedir de novo a autorização, porque a conferência de cota usa o `MailApp`. Deve chegar um e-mail "Teste".
4. Implantar > Gerenciar implantações > editar > Versão: "Nova versão" > Implantar. A URL continua a mesma, então o webhook não muda.

**Limitações que continuam (do próprio Apps Script):**
1. O Apps Script não lê cabeçalhos HTTP, então o segredo precisa ir na URL. A URL fica só na configuração do webhook no Supabase, nunca no site.
2. A resposta é sempre status 200. O resultado fica no texto da resposta ("ok", "não autorizado", "erro"…) e em Execuções, no editor do Apps Script.
3. Cota diária de envio do Gmail. O anti-spam do SAM-004 (3 envios a cada 10 minutos por pessoa, 30 por hora no total) já limita uma enxurrada.

## Opção 1 — Edge Function + Resend (alternativa, não publicada)

Arquivo: `supabase/functions/notificar-mensagem/index.ts`

**Fluxo:** INSERT em `messages` → Database Webhook (POST, cabeçalho `x-webhook-secret`) → Edge Function → API do Resend → e-mail para `NOTIFY_EMAIL`, com "responder para" o e-mail do contratante.

**Vantagens sobre a Opção 2:** o segredo vai num cabeçalho, e uma falha devolve status de erro ao Supabase. **Custo:** exige conta no Resend, os segredos `WEBHOOK_SECRET`, `RESEND_API_KEY` e `NOTIFY_EMAIL` (em Edge Functions > Secrets, nunca no código), "Verify JWT" desligado, publicação com `supabase functions deploy notificar-mensagem` e, para sair do remetente de teste `onboarding@resend.dev`, um domínio verificado.

**Proteções** (22 testes simulados em 08/12/2026): só POST com JSON de até 20 KB; segredo comparado em tempo constante; falta de configuração → 500; assunto sem quebras de linha; e-mail inválido não descarta o aviso; falha do Resend → 502; logs sem dados pessoais.

Para migrar: publicar a função, configurar os segredos e **só depois** trocar a URL do webhook `avisar-contato`, para nunca ficarem as duas ligadas.

## Testar sem enviar e-mail de verdade

- Apps Script: o `doPost` pode ser chamado com objetos simulados (foi assim que rodaram os 18 testes).
- Edge Function: exporta `tratar(req, env, enviar)`, que aceita um `fetch` simulado (22 testes com Node 22 e `--experimental-strip-types`). Nunca testar com o `RESEND_API_KEY` real sem combinar antes.
