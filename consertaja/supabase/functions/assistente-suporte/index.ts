// =============================================================================
// ConsertaJá · Assistente virtual do suporte (mascote Caixa)
//
// Recebe a conversa do app (texto e/ou áudio) e responde com a IA do Google
// Gemini (plano gratuito do Google AI Studio). O áudio é transcrito pela
// própria IA na mesma chamada.
//
// Secrets (Supabase > Edge Functions > Secrets):
//   GEMINI_API_KEY   chave criada em https://aistudio.google.com/apikey
//   GEMINI_MODEL     opcional (padrão: gemini-2.5-flash-lite)
//
// Deploy:  supabase functions deploy assistente-suporte --no-verify-jwt
// (o login é conferido aqui dentro, como nas outras funções do projeto: a
// verificação do gateway não aceita as novas chaves de assinatura de JWT)
// =============================================================================

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
  'Access-Control-Allow-Headers':
    'authorization, x-client-info, apikey, content-type',
};

const json = (body: Record<string, unknown>, status = 200) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, 'Content-Type': 'application/json' },
  });

import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';
import { supabasePublishableKey } from '../_shared/stripe.ts';

const EMAIL_SUPORTE = 'equipe.consertaja@gmail.com';

const SISTEMA = `
Você é o assistente virtual do ConsertaJá, o mascote em forma de caixa de
ferramentas. Fale em português do Brasil, de forma simpática, clara e curta
(no máximo 3 parágrafos curtos ou uma lista pequena). Use "você".

SOBRE O CONSERTAJÁ
- Aplicativo que conecta clientes a profissionais de conserto e manutenção
  (paneleiros, afiadores, eletricistas, encanadores, marceneiros, sapateiros,
  costureiras, técnicos etc.), valorizando ofícios tradicionais.
- O ConsertaJá é uma PONTE: não executa os serviços. Quem faz o serviço é o
  profissional, responsável pela qualidade, materiais, prazos e garantia. A
  escolha do profissional é do cliente: ele deve ver avaliações, histórico e
  perfil, e conversar pelo chat antes de contratar.

COMO FUNCIONA (CLIENTE)
- Buscar o serviço ou profissional, abrir o perfil, escolher o serviço,
  data/horário e endereço e adicionar à lista; depois finalizar a lista para
  enviar as solicitações.
- Radar (solicitação geográfica): o cliente descreve o que precisa e os
  profissionais próximos enviam propostas com preço; o cliente aceita ou
  recusa.
- Acompanhar pedidos em "Meus pedidos". Conversar com o profissional pelo chat.
- Avaliar o profissional (1 a 5 estrelas) em até 5 dias após a conclusão.

PAGAMENTO E REEMBOLSO
- Pagamento por cartão de crédito, débito ou Pix, processado com segurança.
- O pagamento é autorizado no agendamento e fica RETIDO; só é liberado ao
  profissional depois que o serviço é concluído. O repasse ao profissional
  é feito em até 72 horas após a conclusão do serviço.
- Reembolso (estorno) só quando o serviço NÃO é concluído: prazo de entrega
  expirou, o profissional cancelou/recusou após o pagamento, ou cancelamento
  antes de iniciar. NÃO há reembolso por insatisfação com o resultado; nesse
  caso o cliente trata com o profissional, avalia e pode denunciar.
- Pagamentos fora do app não têm proteção nem suporte.

PROFISSIONAIS
- Cadastro de profissional com documentos e verificação facial; após a
  validação, a conta é liberada.
- Ajustar disponibilidade, área de atuação, serviços e método de entrega no
  perfil. Recebimento após a conclusão confirmada pelo cliente.
- Boas avaliações aumentam a visibilidade.

CONTA E SEGURANÇA
- Esqueceu a senha: "Esqueci minha senha" na tela de login.
- Dados pessoais podem ser editados no perfil. Notificações nas
  configurações.
- Para denunciar alguém: abrir as informações do contato no chat e tocar em
  "Denunciar".
- Em situação de risco ou emergência, oriente a ligar 190.

CONTATO HUMANO
- Chat com atendente: botão "Falar com atendente" no assistente ou na tela
  Fale Conosco. E-mail: ${EMAIL_SUPORTE}.

REGRAS
- Nunca peça nem aceite senha, número de cartão, código de verificação ou
  documentos pelo chat.
- Não invente funções, valores, prazos ou políticas que não estão acima. Se
  não souber ou se o caso exigir olhar a conta/pedido da pessoa (pagamento
  específico, estorno, conta bloqueada, erro técnico, reclamação), diga isso e
  marque sugerir_atendente = true.
- Fora do assunto ConsertaJá: responda educadamente que só ajuda com o app.
- Se receber áudio, transcreva fielmente em "transcricao" e responda ao que a
  pessoa disse. Se o áudio estiver vazio ou inaudível, peça para repetir.
`.trim();

