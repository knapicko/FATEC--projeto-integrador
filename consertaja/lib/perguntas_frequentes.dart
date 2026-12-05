import 'package:flutter/material.dart';

import 'suporte/assistente_chat_page.dart';
import 'suporte/botao_mascote.dart';
import 'suporte/fale_conosco_page.dart';
import 'suporte/suporte_service.dart';
import 'tutorial/botao_ajuda.dart';

class _FaqItem {
  final String pergunta;
  final String resposta;

  const _FaqItem({required this.pergunta, required this.resposta});
}

class _FaqCategoria {
  final String nome;
  final IconData icone;
  final List<_FaqItem> itens;

  const _FaqCategoria({
    required this.nome,
    required this.icone,
    required this.itens,
  });
}

class PerguntasFrequentesPage extends StatefulWidget {
  const PerguntasFrequentesPage({super.key});

  @override
  State<PerguntasFrequentesPage> createState() =>
      _PerguntasFrequentesPageState();
}

class _PerguntasFrequentesPageState extends State<PerguntasFrequentesPage> {
  static const _azul = SuporteVisual.azul;
  static const _azulEscuro = SuporteVisual.azulEscuro;
  static const _textoEscuro = SuporteVisual.textoEscuro;
  static const _textoMuted = SuporteVisual.textoMuted;

  final TextEditingController _buscaController = TextEditingController();
  String _termoBusca = '';
  int _categoriaSelecionada = 0;
  String? _itemExpandido;

