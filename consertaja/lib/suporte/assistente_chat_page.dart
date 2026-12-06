import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import 'atendimento_chat_page.dart';
import 'suporte_service.dart';

/// Chat com o assistente virtual (o mascote Caixa). Responde dúvidas por
/// texto ou áudio (transcrito pela IA) e, quando precisa, passa a conversa
/// para um atendente humano.
class AssistenteChatPage extends StatefulWidget {
  const AssistenteChatPage({super.key, this.perguntaInicial});

  /// Pergunta enviada assim que a tela abre (ex.: vinda das dúvidas).
  final String? perguntaInicial;

  @override
  State<AssistenteChatPage> createState() => _AssistenteChatPageState();
}

class _AssistenteChatPageState extends State<AssistenteChatPage> {
  static const _sugestoes = [
    'Como funciona o reembolso?',
    'Como contratar um profissional?',
    'Quando o profissional recebe?',
    'Como denuncio alguém?',
    'Esqueci minha senha',
  ];
  static const _duracaoMaxima = 60;

  final _texto = TextEditingController();
  final _rolagem = ScrollController();
  final _foco = FocusNode();
  final List<FalaAssistente> _falas = [];
  bool _pensando = false;
  bool _abrindoAtendimento = false;

  // TEMPORÁRIO (diagnóstico): último erro técnico do assistente, mostrado
  // num aviso vermelho no topo da conversa. Remover quando estiver estável.
  String? _erroTecnico;

  // Gravação
  final _gravador = AudioRecorder();
  bool _gravando = false;
  int _segundos = 0;
  Timer? _timer;
  String _caminho = '';
  final ValueNotifier<double> _nivel = ValueNotifier(0);
  StreamSubscription<Amplitude>? _subNivel;

  @override
  void initState() {
    super.initState();
    _falas.add(
      FalaAssistente(
        autor: 'bot',
        conteudo:
            'Oi! Eu sou o assistente do ConsertaJá. Posso tirar suas dúvidas '
            'sobre pedidos, pagamentos, reembolso, cadastro e o uso do app. '
            'Escreva ou mande um áudio! Se preferir, chamo um atendente da '
            'nossa equipe.',
      ),
    );
    final inicial = widget.perguntaInicial;
    if (inicial != null && inicial.trim().isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _enviarTexto(inicial),
      );
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _subNivel?.cancel();
    _gravador.dispose();
    _nivel.dispose();
    _texto.dispose();
    _rolagem.dispose();
    _foco.dispose();
    super.dispose();
  }