interface Mensagem {
  autor: 'usuario' | 'bot';
  conteudo: string;
}

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }
  if (req.method !== 'POST') return json({ erro: 'Método não permitido.' }, 405);

  // Só quem está logado no app pode usar o assistente.
  const authorization = req.headers.get('Authorization') ?? '';
  if (!authorization.startsWith('Bearer ')) {
    return json({ erro: 'Faça login para usar o assistente.', codigo: 'sem_login' }, 401);
  }
  try {
    const authClient = createClient(
      Deno.env.get('SUPABASE_URL')!,
      supabasePublishableKey(),
    );
    const { data, error } = await authClient.auth.getUser(
      authorization.substring(7).trim(),
    );
    if (error || !data.user) {
      return json(
        { erro: 'Sessão inválida. Entre de novo no app.', codigo: 'sem_login', detalhe: error?.message ?? null },
        401,
      );
    }
  } catch (e) {
    return json({ erro: 'Falha ao validar o login.', codigo: 'auth', detalhe: String(e) }, 500);
  }

  const chave = Deno.env.get('GEMINI_API_KEY')?.trim();
  if (!chave) {
    return json(
      {
        erro: 'O assistente ainda não foi configurado.',
        codigo: 'sem_chave',
      },
      503,
    );
  }
  const modelo =
    Deno.env.get('GEMINI_MODEL')?.trim() || 'gemini-2.5-flash-lite';

  let corpo: {
    historico?: Mensagem[];
    mensagem?: string;
    audio_base64?: string;
    audio_mime?: string;
    nome?: string;
    perfil?: string;
  };
  try {
    corpo = await req.json();
  } catch {
    return json({ erro: 'Requisição inválida.' }, 400);
  }

  const mensagem = (corpo.mensagem ?? '').toString().slice(0, 2000).trim();
  const audio = (corpo.audio_base64 ?? '').toString();
  if (!mensagem && !audio) {
    return json({ erro: 'Mensagem vazia.' }, 400);
  }
  // ~ 4 MB de áudio em base64 (cerca de 2 min em WAV 16 kHz mono).
  if (audio.length > 5_600_000) {
    return json({ erro: 'Áudio muito longo. Grave até 1 minuto.' }, 413);
  }

  const historico = Array.isArray(corpo.historico)
    ? corpo.historico.slice(-12)
    : [];
  const contents = historico
    .filter((m) => m && typeof m.conteudo === 'string' && m.conteudo.trim())
    .map((m) => ({
      role: m.autor === 'bot' ? 'model' : 'user',
      parts: [{ text: m.conteudo.slice(0, 2000) }],
    }));

  const partes: Record<string, unknown>[] = [];
  if (audio) {
    partes.push({
      inlineData: { mimeType: corpo.audio_mime || 'audio/wav', data: audio },
    });
    partes.push({
      text: mensagem ||
        'A pessoa mandou este áudio. Transcreva e responda.',
    });
  } else {
    partes.push({ text: mensagem });
  }
  contents.push({ role: 'user', parts: partes as never });

  const contexto = [
    corpo.nome ? `Nome da pessoa: ${String(corpo.nome).slice(0, 60)}.` : '',
    corpo.perfil ? `Ela usa o app como: ${String(corpo.perfil).slice(0, 20)}.` : '',
  ].filter(Boolean).join(' ');

  const resposta = await fetch(
    `https://generativelanguage.googleapis.com/v1beta/models/${modelo}:generateContent`,
    {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', 'x-goog-api-key': chave },
      body: JSON.stringify({
        systemInstruction: {
          parts: [{ text: contexto ? `${SISTEMA}\n\n${contexto}` : SISTEMA }],
        },
        contents,
        generationConfig: {
          temperature: 0.4,
          maxOutputTokens: 1024,
          responseMimeType: 'application/json',
          responseSchema: {
            type: 'OBJECT',
            properties: {
              transcricao: { type: 'STRING' },
              resposta: { type: 'STRING' },
              sugerir_atendente: { type: 'BOOLEAN' },
            },
            required: ['resposta', 'sugerir_atendente'],
          },
        },
      }),
    },
  );

  if (!resposta.ok) {
    const texto = await resposta.text();
    console.error('[assistente] Gemini', resposta.status, texto.slice(0, 500));
    if (resposta.status === 429) {
      return json(
        {
          erro: 'Muita gente perguntando agora. Tente de novo em instantes.',
          codigo: 'limite',
          detalhe: `Gemini 429: ${texto.slice(0, 300)}`,
        },
        429,
      );
    }
    return json(
      {
        erro: 'O assistente não conseguiu responder agora.',
        codigo: 'ia',
        // Detalhe técnico (temporário, para diagnóstico na tela do app).
        detalhe: `Gemini ${resposta.status}: ${texto.slice(0, 300)}`,
      },
      502,
    );
  }

  const dados = await resposta.json();
  const texto: string =
    dados?.candidates?.[0]?.content?.parts
      ?.map((p: { text?: string }) => p.text ?? '')
      .join('') ?? '';

  let saida: { resposta?: string; transcricao?: string; sugerir_atendente?: boolean } = {};
  try {
    saida = JSON.parse(texto);
  } catch {
    saida = { resposta: texto, sugerir_atendente: false };
  }

  return json({
    resposta:
      saida.resposta?.trim() ||
      'Desculpe, não entendi. Pode repetir com outras palavras?',
    transcricao: saida.transcricao?.trim() || null,
    sugerir_atendente: saida.sugerir_atendente === true,
  });
});
