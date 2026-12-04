// Aviso por e-mail via Gmail, sem serviço externo.
// Cole este código em script.google.com (projeto novo), publique como "App da Web"
// e use o endereço gerado em um Database Webhook do Supabase (tabela "messages", evento INSERT).
// NÃO coloque a senha real aqui se for compartilhar este arquivo: ela fica só no Apps Script e na URL do webhook.

const SEGREDO = "TROQUE_POR_UMA_SENHA_LONGA";   // a mesma senha vai no final da URL do webhook: ?token=...

function doPost(e) {
  if (!e || !e.parameter || e.parameter.token !== SEGREDO) {
    return ContentService.createTextOutput("não autorizado");
  }
  const r = JSON.parse(e.postData.contents).record;       // a linha nova da tabela messages
  const para = Session.getEffectiveUser().getEmail();      // chega no Gmail da conta que publicou o script
  const assunto = ("Novo contato pelo site: " + r.name).replace(/[\r\n]+/g, " ");
  GmailApp.sendEmail(para, assunto, r.name + " <" + r.email + ">\n\n" + r.message, {
    replyTo: r.email,
    name: "Site Samsara"
  });
  return ContentService.createTextOutput("ok");
}

// Rode esta função uma vez no editor para autorizar o Gmail e conferir que o e-mail chega.
function testar() {
  doPost({
    parameter: { token: SEGREDO },
    postData: { contents: JSON.stringify({ record: { name: "Teste", email: "teste@exemplo.com", message: "Mensagem de teste do site." } }) }
  });
}
