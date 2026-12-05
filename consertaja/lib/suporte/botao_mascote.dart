import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'assistente_chat_page.dart';
import 'suporte_service.dart';

/// Botão flutuante com o mascote (caixa de ferramentas) que abre o chat do
/// assistente. Flutua de leve para chamar atenção sem atrapalhar.
class BotaoMascote extends StatefulWidget {
  const BotaoMascote({super.key, this.rotulo = 'Tire dúvidas comigo'});

  final String? rotulo;

  @override
  State<BotaoMascote> createState() => _BotaoMascoteState();
}

class _BotaoMascoteState extends State<BotaoMascote>
    with SingleTickerProviderStateMixin {
  late final AnimationController _flutuar = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      _flutuar.stop();
    } else if (!_flutuar.isAnimating) {
      _flutuar.repeat();
    }
  }

  @override
  void dispose() {
    _flutuar.dispose();
    super.dispose();
  }

  void _abrir() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const AssistenteChatPage()));
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Abrir o assistente virtual',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.rotulo != null)
            GestureDetector(
              onTap: _abrir,
              child: Container(
                margin: const EdgeInsets.only(right: 8),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.12),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Text(
                  widget.rotulo!,
                  style: const TextStyle(
                    color: SuporteVisual.azulEscuro,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
          AnimatedBuilder(
            animation: _flutuar,
            builder: (context, child) => Transform.translate(
              offset: Offset(0, math.sin(_flutuar.value * 2 * math.pi) * 3),
              child: child,
            ),
            child: Material(
              color: SuporteVisual.azul,
              shape: const CircleBorder(),
              elevation: 6,
              shadowColor: SuporteVisual.azul.withValues(alpha: 0.5),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: _abrir,
                child: Padding(
                  padding: const EdgeInsets.all(9),
                  child: Image.asset(
                    SuporteVisual.mascote,
                    width: 46,
                    height: 46,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
