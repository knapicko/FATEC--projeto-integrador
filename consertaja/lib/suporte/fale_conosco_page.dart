import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import 'assistente_chat_page.dart';
import 'atendimento_chat_page.dart';
import 'suporte_service.dart';

/// Central de atendimento (SAC): assistente virtual, chat com atendente,
/// e-mail e os protocolos dos atendimentos.
class FaleConoscoPage extends StatefulWidget {
  const FaleConoscoPage({super.key, this.assuntoInicial});

  /// Assunto do contato (ex.: "Problema no app (erro)"), usado no chat com
  /// atendente e no e-mail.
  final String? assuntoInicial;

  @override
  State<FaleConoscoPage> createState() => _FaleConoscoPageState();
}

class _FaleConoscoPageState extends State<FaleConoscoPage> {
  String get _assunto {
    final a = widget.assuntoInicial?.trim();
    return a == null || a.isEmpty ? 'Atendimento' : a;
  }

  late Future<List<AtendimentoSuporte>> _atendimentos =
      SuporteService.meusAtendimentos();
  bool _abrindo = false;

  void _recarregar() {
    setState(() => _atendimentos = SuporteService.meusAtendimentos());
  }

  Future<void> _abrirAssistente() async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const AssistenteChatPage()));
    if (mounted) _recarregar();
  }

  Future<void> _abrirAtendente() async {
    if (_abrindo) return;
    setState(() => _abrindo = true);
    try {
      final id = await SuporteService.abrirAtendimento(
        assunto: _assunto,
        categoria: 'fale_conosco',
      );
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => AtendimentoChatPage(idAtendimento: id),
        ),
      );
      if (mounted) _recarregar();
    } catch (_) {
      _aviso(
        'Não foi possível abrir o chat agora. Escreva para '
        '${SuporteVisual.email}.',
      );
    } finally {
      if (mounted) setState(() => _abrindo = false);
    }
  }

  Future<void> _enviarEmail() async {
    final p = await SuporteService.perfil();
    final corpo = StringBuffer()
      ..writeln()
      ..writeln()
      ..writeln('---')
      ..writeln('Enviado pelo app ConsertaJá')
      ..writeln('Tipo de conta: ${p['perfil'] ?? '-'}');
    final uri = Uri(
      scheme: 'mailto',
      path: SuporteVisual.email,
      query: _codificar({
        'subject': '[ConsertaJá] $_assunto',
        'body': corpo.toString(),
      }),
    );
    final abriu = await launchUrl(uri).catchError((_) => false);
    if (!abriu) {
      await Clipboard.setData(const ClipboardData(text: SuporteVisual.email));
      _aviso(
        'Não encontrei um app de e-mail. Copiamos o endereço '
        '${SuporteVisual.email} para você.',
      );
    }
  }

  // mailto não aceita "+" como espaço: codifica com %20.
  String _codificar(Map<String, String> p) => p.entries
      .map(
        (e) => '${Uri.encodeComponent(e.key)}=${Uri.encodeComponent(e.value)}',
      )
      .join('&');

  void _aviso(String texto) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(texto)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SuporteVisual.fundo,
      body: Column(
        children: [
          _cabecalho(),
          Expanded(
            child: RefreshIndicator(
              color: SuporteVisual.azul,
              onRefresh: () async => _recarregar(),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 110),
                children: [
                  _titulo('Como prefere falar com a gente?'),
                  _canal(
                    icone: Icons.smart_toy_outlined,
                    imagem: SuporteVisual.mascote,
                    titulo: 'Assistente virtual',
                    descricao:
                        'Respostas na hora, 24h por dia.',
                    selo: 'Mais rápido',
                    aoTocar: _abrirAssistente,
                  ),
                  _canal(
                    icone: Icons.support_agent_rounded,
                    titulo: 'Chat com atendente',
                    descricao:
                        'Seg. a sex., das 9h às 18h.',
                    carregando: _abrindo,
                    aoTocar: _abrirAtendente,
                  ),
                  _canal(
                    icone: Icons.mail_outline_rounded,
                    titulo: 'E-mail',
                    descricao: 'Respondemos em até 2 dias úteis.',
                    aoTocar: () => _enviarEmail(),
                    acaoExtra: IconButton(
                      tooltip: 'Copiar e-mail',
                      icon: const Icon(
                        Icons.copy_rounded,
                        color: SuporteVisual.azulEscuro,
                        size: 20,
                      ),
                      onPressed: () async {
                        await Clipboard.setData(
                          const ClipboardData(text: SuporteVisual.email),
                        );
                        _aviso('E-mail copiado.');
                      },
                    ),
                  ),
                  const SizedBox(height: 18),
                  _titulo('Meus atendimentos'),
                  _listaAtendimentos(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _cabecalho() {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: SuporteVisual.azul,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 16, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const Text(
                    'Fale Conosco',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 6, 0, 0),
                child: Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Estamos aqui para ajudar',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              height: 1.2,
                            ),
                          ),
                          SizedBox(height: 6),
                          Text(
                            'Tire dúvidas, resolva problemas com pedidos ou '
                            'fale com a nossa equipe.',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 13.5,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Image.asset(SuporteVisual.mascote, width: 74, height: 74),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _titulo(String texto) => Padding(
    padding: const EdgeInsets.only(left: 4, bottom: 10),
    child: Text(
      texto,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w800,
        color: SuporteVisual.textoEscuro,
      ),
    ),
  );

  Widget _cartao({required Widget child, EdgeInsets? padding}) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: padding,
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.04),
          blurRadius: 10,
          offset: const Offset(0, 2),
        ),
      ],
    ),
    child: child,
  );

  Widget _canal({
    required IconData icone,
    required String titulo,
    required String descricao,
    required VoidCallback aoTocar,
    String? imagem,
    String? selo,
    bool carregando = false,
    Widget? acaoExtra,
  }) {
    return _cartao(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: carregando ? null : aoTocar,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  padding: EdgeInsets.all(imagem != null ? 6 : 0),
                  decoration: BoxDecoration(
                    color: imagem != null
                        ? SuporteVisual.azul
                        : SuporteVisual.azul.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: imagem != null
                      ? Image.asset(imagem, fit: BoxFit.contain)
                      : Icon(icone, color: SuporteVisual.azulEscuro),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              titulo,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: SuporteVisual.textoEscuro,
                              ),
                            ),
                          ),
                          if (selo != null) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFDCFCE7),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                selo,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF15803D),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        descricao,
                        style: const TextStyle(
                          fontSize: 13,
                          color: SuporteVisual.textoMuted,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
                ?acaoExtra,
                carregando
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: SuporteVisual.azul,
                        ),
                      )
                    : const Icon(
                        Icons.chevron_right_rounded,
                        color: SuporteVisual.textoMuted,
                      ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _listaAtendimentos() {
    return FutureBuilder<List<AtendimentoSuporte>>(
      future: _atendimentos,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return _cartao(
            padding: const EdgeInsets.all(20),
            child: const Center(
              child: CircularProgressIndicator(color: SuporteVisual.azul),
            ),
          );
        }
        final lista = snap.data ?? const [];
        if (snap.hasError || lista.isEmpty) {
          return _cartao(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const Icon(
                  Icons.inbox_outlined,
                  color: SuporteVisual.textoMuted,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    snap.hasError
                        ? 'Não foi possível carregar seus atendimentos.'
                        : 'Você ainda não abriu nenhum atendimento. Eles '
                              'aparecem aqui com o número de protocolo.',
                    style: const TextStyle(
                      color: SuporteVisual.textoMuted,
                      fontSize: 13.5,
                    ),
                  ),
                ),
              ],
            ),
          );
        }
        final formato = DateFormat('dd/MM/yyyy HH:mm');
        return Column(
          children: [
            for (final a in lista.take(5))
              _cartao(
                child: ListTile(
                  onTap: () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            AtendimentoChatPage(idAtendimento: a.id),
                      ),
                    );
                    if (mounted) _recarregar();
                  },
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  leading: CircleAvatar(
                    backgroundColor: a.encerrado
                        ? Colors.black12
                        : SuporteVisual.azul.withValues(alpha: 0.15),
                    child: Icon(
                      a.encerrado ? Icons.check_rounded : Icons.forum_outlined,
                      color: a.encerrado
                          ? SuporteVisual.textoMuted
                          : SuporteVisual.azulEscuro,
                    ),
                  ),
                  title: Text(
                    a.assunto,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    '${a.protocolo} · ${a.rotuloStatus}\n'
                    '${formato.format(a.ultimaMensagemEm ?? a.criadoEm)}',
                    style: const TextStyle(fontSize: 12.5),
                  ),
                  isThreeLine: true,
                  trailing: a.naoLidas > 0
                      ? CircleAvatar(
                          radius: 11,
                          backgroundColor: SuporteVisual.azul,
                          child: Text(
                            '${a.naoLidas}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        )
                      : const Icon(Icons.chevron_right_rounded),
                ),
              ),
          ],
        );
      },
    );
  }
}
