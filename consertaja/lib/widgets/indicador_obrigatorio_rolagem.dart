import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../services/app_settings_controller.dart';
import '../utils/movimento.dart';
import 'aviso_obrigatorio.dart';

/// Envolve uma tela rolável ([child]) e, enquanto ainda há algo obrigatório
/// ([ativo]) e a área [alvo] (ex.: o card de atalhos da home) está fora da
/// tela, mostra uma bolinha amarela com "!" e uma setinha animada apontando
/// para onde ela está: embaixo da tela (seta para baixo) quando a área está
/// mais abaixo e em cima (seta para cima) quando ficou para trás.
///
/// Tocar na bolinha rola a tela até a área.
class IndicadorObrigatorioRolagem extends StatefulWidget {
  const IndicadorObrigatorioRolagem({
    super.key,
    required this.rolagem,
    required this.alvo,
    required this.ativo,
    required this.child,
    this.margemTopo = 10,
    this.margemBase = 14,
  });

  final ScrollController rolagem;
  final GlobalKey alvo;
  final bool ativo;
  final Widget child;
  final double margemTopo;
  final double margemBase;

  @override
  State<IndicadorObrigatorioRolagem> createState() =>
      _IndicadorObrigatorioRolagemState();
}

class _IndicadorObrigatorioRolagemState
    extends State<IndicadorObrigatorioRolagem>
    with SingleTickerProviderStateMixin {
  /// -1: a área está acima (seta para cima); 1: abaixo; 0: visível.
  int _direcao = 0;

  /// Última direção diferente de zero (o indicador sai com a seta certa).
  int _ultimaDirecao = 1;

  /// Posição da área dentro do conteúdo rolável (para quando a lista ainda
  /// não montou o card por estar longe da tela).
  double? _topoNoConteudo;
  double _alturaAlvo = 0;

  late final AnimationController _quique = AnimationController(
    vsync: this,
    duration: duracao(const Duration(milliseconds: 900)),
  );

  @override
  void initState() {
    super.initState();
    widget.rolagem.addListener(_agendarMedida);
    if (!AppSettingsController.semAnimacao) _quique.repeat(reverse: true);
    _agendarMedida();
  }

  @override
  void didUpdateWidget(covariant IndicadorObrigatorioRolagem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.rolagem != widget.rolagem) {
      oldWidget.rolagem.removeListener(_agendarMedida);
      widget.rolagem.addListener(_agendarMedida);
    }
    // O conteúdo pode ter mudado de altura (dados carregando): mede de novo.
    _agendarMedida();
  }

  @override
  void dispose() {
    widget.rolagem.removeListener(_agendarMedida);
    _quique.dispose();
    super.dispose();
  }

  bool _agendado = false;

  /// A rolagem avisa ANTES do novo layout: mede depois do quadro (com as
  /// posições já atualizadas).
  void _agendarMedida() {
    if (_agendado) return;
    _agendado = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _agendado = false;
      _medir();
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _medir() {
    if (!mounted) return;
    final tela = context.findRenderObject();
    if (tela is! RenderBox || !tela.hasSize || !tela.attached) return;
    final pixels = widget.rolagem.hasClients
        ? widget.rolagem.position.pixels
        : 0.0;
    final topoTela = tela.localToGlobal(Offset.zero).dy;
    final alturaTela = tela.size.height;

    double? topo; // topo da área em relação ao topo da tela visível
    final ro = widget.alvo.currentContext?.findRenderObject();
    RenderBox? box;
    if (ro is RenderBox) box = ro;
    if (ro is RenderSliverSingleBoxAdapter) box = ro.child;
    if (box != null && box.hasSize && box.attached) {
      topo = box.localToGlobal(Offset.zero).dy - topoTela;
      _alturaAlvo = box.size.height;
      _topoNoConteudo = topo + pixels;
    } else if (_topoNoConteudo != null) {
      topo = _topoNoConteudo! - pixels;
    }

    var direcao = 0;
    if (topo == null && box == null && widget.rolagem.hasClients) {
      // A lista ainda não montou o card (longe da tela) e nunca foi medido:
      // ele não está aparecendo; a seta aponta para o lado mais provável.
      final pos = widget.rolagem.position;
      direcao = pos.pixels <= pos.maxScrollExtent / 2 ? 1 : -1;
    } else if (topo != null && _alturaAlvo > 0) {
      // Considera "aparecendo" se pelo menos uns 60 px do card estão na tela.
      final visivel =
          math.min(topo + _alturaAlvo, alturaTela) - math.max(topo, 0);
      if (visivel < math.min(60, _alturaAlvo / 2)) {
        direcao = topo + _alturaAlvo / 2 < alturaTela / 2 ? -1 : 1;
      }
    }
    if (direcao != _direcao) {
      setState(() {
        _direcao = direcao;
        if (direcao != 0) _ultimaDirecao = direcao;
      });
    }
  }

  Future<void> _irParaAlvo() async {
    final ctx = widget.alvo.currentContext;
    if (ctx != null) {
      await Scrollable.ensureVisible(
        ctx,
        alignment: 0.5,
        duration: duracao(const Duration(milliseconds: 520)),
        curve: Curves.easeInOutCubic,
      );
      return;
    }
    final topo = _topoNoConteudo;
    if (topo == null || !widget.rolagem.hasClients) return;
    final pos = widget.rolagem.position;
    await widget.rolagem.animateTo(
      (topo - 80).clamp(pos.minScrollExtent, pos.maxScrollExtent),
      duration: duracao(const Duration(milliseconds: 520)),
      curve: Curves.easeInOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final mostrar = widget.ativo && _direcao != 0;
    final dir = _direcao != 0 ? _direcao : _ultimaDirecao;
    final paraCima = dir < 0;

    final seta = AnimatedBuilder(
      animation: _quique,
      builder: (context, child) {
        final t = Curves.easeInOutSine.transform(_quique.value);
        return Transform.translate(
          offset: Offset(0, (paraCima ? -1 : 1) * 5 * t),
          child: child,
        );
      },
      child: Icon(
        paraCima
            ? Icons.keyboard_arrow_up_rounded
            : Icons.keyboard_arrow_down_rounded,
        color: corObrigatorio,
        size: 26,
        shadows: const [Shadow(color: Colors.white, blurRadius: 6)],
      ),
    );

    final indicador = Semantics(
      button: true,
      label: paraCima
          ? 'Itens obrigatórios pendentes nos atalhos, acima'
          : 'Itens obrigatórios pendentes nos atalhos, abaixo',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _irParaAlvo,
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (paraCima) seta,
              DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: corObrigatorio.withValues(alpha: 0.45),
                      blurRadius: 12,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: const SeloObrigatorio(tamanho: 34, animarEntrada: false),
              ),
              if (!paraCima) seta,
            ],
          ),
        ),
      ),
    );

    return Stack(
      children: [
        widget.child,
        Positioned(
          left: 0,
          right: 0,
          top: paraCima ? widget.margemTopo : null,
          bottom: paraCima ? null : widget.margemBase,
          child: Center(
            child: IgnorePointer(
              ignoring: !mostrar,
              child: AnimatedOpacity(
                opacity: mostrar ? 1 : 0,
                duration: duracao(const Duration(milliseconds: 260)),
                child: AnimatedScale(
                  scale: mostrar ? 1 : 0.4,
                  duration: duracao(const Duration(milliseconds: 380)),
                  curve: mostrar ? Curves.easeOutBack : Curves.easeIn,
                  child: AnimatedSlide(
                    offset: mostrar
                        ? Offset.zero
                        : Offset(0, paraCima ? -0.4 : 0.4),
                    duration: duracao(const Duration(milliseconds: 380)),
                    curve: Curves.easeOutCubic,
                    child: indicador,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
