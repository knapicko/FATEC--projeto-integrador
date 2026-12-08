import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'onboarding_controller.dart';
import 'onboarding_step.dart';
import 'onboarding_theme.dart';
import 'onboarding_widgets.dart';
import '../verificacao_cadastro.dart';
import '../esqueci_senha.dart';
import '../services/biometria_service.dart';
import '../services/google_auth_service.dart';
import '../utils/app_navigation_util.dart';
import '../services/auth_navigation.dart';
import '../tela_inicial.dart' show BotaoGoogleCircular;
import '../widgets/avisos_bottom_sheet.dart';
import '../widgets/caixa_flutuante.dart';
import '../widgets/imagem_app.dart';
import '../utils/movimento.dart';
import '../widgets/seletor_data.dart';
import '../widgets/dica_toque.dart';

class ConversationalOnboardingScreen extends StatefulWidget {
  final bool iniciarLogin;
  final bool iniciarCadastro;
  final void Function(BuildContext context)? onVoltarInicio;

  const ConversationalOnboardingScreen({
    super.key,
    this.iniciarLogin = false,
    this.iniciarCadastro = false,
    this.onVoltarInicio,
  });

  @override
  State<ConversationalOnboardingScreen> createState() =>
      _ConversationalOnboardingScreenState();
}

