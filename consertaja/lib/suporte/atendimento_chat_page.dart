import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'suporte_service.dart';

/// Conversa com um atendente humano da equipe ConsertaJá. As respostas
/// chegam em tempo real (o atendente responde pelo painel administrativo).
class AtendimentoChatPage extends StatefulWidget {
  const AtendimentoChatPage({super.key, required this.idAtendimento});

  final int idAtendimento;

  @override
  State<AtendimentoChatPage> createState() => _AtendimentoChatPageState();
}

class _AtendimentoChatPageState extends State<AtendimentoChatPage> {
  final _texto = TextEditingController();
  final _rolagem = ScrollController();
  late final Stream<List<MensagemSuporte>> _mensagens =
      SuporteService.mensagens(widget.idAtendimento);
  late final Stream<AtendimentoSuporte?> _atendimento =
      SuporteService.atendimento(widget.idAtendimento);
  bool _enviando = false;
  int _ultimaQuantidade = 0;
  bool _mostrarHistorico = false;

  @override
  void initState() {
    super.initState();
    SuporteService.marcarLido(widget.idAtendimento);
  }

  @override
  void dispose() {
    SuporteService.marcarLido(widget.idAtendimento);
    _texto.dispose();
    _rolagem.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    final texto = _texto.text.trim();
    if (texto.isEmpty || _enviando) return;
    setState(() => _enviando = true);
    try {
      await SuporteService.enviar(widget.idAtendimento, texto);
      _texto.clear();
    } catch (_) {
      _aviso('Não foi possível enviar. Verifique sua internet.');
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  Future<void> _encerrar() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Encerrar atendimento?'),
        content: const Text(
          'Use quando sua dúvida estiver resolvida. Se precisar de novo, '
          'é só abrir outro atendimento.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Voltar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: SuporteVisual.azul),
            child: const Text('Encerrar'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await SuporteService.encerrar(widget.idAtendimento);
    } catch (_) {
      _aviso('Não foi possível encerrar agora.');
    }
  }

  Future<void> _novoAtendimento() async {
    try {
      final id = await SuporteService.abrirAtendimento(assunto: 'Atendimento');
      if (!mounted) return;
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => AtendimentoChatPage(idAtendimento: id),
        ),
      );
    } catch (_) {
      _aviso('Não foi possível abrir um novo atendimento.');
    }
  }