  void _rolarParaFim() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_rolagem.hasClients) return;
      _rolagem.animateTo(
        _rolagem.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    });
  }

  List<FalaAssistente> get _historicoParaIa =>
      _falas.skip(1).where((f) => !f.erro).toList();

  Future<void> _enviarTexto([String? valor]) async {
    final texto = (valor ?? _texto.text).trim();
    if (texto.isEmpty || _pensando) return;
    _texto.clear();
    final historico = _historicoParaIa;
    setState(() {
      _falas.add(FalaAssistente(autor: 'usuario', conteudo: texto));
      _pensando = true;
    });
    _rolarParaFim();
    await _responder(
      () => SuporteService.perguntar(historico: historico, mensagem: texto),
    );
  }

  Future<void> _responder(
    Future<RespostaAssistente> Function() pergunta, {
    int? indiceAudio,
  }) async {
    try {
      final r = await pergunta();
      if (!mounted) return;
      setState(() {
        _erroTecnico = null;
        if (indiceAudio != null) {
          _falas[indiceAudio] = FalaAssistente(
            autor: 'usuario',
            conteudo: r.transcricao?.isNotEmpty == true
                ? r.transcricao!
                : 'Áudio enviado',
            porAudio: true,
          );
        }
        _falas.add(
          FalaAssistente(
            autor: 'bot',
            conteudo: r.resposta,
            sugerirAtendente: r.sugerirAtendente,
          ),
        );
      });
    } on AssistenteIndisponivel catch (e) {
      if (!mounted) return;
      debugPrint('[assistente] ${e.mensagem} | ${e.detalhe}');
      setState(() {
        _erroTecnico = e.detalhe ?? e.mensagem;
        if (indiceAudio != null) {
          _falas[indiceAudio] = FalaAssistente(
            autor: 'usuario',
            conteudo: 'Áudio enviado',
            porAudio: true,
          );
        }
        _falas.add(
          FalaAssistente(
            autor: 'bot',
            conteudo:
                '${e.mensagem} Se quiser, posso te passar para um atendente '
                'da equipe agora.',
            sugerirAtendente: true,
            erro: true,
          ),
        );
      });
    } finally {
      if (mounted) setState(() => _pensando = false);
      _rolarParaFim();
    }
  }

  // ---------------------------------------------------------------- Áudio

  Future<void> _iniciarGravacao() async {
    if (_pensando) return;
    try {
      if (!await _gravador.hasPermission()) {
        _aviso('Permita o acesso ao microfone para mandar áudio.');
        return;
      }
      if (!kIsWeb) {
        final dir = await getTemporaryDirectory();
        _caminho =
            '${dir.path}/assistente_${DateTime.now().millisecondsSinceEpoch}.wav';
      } else {
        _caminho = '';
      }
      await _gravador.start(
        const RecordConfig(
          encoder: AudioEncoder.wav,
          sampleRate: 16000,
          numChannels: 1,
        ),
        path: _caminho,
      );
      HapticFeedback.mediumImpact();
      _subNivel = _gravador
          .onAmplitudeChanged(const Duration(milliseconds: 120))
          .listen((a) => _nivel.value = ((a.current + 50) / 50).clamp(0, 1));
      _foco.unfocus();
      setState(() {
        _gravando = true;
        _segundos = 0;
      });
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() => _segundos++);
        if (_segundos >= _duracaoMaxima) _pararGravacao(enviar: true);
      });
    } catch (e) {
      _aviso('Não foi possível gravar o áudio neste aparelho.');
    }
  }

  Future<void> _pararGravacao({required bool enviar}) async {
    _timer?.cancel();
    await _subNivel?.cancel();
    _subNivel = null;
    String? caminho;
    try {
      caminho = await _gravador.stop();
    } catch (_) {}
    if (!mounted) return;
    final segundos = _segundos;
    setState(() => _gravando = false);
    if (!enviar || caminho == null) return;
    if (segundos < 1) {
      _aviso('Segure um pouco mais: o áudio ficou curto demais.');
      return;
    }

    List<int> bytes;
    try {
      bytes = kIsWeb
          ? (await http.get(Uri.parse(caminho))).bodyBytes
          : await File(caminho).readAsBytes();
    } catch (_) {
      _aviso('Não consegui ler o áudio gravado.');
      return;
    }
    if (!kIsWeb) {
      unawaited(File(caminho).delete().then((_) {}, onError: (_) {}));
    }

    final historico = _historicoParaIa;
    setState(() {
      _falas.add(
        FalaAssistente(
          autor: 'usuario',
          conteudo: 'Transcrevendo áudio…',
          porAudio: true,
        ),
      );
      _pensando = true;
    });
    final indice = _falas.length - 1;
    _rolarParaFim();
    await _responder(
      () => SuporteService.perguntar(historico: historico, audioWav: bytes),
      indiceAudio: indice,
    );
  }

  // ------------------------------------------------------------ Atendente

  Future<void> _falarComAtendente() async {
    if (_abrindoAtendimento) return;
    setState(() => _abrindoAtendimento = true);
    try {
      final primeira = _falas
          .skip(1)
          .firstWhere(
            (f) => f.doUsuario && !f.erro,
            orElse: () => FalaAssistente(autor: 'usuario', conteudo: ''),
          );
      final assunto = primeira.conteudo.isEmpty
          ? 'Atendimento pelo assistente'
          : primeira.conteudo.length > 70
          ? '${primeira.conteudo.substring(0, 70)}…'
          : primeira.conteudo;
      final id = await SuporteService.abrirAtendimento(
        assunto: assunto,
        categoria: 'assistente',
        historico: _historicoParaIa,
      );
      if (!mounted) return;
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => AtendimentoChatPage(idAtendimento: id),
        ),
      );
    } catch (e) {
      _aviso(
        'Não foi possível abrir o atendimento agora. Você também pode '
        'escrever para ${SuporteVisual.email}.',
      );
    } finally {
      if (mounted) setState(() => _abrindoAtendimento = false);
    }
  }

  void _aviso(String texto) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(texto)));
  }

  // ------------------------------------------------------------------- UI

  // TEMPORÁRIO (diagnóstico): remover junto com _erroTecnico.
  Widget _avisoErroTecnico(String detalhe) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(12, 10, 12, 0),
      padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
      decoration: BoxDecoration(
        color: const Color(0xFFFFEBEE),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE57373)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(
              Icons.error_outline_rounded,
              color: Color(0xFFC62828),
              size: 20,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: SelectableText.rich(
              TextSpan(
                children: [
                  const TextSpan(
                    text: 'Erro do assistente\n',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  TextSpan(text: detalhe),
                ],
              ),
              style: const TextStyle(
                color: Color(0xFF8E1B1B),
                fontSize: 12.5,
                height: 1.35,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Fechar aviso',
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.close_rounded, size: 18),
            color: const Color(0xFFC62828),
            onPressed: () => setState(() => _erroTecnico = null),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mostrarSugestoes = _falas.length == 1 && !_pensando;
    return Scaffold(
      backgroundColor: SuporteVisual.fundo,
      body: Column(
        children: [
          _cabecalho(),
          if (_erroTecnico != null) _avisoErroTecnico(_erroTecnico!),
          Expanded(
            child: ListView(
              controller: _rolagem,
              padding: const EdgeInsets.fromLTRB(14, 16, 14, 12),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              children: [
                for (var i = 0; i < _falas.length; i++) _bolha(_falas[i]),
                if (_pensando) const _Digitando(),
                if (mostrarSugestoes) ...[
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final s in _sugestoes)
                        ActionChip(
                          label: Text(s),
                          onPressed: () => _enviarTexto(s),
                          backgroundColor: Colors.white,
                          side: BorderSide(
                            color: SuporteVisual.azul.withValues(alpha: 0.4),
                          ),
                          labelStyle: const TextStyle(
                            color: SuporteVisual.azulEscuro,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ActionChip(
                        avatar: const Icon(
                          Icons.support_agent_rounded,
                          size: 18,
                          color: Colors.white,
                        ),
                        label: const Text('Falar com atendente'),
                        onPressed: _falarComAtendente,
                        backgroundColor: SuporteVisual.azul,
                        side: BorderSide.none,
                        labelStyle: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          _barraEntrada(),
        ],
      ),
    );
  }

  Widget _cabecalho() {
    return Container(
      decoration: const BoxDecoration(
        color: SuporteVisual.azul,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(22)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 4, 8, 14),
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
                width: 46,
                height: 46,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.22),
                  shape: BoxShape.circle,
                ),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: Image.asset(
                    _pensando
                        ? SuporteVisual.mascoteFalando
                        : SuporteVisual.mascote,
                    key: ValueKey(_pensando),
                    fit: BoxFit.contain,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Assistente ConsertaJá',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      _pensando ? 'digitando…' : 'Responde na hora, 24h',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
              Tooltip(
                message: 'Falar com atendente',
                child: TextButton.icon(
                  onPressed: _abrindoAtendimento ? null : _falarComAtendente,
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.white,
                    backgroundColor: Colors.white.withValues(alpha: 0.18),
                    shape: const StadiumBorder(),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                  icon: _abrindoAtendimento
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.support_agent_rounded, size: 20),
                  label: const Text(
                    'Atendente',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bolha(FalaAssistente f) {
    final usuario = f.doUsuario;
    final balao = Container(
      constraints: BoxConstraints(
        maxWidth: MediaQuery.sizeOf(context).width * 0.76,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: usuario ? SuporteVisual.azul : Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(18),
          topRight: const Radius.circular(18),
          bottomLeft: Radius.circular(usuario ? 18 : 4),
          bottomRight: Radius.circular(usuario ? 4 : 18),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (f.porAudio)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.mic_rounded,
                    size: 14,
                    color: usuario ? Colors.white70 : SuporteVisual.textoMuted,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Áudio',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: usuario
                          ? Colors.white70
                          : SuporteVisual.textoMuted,
                    ),
                  ),
                ],
              ),
            ),
          SelectableText(
            f.conteudo,
            style: TextStyle(
              color: usuario ? Colors.white : SuporteVisual.textoEscuro,
              fontSize: 14.5,
              height: 1.4,
            ),
          ),
          if (!usuario && f.sugerirAtendente) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _abrindoAtendimento ? null : _falarComAtendente,
                style: OutlinedButton.styleFrom(
                  foregroundColor: SuporteVisual.azulEscuro,
                  side: const BorderSide(color: SuporteVisual.azul),
                  shape: const StadiumBorder(),
                ),
                icon: const Icon(Icons.support_agent_rounded, size: 18),
                label: const Text(
                  'Falar com um atendente',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ],
      ),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        mainAxisAlignment: usuario
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!usuario) ...[const _AvatarMascote(), const SizedBox(width: 6)],
          Flexible(child: balao),
        ],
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
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: _gravando ? _barraGravando() : _barraTexto(),
          ),
        ),
      ),
    );
  }

  Widget _barraTexto() {
    return ValueListenableBuilder<TextEditingValue>(
      key: const ValueKey('texto'),
      valueListenable: _texto,
      builder: (context, valor, _) {
        final temTexto = valor.text.trim().isNotEmpty;
        return Row(
          children: [
            Expanded(
              child: TextField(
                controller: _texto,
                focusNode: _foco,
                minLines: 1,
                maxLines: 4,
                textCapitalization: TextCapitalization.sentences,
                onSubmitted: (_) => _enviarTexto(),
                decoration: InputDecoration(
                  hintText: 'Escreva sua dúvida…',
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
            _botaoRedondo(
              icone: temTexto ? Icons.send_rounded : Icons.mic_rounded,
              dica: temTexto ? 'Enviar' : 'Gravar áudio',
              ativo: !_pensando,
              aoTocar: temTexto ? _enviarTexto : _iniciarGravacao,
            ),
          ],
        );
      },
    );
  }

  Widget _barraGravando() {
    final mm = (_segundos ~/ 60).toString().padLeft(1, '0');
    final ss = (_segundos % 60).toString().padLeft(2, '0');
    return Row(
      key: const ValueKey('gravando'),
      children: [
        IconButton(
          tooltip: 'Descartar',
          onPressed: () => _pararGravacao(enviar: false),
          icon: const Icon(Icons.delete_outline_rounded, color: Colors.red),
        ),
        const Icon(Icons.fiber_manual_record, color: Colors.red, size: 14),
        const SizedBox(width: 6),
        Text('$mm:$ss', style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(width: 12),
        Expanded(
          child: ValueListenableBuilder<double>(
            valueListenable: _nivel,
            builder: (_, nivel, _) => ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: 0.08 + nivel * 0.92,
                minHeight: 8,
                color: SuporteVisual.azul,
                backgroundColor: SuporteVisual.fundo,
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        _botaoRedondo(
          icone: Icons.send_rounded,
          dica: 'Enviar áudio',
          ativo: true,
          aoTocar: () => _pararGravacao(enviar: true),
        ),
      ],
    );
  }

  Widget _botaoRedondo({
    required IconData icone,
    required String dica,
    required bool ativo,
    required VoidCallback aoTocar,
  }) {
    return Tooltip(
      message: dica,
      child: Material(
        color: ativo ? SuporteVisual.azul : Colors.black12,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: ativo ? aoTocar : null,
          child: SizedBox(
            width: 46,
            height: 46,
            child: Icon(icone, color: Colors.white),
          ),
        ),
      ),
    );
  }
}

class _AvatarMascote extends StatelessWidget {
  const _AvatarMascote();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 30,
      height: 30,
      padding: const EdgeInsets.all(3),
      decoration: const BoxDecoration(
        color: SuporteVisual.azul,
        shape: BoxShape.circle,
      ),
      child: Image.asset(SuporteVisual.mascote, fit: BoxFit.contain),
    );
  }
}

/// "…" animado enquanto o assistente pensa.
class _Digitando extends StatefulWidget {
  const _Digitando();

  @override
  State<_Digitando> createState() => _DigitandoState();
}

class _DigitandoState extends State<_Digitando>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          const _AvatarMascote(),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
            ),
            child: AnimatedBuilder(
              animation: _c,
              builder: (_, _) => Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < 3; i++)
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: SuporteVisual.azul.withValues(
                          alpha: ((_c.value * 3 - i) % 3) < 1 ? 1 : 0.3,
                        ),
                        shape: BoxShape.circle,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
