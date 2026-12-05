import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../termos_de_uso.dart';

/// Aviso mostrado UMA vez, na primeira solicitação do cliente: o ConsertaJá
/// é a ponte entre cliente e profissional; a qualidade do serviço é do
/// profissional e a escolha dele é do cliente.
///
/// Retorna quando o cliente toca em "Entendi" (ou na hora, se ele já viu).
/// Chame antes do aviso de "Pedido enviado".
Future<void> mostrarAvisoResponsabilidadeSeNecessario(
  BuildContext context,
) async {
  final chave =
      'aviso_responsabilidade_visto_'
      '${Supabase.instance.client.auth.currentUser?.id ?? 'anonimo'}';
  SharedPreferences? prefs;
  try {
    prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(chave) ?? false) return;
  } catch (_) {
    // Sem preferências: mostra o aviso mesmo assim.
  }
  if (!context.mounted) return;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    // Só fecha pelo "Entendi": o aviso precisa ser lido.
    isDismissible: false,
    enableDrag: false,
    backgroundColor: Colors.transparent,
    builder: (_) => const _AvisoResponsabilidadeSheet(),
  );
  try {
    await prefs?.setBool(chave, true);
  } catch (_) {}
}

class _AvisoResponsabilidadeSheet extends StatelessWidget {
  const _AvisoResponsabilidadeSheet();

  static const Color _azul = Color(0xFF0FB3FF);
  static const Color _azulEscuro = Color(0xFF0B6FA8);
  static const Color _textoEscuro = Color(0xFF1A1A1A);
  static const Color _textoMuted = Color(0xFF64748B);

  @override
  Widget build(BuildContext context) {
    final altura = MediaQuery.sizeOf(context).height;
    return PopScope(
      canPop: false,
      child: Container(
        constraints: BoxConstraints(maxHeight: altura * 0.9),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                            color: _azul.withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.handshake_outlined,
                            color: _azul,
                            size: 38,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Center(
                        child: Text(
                          'Antes de continuar',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: _textoEscuro,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text:
                                  'O ConsertaJá conecta você ao profissional, '
                                  'mas ',
                            ),
                            TextSpan(
                              text: 'quem realiza o serviço é o profissional',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: _textoEscuro,
                              ),
                            ),
                            TextSpan(
                              text:
                                  '. A qualidade, os materiais, o prazo e a '
                                  'garantia do trabalho são responsabilidade '
                                  'dele.',
                            ),
                          ],
                        ),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14.5,
                          color: _textoMuted,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 20),
                      const _Item(
                        icone: Icons.manage_search_rounded,
                        titulo: 'A escolha é sua',
                        texto:
                            'Pesquise antes de contratar: veja as avaliações, '
                            'o histórico de serviços e o perfil do '
                            'profissional, e tire suas dúvidas pelo chat.',
                      ),
                      const _Item(
                        icone: Icons.lock_clock_outlined,
                        titulo: 'Seu pagamento fica protegido',
                        texto:
                            'O valor fica retido e só é liberado ao '
                            'profissional depois que o serviço é concluído.',
                      ),
                      const _Item(
                        icone: Icons.currency_exchange_rounded,
                        titulo: 'Reembolso só se não for concluído',
                        texto:
                            'O estorno acontece quando o serviço não é '
                            'concluído. Insatisfação com o resultado deve '
                            'ser resolvida diretamente com o profissional.',
                      ),
                      const SizedBox(height: 6),
                      _NossaParte(
                        aoAbrirTermos: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const TermosDeUsoPage(
                              secaoInicial:
                                  TermosDeUsoPage.secaoResponsabilidade,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
                child: SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: FilledButton.styleFrom(
                      backgroundColor: _azul,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: const Text(
                      'Entendi',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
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
}

class _Item extends StatelessWidget {
  const _Item({required this.icone, required this.titulo, required this.texto});

  final IconData icone;
  final String titulo;
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: _AvisoResponsabilidadeSheet._azul.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icone,
              color: _AvisoResponsabilidadeSheet._azulEscuro,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: _AvisoResponsabilidadeSheet._textoEscuro,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  texto,
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: _AvisoResponsabilidadeSheet._textoMuted,
                    height: 1.4,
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

/// "Nossa parte": o que o ConsertaJá faz + link para os Termos de Uso.
class _NossaParte extends StatefulWidget {
  const _NossaParte({required this.aoAbrirTermos});

  final VoidCallback aoAbrirTermos;

  @override
  State<_NossaParte> createState() => _NossaParteState();
}

class _NossaParteState extends State<_NossaParte> {
  late final TapGestureRecognizer _toque = TapGestureRecognizer()
    ..onTap = widget.aoAbrirTermos;

  @override
  void dispose() {
    _toque.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F9FE),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFCDEBFB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.verified_user_outlined,
                color: _AvisoResponsabilidadeSheet._azulEscuro,
                size: 20,
              ),
              SizedBox(width: 8),
              Text(
                'O que é responsabilidade nossa',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: _AvisoResponsabilidadeSheet._azulEscuro,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text.rich(
            TextSpan(
              style: const TextStyle(
                fontSize: 13.5,
                color: Color(0xFF334155),
                height: 1.45,
              ),
              children: [
                const TextSpan(
                  text:
                      'Cuidamos da plataforma: verificamos a identidade dos '
                      'profissionais, protegemos o pagamento até a conclusão, '
                      'guardamos o histórico e as conversas e analisamos '
                      'denúncias. ',
                ),
                TextSpan(
                  text: 'Veja mais informações nos Termos de Uso',
                  recognizer: _toque,
                  style: const TextStyle(
                    color: _AvisoResponsabilidadeSheet._azul,
                    fontWeight: FontWeight.w800,
                    decoration: TextDecoration.underline,
                    decorationColor: _AvisoResponsabilidadeSheet._azul,
                  ),
                ),
                const TextSpan(text: '.'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
