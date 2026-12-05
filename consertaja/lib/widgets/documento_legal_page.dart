import 'package:flutter/material.dart';

import '../tutorial/botao_ajuda.dart';

/// Tela dos documentos legais (Termos de Uso, Política de Privacidade).
///
/// Recebe o texto em Markdown simples (`#`, `##`, `###`, `* `, `1. `,
/// `**negrito**`) e o mostra em seções que abrem e fecham, com:
///  * busca no topo (filtra as seções e destaca o termo no texto);
///  * "Expandir tudo / Recolher tudo";
///  * um resumo opcional em destaque;
///  * [secaoInicial] para abrir já rolando até uma seção (ex.: a de
///    responsabilidades, vinda do aviso da primeira solicitação).
class DocumentoLegalPage extends StatefulWidget {
  const DocumentoLegalPage({
    super.key,
    required this.titulo,
    required this.conteudo,
    required this.icone,
    this.resumoTitulo,
    this.resumo = const [],
    this.secaoInicial,
    this.ajudaTela,
    this.ajudaConteudo = const [],
  });

  final String titulo;
  final String conteudo;
  final IconData icone;

  /// Pontos principais mostrados num cartão azul antes das seções.
  final String? resumoTitulo;
  final List<String> resumo;

  /// Trecho do título da seção que já deve abrir expandida e visível.
  final String? secaoInicial;

  final String? ajudaTela;
  final List<String> ajudaConteudo;

  @override
  State<DocumentoLegalPage> createState() => _DocumentoLegalPageState();
}

class _Secao {
  _Secao(this.numero, this.titulo, this.corpo);
  final String numero;
  final String titulo;
  final String corpo;
  final GlobalKey chave = GlobalKey();
}

class _DocumentoLegalPageState extends State<DocumentoLegalPage> {
  static const Color _azul = Color(0xFF0FB3FF);
  static const Color _azulEscuro = Color(0xFF0B6FA8);
  static const Color _fundo = Color(0xFFF3F7FA);
  static const Color _textoEscuro = Color(0xFF1A1A1A);
  static const Color _textoCorpo = Color(0xFF3A3A3A);
  static const Color _textoMuted = Color(0xFF6B7280);

  final TextEditingController _busca = TextEditingController();
  final ScrollController _rolagem = ScrollController();
  late final List<_Secao> _secoes;
  String? _atualizacao;
  final Set<int> _abertas = {};
  String _termo = '';

