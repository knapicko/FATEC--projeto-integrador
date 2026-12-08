import 'package:flutter/material.dart';

import '../services/app_settings_controller.dart';
import '../utils/movimento.dart';

/// Amarelo de "importante": dados obrigatórios que ainda faltam.
const Color corObrigatorio = Color(0xFFF59E0B);
const Color _fundoObrigatorio = Color(0xFFFFFBEB);
const Color _textoObrigatorio = Color(0xFF92400E);

/// Borda amarela para destacar um campo/cartão obrigatório não preenchido.
BoxBorder? bordaObrigatoria(bool pendente, {double largura = 1.6}) =>
    pendente ? Border.all(color: corObrigatorio, width: largura) : null;

/// Selo amarelo com "!" (mesmo da home).
///
/// Ao aparecer, cresce do zero com um pequeno "pulo" ([animarEntrada]) e,
/// depois, fica pulsando devagar (aumenta e diminui suavemente) para chamar
/// atenção sem incomodar. Com "Reduzir animações" ligado fica parado.
class SeloObrigatorio extends StatefulWidget {
  const SeloObrigatorio({
    super.key,
    this.tamanho = 20,
    this.pulsar = true,
    this.animarEntrada = true,
  });

  final double tamanho;

  /// Fica aumentando e diminuindo devagar.
  final bool pulsar;

  /// Surge com uma animação de "aparecer" quando é montado.
  final bool animarEntrada;

  @override
  State<SeloObrigatorio> createState() => _SeloObrigatorioState();
}

class _SeloObrigatorioState extends State<SeloObrigatorio>
    with TickerProviderStateMixin {
  late final AnimationController _entrada = AnimationController(
    vsync: this,
    duration: duracao(const Duration(milliseconds: 620)),
  );

  late final AnimationController _pulso = AnimationController(
    vsync: this,
    duration: duracao(const Duration(milliseconds: 1300)),
  );

  late final Animation<double> _escalaEntrada = CurvedAnimation(
    parent: _entrada,
    curve: Curves.elasticOut,
  );

  late final Animation<double> _escalaPulso = Tween<double>(
    begin: 1,
    end: 1.16,
  ).animate(CurvedAnimation(parent: _pulso, curve: Curves.easeInOutSine));

  @override
  void initState() {
    super.initState();
    if (widget.animarEntrada && !AppSettingsController.semAnimacao) {
      // Pequeno atraso: a tela termina de abrir e o selo "surge" por cima.
      Future<void>.delayed(const Duration(milliseconds: 180), () {
        if (mounted) _entrada.forward();
      });
    } else {
      _entrada.value = 1;
    }
    _atualizarPulso();
  }

  @override
  void didUpdateWidget(covariant SeloObrigatorio oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.pulsar != widget.pulsar) _atualizarPulso();
  }

  void _atualizarPulso() {
    if (widget.pulsar && !AppSettingsController.semAnimacao) {
      _pulso.repeat(reverse: true);
    } else {
      _pulso
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _entrada.dispose();
    _pulso.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tamanho = widget.tamanho;
    final selo = Container(
      width: tamanho,
      height: tamanho,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: corObrigatorio,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
      ),
      child: Text(
        '!',
        style: TextStyle(
          color: Colors.white,
          fontSize: tamanho * 0.55,
          fontWeight: FontWeight.w900,
          height: 1,
        ),
      ),
    );
    return Semantics(
      label: 'Obrigatório pendente',
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: Listenable.merge([_entrada, _pulso]),
          builder: (context, child) => Transform.scale(
            scale: _escalaEntrada.value * _escalaPulso.value,
            child: child,
          ),
          child: selo,
        ),
      ),
    );
  }
}

/// Faixa amarela com ícone de alerta explicando o que falta preencher.
class AvisoObrigatorio extends StatelessWidget {
  const AvisoObrigatorio({
    super.key,
    required this.titulo,
    required this.texto,
    this.margem = const EdgeInsets.fromLTRB(16, 12, 16, 4),
  });

  final String titulo;
  final String texto;
  final EdgeInsets margem;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: margem,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _fundoObrigatorio,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: corObrigatorio, width: 1.6),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SeloObrigatorio(tamanho: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: const TextStyle(
                    color: _textoObrigatorio,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  texto,
                  style: const TextStyle(
                    color: _textoObrigatorio,
                    fontSize: 12.5,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Borda amarela animada (o degradê "anda" pela borda, como a faixa do
/// pedido em andamento na home do cliente) em volta de [child]. Usada para
/// destacar algo obrigatório que ainda falta, por ex. o mapa do Radar do
/// profissional sem endereço cadastrado.
class BordaObrigatoriaAnimada extends StatefulWidget {
  const BordaObrigatoriaAnimada({
    super.key,
    required this.child,
    this.ativa = true,
    this.raio = 14,
    this.largura = 3,
  });

  final Widget child;

  /// Sem pendência a borda some (com fade).
  final bool ativa;
  final double raio;
  final double largura;

  @override
  State<BordaObrigatoriaAnimada> createState() =>
      _BordaObrigatoriaAnimadaState();
}

class _BordaObrigatoriaAnimadaState extends State<BordaObrigatoriaAnimada>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: duracao(const Duration(milliseconds: 2600)),
  );

  @override
  void initState() {
    super.initState();
    if (widget.ativa) _c.repetir();
  }

  @override
  void didUpdateWidget(covariant BordaObrigatoriaAnimada oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.ativa && !_c.isAnimating) {
      _c.repetir();
    } else if (!widget.ativa) {
      _c.stop();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedOpacity(
              opacity: widget.ativa ? 1 : 0,
              duration: duracao(const Duration(milliseconds: 300)),
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _PintorBordaObrigatoria(
                    progresso: _c,
                    raio: widget.raio,
                    largura: widget.largura,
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

class _PintorBordaObrigatoria extends CustomPainter {
  _PintorBordaObrigatoria({
    required this.progresso,
    required this.raio,
    required this.largura,
  }) : super(repaint: progresso);

  final Animation<double> progresso;
  final double raio;
  final double largura;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(
      rect.deflate(largura / 2),
      Radius.circular(raio - largura / 2),
    );
    final deslocamento = size.width * progresso.value;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = largura
      ..shader = LinearGradient(
        // Amarelo de obrigatório, branco e amarelo claro.
        colors: const [
          corObrigatorio,
          Color(0xFFFFFFFF),
          Color(0xFFFDE68A),
          corObrigatorio,
        ],
        tileMode: TileMode.repeated,
        transform: _DeslizarGradiente(deslocamento),
      ).createShader(rect);
    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(_PintorBordaObrigatoria old) =>
      old.raio != raio || old.largura != largura || old.progresso != progresso;
}

class _DeslizarGradiente extends GradientTransform {
  const _DeslizarGradiente(this.dx);

  final double dx;

  @override
  Matrix4? transform(Rect bounds, {TextDirection? textDirection}) =>
      Matrix4.translationValues(dx, 0, 0);
}
