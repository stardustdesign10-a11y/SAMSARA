// Aviso por e-mail via Gmail quando chega um pedido de contratação pelo site (SAM-003/SAM-016).
//
// Como funciona: Supabase > Integrations > Database Webhooks > "avisar-contato"
// (tabela messages, evento INSERT, POST) chama a URL deste "App da Web" com ?token=SEGREDO.
//
// O SEGREDO NÃO fica neste arquivo. No editor do Apps Script:
//   Configurações do projeto (engrenagem) > Propriedades do script > Adicionar
//   Propriedade: SEGREDO    Valor: o mesmo texto que está depois de ?token= na URL do webhook.
//   Propriedade: DESTINO    Valor: o e-mail que recebe os avisos (ex.: thesamsarabandtt@gmail.com).
//   Sem DESTINO, o aviso vai para a conta Google que publicou o script.
//
// Depois de colar o código: Implantar > Gerenciar implantações > lápis (editar) >
// Versão: "Nova versão" > Implantar. Assim a URL continua a mesma e o webhook não muda.
//
// Limitações do Apps Script: ele não lê cabeçalhos HTTP (por isso o token vai na URL)
// e sempre responde com status 200. O resultado aparece no texto da resposta e em
// Execuções, no editor. Os registros não contêm nome, e-mail nem mensagem de ninguém.

const LIMITE_CORPO = 20000;     // bytes aceitos no pedido do webhook
const LIMITE_NOME = 100;
const LIMITE_EMAIL = 150;
const LIMITE_MENSAGEM = 5000;

function doPost(e) {
  try {
    const segredo = PropertiesService.getScriptProperties().getProperty("SEGREDO");
    if (!segredo || segredo.length < 16) {
      console.error("SEGREDO ausente ou curto demais nas Propriedades do script");
      return responder("configuração incompleta");
    }
    const token = e && e.parameter && e.parameter.token;
    if (typeof token !== "string" || !iguais(token, segredo)) {
      return responder("não autorizado");
    }

    const corpo = e.postData && e.postData.contents;
    if (typeof corpo !== "string" || corpo.length === 0 || corpo.length > LIMITE_CORPO) {
      return responder("corpo inválido");
    }

    let dados;
    try { dados = JSON.parse(corpo); } catch (_) { return responder("json inválido"); }
    if (!dados || dados.type !== "INSERT" || dados.table !== "messages" || !dados.record) {
      return responder("evento ignorado");
    }

    const r = dados.record;
    const nome = limpar(r.name, LIMITE_NOME, true);
    const mensagem = limpar(r.message, LIMITE_MENSAGEM, false);
    const email = limpar(r.email, LIMITE_EMAIL, true);
    if (!nome || !mensagem) return responder("registro incompleto");

    if (MailApp.getRemainingDailyQuota() < 1) {
      console.error("cota diária do Gmail esgotada");
      return responder("cota esgotada");
    }

    const emailOk = /^[^\s@<>"]+@[^\s@<>"]+\.[^\s@<>"]+$/.test(email);
    const destino = (PropertiesService.getScriptProperties().getProperty("DESTINO") || "").trim();
    const para = /^[^\s@<>",]+@[^\s@<>",]+\.[^\s@<>",]+$/.test(destino)
      ? destino : Session.getEffectiveUser().getEmail();
    const assunto = "Novo pedido de contratação pelo site: " + nome;
    const texto =
      "Nome: " + nome + "\n" +
      "E-mail: " + (emailOk ? email : "(não informado ou inválido: " + email + ")") + "\n\n" +
      mensagem + "\n\n" +
      "— Enviado pelo formulário \"Contrate a banda\" do site.";
    const opcoes = { name: "Site Samsara" };
    if (emailOk) opcoes.replyTo = email;

    GmailApp.sendEmail(para, assunto, texto, opcoes);
    return responder("ok");
  } catch (erro) {
    console.error("falha ao avisar: " + (erro && erro.name ? erro.name : "erro"));
    return responder("erro");
  }
}

// Texto limpo: sem caracteres de controle, cortado no limite.
// Em campos de uma linha, quebras de linha viram espaço (evita cabeçalhos forjados no assunto).
function limpar(valor, limite, umaLinha) {
  if (typeof valor !== "string") return "";
  let t = umaLinha ? valor.replace(/[\r\n\t]+/g, " ") : valor.replace(/\r\n?/g, "\n");
  t = t.replace(/[\u0000-\u0008\u000B\u000C\u000E-\u001F\u007F]/g, "").trim();
  return t.length > limite ? t.slice(0, limite) + "…" : t;
}

// Compara sem parar no primeiro caractere diferente.
function iguais(a, b) {
  let dif = a.length ^ b.length;
  for (let i = 0; i < Math.max(a.length, b.length); i++) {
    dif |= (a.charCodeAt(i) || 0) ^ (b.charCodeAt(i) || 0);
  }
  return dif === 0;
}

function responder(texto) {
  return ContentService.createTextOutput(texto);
}

// Rode esta função uma vez no editor para autorizar o Gmail e conferir que o e-mail chega.
// Ela envia UM e-mail de teste para o DESTINO (ou para a conta que publicou o script).
function testar() {
  const segredo = PropertiesService.getScriptProperties().getProperty("SEGREDO");
  const saida = doPost({
    parameter: { token: segredo },
    postData: { contents: JSON.stringify({
      type: "INSERT", table: "messages",
      record: { name: "Teste", email: "teste@exemplo.com", message: "Mensagem de teste do site." }
    }) }
  });
  console.log("resultado: " + saida.getContent());
}
