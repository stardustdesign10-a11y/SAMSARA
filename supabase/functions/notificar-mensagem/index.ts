// Edge Function: manda um e-mail para a banda quando chega uma mensagem pelo formulário.
// Chamada por um Database Webhook da tabela "messages" (evento INSERT).
// Segredos (NUNCA no código): RESEND_API_KEY, NOTIFY_EMAIL e WEBHOOK_SECRET.
// Desligue "Verify JWT" desta função: quem protege a chamada é o cabeçalho x-webhook-secret.
Deno.serve(async (req) => {
  if (req.headers.get("x-webhook-secret") !== Deno.env.get("WEBHOOK_SECRET")) {
    return new Response("não autorizado", { status: 401 });
  }
  const { record } = await req.json();
  if (!record) return new Response("sem registro", { status: 400 });

  const r = await fetch("https://api.resend.com/emails", {
    method: "POST",
    headers: {
      "Authorization": `Bearer ${Deno.env.get("RESEND_API_KEY")}`,
      "Content-Type": "application/json",
    },
    body: JSON.stringify({
      from: "Samsara Site <onboarding@resend.dev>",
      to: [Deno.env.get("NOTIFY_EMAIL")],
      reply_to: record.email,
      subject: `Novo contato pelo site: ${record.name}`,
      text: `${record.name} <${record.email}>\n\n${record.message}`,
    }),
  });
  return new Response(r.ok ? "ok" : "erro ao enviar", { status: r.ok ? 200 : 500 });
});
