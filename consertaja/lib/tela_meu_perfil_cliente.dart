import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'meus_pedidos.dart';
import 'tela_home.dart';
import 'tela_mensagens.dart';
import 'seguindo_cliente.dart';
import 'solicitacao_geografica_cliente.dart';
import 'editar_informacoes.dart';
import 'meus_enderecos.dart';
import 'perguntas_frequentes.dart';
import 'termos_de_uso.dart';
import 'politica_de_privacidade.dart';
import 'sobre_conserta_ja.dart';
import 'tela_inicial.dart';
import 'tela_configuracoes_cliente.dart';
import 'utils/bottom_navigation_bar_cliente.dart';
import 'utils/iniciais.dart';
import 'utils/app_navigation_util.dart';
import 'widgets/skeleton_loading.dart';
import 'minhas_notificacoes.dart';
import 'widgets/contador_notificacoes.dart';
import 'services/requisitos_conta.dart';
import 'widgets/avisos_bottom_sheet.dart';
import 'historico_pedidos_cliente.dart';
import 'meus_servicos_avaliados_cliente.dart';
import 'servicos_favoritos_cliente.dart';
import 'tutorial/botao_ajuda.dart';
import 'widgets/imagem_app.dart';
import 'suporte/fale_conosco_page.dart';

class TelaMeuPerfilClientePage extends StatefulWidget {
  final bool isVisitante;

  const TelaMeuPerfilClientePage({super.key, this.isVisitante = false});

  @override
  State<TelaMeuPerfilClientePage> createState() =>
      _TelaMeuPerfilClientePageState();
}

class _TelaMeuPerfilClientePageState extends State<TelaMeuPerfilClientePage> {
  static const Color _blue = Color(0xFF0FB3FF);
  static const Color _blueBorder = Color(0xFF048DF8);
  static const Color _background = Color(0xFFF8F9FA);
  static const Color _divider = Color(0xFFD9D9D9);
  static const Color _iconGray = Color(0xFF878B8D);
  static const Color _textGray = Color(0xFF7B7B7B);

  final SupabaseClient _supabase = Supabase.instance.client;

  bool _isLoading = true;
  String _nomeCompleto = 'Nome não encontrado';
  String? _fotoPerfilUrl;

  final List<String> _avisosAtivos = [];

  @override
  void initState() {
    super.initState();

    if (widget.isVisitante) {
      _isLoading = false;
      _nomeCompleto = 'Nome não encontrado';
      _fotoPerfilUrl = null;
      return;
    }

    _carregarDadosPerfil();
  }