  static const List<_FaqCategoria> _categorias = [
    _FaqCategoria(
      nome: 'Primeiros passos',
      icone: Icons.flag_outlined,
      itens: [
        _FaqItem(
          pergunta: 'O que é o ConsertaJá?',
          resposta:
              'É um aplicativo que conecta você a profissionais de conserto e '
              'manutenção perto de você, como paneleiros, afiadores, '
              'eletricistas, encanadores, sapateiros e costureiras. Você '
              'encontra, conversa, contrata, paga e avalia tudo pelo app.',
        ),
        _FaqItem(
          pergunta: 'Como contratar um profissional?',
          resposta:
              'Pesquise pelo serviço que você precisa ou navegue pelas '
              'categorias. Abra o perfil do profissional, veja avaliações e '
              'serviços, escolha data, horário e endereço e adicione à sua '
              'lista. Depois é só finalizar a lista para enviar a solicitação.',
        ),
        _FaqItem(
          pergunta: 'O ConsertaJá é responsável pelo serviço?',
          resposta:
              'Não. O ConsertaJá é a ponte entre você e o profissional. Quem '
              'realiza o serviço é o profissional, que responde pela '
              'qualidade, materiais, prazos e garantia. Por isso, antes de '
              'contratar, confira as avaliações, o histórico e converse pelo '
              'chat. Veja mais nos Termos de Uso.',
        ),
        _FaqItem(
          pergunta: 'É seguro usar a plataforma?',
          resposta:
              'Os profissionais passam por verificação de identidade e '
              'documentos antes de atender, e cada serviço pode ser avaliado '
              'pelos clientes. O pagamento é processado por um serviço '
              'especializado e fica retido até o serviço ser concluído.',
        ),
        _FaqItem(
          pergunta: 'Como me tornar um prestador de serviços?',
          resposta:
              'Na tela inicial, escolha criar conta e selecione a opção de '
              'profissional. Preencha seus dados, envie os documentos, faça a '
              'verificação facial e aguarde a validação. Depois de aprovado, '
              'seu perfil fica disponível para os clientes.',
        ),
      ],
    ),
    _FaqCategoria(
      nome: 'Pedidos',
      icone: Icons.assignment_outlined,
      itens: [
        _FaqItem(
          pergunta: 'Como acompanho o meu pedido?',
          resposta:
              'Em "Meus pedidos" você vê todos os pedidos e o status de cada '
              'um (aguardando, agendado, em andamento, concluído). Você também '
              'recebe notificações quando algo muda.',
        ),
        _FaqItem(
          pergunta: 'O que é o Radar?',
          resposta:
              'É a solicitação geográfica: você descreve o que precisa e os '
              'profissionais próximos recebem o pedido e enviam propostas com '
              'preço. Você escolhe a proposta que preferir, aceita ou recusa.',
        ),
        _FaqItem(
          pergunta: 'Posso pedir para vários profissionais de uma vez?',
          resposta:
              'Sim. Adicione os serviços que quiser à sua lista e finalize: '
              'cada profissional recebe a sua solicitação separadamente.',
        ),
        _FaqItem(
          pergunta: 'Como converso com o profissional?',
          resposta:
              'Pelo chat do próprio pedido ou na aba de mensagens. Você pode '
              'mandar texto, fotos, vídeos curtos e áudios para explicar o '
              'problema. Combine tudo por escrito no chat.',
        ),
        _FaqItem(
          pergunta: 'O profissional recusou ou não respondeu. E agora?',
          resposta:
              'Você é avisado e pode escolher outro profissional. Solicitações '
              'sem resposta dentro do prazo expiram automaticamente, sem '
              'cobrança.',
        ),
        _FaqItem(
          pergunta: 'Como avalio o profissional?',
          resposta:
              'Depois que o serviço é concluído, você pode dar de 1 a 5 '
              'estrelas e deixar um comentário em até 5 dias. Avaliações '
              'honestas ajudam outros clientes a escolher melhor.',
        ),
      ],
    ),
    _FaqCategoria(
      nome: 'Pagamentos',
      icone: Icons.payments_outlined,
      itens: [
        _FaqItem(
          pergunta: 'Quais formas de pagamento são aceitas?',
          resposta:
              'Cartão de crédito, cartão de débito e Pix. As transações são '
              'processadas por um serviço de pagamento seguro.',
        ),
        _FaqItem(
          pergunta: 'O pagamento é feito antes ou depois do serviço?',
          resposta:
              'O pagamento é autorizado no momento do agendamento e fica '
              'retido. Ele só é liberado ao profissional depois que o serviço '
              'é concluído.',
        ),
        _FaqItem(
          pergunta: 'Posso cancelar e receber reembolso?',
          resposta:
              'O valor que você paga fica retido e só é liberado ao '
              'profissional depois que o serviço é concluído. Ao receber o seu '
              'produto, o profissional define um prazo de entrega: se o '
              'serviço não ficar pronto até essa data, ele é cancelado, o '
              'produto volta para você e o valor é estornado. O reembolso '
              'acontece só nesse caso, quando o serviço não é concluído.',
        ),
        _FaqItem(
          pergunta: 'Não gostei do resultado. Tenho reembolso?',
          resposta:
              'Não. O reembolso existe para quando o serviço não é concluído. '
              'Se o serviço foi feito mas você não ficou satisfeito, fale com '
              'o profissional pelo chat: ele é o responsável pela qualidade e '
              'pela garantia. Você também pode registrar sua experiência na '
              'avaliação.',
        ),
        _FaqItem(
          pergunta: 'Posso pagar o profissional por fora do app?',
          resposta:
              'Não recomendamos. Pagamentos fora do ConsertaJá não têm a '
              'proteção do pagamento retido, nem reembolso, comprovante ou '
              'suporte da plataforma.',
        ),
      ],
    ),
    _FaqCategoria(
      nome: 'Conta e segurança',
      icone: Icons.lock_outline_rounded,
      itens: [
        _FaqItem(
          pergunta: 'Esqueci minha senha. O que faço?',
          resposta:
              'Na tela de login, toque em "Esqueci minha senha" e siga as '
              'instruções enviadas para o seu e-mail.',
        ),
        _FaqItem(
          pergunta: 'Como altero meus dados?',
          resposta:
              'Acesse o seu perfil e toque em editar informações para mudar '
              'nome, telefone, e-mail ou endereços.',
        ),
        _FaqItem(
          pergunta: 'Como denuncio um usuário?',
          resposta:
              'No chat, abra as informações do contato e toque em '
              '"Denunciar". Nossa equipe analisa e pode advertir, suspender ou '
              'bloquear a conta. Em situação de risco, ligue 190.',
        ),
        _FaqItem(
          pergunta: 'Como gerencio as notificações?',
          resposta:
              'Nas configurações do app você escolhe quais avisos quer receber. '
              'Também é possível ajustar nas configurações do celular.',
        ),
        _FaqItem(
          pergunta: 'O suporte pode pedir minha senha?',
          resposta:
              'Nunca. A equipe do ConsertaJá não pede senha, código de '
              'verificação nem dados do cartão. Se alguém pedir, não informe e '
              'denuncie.',
        ),
      ],
    ),
    _FaqCategoria(
      nome: 'Para profissionais',
      icone: Icons.handyman_outlined,
      itens: [
        _FaqItem(
          pergunta: 'Como recebo pelos serviços realizados?',
          resposta:
              'Os valores são transferidos para a conta cadastrada em até 3 '
              'dias úteis após a conclusão e confirmação do serviço pelo '
              'cliente.',
        ),
        _FaqItem(
          pergunta: 'Por que meu cadastro está em análise?',
          resposta:
              'Verificamos documentos e identidade de todos os profissionais. '
              'Se algo estiver ilegível ou faltando, você é avisado para '
              'corrigir. Depois da aprovação, seu perfil fica visível.',
        ),
        _FaqItem(
          pergunta: 'Como ajusto minha disponibilidade?',
          resposta:
              'No seu perfil, acesse "Ajustar Disponibilidade" e defina os dias '
              'e horários em que você está disponível para atender.',
        ),
        _FaqItem(
          pergunta: 'Como funcionam as propostas do Radar?',
          resposta:
              'Quando um cliente perto de você cria uma solicitação no Radar, '
              'você recebe um aviso. Envie uma proposta com o seu preço: se o '
              'cliente aceitar, o serviço é criado e vocês conversam pelo chat.',
        ),
        _FaqItem(
          pergunta: 'Como funciona a avaliação do meu perfil?',
          resposta:
              'Após cada serviço concluído, o cliente pode avaliar seu '
              'atendimento. Boas avaliações aumentam sua visibilidade na '
              'plataforma.',
        ),
      ],
    ),
  ];