class _ConversationalOnboardingScreenState
    extends State<ConversationalOnboardingScreen> {
  final OnboardingController _controller = OnboardingController.instance;
  bool _senhaOculta = true;
  bool _confirmarSenhaOculta = true;
  bool _senhaLoginOculta = true;

  /// Conta os toques na tela: cada toque recomeça a espera do dedinho.
  int _toques = 0;

  /// Login por biometria guardado neste celular (Configurações → Segurança).
  bool _temBiometria = false;
  String? _nomeBiometria;

  @override
  void initState() {
    super.initState();
    // Inicializa o fluxo desejado imediatamente para evitar piscar splash na transição
    if (widget.iniciarLogin) {
      _controller.iniciarFluxoLogin();
    } else if (widget.iniciarCadastro) {
      _controller.iniciarFluxoCadastro();
    } else {
      _controller.ensureStarted();
    }
    _verificarBiometria();
    // Atualiza os requisitos de senha AO VIVO enquanto o usuário digita.
    _controller.senha.addListener(_atualizarRequisitosSenha);
  }

  bool _posesCarregadas = false;
  bool _entrandoComGoogle = false;

  /// Login com Google a partir do formulário de login: conta já existente
  /// vai para a home; conta nova segue o cadastro pelo Google aqui mesmo.
  Future<void> _entrarComGoogle() async {
    if (_entrandoComGoogle) return;
    setState(() => _entrandoComGoogle = true);
    try {
      final usuario = await GoogleAuthService.signInWithGoogle();
      if (usuario == null || !mounted) return;
      final perfil = await GoogleAuthService.buscarPerfil(usuario.id);
      if (!mounted) return;
      if (perfil == null) {
        _controller.iniciarFluxoCadastroGoogle(usuario);
      } else {
        await navegarPosAutenticacaoGoogle(context);
      }
    } catch (erro) {
      debugPrint(GoogleAuthService.mensagemErro(erro));
      if (mounted) await mostrarErroGoogle(context, erro);
    } finally {
      if (mounted) setState(() => _entrandoComGoogle = false);
    }
  }

  Future<void> _verificarBiometria() async {
    final conta = await BiometriaService.contaGuardada();
    if (conta == null) return;
    final credenciais = await BiometriaService.credenciais();
    final disponivel = await BiometriaService.disponivel();
    final nome = await BiometriaService.nomeGuardado();
    if (!mounted) return;
    setState(() {
      _temBiometria = credenciais != null && disponivel;
      _nomeBiometria = (nome == null || nome.isEmpty) ? null : nome;
    });
  }

  Future<void> _entrarComBiometria() async {
    final entrou = await _controller.entrarComBiometria(context);
    if (!entrou && mounted) {
      // Cofre vazio ou senha trocada: a biometria precisa ser ativada de novo.
      setState(() => _temBiometria = false);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Decodifica as poses da caixa antes de precisar delas: a troca de pose
    // (ex.: balões -> campo de CPF/CNPJ) não espera a imagem no meio da
    // animação.
    if (_posesCarregadas) return;
    _posesCarregadas = true;
    for (final pose in CaixaPose.values) {
      precacheImage(AssetImage(pose.asset), context).catchError((_) {});
    }
    // Quadros da fala: carregados antes para a boca trocar sem piscar.
    for (final quadro in _QuadrosFala.todos) {
      precacheImage(AssetImage(quadro), context).catchError((_) {});
    }
  }

  @override
  void dispose() {
    _controller.senha.removeListener(_atualizarRequisitosSenha);
    super.dispose();
  }

  void _atualizarRequisitosSenha() {
    if (mounted) setState(() {});
  }

  Future<void> _voltarParaInicioOuEtapaAnterior(BuildContext context) async {
    final deveVoltarInicio =
        widget.onVoltarInicio != null &&
        (_controller.googleAuthId != null ||
            _controller.step == OnboardingStep.loginForm ||
            _controller.step == OnboardingStep.welcome);

    if (deveVoltarInicio) {
      await _voltarParaTelaInicial(context);
      return;
    }

    await _controller.voltar();
  }

  /// Volta para a tela que escolhe entre login e cadastro.
  Future<void> _voltarParaTelaInicial(BuildContext context) async {
    if (widget.onVoltarInicio == null) return;
    if (_controller.googleAuthId != null) {
      try {
        await GoogleAuthService.cancelarCadastroGoogle();
      } catch (e) {
        _controller.mostrarErro(
          'Não foi possível cancelar o cadastro Google: '
          '${GoogleAuthService.mensagemErro(e)}',
        );
        return;
      }
      await _controller.limparRascunho();
    }
    if (context.mounted) widget.onVoltarInicio!(context);
  }

  /// Ao segurar o botão de voltar: etapa anterior ou tela inicial.
  Future<void> _mostrarOpcoesVoltar(BuildContext context) async {
    HapticFeedback.mediumImpact();
    final podeVoltarEtapa =
        _controller.podeVoltar && _controller.googleAuthId == null;
    final podeIrInicio = widget.onVoltarInicio != null;
    final escolha = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        Widget opcao({
          required String valor,
          required IconData icone,
          required String titulo,
          required String subtitulo,
          required bool ativa,
        }) {
          return ListTile(
            enabled: ativa,
            contentPadding: const EdgeInsets.symmetric(horizontal: 22),
            leading: CircleAvatar(
              backgroundColor: OnboardingColors.blue.withValues(
                alpha: ativa ? 0.12 : 0.05,
              ),
              child: Icon(
                icone,
                color: ativa ? OnboardingColors.blue : Colors.black26,
              ),
            ),
            title: Text(
              titulo,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: ativa ? const Color(0xFF1F2937) : Colors.black38,
              ),
            ),
            subtitle: Text(subtitulo),
            onTap: () => Navigator.of(sheetContext).pop(valor),
          );
        }

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.only(top: 10, bottom: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.black12,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: 14),
                opcao(
                  valor: 'etapa',
                  icone: Icons.undo_rounded,
                  titulo: 'Voltar para a etapa anterior',
                  subtitulo: 'Desfaz só o último passo',
                  ativa: podeVoltarEtapa,
                ),
                opcao(
                  valor: 'inicio',
                  icone: Icons.home_rounded,
                  titulo: 'Voltar para o início',
                  subtitulo: 'Tela de escolher entre entrar ou cadastrar',
                  ativa: podeIrInicio,
                ),
              ],
            ),
          ),
        );
      },
    );
    if (!context.mounted || escolha == null) return;
    if (escolha == 'inicio') {
      await _voltarParaTelaInicial(context);
    } else {
      await _controller.voltar();
    }
  }

  Future<void> _selecionarData(
    BuildContext context,
    TextEditingController controller,
  ) async {
    final agora = DateTime.now();
    final selecionada = await escolherData(
      context: context,
      initialDate: DateTime(agora.year - 20, 1, 1),
      firstDate: DateTime(1900),
      lastDate: agora,
      locale: const Locale('pt', 'BR'),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: OnboardingColors.blue,
              onPrimary: Colors.white,
              onSurface: Colors.black87,
            ),
          ),
          child: child!,
        );
      },
    );
    if (selecionada != null) {
      final dia = selecionada.day.toString().padLeft(2, '0');
      final mes = selecionada.month.toString().padLeft(2, '0');
      final ano = selecionada.year.toString();
      controller.text = '$dia/$mes/$ano';
    }
  }

  bool _isBubbleStep(OnboardingStep step) {
    switch (step) {
      case OnboardingStep.welcome:
      case OnboardingStep.askDocument:
      case OnboardingStep.documentResult:
      case OnboardingStep.loginOrOther:
      case OnboardingStep.continueOrLogin:
      case OnboardingStep.perfect:
      case OnboardingStep.chooseAccountPrompt:
      case OnboardingStep.clientPfPrompt:
      case OnboardingStep.contactPrompt:
      case OnboardingStep.passwordPrompt:
      case OnboardingStep.clientPjPrompt:
      case OnboardingStep.clientPjReviewPrompt:
      case OnboardingStep.professionalHandoff:
      case OnboardingStep.googleSuccess:
      case OnboardingStep.googleMissingPrompt:
      case OnboardingStep.profPjReviewPrompt:
      case OnboardingStep.profPjReviewPrompt2:
      case OnboardingStep.profContactPrompt:
      case OnboardingStep.profPasswordPrompt:
      case OnboardingStep.profAreaPrompt1:
      case OnboardingStep.profAreaPrompt2:
      case OnboardingStep.profAreaPrompt3:
      case OnboardingStep.profDocsPrompt1:
      case OnboardingStep.profDocsPrompt2:
        return true;
      default:
        return false;
    }
  }

  double _upperAreaHeight(OnboardingStep step) {
    switch (step) {
      case OnboardingStep.passwordForm:
        return 385;
      case OnboardingStep.profPasswordForm:
        return 340;
      case OnboardingStep.loginForm:
        return 245;
      default:
        return 300;
    }
  }

  double _caixaSizeForStep(OnboardingStep step, BuildContext context) {
    final altura = MediaQuery.sizeOf(context).height;
    final tamanhoPadraoInicial = (altura * 0.22).clamp(160.0, 195.0);

    switch (step) {
      case OnboardingStep.splash:
      case OnboardingStep.loginForm:
        return tamanhoPadraoInicial;
      case OnboardingStep.passwordForm:
        return 145;
      case OnboardingStep.profPasswordForm:
        return 160;
      case OnboardingStep.welcome:
      case OnboardingStep.askDocument:
      case OnboardingStep.documentResult:
      case OnboardingStep.loginOrOther:
      case OnboardingStep.continueOrLogin:
      case OnboardingStep.perfect:
      case OnboardingStep.chooseAccountPrompt:
      case OnboardingStep.clientPfPrompt:
      case OnboardingStep.contactPrompt:
      case OnboardingStep.passwordPrompt:
      case OnboardingStep.clientPjPrompt:
      case OnboardingStep.clientPjReviewPrompt:
      case OnboardingStep.professionalHandoff:
      case OnboardingStep.googleSuccess:
      case OnboardingStep.googleMissingPrompt:
      case OnboardingStep.profPjReviewPrompt:
      case OnboardingStep.profPjReviewPrompt2:
      case OnboardingStep.profContactPrompt:
      case OnboardingStep.profPasswordPrompt:
      case OnboardingStep.profAreaPrompt1:
      case OnboardingStep.profAreaPrompt2:
      case OnboardingStep.profAreaPrompt3:
      case OnboardingStep.profDocsPrompt1:
      case OnboardingStep.profDocsPrompt2:
        return 220;
      case OnboardingStep.documentInput:
      case OnboardingStep.chooseAccount:
      case OnboardingStep.clientPfForm:
      case OnboardingStep.contactForm:
      case OnboardingStep.clientPjForm:
      case OnboardingStep.profDataForm:
      case OnboardingStep.profPjForm:
      case OnboardingStep.profContactForm:
      case OnboardingStep.profAreaForm:
      case OnboardingStep.profDocsForm:
        return 195;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppBackHandler(
      isAuth: true,
      onCustomBack: () => _voltarParaInicioOuEtapaAnterior(context),
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final step = _controller.step;
          final mostraProgresso = stepMostraProgresso(step);
          final podeAvancarPorToque = stepPermiteToqueAvancar(step);
          final isSplash = step == OnboardingStep.splash;
          final isBubble = _isBubbleStep(step);

          return Scaffold(
            backgroundColor: OnboardingColors.blue,
            resizeToAvoidBottomInset: false,
            body: SafeArea(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: () {
                  FocusScope.of(context).unfocus();
                  setState(() => _toques++);
                  if (podeAvancarPorToque) {
                    _controller.avancarPorToque(context);
                  }
                },
                child: Stack(
                  children: [
                    Column(
                      children: [
                        // Top bar com transição suave de tamanho e fade (Morphing)
                        AnimatedSize(
                          duration: duracao(const Duration(milliseconds: 500)),
                          curve: Curves.easeInOutCubic,
                          child: _buildTopBar(mostraProgresso),
                        ),

                        // Título opcional de seção ("Email e telefone", "Dados da empresa") com Morphing
                        AnimatedSize(
                          duration: duracao(const Duration(milliseconds: 500)),
                          curve: Curves.easeInOutCubic,
                          child: _buildHeaderTitle(step),
                        ),

                        // Balões usam uma área de altura estável para que o histórico
                        // possa subir sem deslocar a caixa de ferramentas.
                        Expanded(
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24,
                              ),
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 360,
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    // Altura animada: ao trocar de etapa
                                    // (ex.: balões -> formulário de senha) a
                                    // caixa desliza até o novo lugar em vez
                                    // de pular.
                                    TweenAnimationBuilder<double>(
                                      tween: Tween<double>(
                                        end: _upperAreaHeight(step),
                                      ),
                                      duration: duracao(const Duration(
                                        milliseconds: 520,
                                      )),
                                      curve: Curves.easeInOutCubic,
                                      builder: (context, altura, child) =>
                                          SizedBox(height: altura, child: child),
                                      child: Align(
                                        alignment: Alignment.bottomCenter,
                                        child: AnimatedSize(
                                          duration: duracao(const Duration(
                                            milliseconds: 520,
                                          )),
                                          curve: Curves.easeInOutCubic,
                                          alignment: Alignment.bottomCenter,
                                          // Sem recorte: enquanto o balão
                                          // cresce (digitação) o topo dele e
                                          // o do anterior ficavam cortados.
                                          clipBehavior: Clip.none,
                                          child: AnimatedSwitcher(
                                            duration: duracao(const Duration(
                                              milliseconds: 600,
                                            )),
                                            reverseDuration: duracao(const Duration(
                                              milliseconds: 300,
                                            )),
                                            layoutBuilder:
                                                (
                                                  currentChild,
                                                  previousChildren,
                                                ) {
                                                  return Stack(
                                                    alignment:
                                                        Alignment.bottomCenter,
                                                    clipBehavior: Clip.none,
                                                    children: [
                                                      ...previousChildren,
                                                      ?currentChild,
                                                    ],
                                                  );
                                                },
                                            transitionBuilder:
                                                (child, animation) =>
                                                    ConversationContentTransition(
                                                      animation: animation,
                                                      child: child,
                                                    ),
                                            child: isSplash
                                                ? const SizedBox.shrink()
                                                : isBubble
                                                ? KeyedSubtree(
                                                    // Chave estável: a conversa
                                                    // anima fala a fala por
                                                    // dentro (ConversationBubbles).
                                                    key: const ValueKey(
                                                      'conversa',
                                                    ),
                                                    child: _buildUpperContent(
                                                      step,
                                                    ),
                                                  )
                                                : LayoutBuilder(
                                                    key: ValueKey(
                                                      'form-${step.name}-${_controller.erroFala}',
                                                    ),
                                                    builder: (context, constraints) {
                                                      return ConstrainedBox(
                                                        constraints:
                                                            BoxConstraints(
                                                              maxWidth:
                                                                  constraints
                                                                      .maxWidth,
                                                              maxHeight:
                                                                  _upperAreaHeight(
                                                                    step,
                                                                  ),
                                                            ),
                                                        // Rola em vez de
                                                        // encolher: antes o
                                                        // FittedBox reduzia
                                                        // todos os inputs
                                                        // quando surgia uma
                                                        // mensagem de erro.
                                                        child: SingleChildScrollView(
                                                          reverse: true,
                                                          child: SizedBox(
                                                            width: constraints
                                                                .maxWidth,
                                                            child:
                                                                _buildUpperContent(
                                                                  step,
                                                                ),
                                                          ),
                                                        ),
                                                      );
                                                    },
                                                  ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Hero(
                                      tag: 'caixa-transicao-inicial',
                                      flightShuttleBuilder: caixaHeroShuttle,
                                      child: _CaixaFalante(
                                        poseParada: isBubble
                                            ? CaixaAssets.normal
                                            : _controller.pose.asset,
                                        size: _caixaSizeForStep(step, context),
                                      ),
                                    ),
                                    // Logo da abertura: entra/sai
                                    // animando a altura, para a caixa não
                                    // pular quando ele some.
                                    AnimatedSize(
                                      duration: duracao(const Duration(
                                        milliseconds: 520,
                                      )),
                                      curve: Curves.easeInOutCubic,
                                      child: isSplash
                                          ? Column(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                const SizedBox(height: 22),
                                                _buildSplashLogo(),
                                              ],
                                            )
                                          : const SizedBox(width: 1),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),

                        // Rodapé com botões contextuais: morpha de altura ao aparecer/sumir
                        AnimatedSize(
                          duration: duracao(const Duration(milliseconds: 500)),
                          curve: Curves.easeInOutCubic,
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 360),
                              child: _buildFooterActions(step),
                            ),
                          ),
                        ),
                      ],
                    ),

                    // Sem tocar por um tempo numa etapa que avança com
                    // toque: o dedinho aperta no centro, embaixo da tela.
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 28,
                      child: Center(
                        child: DicaToque(
                          ativo: podeAvancarPorToque && !isSplash,
                          gatilho: '${step.name}-$_toques',
                        ),
                      ),
                    ),

                    // Indicador de carregamento
                    if (_controller.carregando)
                      Container(
                        color: Colors.black26,
                        child: const Center(
                          child: CircularProgressIndicator(color: Colors.white),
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

  Widget _buildTopBar(bool mostraProgresso) {
    if (!mostraProgresso && widget.onVoltarInicio == null) {
      return const SizedBox(height: 18);
    }

    final progresso = progressoDoPasso(_controller.step);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          // Toque: volta uma etapa. Segurar: escolhe entre etapa anterior e
          // tela inicial.
          InkResponse(
            onTap: () => _voltarParaInicioOuEtapaAnterior(context),
            onLongPress: () => _mostrarOpcoesVoltar(context),
            radius: 24,
            child: const Padding(
              padding: EdgeInsets.all(10),
              child: Icon(
                Icons.arrow_back_rounded,
                color: Colors.white,
                size: 28,
              ),
            ),
          ),
          if (mostraProgresso) ...[
            const SizedBox(width: 8),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Stack(
                  children: [
                    Container(
                      height: 6,
                      color: Colors.white.withValues(alpha: 0.35),
                    ),
                    AnimatedFractionallySizedBox(
                      duration: const Duration(milliseconds: 520),
                      curve: Curves.easeInOutCubic,
                      widthFactor: progresso.clamp(0.05, 1.0),
                      alignment: Alignment.centerLeft,
                      child: Container(
                        height: 6,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 16),
          ],
        ],
      ),
    );
  }

  Widget _buildHeaderTitle(OnboardingStep step) {
    String? title;
    if (step == OnboardingStep.contactForm) {
      title = 'Email e telefone';
    } else if (step == OnboardingStep.clientPjForm ||
        step == OnboardingStep.profPjForm) {
      title = 'Dados da empresa';
    } else if (step == OnboardingStep.profContactForm) {
      title = 'Email e telefone';
    }

    if (title == null) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 8),
      child: Text(
        title,
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 26,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildSplashLogo() {
    return const Text.rich(
      TextSpan(
        style: TextStyle(
          color: Colors.white,
          fontSize: 34,
          fontWeight: FontWeight.w400,
          letterSpacing: 0.5,
        ),
        children: [
          TextSpan(text: 'Conserta'),
          TextSpan(
            text: 'Já',
            style: TextStyle(fontWeight: FontWeight.w900),
          ),
        ],
      ),
    );
  }

  /// Constrói o conteúdo superior acima da caixa de ferramentas
  Widget _buildUpperContent(OnboardingStep step) {
    if (_isBubbleStep(step)) {
      return _buildBubbleContent(step);
    }
    return _buildFormContent(step);
  }

  /// Conteúdo dos passos com balão de fala (com proximidade da caixa)
  Widget _buildBubbleContent(OnboardingStep step) {
    final temSeta =
        step != OnboardingStep.loginOrOther &&
        step != OnboardingStep.continueOrLogin;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Balão atual + anterior (cinza). O atual sobe e vira o anterior;
        // o 2º anterior só some quando entra uma fala nova.
        ConversationBubbles(
          atual: _controller.falaAtual,
          historico: _controller.historicoFala,
          // Todas as falas são "digitadas" (antes só a primeira).
          digitar: true,
          comSeta: temSeta,
        ),

        // Botões que ficam logo abaixo do balão (Passo 7 e Passo 10)
        AnimatedSize(
          duration: duracao(const Duration(milliseconds: 420)),
          curve: Curves.easeInOutCubic,
          alignment: Alignment.topCenter,
          child: AnimatedSwitcher(
            duration: duracao(const Duration(milliseconds: 320)),
            switchInCurve: const Interval(0.4, 1, curve: Curves.easeOut),
            switchOutCurve: Curves.easeIn,
            child: KeyedSubtree(
              key: ValueKey('botoes-${step.name}'),
              child: _buildBotoesDaConversa(step),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBotoesDaConversa(OnboardingStep step) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (step == OnboardingStep.loginOrOther) ...[
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: PillButton(
                  label: 'Entrar',
                  background: Colors.white,
                  foreground: OnboardingColors.blue,
                  onTap: _controller.escolherEntrar,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: PillButton(
                  label: 'Outro',
                  outlined: true,
                  onTap: _controller.escolherOutroDocumento,
                ),
              ),
            ],
          ),
        ],

        if (step == OnboardingStep.continueOrLogin) ...[
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: PillButton(
                  label: 'Continuar',
                  background: Colors.white,
                  foreground: OnboardingColors.blue,
                  onTap: _controller.continuarCadastro,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: PillButton(
                  label: 'Login',
                  outlined: true,
                  onTap: _controller.irParaLogin,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  /// Conteúdo dos passos com formulários ou cards
  Widget _buildFormContent(OnboardingStep step) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Balão de erro se houver
        if (_controller.erroFala != null) ...[
          BubbleTransitionSwitcher(
            key: ValueKey('err-${_controller.erroFala}'),
            child: SpeechBubble(
              text: _controller.erroFala!,
              historico: false,
              comSeta: true,
            ),
          ),
          const SizedBox(height: 12),
        ],

        _buildFormFields(step),
      ],
    );
  }

  Future<void> _selecionarOficio() async {
    if (_controller.oficios.isEmpty) {
      await _controller.carregarOficios();
    }
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      builder: (context) {
        return SafeArea(
          child: SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.65,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              children: [
                const Text(
                  'Área de atuação',
                  style: TextStyle(
                    color: OnboardingColors.blue,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                for (final oficio in _controller.oficios)
                  ListTile(
                    title: Text(oficio['funcao']?.toString() ?? ''),
                    trailing:
                        _controller.oficiosSelecionados.any(
                          (item) => item['id_oficio'] == oficio['id_oficio'],
                        )
                        ? const Icon(
                            Icons.check_circle,
                            color: OnboardingColors.blue,
                          )
                        : null,
                    onTap: () {
                      _controller.toggleOficio(oficio);
                      Navigator.pop(context);
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildProfessionalDocumentForm() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildProfessionalDocumentButton(
          label: 'Cadastro facial',
          completed: _controller.cadastroFacialConcluido,
          onTap: () async {
            if (_controller.cadastroFacialConcluido) return;
            final resultado = await Navigator.push<String>(
              context,
              MaterialPageRoute(
                builder: (_) => const CadastroFacialInstrucoesPage(),
              ),
            );
            if (resultado != null && mounted) {
              _controller.setCadastroFacial(resultado);
            }
          },
        ),
        _buildProfessionalDocumentButton(
          label: 'Documento de identidade',
          completed: _controller.documentoIdentidadeConcluido,
          onTap: () async {
            final resultado = await Navigator.push<Map<String, dynamic>>(
              context,
              MaterialPageRoute(
                builder: (_) => ValidacaoDocsPage(
                  cpf: _controller.isCpf ? _controller.documento.text : null,
                  cnpj: _controller.isCnpj ? _controller.documento.text : null,
                  dataNascimento: _controller.dataNascimento.text,
                  isPessoaJuridica: _controller.isCnpj,
                ),
              ),
            );
            if (resultado != null && resultado['validado'] == true && mounted) {
              _controller.setDocumentoIdentidade(
                List<Map<String, dynamic>>.from(resultado['docsData'] ?? []),
              );
            }
          },
        ),
        TermsAndPrivacyCheckboxes(
          aceitouTermos: _controller.aceitouTermos,
          aceitouPrivacidade: _controller.aceitouPrivacidade,
          onToggleTermos: _controller.toggleTermos,
          onTogglePrivacidade: _controller.togglePrivacidade,
        ),
      ],
    );
  }

  Widget _buildProfessionalDocumentButton({
    required String label,
    required bool completed,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SizedBox(
        width: double.infinity,
        height: 58,
        child: OutlinedButton.icon(
          onPressed: onTap,
          icon: Icon(
            completed ? Icons.check_circle : Icons.arrow_forward_rounded,
            color: completed ? OnboardingColors.blue : Colors.white,
          ),
          label: Text(
            label,
            style: TextStyle(
              color: completed ? OnboardingColors.blue : Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 16,
            ),
          ),
          style: OutlinedButton.styleFrom(
            backgroundColor: completed ? Colors.white : Colors.transparent,
            side: const BorderSide(color: Colors.white, width: 2),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFormFields(OnboardingStep step) {
    switch (step) {
      // 4° Imagem: Input de CPF/CNPJ com máscara dinâmica
      case OnboardingStep.documentInput:
        return DocumentInputField(
          controller: _controller.documento,
          errorText: _controller.erroCampo,
          onSubmitted: _controller.continuarDocumento,
        );

      // 8° Imagem: Formulário de login
      case OnboardingStep.loginForm:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: _controller.identificadorLogin,
              builder: (context, val, _) {
                return OnboardingWhiteField(
                  label: identificarTipoLogin(val.text),
                  controller: _controller.identificadorLogin,
                  filledValue: true,
                  keyboardType: TextInputType.emailAddress,
                  inputFormatters: [LoginIdentifierInputFormatter()],
                );
              },
            ),
            OnboardingWhiteField(
              label: 'Senha',
              controller: _controller.senhaLogin,
              obscure: _senhaLoginOculta,
              suffixIcon: _senhaLoginOculta
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
              onSuffix: () {
                setState(() => _senhaLoginOculta = !_senhaLoginOculta);
              },
            ),
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.only(top: 2, bottom: 8),
                child: GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const EsqueciSenhaPage(),
                      ),
                    );
                  },
                  child: const Text(
                    'Esqueci minha senha',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      decoration: TextDecoration.underline,
                      decorationColor: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
            if (_temBiometria)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _controller.carregando
                        ? null
                        : _entrarComBiometria,
                    icon: const Icon(Icons.fingerprint_rounded, size: 24),
                    label: Text(
                      _nomeBiometria == null
                          ? 'Entrar com biometria'
                          : 'Entrar como $_nomeBiometria',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white, width: 1.6),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                    ),
                  ),
                ),
              ),
            if (_controller.erroCampo != null)
              Padding(
                padding: const EdgeInsets.only(top: 4, bottom: 8),
                child: Text(
                  _controller.erroCampo!,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
          ],
        );

      // 13° Imagem: Cards Cliente / Profissional
      case OnboardingStep.chooseAccount:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AccountTypeCard(
              selected: _controller.tipoConta == TipoContaOnboarding.cliente,
              profissional: false,
              title: 'Conta de cliente',
              subtitle:
                  'Procuro profissionais para resolverem meus problemas domésticos',
              onTap: () =>
                  _controller.selecionarTipoConta(TipoContaOnboarding.cliente),
            ),
            AccountTypeCard(
              selected:
                  _controller.tipoConta == TipoContaOnboarding.profissional,
              profissional: true,
              title: 'Conta de Profissional',
              subtitle:
                  'Ofereço meus serviços e quero receber pedidos de cliente',
              onTap: () => _controller.selecionarTipoConta(
                TipoContaOnboarding.profissional,
              ),
            ),
          ],
        );

      // 15° Imagem: Nome completo + Data de nascimento
      case OnboardingStep.clientPfForm:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            OnboardingWhiteField(
              label: 'Nome completo',
              controller: _controller.nome,
              requiredMark: true,
              errorText: _controller.nome.text.isEmpty
                  ? _controller.erroCampo
                  : null,
            ),
            OnboardingWhiteField(
              label: 'Data de Nascimento',
              controller: _controller.dataNascimento,
              requiredMark: true,
              readOnly: true,
              suffixIcon: Icons.calendar_today_rounded,
              onTap: () => _selecionarData(context, _controller.dataNascimento),
              errorText: _controller.dataNascimento.text.isEmpty
                  ? _controller.erroCampo
                  : null,
            ),
          ],
        );

      // 17° Imagem: Email e Telefone
      case OnboardingStep.contactForm:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Text(
                'Preencha pelo menos o e-mail e/ou telefone.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            OnboardingWhiteField(
              label: 'E-mail',
              controller: _controller.email,
              keyboardType: TextInputType.emailAddress,
              errorText: _controller.erroEmail,
            ),
            OnboardingPhoneField(
              controller: _controller.telefone,
              ddi: _controller.ddi,
              onDdiChanged: _controller.setDdi,
              errorText: _controller.erroTelefone,
            ),
          ],
        );

      // 19° Imagem: Senha + Requisitos + Confirme a senha + Termos
      case OnboardingStep.passwordForm:
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            OnboardingWhiteField(
              label: 'Senha',
              controller: _controller.senha,
              requiredMark: true,
              obscure: _senhaOculta,
              suffixIcon: _senhaOculta
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
              onSuffix: () => setState(() => _senhaOculta = !_senhaOculta),
            ),
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 8),
              child: Column(
                children: [
                  PasswordRequirementItem(
                    text: 'No mínimo 12 caracteres',
                    valid: _controller.senhaTemOito,
                  ),
                  PasswordRequirementItem(
                    text: 'Pelo menos 1 letra maiúscula',
                    valid: _controller.senhaMaiuscula,
                  ),
                  PasswordRequirementItem(
                    text: 'Pelo menos 1 letra minúscula',
                    valid: _controller.senhaMinuscula,
                  ),
                  PasswordRequirementItem(
                    text: 'Pelo menos 1 número',
                    valid: _controller.senhaNumero,
                  ),
                  PasswordRequirementItem(
                    text: 'Pelo menos 1 caractere especial',
                    valid: _controller.senhaSimbolo,
                  ),
                ],
              ),
            ),
            OnboardingWhiteField(
              label: 'Confirme a senha',
              controller: _controller.confirmarSenha,
              requiredMark: true,
              obscure: _confirmarSenhaOculta,
              suffixIcon: _confirmarSenhaOculta
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
              onSuffix: () => setState(
                () => _confirmarSenhaOculta = !_confirmarSenhaOculta,
              ),
            ),
            TermsAndPrivacyCheckboxes(
              aceitouTermos: _controller.aceitouTermos,
              aceitouPrivacidade: _controller.aceitouPrivacidade,
              onToggleTermos: _controller.toggleTermos,
              onTogglePrivacidade: _controller.togglePrivacidade,
            ),
            if (_controller.erroCampo != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  _controller.erroCampo!,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
          ],
        );

      // 22° Imagem: Dados da empresa
      case OnboardingStep.clientPjForm:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            OnboardingWhiteField(
              label: 'CNPJ',
              controller: _controller.cnpj,
              requiredMark: true,
              suffixIcon: Icons.edit_outlined,
            ),
            OnboardingWhiteField(
              label: 'Nome fantasia',
              controller: _controller.nomeFantasia,
              requiredMark: true,
              suffixIcon: Icons.edit_outlined,
            ),
            OnboardingWhiteField(
              label: 'Razão Social',
              controller: _controller.razaoSocial,
              requiredMark: true,
              suffixIcon: Icons.edit_outlined,
            ),
            OnboardingWhiteField(
              label: 'Data de Fundação',
              controller: _controller.dataFundacao,
              requiredMark: true,
              readOnly: true,
              suffixIcon: Icons.calendar_today_rounded,
              onTap: () => _selecionarData(context, _controller.dataFundacao),
            ),
            if (_controller.erroCampo != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  _controller.erroCampo!,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
          ],
        );

      case OnboardingStep.profDataForm:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            OnboardingWhiteField(
              label: 'Nome completo',
              controller: _controller.nome,
              requiredMark: true,
              errorText: _controller.erroCampo,
            ),
            OnboardingWhiteField(
              label: 'Data de Nascimento',
              controller: _controller.dataNascimento,
              requiredMark: true,
              readOnly: true,
              suffixIcon: Icons.calendar_today_rounded,
              onTap: () => _selecionarData(context, _controller.dataNascimento),
              errorText: _controller.erroCampo,
            ),
          ],
        );

      case OnboardingStep.profPjForm:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            OnboardingWhiteField(
              label: 'CNPJ',
              controller: _controller.cnpj,
              requiredMark: true,
            ),
            OnboardingWhiteField(
              label: 'Nome fantasia',
              controller: _controller.nomeFantasia,
              requiredMark: true,
            ),
            OnboardingWhiteField(
              label: 'Razão Social',
              controller: _controller.razaoSocial,
              requiredMark: true,
            ),
            OnboardingWhiteField(
              label: 'Data de Fundação',
              controller: _controller.dataFundacao,
              requiredMark: true,
              readOnly: true,
              suffixIcon: Icons.calendar_today_rounded,
              onTap: () => _selecionarData(context, _controller.dataFundacao),
              errorText: _controller.erroCampo,
            ),
          ],
        );

      case OnboardingStep.profContactForm:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Text(
                'Preencha somente o e-mail ou o telefone.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            OnboardingWhiteField(
              label: 'E-mail',
              controller: _controller.email,
              keyboardType: TextInputType.emailAddress,
              errorText: _controller.erroEmail,
            ),
            OnboardingPhoneField(
              controller: _controller.telefone,
              ddi: _controller.ddi,
              onDdiChanged: _controller.setDdi,
              errorText: _controller.erroTelefone,
            ),
          ],
        );

      case OnboardingStep.profPasswordForm:
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            OnboardingWhiteField(
              label: 'Senha',
              controller: _controller.senha,
              requiredMark: true,
              obscure: _senhaOculta,
              suffixIcon: _senhaOculta
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
              onSuffix: () => setState(() => _senhaOculta = !_senhaOculta),
            ),
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 8),
              child: Column(
                children: [
                  PasswordRequirementItem(
                    text: 'No mínimo 12 caracteres',
                    valid: _controller.senhaTemOito,
                  ),
                  PasswordRequirementItem(
                    text: 'Pelo menos 1 letra maiúscula',
                    valid: _controller.senhaMaiuscula,
                  ),
                  PasswordRequirementItem(
                    text: 'Pelo menos 1 letra minúscula',
                    valid: _controller.senhaMinuscula,
                  ),
                  PasswordRequirementItem(
                    text: 'Pelo menos 1 número',
                    valid: _controller.senhaNumero,
                  ),
                  PasswordRequirementItem(
                    text: 'Pelo menos 1 caractere especial',
                    valid: _controller.senhaSimbolo,
                  ),
                ],
              ),
            ),
            OnboardingWhiteField(
              label: 'Confirme a senha',
              controller: _controller.confirmarSenha,
              requiredMark: true,
              obscure: _confirmarSenhaOculta,
              suffixIcon: _confirmarSenhaOculta
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
              onSuffix: () => setState(
                () => _confirmarSenhaOculta = !_confirmarSenhaOculta,
              ),
              errorText: _controller.erroCampo,
            ),
          ],
        );

      case OnboardingStep.profAreaForm:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var index = 0; index < 3; index++)
              AreaSlotCard(
                label: index == 0
                    ? 'Área de atuação'
                    : 'Área de atuação ${index + 1}',
                value: index < _controller.oficiosSelecionados.length
                    ? _controller.oficiosSelecionados[index]['funcao']
                          ?.toString()
                    : null,
                requiredMark: index == 0,
                onTap: _selecionarOficio,
              ),
            if (_controller.erroCampo != null)
              Text(
                _controller.erroCampo!,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
          ],
        );

      case OnboardingStep.profDocsForm:
        return _buildProfessionalDocumentForm();

      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildFooterActions(OnboardingStep step) {
    switch (step) {
      case OnboardingStep.googleSuccess:
      case OnboardingStep.googleMissingPrompt:
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
          child: PillButton(
            label: step == OnboardingStep.googleSuccess
                ? 'Continuar'
                : 'Completar cadastro',
            outlined: true,
            loading: _controller.carregando,
            onTap: () => _controller.avancarPorToque(context),
          ),
        );

      // 4° Imagem: Continuar
      case OnboardingStep.documentInput:
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
          child: PillButton(
            label: 'Continuar',
            outlined: true,
            loading: _controller.carregando,
            onTap: _controller.continuarDocumento,
          ),
        );

      // 8° Imagem: Entrar
      case OnboardingStep.loginForm:
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              PillButton(
                label: 'Entrar',
                background: Colors.white,
                foreground: OnboardingColors.blue,
                loading: _controller.carregando,
                onTap: () => _controller.entrar(context),
              ),
              const SizedBox(height: 14),
              // Mesmo botão redondo da tela inicial.
              BotaoGoogleCircular(
                carregando: _entrandoComGoogle,
                onPressed: _entrarComGoogle,
              ),
            ],
          ),
        );

      // 14° Imagem: Continuar com Google
      case OnboardingStep.clientPfPrompt:
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
          child: GoogleButton(
            loading: _controller.carregando,
            onTap: () => _controller.loginComGoogle(context),
          ),
        );

      // 15° Imagem: Continuar e Continuar com Google
      case OnboardingStep.clientPfForm:
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              PillButton(
                label: 'Continuar',
                outlined: true,
                loading: _controller.carregando,
                onTap: _controller.continuarDadosPf,
              ),
              const SizedBox(height: 10),
              GoogleButton(
                loading: _controller.carregando,
                onTap: () => _controller.loginComGoogle(context),
              ),
            ],
          ),
        );

      // 17° Imagem: Continuar e Continuar com Google
      case OnboardingStep.contactForm:
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              PillButton(
                label: 'Continuar',
                outlined: true,
                loading: _controller.carregando,
                onTap: _controller.continuarContato,
              ),
              const SizedBox(height: 10),
              GoogleButton(
                loading: _controller.carregando,
                onTap: () => _controller.loginComGoogle(context),
              ),
            ],
          ),
        );

      // 19° Imagem: Finalizar Cadastro
      case OnboardingStep.passwordForm:
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
          child: PillButton(
            label: 'Finalizar Cadastro',
            outlined: true,
            loading: _controller.carregando,
            onTap: () => _controller.finalizarCadastro(context),
          ),
        );

      // 20° e 21° Imagem: Continuar com Google
      case OnboardingStep.clientPjPrompt:
      case OnboardingStep.clientPjReviewPrompt:
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
          child: GoogleButton(
            loading: _controller.carregando,
            onTap: () => _controller.loginComGoogle(context),
          ),
        );

      // 22° Imagem: Continuar e Continuar com Google
      case OnboardingStep.clientPjForm:
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              PillButton(
                label: 'Continuar',
                outlined: true,
                loading: _controller.carregando,
                onTap: _controller.continuarDadosPj,
              ),
              const SizedBox(height: 10),
              GoogleButton(
                loading: _controller.carregando,
                onTap: () => _controller.loginComGoogle(context),
              ),
            ],
          ),
        );

      // Transição para cadastro de profissional
      case OnboardingStep.professionalHandoff:
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
          child: GoogleButton(
            loading: _controller.carregando,
            onTap: () => _controller.loginComGoogle(context),
          ),
        );

      case OnboardingStep.profPjReviewPrompt:
      case OnboardingStep.profPjReviewPrompt2:
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
          child: GoogleButton(
            loading: _controller.carregando,
            onTap: () => _controller.loginComGoogle(context),
          ),
        );

      case OnboardingStep.profDataForm:
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
          child: PillButton(
            label: 'Continuar',
            outlined: true,
            loading: _controller.carregando,
            onTap: _controller.continuarDadosProf,
          ),
        );

      case OnboardingStep.profPjForm:
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
          child: PillButton(
            label: 'Continuar',
            outlined: true,
            loading: _controller.carregando,
            onTap: _controller.continuarDadosPjProf,
          ),
        );

      case OnboardingStep.profContactForm:
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
          child: PillButton(
            label: 'Continuar',
            outlined: true,
            loading: _controller.carregando,
            onTap: _controller.continuarContatoProf,
          ),
        );

      case OnboardingStep.profPasswordForm:
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
          child: PillButton(
            label: 'Continuar',
            outlined: true,
            loading: _controller.carregando,
            onTap: _controller.continuarSenhaProf,
          ),
        );

      case OnboardingStep.profAreaForm:
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
          child: PillButton(
            label: 'Continuar',
            outlined: true,
            loading: _controller.carregando,
            onTap: _controller.oficiosSelecionados.isEmpty
                ? null
                : _controller.continuarAreasProf,
          ),
        );

      case OnboardingStep.profDocsForm:
        final podeFinalizar =
            _controller.cadastroFacialConcluido &&
            _controller.documentoIdentidadeConcluido &&
            _controller.aceitouTermos &&
            _controller.aceitouPrivacidade;
        final requisitosPendentes = [
          if (!_controller.aceitouTermos) 'Leia os Termos de Uso',
          if (!_controller.aceitouPrivacidade) 'Leia a Política de Privacidade',
          if (!_controller.cadastroFacialConcluido)
            'Valide o seu cadastro facial',
          if (!_controller.documentoIdentidadeConcluido)
            'Valide o seu documento de identidade',
        ];
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Enquanto faltar algo, mostra o que falta e o botão fica
              // cinza/bloqueado (só libera com termos, facial e documento).
              if (!podeFinalizar) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.info_outline,
                      color: Colors.white,
                      size: 16,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        '${requisitosPendentes.join(' e ')}.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
              ],
              PillButton(
                label: 'Finalizar Cadastro',
                outlined: true,
                bloqueado: !podeFinalizar,
                loading: _controller.carregando,
                onTap: () => _controller.finalizarCadastroProfissional(context),
              ),
            ],
          ),
        );

      default:
        return const SizedBox(height: 10);
    }
  }
}