  Future<void> _carregarDadosPerfil() async {
    _atualizarPendencias();
    if (widget.isVisitante) return;

    try {
      final user = _supabase.auth.currentUser;
      if (user == null) {
        if (mounted) {
          setState(() => _isLoading = false);
        }
        return;
      }

      Map<String, dynamic>? data;

      try {
        data = await _supabase
            .from('usuarios')
            .select()
            .eq('auth_id', user.id)
            .maybeSingle();
      } catch (_) {
        data = null;
      }

      data ??= await _supabase
          .from('usuarios')
          .select()
          .eq('auth_id', user.id)
          .maybeSingle();

      // Pessoa física (CPF)? Só ela precisa de data de nascimento.
      var pessoaFisica = false;
      try {
        final idTipo = data?['fk_tipo_pessoa'];
        if (idTipo != null) {
          final ass = await _supabase
              .from('ass_tipo_pessoa')
              .select('fk_pessoa_fisica')
              .eq('id_tipo_pessoa', idTipo)
              .maybeSingle();
          pessoaFisica = ass?['fk_pessoa_fisica'] != null;
        }
      } catch (_) {}

      if (!mounted) return;

      setState(() {
        _avisosAtivos.clear();

        _nomeCompleto =
            (data?['nome'] ??
                    user.userMetadata?['nome'] ??
                    'Nome não encontrado')
                .toString();
        _fotoPerfilUrl = data?['foto_perfil_url']?.toString();

        // Colunas reais de usuarios (antes procurava "cpf", "telefone" e
        // "email", que não existem nessa tabela — o aviso nunca sumia).
        // Data de nascimento só é exigida de pessoa física.
        final bool dadosFaltando =
            _campoVazio(data?['nome']) ||
            data?['fk_email'] == null ||
            data?['fk_telefone'] == null ||
            data?['fk_tipo_pessoa'] == null ||
            (pessoaFisica && _campoVazio(data?['data_nascimento']));

        if (dadosFaltando) _avisosAtivos.add('dados');
        if (user.emailConfirmedAt == null &&
            (user.email ?? '').trim().isNotEmpty) {
          _avisosAtivos.add('email');
        }

        _avisosAtivos.shuffle();
        _isLoading = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _nomeCompleto = 'Nome não encontrado';
          _isLoading = false;
        });
      }
    }
  }

  /// Sem endereço cadastrado → aviso "!" em Meus Endereços.
  bool _semEndereco = false;

  Future<void> _atualizarPendencias() async {
    if (widget.isVisitante) return;
    final tem = await RequisitosConta.clienteTemEndereco();
    if (mounted) setState(() => _semEndereco = !tem);
  }

  bool _campoVazio(dynamic value) {
    if (value == null) return true;
    final text = value.toString().trim();
    return text.isEmpty || text.toLowerCase() == 'null';
  }

  Widget _buildAvatar() {
    final initials = obterIniciais(_nomeCompleto);

    final Widget avatar =
        _fotoPerfilUrl != null && _fotoPerfilUrl!.trim().isNotEmpty
        ? ClipOval(
            child: ImagemApp(
              child: Image.network(
                _fotoPerfilUrl!,
                width: 72,
                height: 72,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => _buildFallbackAvatar(initials),
              ),
            ),
          )
        : _buildFallbackAvatar(initials);

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: 76,
          height: 76,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: Colors.black.withValues(alpha: 0.20),
              width: 2,
            ),
          ),
          child: Center(child: avatar),
        ),

        if (!widget.isVisitante)
          Positioned(
            left: 29,
            bottom: -4,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 9,
                  height: 9,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                ),
                const Icon(Icons.verified, color: _blueBorder, size: 20),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildFallbackAvatar(String initials) {
    return CorOriginal(
      interface: true,
      child: Container(
        width: 72,
        height: 72,
        decoration: const BoxDecoration(color: _blue, shape: BoxShape.circle),
        child: Center(
          child: Text(
            initials,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
            ),
          ),
        ),
      ),
    );
  }

  void _fecharAvisoAtual() {
    if (_avisosAtivos.isEmpty) return;
    setState(() {
      _avisosAtivos.removeAt(0);
    });
  }

  Widget _buildAvisoAtual() {
    if (_avisosAtivos.isEmpty) return const SizedBox.shrink();

    final tipo = _avisosAtivos.first;
    final icone = tipo == 'dados'
        ? Icons.edit_outlined
        : tipo == 'email'
        ? Icons.mark_email_unread_outlined
        : Icons.phone_outlined;

    final TextSpan message = tipo == 'dados'
        ? const TextSpan(
            text: 'Por favor, informe o restante das suas informações. ',
            children: [
              TextSpan(
                text: 'Defina agora',
                style: TextStyle(color: _blue, fontWeight: FontWeight.w500),
              ),
            ],
          )
        : tipo == 'email'
        ? const TextSpan(
            text:
                'Por favor, verifique o seu e-mail para concluir seu cadastro. ',
            children: [
              TextSpan(
                text: 'Verifique agora',
                style: TextStyle(color: _blue, fontWeight: FontWeight.w500),
              ),
            ],
          )
        : const TextSpan(
            text:
                'Por favor, verifique o seu telefone para concluir seu cadastro. ',
            children: [
              TextSpan(
                text: 'Verifique agora',
                style: TextStyle(color: _blue, fontWeight: FontWeight.w500),
              ),
            ],
          );

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(icone, color: _blue, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text.rich(
              message,
              style: const TextStyle(
                color: Color(0xFF2F2F2F),
                fontSize: 13,
                height: 1.25,
              ),
            ),
          ),
          const SizedBox(width: 8),
          InkWell(
            onTap: _fecharAvisoAtual,
            borderRadius: BorderRadius.circular(20),
            child: const Padding(
              padding: EdgeInsets.all(2),
              child: Icon(Icons.close, color: Color(0xFF7E7E7E), size: 18),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChipsTopo() {
    return const SizedBox.shrink();
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      child: Text(
        title,
        style: TextStyle(
          color: Colors.grey.shade500,
          fontSize: 13,
          fontWeight: FontWeight.w400,
        ),
      ),
    );
  }

  /// Abre uma página do perfil (visitante vê o aviso para entrar).
  void _abrirPagina(Widget pagina) {
    if (!SessaoVisitante.permitir(context)) return;
    Navigator.push(context, MaterialPageRoute(builder: (_) => pagina));
  }

  Widget _buildProfileItem({
    required String label,
    String? imageAsset,
    IconData? fallbackIcon,
    bool useRoundedIcon = false,
    bool semIcone = false,
    VoidCallback? onTap,
    Widget? trailing,
    bool pendente = false,
  }) {
    if (semIcone) {
      return InkWell(
        onTap: onTap ?? () {},
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Text(
            label,
            style: const TextStyle(
              color: _textGray,
              fontSize: 16,
              fontWeight: FontWeight.w400,
            ),
          ),
        ),
      );
    }

    Widget leading;

    if (imageAsset != null) {
      leading = Image.asset(
        imageAsset,
        excludeFromSemantics: true, // decorativa: o texto ao lado já descreve
        width: 24,
        height: 24,
        color: _iconGray,
        errorBuilder: (_, _, _) => Icon(
          fallbackIcon ?? Icons.chevron_right,
          color: _iconGray,
          size: useRoundedIcon ? 24 : 26,
        ),
      );
    } else if (fallbackIcon != null) {
      leading = Icon(
        fallbackIcon,
        color: _iconGray,
        size: useRoundedIcon ? 24 : 26,
      );
    } else {
      leading = const SizedBox(width: 24, height: 24);
    }

    return InkWell(
      onTap: onTap ?? () {},
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            SizedBox(width: 28, child: Center(child: leading)),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  color: _textGray,
                  fontSize: 16,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
            if (trailing != null) ...[trailing, const SizedBox(width: 6)],
            if (pendente) ...[const SeloPendente(), const SizedBox(width: 6)],
            const Icon(Icons.chevron_right, color: Color(0xFFB0B0B0), size: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildTopHeader() {
    return Stack(
      children: [
        CorOriginal(
          interface: true,
          child: Container(
            width: double.infinity,
            color: _blue,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                _buildAvatar(),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _nomeCompleto,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          height: 1.05,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      InkWell(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  const EditarInformacoesPage(),
                            ),
                          );
                        },
                        child: const Text(
                          'Editar Informações >',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            height: 1.0,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ),
                      if (!widget.isVisitante) ...[
                        const SizedBox(height: 4),
                        InkWell(
                          onTap: () {},
                          child: Text(
                            'Seguindo',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              height: 1.0,
                              decoration: TextDecoration.underline,
                              decorationColor: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        Positioned(
          top: 4,
          right: 4,
          child: BotaoAjuda(
            cor: Colors.white,
            passos: () => explicacaoDaTela(
              context,
              tela: 'Este é o seu perfil.',
              conteudo: [
                'Aqui ficam os seus dados, pedidos, avaliações, favoritos, endereços e configurações.',
                'Os itens com ! amarelo são o que falta para fazer o seu primeiro pedido.',
              ],
              rodape: 56,
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _sairDaConta() async {
    if (!await confirmarSairDaConta(context)) return;
    await _supabase.auth.signOut();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const TelaInicial()),
      (route) => false,
    );
  }

  Widget _buildBottomNav() {
    return BottomNavigationBarCliente(
      currentIndex: 4,
      // Tocar em Perfil estando no Perfil recarrega os dados.
      onReselecionarAbaAtual: (_) async {
        await _carregarDadosPerfil();
        if (mounted) setState(() {});
      },
      onTap: (index) {
        if (index == 0) {
          AppNavigationUtil.navegarAba(
            context,
            TelaHome(isVisitante: widget.isVisitante),
            isHome: true,
          );
        } else if (index == 1) {
          AppNavigationUtil.navegarAba(
            context,
            SolicitacaoGeograficaClientePage(isVisitante: widget.isVisitante),
            isHome: false,
          );
        } else if (index == 2) {
          AppNavigationUtil.navegarAba(
            context,
            TelaMensagensPage(isVisitante: widget.isVisitante),
            isHome: false,
          );
        } else if (index == 3) {
          AppNavigationUtil.navegarAba(
            context,
            MeusPedidosPage(isVisitante: widget.isVisitante),
            isHome: false,
          );
        }
        // index == 4: already on the profile page, do nothing to avoid blinking
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppBackHandler(
      child: Scaffold(
        backgroundColor: _background,
        body: _isLoading
            ? const SkeletonPage(layout: SkeletonLayout.profile)
            : SafeArea(
                bottom: false,
                child: Column(
                  children: [
                    Expanded(
                      child: ListView(
                        padding: EdgeInsets.zero,
                        children: [
                          _buildTopHeader(),
                          if (!widget.isVisitante && _avisosAtivos.isNotEmpty)
                            _buildAvisoAtual(),
                          if (!widget.isVisitante) _buildChipsTopo(),
                          const SizedBox(height: 10),
                          const Divider(
                            height: 1,
                            thickness: 1,
                            color: _divider,
                          ),
                          // Igual ao perfil do profissional: atalho direto.
                          if (!widget.isVisitante)
                            _buildProfileItem(
                              label: 'Editar Meus Dados',
                              // Conta do Google sem senha: "!" até criar.
                              pendente: !RequisitosConta.contaTemSenha(),
                              fallbackIcon: Icons.edit_outlined,
                              onTap: () async {
                                await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        const EditarInformacoesPage(),
                                  ),
                                );
                                if (mounted) _carregarDadosPerfil();
                                if (mounted) _atualizarPendencias();
                              },
                            ),

                          _buildSectionTitle('Sua Atividade'),
                          _buildProfileItem(
                            label: 'Meus Endereços',
                            pendente: _semEndereco,
                            fallbackIcon: Icons.location_on_outlined,
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => MeusEnderecosPage(
                                    isVisitante: widget.isVisitante,
                                  ),
                                ),
                              ).then((_) => _atualizarPendencias());
                            },
                          ),
                          // Antes era a aba "Seguindo" do bottom nav (agora Radar).
                          _buildProfileItem(
                            label: 'Profissionais Seguidos',
                            fallbackIcon: Icons.star_outline_rounded,
                            useRoundedIcon: true,
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => SeguindoClientePage(
                                    isVisitante: widget.isVisitante,
                                  ),
                                ),
                              );
                            },
                          ),
                          _buildProfileItem(
                            label: 'Histórico de Pedidos',
                            fallbackIcon: Icons.inventory_2_outlined,
                            onTap: () => _abrirPagina(
                              const HistoricoPedidosClientePage(),
                            ),
                          ),
                          _buildProfileItem(
                            label: 'Avaliações de Serviços',
                            fallbackIcon: Icons.star_rounded,
                            useRoundedIcon: true,
                            onTap: () => _abrirPagina(
                              const MeusServicosAvaliadosClientePage(),
                            ),
                          ),
                          _buildProfileItem(
                            label: 'Notificações',
                            fallbackIcon: Icons.notifications_none_rounded,
                            trailing: const ContadorNaoLidas(),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      const MinhasNotificacoesPage(),
                                ),
                              );
                            },
                          ),
                          _buildProfileItem(
                            label: 'Serviços Favoritados',
                            fallbackIcon: Icons.favorite_border_rounded,
                            onTap: () => _abrirPagina(
                              const ServicosFavoritosClientePage(),
                            ),
                          ),

                          const Divider(
                            height: 1,
                            thickness: 1,
                            color: _divider,
                          ),

                          _buildSectionTitle('Suporte'),
                          _buildProfileItem(
                            label: 'Perguntas Frequentes',
                            fallbackIcon: Icons.help_outline_rounded,
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      const PerguntasFrequentesPage(),
                                ),
                              );
                            },
                          ),
                          _buildProfileItem(
                            label: 'Fale Conosco',
                            fallbackIcon: Icons.support_agent_rounded,
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => const FaleConoscoPage(),
                                ),
                              );
                            },
                          ),
                          _buildProfileItem(
                            label: 'Sobre a ConsertaJá',
                            imageAsset:
                                'assets/images/icone/icone_consertaja.png',
                            fallbackIcon: Icons.info_outline_rounded,
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      const SobreConsertaJaPage(),
                                ),
                              );
                            },
                          ),

                          const Divider(
                            height: 1,
                            thickness: 1,
                            color: _divider,
                          ),

                          _buildProfileItem(
                            label: 'Configurações',
                            fallbackIcon: Icons.settings_outlined,
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      const TelaConfiguracoesClientePage(),
                                ),
                              );
                            },
                          ),
                          _buildProfileItem(
                            label: 'Termos de Uso',
                            semIcone: true,
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => const TermosDeUsoPage(),
                                ),
                              );
                            },
                          ),
                          _buildProfileItem(
                            label: 'Política de Privacidade',
                            semIcone: true,
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      const PoliticaDePrivacidadePage(),
                                ),
                              );
                            },
                          ),

                          const Divider(
                            height: 1,
                            thickness: 1,
                            color: _divider,
                          ),

                          InkWell(
                            onTap: _sairDaConta,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 14,
                              ),
                              child: Row(
                                children: [
                                  const SizedBox(
                                    width: 28,
                                    child: Center(
                                      child: Icon(
                                        Icons.logout,
                                        color: Colors.red,
                                        size: 24,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  const Expanded(
                                    child: Text(
                                      'Sair da conta',
                                      style: TextStyle(
                                        color: Colors.red,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w400,
                                      ),
                                    ),
                                  ),
                                  const Icon(
                                    Icons.chevron_right,
                                    color: Colors.red,
                                    size: 20,
                                  ),
                                ],
                              ),
                            ),
                          ),

                          const SizedBox(height: 20),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
        bottomNavigationBar: _buildBottomNav(),
      ),
    );
  }
}