  void _aviso(String texto) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(texto)));
  }

  void _rolarParaFim() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_rolagem.hasClients) return;
      _rolagem.animateTo(
        _rolagem.position.maxScrollExtent,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AtendimentoSuporte?>(
      stream: _atendimento,
      builder: (context, snapAtend) {
        final atendimento = snapAtend.data;
        final encerrado = atendimento?.encerrado ?? false;
        return Scaffold(
          backgroundColor: SuporteVisual.fundo,
          body: Column(
            children: [
              _cabecalho(atendimento),
              Expanded(
                child: StreamBuilder<List<MensagemSuporte>>(
                  stream: _mensagens,
                  builder: (context, snap) {
                    if (snap.hasError) {
                      return const Center(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: Text(
                            'Não foi possível carregar a conversa.',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      );
                    }
                    if (!snap.hasData) {
                      return const Center(
                        child: CircularProgressIndicator(
                          color: SuporteVisual.azul,
                        ),
                      );
                    }
                    final todas = snap.data!;
                    if (todas.length != _ultimaQuantidade) {
                      _ultimaQuantidade = todas.length;
                      _rolarParaFim();
                      unawaited(
                        SuporteService.marcarLido(widget.idAtendimento),
                      );
                    }
                    // Depois que o atendente responde, somem os avisos de
                    // abertura: o histórico do assistente e as mensagens do
                    // sistema anteriores à primeira resposta dele.
                    final primeiraResposta = todas
                        .where((m) => m.autor == 'admin')
                        .map((m) => m.id)
                        .fold<int?>(
                          null,
                          (menor, id) =>
                              menor == null || id < menor ? id : menor,
                        );
                    final respondido = primeiraResposta != null;
                    final historico = respondido
                        ? const <MensagemSuporte>[]
                        : todas.where((m) => m.historico).toList();
                    final conversa = todas
                        .where((m) => !m.historico)
                        .where(
                          (m) =>
                              !respondido ||
                              m.autor != 'sistema' ||
                              m.id > primeiraResposta,
                        )
                        .toList();
                    return ListView(
                      controller: _rolagem,
                      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
                      children: [
                        if (historico.isNotEmpty) _blocoHistorico(historico),
                        for (final m in conversa) _mensagem(m),
                        if (atendimento?.status == 'aguardando') _avisoEspera(),
                      ],
                    );
                  },
                ),
              ),
              encerrado ? _rodapeEncerrado() : _barraEntrada(),
            ],
          ),
        );
      },
    );
  }

  Widget _cabecalho(AtendimentoSuporte? a) {
    final cor = switch (a?.status) {
      'em_atendimento' => const Color(0xFF22C55E),
      'encerrado' => Colors.white54,
      _ => const Color(0xFFFFC94D),
    };
    return Container(
      decoration: const BoxDecoration(
        color: SuporteVisual.azul,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(22)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 4, 4, 14),
          child: Row(
            children: [
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.22),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.support_agent_rounded,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      a?.adminNome?.isNotEmpty == true
                          ? a!.adminNome!
                          : 'Equipe ConsertaJá',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: cor,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            a == null
                                ? 'Carregando…'
                                : '${a.rotuloStatus} · Protocolo ${a.protocolo}',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.92),
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (a != null && !a.encerrado)
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert, color: Colors.white),
                  onSelected: (v) {
                    if (v == 'encerrar') _encerrar();
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: 'encerrar',
                      child: Text('Encerrar atendimento'),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _blocoHistorico(List<MensagemSuporte> historico) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          ListTile(
            dense: true,
            leading: Image.asset(SuporteVisual.mascote, width: 28),
            title: const Text(
              'Sua conversa com o assistente',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: const Text('O atendente também vê estas mensagens'),
            trailing: Icon(
              _mostrarHistorico
                  ? Icons.expand_less_rounded
                  : Icons.expand_more_rounded,
            ),
            onTap: () => setState(() => _mostrarHistorico = !_mostrarHistorico),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            alignment: Alignment.topCenter,
            child: _mostrarHistorico
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final m in historico)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Text.rich(
                              TextSpan(
                                children: [
                                  TextSpan(
                                    text: m.autor == 'usuario'
                                        ? 'Você: '
                                        : 'Assistente: ',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  TextSpan(text: m.conteudo),
                                ],
                              ),
                              style: const TextStyle(
                                fontSize: 13,
                                color: SuporteVisual.textoMuted,
                                height: 1.35,
                              ),
                            ),
                          ),
                      ],
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }

  Widget _avisoEspera() {
    return Container(
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8E6),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFFE2A6)),
      ),
      child: const Row(
        children: [
          Icon(Icons.schedule_rounded, color: Color(0xFFB7791F)),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Já avisamos a equipe. Você pode sair desta tela: quando o '
              'atendente responder, você recebe uma notificação.',
              style: TextStyle(fontSize: 13, height: 1.35),
            ),
          ),
        ],
      ),
    );
  }

  Widget _mensagem(MensagemSuporte m) {
    if (m.autor == 'sistema') {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: SuporteVisual.azul.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              m.conteudo,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12.5,
                color: SuporteVisual.azulEscuro,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      );
    }
    final meu = m.autor == 'usuario';
    final hora = DateFormat('HH:mm').format(m.criadoEm);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Align(
        alignment: meu ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.sizeOf(context).width * 0.78,
          ),
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
          decoration: BoxDecoration(
            color: meu ? SuporteVisual.azul : Colors.white,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(18),
              topRight: const Radius.circular(18),
              bottomLeft: Radius.circular(meu ? 18 : 4),
              bottomRight: Radius.circular(meu ? 4 : 18),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!meu)
                Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Text(
                    m.autorNome?.isNotEmpty == true
                        ? '${m.autorNome} · Equipe ConsertaJá'
                        : 'Equipe ConsertaJá',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: SuporteVisual.azulEscuro,
                    ),
                  ),
                ),
              SelectableText(
                m.conteudo,
                style: TextStyle(
                  color: meu ? Colors.white : SuporteVisual.textoEscuro,
                  fontSize: 14.5,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 2),
              Align(
                alignment: Alignment.centerRight,
                child: Text(
                  hora,
                  style: TextStyle(
                    fontSize: 11,
                    color: meu ? Colors.white70 : SuporteVisual.textoMuted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _barraEntrada() {
    return Container(
      color: Colors.white,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _texto,
                  minLines: 1,
                  maxLines: 5,
                  maxLength: 4000,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    counterText: '',
                    hintText: 'Escreva para o atendente…',
                    filled: true,
                    fillColor: SuporteVisual.fundo,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Material(
                color: SuporteVisual.azul,
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: _enviando ? null : _enviar,
                  child: SizedBox(
                    width: 46,
                    height: 46,
                    child: _enviando
                        ? const Padding(
                            padding: EdgeInsets.all(13),
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.send_rounded, color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _rodapeEncerrado() {
    return Container(
      color: Colors.white,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  'Este atendimento foi encerrado.',
                  style: TextStyle(color: SuporteVisual.textoMuted),
                ),
              ),
              FilledButton(
                onPressed: _novoAtendimento,
                style: FilledButton.styleFrom(
                  backgroundColor: SuporteVisual.azul,
                ),
                child: const Text('Novo atendimento'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