/// Quadros da caixa falando (gerados por tool/gerar_caixa_fala.dart).
class _QuadrosFala {
  _QuadrosFala._();

  static const _pasta = 'assets/images/caixa/fala';
  static const bocas = ['fechada', 'meia', 'aberta', 'o'];

  static String quadro({required bool olhosFechados, required String boca}) =>
      '$_pasta/olhos_${olhosFechados ? 'fechados' : 'abertos'}_boca_$boca.png';

  static List<String> get todos => [
    for (final f in [false, true])
      for (final b in bocas) quadro(olhosFechados: f, boca: b),
  ];
}

/// Caixa de ferramentas que "fala": enquanto um balão está sendo digitado,
/// troca a boca entre 4 formatos (fechada, meio aberta, aberta e "o") sem
/// repetir em seguida, pisca/fecha os olhos de vez em quando (aleatório) e
/// balança de leve (tremor suave). Ao terminar, volta para [poseParada]
/// — sempre de olhos abertos.
class _CaixaFalante extends StatefulWidget {
  const _CaixaFalante({required this.poseParada, required this.size});

  final String poseParada;
  final double size;

  @override
  State<_CaixaFalante> createState() => _CaixaFalanteState();
}

class _CaixaFalanteState extends State<_CaixaFalante>
    with TickerProviderStateMixin {
  final _sorteio = math.Random();
  Timer? _timer;
  String _boca = 'meia';
  bool _olhosFechados = false;
  int _quadrosOlhos = 0; // quadros que faltam até trocar o estado do olho

  /// Balanço contínuo enquanto fala.
  late final AnimationController _tremor = AnimationController(
    vsync: this,
    duration: duracao(const Duration(milliseconds: 680)),
  );

  /// Entra/sai suave do balanço (0 = parado, 1 = falando).
  late final AnimationController _intensidade = AnimationController(
    vsync: this,
    duration: duracao(const Duration(milliseconds: 260)),
  );

  bool get _falando => _timer != null;

  /// Parada (sem falar), pisca de vez em quando.
  Timer? _piscada;
  bool _piscando = false;

  @override
  void initState() {
    super.initState();
    kBaloesDigitando.addListener(_atualizar);
    _atualizar();
    _agendarPiscada();
  }

  void _agendarPiscada() {
    _piscada?.cancel();
    _piscada = Timer(
      Duration(milliseconds: 1800 + _sorteio.nextInt(2800)),
      _piscar,
    );
  }

  Future<void> _piscar() async {
    if (!mounted) return;
    // Só na pose parada normal (o quadro de olhos fechados é o dela).
    if (!_falando && widget.poseParada == CaixaAssets.normal) {
      final duas = _sorteio.nextDouble() < 0.25;
      for (var i = 0; i < (duas ? 2 : 1); i++) {
        if (!mounted || _falando) break;
        setState(() => _piscando = true);
        await Future<void>.delayed(const Duration(milliseconds: 130));
        if (!mounted) return;
        setState(() => _piscando = false);
        if (duas) await Future<void>.delayed(const Duration(milliseconds: 110));
      }
    }
    if (mounted) _agendarPiscada();
  }

  void _atualizar() {
    final falando = kBaloesDigitando.value > 0;
    if (falando && _timer == null) {
      _quadrosOlhos = 6 + _sorteio.nextInt(10);
      setState(() {
        _boca = 'meia';
        _olhosFechados = false;
      });
      _timer = Timer.periodic(
        const Duration(milliseconds: 95),
        (_) => _proximoQuadro(),
      );
      _tremor.repetir();
      _intensidade.forward();
    } else if (!falando && _timer != null) {
      _timer!.cancel();
      _timer = null;
      _intensidade.reverse().whenComplete(() {
        if (!_falando && mounted) _tremor.stop();
      });
      if (mounted) {
        setState(() {
          _boca = 'fechada';
          _olhosFechados = false; // o final é sempre de olhos abertos
        });
      }
    }
  }

  /// Próxima boca (nunca a mesma em seguida, com pesos) e, de tempos em
  /// tempos, abre/fecha os olhos.
  void _proximoQuadro() {
    if (!mounted) return;
    const pesos = {'meia': 4, 'aberta': 4, 'o': 2, 'fechada': 2};
    final opcoes = [
      for (final e in pesos.entries)
        if (e.key != _boca)
          for (var i = 0; i < e.value; i++) e.key,
    ];
    final boca = opcoes[_sorteio.nextInt(opcoes.length)];

    var olhos = _olhosFechados;
    _quadrosOlhos--;
    if (_quadrosOlhos <= 0) {
      olhos = !olhos;
      // Fechado dura pouco (piscada feliz); aberto dura mais.
      _quadrosOlhos = olhos
          ? 2 + _sorteio.nextInt(4)
          : 8 + _sorteio.nextInt(16);
    }
    setState(() {
      _boca = boca;
      _olhosFechados = olhos;
    });
  }

  @override
  void dispose() {
    kBaloesDigitando.removeListener(_atualizar);
    _timer?.cancel();
    _piscada?.cancel();
    _tremor.dispose();
    _intensidade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Tamanho animado quadro a quadro (um valor só para a caixa inteira):
    // antes o contêiner animava, mas a imagem trocava de tamanho na hora e
    // a caixa "pulava" entre as etapas.
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: widget.size),
      duration: duracao(const Duration(milliseconds: 520)),
      curve: Curves.easeInOutCubic,
      builder: (context, tamanho, _) => _construir(tamanho),
    );
  }

  Widget _construir(double tamanho) {
    // Sem piscar: os 8 quadros da fala e a pose parada ficam SEMPRE
    // montados (e com a imagem já decodificada); só a opacidade muda. Antes,
    // cada troca de boca criava uma imagem nova, que podia ficar um quadro
    // em branco até carregar.
    final piscando = _piscando && !_falando;
    final atual = piscando
        ? _QuadrosFala.quadro(olhosFechados: true, boca: 'fechada')
        : _QuadrosFala.quadro(olhosFechados: _olhosFechados, boca: _boca);
    final mostraQuadro = _falando || piscando;
    final caixa = Stack(
      alignment: Alignment.center,
      children: [
        SizedBox(
          width: tamanho,
          height: tamanho,
          child: Stack(
            fit: StackFit.expand,
            children: [
              for (final quadro in _QuadrosFala.todos)
                Opacity(
                  opacity: mostraQuadro && quadro == atual ? 1 : 0,
                  child: ImagemApp(child: Image.asset(
                    quadro,
                    semanticLabel: 'Mascote do ConsertaJá falando',
                    fit: BoxFit.contain,
                    gaplessPlayback: true,
                  )),
                ),
            ],
          ),
        ),
        Opacity(
          opacity: mostraQuadro ? 0 : 1,
          child: CaixaCharacter(
            asset: widget.poseParada,
            size: tamanho,
            animarTamanho: false,
          ),
        ),
      ],
    );
    return AnimatedBuilder(
      animation: Listenable.merge([_tremor, _intensidade]),
      builder: (context, child) {
        // Sempre a mesma estrutura (Transform mesmo parado): trocar o
        // formato da árvore recriava a caixa e fazia ela piscar.
        final i = Curves.easeOut.transform(_intensidade.value);
        final t = _tremor.value * 2 * math.pi;
        final giro = math.sin(t) * 0.022 * i;
        final pulo = -math.sin(t * 2).abs() * 2.4 * i;
        final estica = math.sin(t * 2 + 0.8) * 0.014 * i;
        return Transform.translate(
          offset: Offset(0, pulo),
          child: Transform(
            alignment: Alignment.bottomCenter,
            transform: Matrix4.identity()
              ..rotateZ(giro)
              ..scaleByDouble(1 - estica * 0.6, 1 + estica, 1, 1),
            child: child,
          ),
        );
      },
      child: caixa,
    );
  }
}
