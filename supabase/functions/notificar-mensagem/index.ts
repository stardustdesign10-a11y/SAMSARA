// Edge Function: manda um e-mail para a banda quando chega uma mensagem pelo formulário de contratação.
// Chamada por um Database Webhook da tabela "messages" (evento INSERT).
// Segredos (NUNCA no código): RESEND_API_KEY, NOTIFY_EMAIL e WEBHOOK_SECRET.
// Desligue "Verify JWT" desta função: quem protege a chamada é o cabeçalho x-webhook-secret.
//
// SAM-003 (08/12/2026): só aceita POST com JSON; corpo limitado a 20 KB; segredo comparado em tempo
// constante; configuração ausente gera erro claro; campos validados e limpos; uma mensagem de contratação
// nunca é descartada por e-mail mal formatado (só perde o "responder para"); falha do Resend vira 502;
// os logs não contêm nome, e-mail nem texto da mensagem.

const TAMANHO_MAXIMO = 20_000;
const EMAIL_VALIDO = /^[^\s@<>,;"]+@[^\s@<>,;"]+\.[^\s@<>,;"]+$/;

function resposta(texto: string, status: number, extras: Record<string, string> = {}) {
  return new Response(texto, { status, headers: { "content-type": "text/plain; charset=utf-8", ...extras } });
}

// compara sem vazar, pelo tempo de resposta, quantos caracteres do segredo estão certos
function segredoConfere(recebido: string, esperado: string) {
  const a = new TextEncoder().encode(recebido), b = new TextEncoder().encode(esperado);
  let diferenca = a.length ^ b.length;
  for (let i = 0; i < b.length; i++) diferenca |= (a[i] ?? 0) ^ b[i];
  return diferenca === 0;
}

const umaLinha = (t: unknown, max: number) => String(t ?? "").replace(/[\r\n\t]+/g, " ").trim().slice(0, max);
const texto = (t: unknown, max: number) => String(t ?? "").trim().slice(0, max);

export async function tratar(req: Request, env: Record<string, string | undefined>, enviar: typeof fetch = fetch) {
  if (req.method !== "POST") return resposta("método não permitido", 405, { Allow: "POST" });

  const segredo = env.WEBHOOK_SECRET, chave = env.RESEND_API_KEY, destino = env.NOTIFY_EMAIL;
  if (!segredo || !chave || !destino) {
    console.error("notificar-mensagem: configuração incompleta (WEBHOOK_SECRET, RESEND_API_KEY ou NOTIFY_EMAIL)");
    return resposta("configuração incompleta", 500);
  }
  if (!segredoConfere(req.headers.get("x-webhook-secret") ?? "", segredo)) return resposta("não autorizado", 401);
  if (!(req.headers.get("content-type") ?? "").toLowerCase().includes("application/json")) return resposta("esperado JSON", 415);

  const bruto = await req.text();
  if (new TextEncoder().encode(bruto).length > TAMANHO_MAXIMO) return resposta("corpo grande demais", 413);

  let corpo: any;
  try { corpo = JSON.parse(bruto); } catch { return resposta("JSON inválido", 400); }
  const r = corpo?.record;
  if (!r || typeof r !== "object") return resposta("sem registro", 400);
  if (typeof r.name !== "string" || typeof r.email !== "string" || typeof r.message !== "string") {
    return resposta("registro incompleto", 422);
  }

  const nome = umaLinha(r.name, 100) || "(sem nome)";
  const email = umaLinha(r.email, 150);
  const mensagem = texto(r.message, 2000);
  const emailOk = EMAIL_VALIDO.test(email);

  const email_resend: Record<string, unknown> = {
    from: "Samsara Site <onboarding@resend.dev>",
    to: [destino],
    subject: `Novo contato pelo site: ${nome}`,
    text: `${nome} <${email || "sem e-mail"}>${emailOk ? "" : " (e-mail possivelmente inválido)"}\n\n${mensagem}`,
  };
  if (emailOk) email_resend.reply_to = email;

  try {
    const r2 = await enviar("https://api.resend.com/emails", {
      method: "POST",
      headers: { "Authorization": `Bearer ${chave}`, "Content-Type": "application/json" },
      body: JSON.stringify(email_resend),
    });
    if (!r2.ok) {
      console.error(`notificar-mensagem: Resend respondeu ${r2.status}`);
      return resposta("erro ao enviar", 502);
    }
    return resposta("ok", 200);
  } catch (_e) {
    console.error("notificar-mensagem: falha de rede ao chamar o Resend");
    return resposta("erro ao enviar", 502);
  }
}

// No Supabase (Deno) a função atende as requisições; em testes locais (Node) só exporta tratar().
// deno-lint-ignore no-explicit-any
const D = (globalThis as any).Deno;
if (D?.serve) D.serve((req: Request) => tratar(req, D.env.toObject()));
