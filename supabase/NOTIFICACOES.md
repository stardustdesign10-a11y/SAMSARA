# Aviso de novos pedidos de contratação (SAM-016)

Quando alguém envia o formulário "Contrate a banda", a mensagem é gravada na tabela `messages`. Para a banda saber na hora, o repositório traz **duas alternativas**. Só uma deve estar ligada.

> **Estado real ainda não confirmado** (08/12/2026): não se sabe se algum Database Webhook está configurado no Supabase, nem qual. Para conferir: Supabase > Database > Webhooks.

## Opção 1 — Edge Function + Resend (recomendada)

Arquivo: `supabase/functions/notificar-mensagem/index.ts`

**Fluxo:** INSERT em `messages` → Database Webhook (POST, cabeçalho `x-webhook-secret`) → Edge Function → API do Resend → e-mail para `NOTIFY_EMAIL`, com "responder para" o e-mail do contratante.

**Segredos**, configurados em Edge Functions > Secrets e nunca no código: `WEBHOOK_SECRET`, `RESEND_API_KEY` e `NOTIFY_EMAIL`.

**Configuração:** desligar "Verify JWT" nessa função (quem protege é o cabeçalho com o segredo).

**Proteções** (SAM-003, 08/12/2026):
- aceita só POST com JSON, de até 20 KB;
- o segredo é comparado em tempo constante;
- se faltar configuração, devolve 500 com mensagem clara;
- tira as quebras de linha do assunto;
- se o e-mail do contratante for inválido, ainda avisa a banda (só não preenche o "responder para");
- os logs não contêm dados pessoais.

**Pendente, exige aprovação:**
- publicar a versão nova da função (`supabase functions deploy notificar-mensagem`);
- trocar o remetente `onboarding@resend.dev`, que é o domínio de teste do Resend, por um domínio verificado da banda.

## Opção 2 — Google Apps Script + Gmail

Arquivo: `supabase/gmail-aviso.gs`

**Fluxo:** INSERT em `messages` → Database Webhook para a URL do "App da Web" do Apps Script, com `?token=SEGREDO` → `GmailApp.sendEmail` para a própria conta Google que publicou o script.

**Permissões:** o script pede acesso para enviar e-mails pelo Gmail da conta que o publicou, e roda como essa conta.

**Riscos encontrados:**
1. O segredo vai na **URL** (`?token=`). URLs costumam ficar registradas em logs (do webhook, de proxies e do Google). A Opção 1 usa cabeçalho, o que é melhor.
2. Não há `try/catch`: um JSON inválido gera erro no script. Ele sempre responde "ok" ou "não autorizado" com status 200, então o Supabase não sabe quando o envio falhou.
3. Não valida os campos do registro nem limita o tamanho.
4. O Apps Script tem cota diária de envio do Gmail. Uma enxurrada de spam pode esgotá-la. O anti-spam proposto em SAM-004 reduz esse risco.

**Recomendação:** usar só a Opção 1. Se a banda preferir o Gmail, endurecer o script (try/catch, validação, segredo num cabeçalho) antes de usá-lo.

## Testar sem enviar e-mail de verdade

A Edge Function exporta `tratar(req, env, enviar)`: dá para chamá-la com um `fetch` simulado. Foi assim que os 22 testes de 08/12/2026 rodaram, com Node 22 e `--experimental-strip-types`. Nunca testar com o `RESEND_API_KEY` real sem combinar antes.