  @override
  void initState() {
    super.initState();
    _interpretar(widget.conteudo);
    final inicial = widget.secaoInicial?.toLowerCase();
    if (inicial != null) {
      final i = _secoes.indexWhere(
        (s) => s.titulo.toLowerCase().contains(inicial),
      );
      if (i >= 0) {
        _abertas.add(i);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          Future.delayed(const Duration(milliseconds: 250), () => _irPara(i));
        });
      }
    }
  }

  @override
  void dispose() {
    _busca.dispose();
    _rolagem.dispose();
    super.dispose();
  }

  void _interpretar(String md) {
    final secoes = <_Secao>[];
    String? titulo;
    final corpo = StringBuffer();

    void fechar() {
      if (titulo == null) return;
      final m = RegExp(r'^(\d+)\.\s*(.*)$').firstMatch(titulo);
      secoes.add(
        _Secao(
          m?.group(1) ?? '${secoes.length + 1}',
          _capitalizar(m?.group(2) ?? titulo),
          corpo.toString().trim(),
        ),
      );
      corpo.clear();
    }

    for (final linha in md.split('\n')) {
      final t = linha.trimRight();
      if (t.startsWith('## ')) {
        fechar();
        titulo = t.substring(3).trim();
      } else if (t.startsWith('# ')) {
        continue;
      } else if (t.trim() == '---') {
        continue;
      } else if (titulo == null) {
        final m = RegExp(r'Última atualização:\**\s*(.+)$').firstMatch(t);
        if (m != null) _atualizacao = m.group(1)!.trim();
      } else {
        corpo.writeln(t);
      }
    }
    fechar();
    _secoes = secoes;
  }

  /// "RESPONSABILIDADE PELO SERVIÇO" -> "Responsabilidade pelo serviço".
  static String _capitalizar(String s) {
    final minusculo = s.toLowerCase();
    if (minusculo.isEmpty) return s;
    return minusculo[0].toUpperCase() +
        minusculo
            .substring(1)
            .replaceAll('conserta já', 'Conserta Já')
            .replaceAll('consertajá', 'ConsertaJá');
  }

  String _normalizar(String s) {
    const de = 'áàâãäéèêëíìîïóòôõöúùûüç';
    const para = 'aaaaaeeeeiiiiooooouuuuc';
    final b = StringBuffer();
    for (final c in s.toLowerCase().split('')) {
      final i = de.indexOf(c);
      b.write(i >= 0 ? para[i] : c);
    }
    return b.toString();
  }

  List<int> get _visiveis {
    if (_termo.isEmpty) return List.generate(_secoes.length, (i) => i);
    final t = _normalizar(_termo);
    return [
      for (var i = 0; i < _secoes.length; i++)
        if (_normalizar(
          '${_secoes[i].titulo}\n${_secoes[i].corpo.replaceAll('**', '')}',
        ).contains(t))
          i,
    ];
  }

  void _irPara(int i) {
    final ctx = _secoes[i].chave.currentContext;
    if (ctx == null) return;
    Scrollable.ensureVisible(
      ctx,
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeInOutCubic,
      alignment: 0.02,
    );
  }

  void _alternar(int i) {
    setState(() {
      if (!_abertas.remove(i)) _abertas.add(i);
    });
  }

  @override
  Widget build(BuildContext context) {
    final visiveis = _visiveis;
    final buscando = _termo.isNotEmpty;
    final todasAbertas = _abertas.length == _secoes.length;

    return Scaffold(
      backgroundColor: _fundo,
      body: Column(
        children: [
          _cabecalho(context),
          Expanded(
            child: GestureDetector(
              onTap: () => FocusScope.of(context).unfocus(),
              child: ListView(
                controller: _rolagem,
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                children: [
                  if (!buscando && widget.resumo.isNotEmpty) ...[
                    _cartaoResumo(),
                    const SizedBox(height: 16),
                  ],
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          buscando
                              ? visiveis.isEmpty
                                    ? 'Nada encontrado para "$_termo"'
                                    : '${visiveis.length} '
                                          '${visiveis.length == 1 ? 'seção encontrada' : 'seções encontradas'}'
                              : '${_secoes.length} seções',
                          style: const TextStyle(
                            color: _textoMuted,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (!buscando)
                        TextButton.icon(
                          onPressed: () => setState(() {
                            if (todasAbertas) {
                              _abertas.clear();
                            } else {
                              _abertas.addAll(
                                List.generate(_secoes.length, (i) => i),
                              );
                            }
                          }),
                          style: TextButton.styleFrom(
                            foregroundColor: _azulEscuro,
                            visualDensity: VisualDensity.compact,
                          ),
                          icon: Icon(
                            todasAbertas
                                ? Icons.unfold_less_rounded
                                : Icons.unfold_more_rounded,
                            size: 18,
                          ),
                          label: Text(
                            todasAbertas ? 'Recolher tudo' : 'Expandir tudo',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (buscando && visiveis.isEmpty) _vazio(),
                  for (final i in visiveis) ...[
                    _cartaoSecao(i, aberta: buscando || _abertas.contains(i)),
                    const SizedBox(height: 10),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _cabecalho(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: _azul,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 8, 18),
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
                  Expanded(
                    child: Text(
                      widget.titulo,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (widget.ajudaTela != null)
                    BotaoAjuda(
                      cor: Colors.white,
                      passos: () => explicacaoDaTela(
                        context,
                        tela: widget.ajudaTela!,
                        conteudo: widget.ajudaConteudo,
                      ),
                    ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 2, 14, 14),
                child: Row(
                  children: [
                    Icon(
                      widget.icone,
                      color: Colors.white.withValues(alpha: 0.9),
                      size: 16,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _atualizacao == null
                          ? 'ConsertaJá'
                          : 'Atualizado em $_atualizacao',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.92),
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: TextField(
                  controller: _busca,
                  onChanged: (v) => setState(() => _termo = v.trim()),
                  textInputAction: TextInputAction.search,
                  cursorColor: _azulEscuro,
                  decoration: InputDecoration(
                    hintText: 'Buscar no documento',
                    hintStyle: const TextStyle(color: _textoMuted),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: _azulEscuro,
                    ),
                    suffixIcon: _termo.isEmpty
                        ? null
                        : IconButton(
                            onPressed: () {
                              _busca.clear();
                              setState(() => _termo = '');
                            },
                            icon: const Icon(
                              Icons.close_rounded,
                              color: _textoMuted,
                            ),
                          ),
                    filled: true,
                    fillColor: Colors.white,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 14),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _cartaoResumo() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _azul.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _azul.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.lightbulb_outline_rounded, color: _azulEscuro),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  widget.resumoTitulo ?? 'Resumo',
                  style: const TextStyle(
                    color: _azulEscuro,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (final item in widget.resumo)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 3),
                    child: Icon(
                      Icons.check_circle_rounded,
                      color: _azul,
                      size: 16,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text.rich(
                      TextSpan(children: _inline(item, _textoCorpo, 13.5)),
                      style: const TextStyle(height: 1.45),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _vazio() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 48),
      child: Column(
        children: [
          Icon(Icons.search_off_rounded, size: 48, color: _textoMuted),
          SizedBox(height: 10),
          Text(
            'Tente outra palavra, como "pagamento" ou "conta".',
            textAlign: TextAlign.center,
            style: TextStyle(color: _textoMuted),
          ),
        ],
      ),
    );
  }

  Widget _cartaoSecao(int i, {required bool aberta}) {
    final secao = _secoes[i];
    return Container(
      key: secao.chave,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: aberta ? _azul.withValues(alpha: 0.4) : Colors.transparent,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: _termo.isEmpty ? () => _alternar(i) : null,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: aberta ? _azul : _azul.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      secao.numero,
                      style: TextStyle(
                        color: aberta ? Colors.white : _azulEscuro,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        children: _destacar(
                          secao.titulo,
                          const TextStyle(
                            color: _textoEscuro,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (_termo.isEmpty)
                    AnimatedRotation(
                      turns: aberta ? 0.5 : 0,
                      duration: const Duration(milliseconds: 220),
                      child: const Icon(
                        Icons.expand_more_rounded,
                        color: _textoMuted,
                      ),
                    ),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeInOutCubic,
            alignment: Alignment.topCenter,
            child: aberta
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: _corpo(secao.corpo),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }

  /// Markdown simples do corpo: ###, listas com * e 1., parágrafos.
  Widget _corpo(String md) {
    final blocos = <Widget>[];
    final paragrafo = <String>[];

    void fecharParagrafo() {
      if (paragrafo.isEmpty) return;
      blocos.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Text.rich(
            TextSpan(children: _inline(paragrafo.join(' '), _textoCorpo, 14)),
            style: const TextStyle(height: 1.55),
          ),
        ),
      );
      paragrafo.clear();
    }

    for (final bruta in md.split('\n')) {
      final linha = bruta.trim();
      if (linha.isEmpty) {
        fecharParagrafo();
        continue;
      }
      if (linha.startsWith('### ')) {
        fecharParagrafo();
        blocos.add(
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 8),
            child: Text.rich(
              TextSpan(
                children: _inline(
                  linha.substring(4),
                  _azulEscuro,
                  14.5,
                  peso: FontWeight.w800,
                ),
              ),
            ),
          ),
        );
        continue;
      }
      final marcador = RegExp(r'^(\*|-|\d+\.)\s+(.*)$').firstMatch(linha);
      if (marcador != null) {
        fecharParagrafo();
        final simbolo = marcador.group(1)!;
        final numerado = simbolo.endsWith('.');
        blocos.add(
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 22,
                  child: numerado
                      ? Text(
                          simbolo,
                          style: const TextStyle(
                            color: _azulEscuro,
                            fontWeight: FontWeight.w800,
                            fontSize: 13.5,
                            height: 1.55,
                          ),
                        )
                      : const Padding(
                          padding: EdgeInsets.only(top: 8),
                          child: Icon(Icons.circle, size: 6, color: _azul),
                        ),
                ),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      children: _inline(marcador.group(2)!, _textoCorpo, 14),
                    ),
                    style: const TextStyle(height: 1.55),
                  ),
                ),
              ],
            ),
          ),
        );
        continue;
      }
      paragrafo.add(linha);
    }
    fecharParagrafo();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: blocos,
    );
  }

  /// Trata **negrito** e destaca o termo buscado.
  List<InlineSpan> _inline(
    String texto,
    Color cor,
    double tamanho, {
    FontWeight peso = FontWeight.w400,
  }) {
    final spans = <InlineSpan>[];
    final partes = texto.split('**');
    for (var k = 0; k < partes.length; k++) {
      final negrito = k.isOdd;
      spans.addAll(
        _destacar(
          partes[k],
          TextStyle(
            color: negrito ? _textoEscuro : cor,
            fontSize: tamanho,
            fontWeight: negrito ? FontWeight.w700 : peso,
          ),
        ),
      );
    }
    return spans;
  }

  List<InlineSpan> _destacar(String texto, TextStyle estilo) {
    if (_termo.isEmpty || texto.isEmpty) {
      return [TextSpan(text: texto, style: estilo)];
    }
    // O texto normalizado tem o mesmo tamanho do original (só tira acentos),
    // então os índices batem.
    final alvo = _normalizar(_termo);
    final base = _normalizar(texto);
    final spans = <InlineSpan>[];
    var inicio = 0;
    while (true) {
      final i = base.indexOf(alvo, inicio);
      if (i < 0 || alvo.isEmpty) break;
      if (i > inicio) {
        spans.add(TextSpan(text: texto.substring(inicio, i), style: estilo));
      }
      spans.add(
        TextSpan(
          text: texto.substring(i, i + alvo.length),
          style: estilo.copyWith(
            backgroundColor: const Color(0xFFFFE58A),
            color: _textoEscuro,
          ),
        ),
      );
      inicio = i + alvo.length;
    }
    if (inicio < texto.length) {
      spans.add(TextSpan(text: texto.substring(inicio), style: estilo));
    }
    return spans;
  }
}