  @override
  void dispose() {
    _buscaController.dispose();
    super.dispose();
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

  bool get _buscando => _termoBusca.trim().isNotEmpty;

  /// Na busca, procura em todas as categorias.
  List<(_FaqCategoria, _FaqItem)> get _itensFiltrados {
    if (!_buscando) {
      final c = _categorias[_categoriaSelecionada];
      return [for (final i in c.itens) (c, i)];
    }
    final termo = _normalizar(_termoBusca.trim());
    return [
      for (final c in _categorias)
        for (final i in c.itens)
          if (_normalizar('${i.pergunta} ${i.resposta}').contains(termo))
            (c, i),
    ];
  }

  void _abrir(Widget pagina) {
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => pagina));
  }

  @override
  Widget build(BuildContext context) {
    final itens = _itensFiltrados;

    return Scaffold(
      backgroundColor: SuporteVisual.fundo,
      floatingActionButton: const BotaoMascote(),
      body: Column(
        children: [
          _cabecalho(),
          Expanded(
            child: ListView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 110),
              children: [
                if (!_buscando) ...[
                  _chipsCategorias(),
                  const SizedBox(height: 16),
                ] else
                  Padding(
                    padding: const EdgeInsets.only(left: 4, bottom: 10),
                    child: Text(
                      itens.isEmpty
                          ? 'Nada encontrado para "${_termoBusca.trim()}"'
                          : '${itens.length} ${itens.length == 1 ? 'resultado' : 'resultados'}',
                      style: const TextStyle(
                        color: _textoMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  child: Column(
                    key: ValueKey('$_categoriaSelecionada-$_termoBusca'),
                    children: [
                      for (final (categoria, item) in itens)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _cartaoFaq(
                            item: item,
                            categoria: _buscando ? categoria.nome : null,
                          ),
                        ),
                    ],
                  ),
                ),
                if (_buscando && itens.isEmpty) _semResultado(),
                const SizedBox(height: 10),
                _bannerSuporte(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _cabecalho() {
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
                  const Expanded(
                    child: Text(
                      'Central de Ajuda',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  BotaoAjuda(
                    cor: Colors.white,
                    passos: () => explicacaoDaTela(
                      context,
                      tela: 'Esta é a Central de Ajuda.',
                      conteudo: [
                        'Busque a sua dúvida ou toque em uma pergunta para ver a resposta.',
                        'O mascote no canto da tela responde dúvidas na hora.',
                      ],
                    ),
                  ),
                ],
              ),
              const Padding(
                padding: EdgeInsets.fromLTRB(14, 4, 14, 14),
                child: Text(
                  'Como podemos ajudar?',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: TextField(
                  controller: _buscaController,
                  onChanged: (v) => setState(() {
                    _termoBusca = v;
                    _itemExpandido = null;
                  }),
                  textInputAction: TextInputAction.search,
                  cursorColor: _azulEscuro,
                  decoration: InputDecoration(
                    hintText: 'Buscar dúvidas',
                    hintStyle: const TextStyle(color: _textoMuted),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: _azulEscuro,
                    ),
                    suffixIcon: _termoBusca.isEmpty
                        ? null
                        : IconButton(
                            onPressed: () {
                              _buscaController.clear();
                              setState(() => _termoBusca = '');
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

  Widget _chipsCategorias() {
    return SizedBox(
      height: 42,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _categorias.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final ativo = index == _categoriaSelecionada;
          final c = _categorias[index];
          return AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            decoration: BoxDecoration(
              color: ativo ? _azul : Colors.white,
              borderRadius: BorderRadius.circular(21),
              border: Border.all(
                color: ativo ? _azul : const Color(0xFFE2E8F0),
              ),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(21),
              onTap: () => setState(() {
                _categoriaSelecionada = index;
                _itemExpandido = null;
              }),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Row(
                  children: [
                    Icon(
                      c.icone,
                      size: 18,
                      color: ativo ? Colors.white : _azulEscuro,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      c.nome,
                      style: TextStyle(
                        color: ativo ? Colors.white : _textoEscuro,
                        fontWeight: ativo ? FontWeight.w800 : FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _cartaoFaq({required _FaqItem item, String? categoria}) {
    final expandido = _buscando || _itemExpandido == item.pergunta;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: expandido ? _azul.withValues(alpha: 0.45) : Colors.transparent,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: _buscando
              ? null
              : () => setState(() {
                  _itemExpandido = expandido ? null : item.pergunta;
                }),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (categoria != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      categoria.toUpperCase(),
                      style: const TextStyle(
                        color: _azulEscuro,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.pergunta,
                        style: const TextStyle(
                          color: _textoEscuro,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (!_buscando)
                      AnimatedRotation(
                        turns: expandido ? 0.5 : 0,
                        duration: const Duration(milliseconds: 220),
                        child: const Icon(
                          Icons.expand_more_rounded,
                          color: _textoMuted,
                        ),
                      ),
                  ],
                ),
                AnimatedSize(
                  duration: const Duration(milliseconds: 240),
                  curve: Curves.easeInOutCubic,
                  alignment: Alignment.topCenter,
                  child: expandido
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 10),
                            Text(
                              item.resposta,
                              style: const TextStyle(
                                color: Color(0xFF475569),
                                fontSize: 14,
                                height: 1.5,
                              ),
                            ),
                            const SizedBox(height: 8),
                            TextButton.icon(
                              onPressed: () => _abrir(
                                AssistenteChatPage(
                                  perguntaInicial: item.pergunta,
                                ),
                              ),
                              style: TextButton.styleFrom(
                                foregroundColor: _azulEscuro,
                                padding: EdgeInsets.zero,
                                visualDensity: VisualDensity.compact,
                              ),
                              icon: const Icon(
                                Icons.chat_bubble_outline_rounded,
                                size: 16,
                              ),
                              label: const Text(
                                'Perguntar mais ao assistente',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ),
                          ],
                        )
                      : const SizedBox(width: double.infinity),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _semResultado() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        children: [
          const Icon(Icons.search_off_rounded, size: 44, color: _textoMuted),
          const SizedBox(height: 8),
          const Text(
            'Não achou? O assistente pode responder.',
            style: TextStyle(color: _textoMuted),
          ),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: () =>
                _abrir(AssistenteChatPage(perguntaInicial: _termoBusca.trim())),
            style: FilledButton.styleFrom(backgroundColor: _azul),
            icon: const Icon(Icons.chat_bubble_outline_rounded),
            label: const Text('Perguntar ao assistente'),
          ),
        ],
      ),
    );
  }

  Widget _bannerSuporte() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2EC0FF), _azul],
        ),
      ),
      child: Column(
        children: [
          Image.asset(SuporteVisual.mascote, width: 64, height: 64),
          const SizedBox(height: 10),
          const Text(
            'Ainda precisa de ajuda?',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Fale com o assistente virtual ou com a nossa equipe.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.92),
              fontSize: 14,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              onPressed: () => _abrir(const FaleConoscoPage()),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: _azulEscuro,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
              icon: const Icon(Icons.headset_mic_outlined),
              label: const Text(
                'Contatar Suporte',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
