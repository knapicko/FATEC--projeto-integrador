import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'detalhes_pedido.dart';
import 'acompanhar_deslocamento.dart';
import 'atendimento_no_local_cliente.dart';
import 'tela_deslocamento_cliente.dart';
import 'confirmar_retirada_cliente.dart';
import 'utils/fluxo_solicitacao.dart';
import 'pagamento_pedido.dart';
import 'qrcode_pix.dart';
import 'widgets/skeleton_loading.dart';
import 'solicitacao_geografica_cliente.dart';
import 'tela_chat_profissional.dart';
import 'tela_home.dart';
import 'tela_mensagens.dart';
import 'tela_meu_perfil_cliente.dart';
import 'models/stripe_pagamento.dart';
import 'services/prestador_publico_service.dart';
import 'services/stripe_pagamento_service.dart';
import 'utils/app_navigation_util.dart';
import 'utils/bottom_navigation_bar_cliente.dart';
import 'utils/cor_oficio.dart';
import 'utils/iniciais.dart';
import 'widgets/avaliacao_bottom_sheet.dart';
import 'utils/funcao_servico.dart';
import 'widgets/contador_notificacoes.dart';
import 'servico_concluido_cliente.dart';
import 'utils/cor_status.dart';
import 'tutorial/tutorial.dart';
import 'tutorial/tutorial_da_tela.dart';
import 'tutorial/botao_ajuda.dart';
import 'widgets/imagem_app.dart';
import 'utils/movimento.dart';
import 'services/solicitacoes_service.dart';

class PedidoCliente {
  final int id;
  final String status;
  final String titulo;
  final String prestador;
  final double valor;
  final String? dataAg;
  final String? horaAg;
  final String? dataSolicitacao;
  final String? img;
  final String? funcao;
  final String? corOficio;
  final String? fotoPrest;
  final String? tagEmp;
  final String? corTag;
  final int? idProf;
  final int? idGrupo;
  final int? fkStatus;
  final String tipoExecucao;
  final int etapaSolicitacao;
  final bool avaliadoCliente;
  const PedidoCliente({
    required this.id,
    required this.status,
    required this.titulo,
    required this.prestador,
    required this.valor,
    this.dataAg,
    this.horaAg,
    this.dataSolicitacao,
    this.img,
    this.funcao,
    this.corOficio,
    this.fotoPrest,
    this.tagEmp,
    this.corTag,
    this.idProf,
    this.idGrupo,
    this.fkStatus,
    this.tipoExecucao = '',
    this.etapaSolicitacao = 0,
    this.avaliadoCliente = false,
  });
}

String textoSolicitado(PedidoCliente p) {
  final valor = (p.dataSolicitacao ?? '').trim();
  if (valor.isEmpty) return '';
  try {
    final data = DateTime.parse(valor).toLocal();
    return 'Solicitado em ${data.day.toString().padLeft(2, '0')}/'
        '${data.month.toString().padLeft(2, '0')}/${data.year}';
  } catch (_) {
    return 'Solicitado em $valor';
  }
}

enum FiltroPedido { todos, emAberto, emAndamento, concluidos, recusados }

class MeusPedidosPage extends StatefulWidget {
  final bool isVisitante;
  const MeusPedidosPage({super.key, this.isVisitante = false});
  @override
  State<MeusPedidosPage> createState() => MeusPedidosState();
}

class MeusPedidosState extends State<MeusPedidosPage>
    with SingleTickerProviderStateMixin, TutorialDaTela<MeusPedidosPage> {
  late final AnimationController _piscarController;
  static const Color azul = Color(0xFF0FB3FF);
  static const Color fundo = Color(0xFFF6F8FB);
  static const Color escuro = Color(0xFF0F172A);
  static const Color muted = Color(0xFF64748B);
  static const Color badgeRed = Color(0xFFBA1A1A);
  final SupabaseClient db = Supabase.instance.client;
  final TextEditingController buscaCtrl = TextEditingController();
  bool carregando = true;
  String? erro;
  String termo = '';
  bool buscaAtiva = false;
  String nomeCli = 'Nome não encontrado';
  String? fotoCli;
  List<PedidoCliente> todos = [];
  FiltroPedido filtro = FiltroPedido.todos;
  final Set<int> confirmandoConclusao = {};

  @override
  void initState() {
    super.initState();
    _piscarController = AnimationController(
      vsync: this,
      duration: duracao(const Duration(milliseconds: 1200)),
    )..repetir(reverse: true);
    carregar();
  }

  @override
  void dispose() {
    _piscarController.dispose();
    buscaCtrl.dispose();
    super.dispose();
  }

  Future<void> carregar({bool loading = true}) async {
    if (loading && mounted)
      setState(() {
        carregando = true;
        erro = null;
      });
    try {
      if (widget.isVisitante) {
        if (mounted) setState(() => carregando = false);
        return;
      }
      final auth = db.auth.currentUser;
      if (auth == null) {
        if (mounted) setState(() => carregando = false);
        return;
      }
      final uRow = await db
          .from('usuarios')
          .select('id_usuario, nome, foto_perfil_url')
          .eq('auth_id', auth.id)
          .maybeSingle();
      final idU = (uRow?['id_usuario'] as num?)?.toInt();
      if (idU == null) {
        if (mounted) setState(() => carregando = false);
        return;
      }
      final nm = uRow?['nome']?.toString().trim() ?? '';
      nomeCli = nm.isNotEmpty ? nm : 'Nome não encontrado';
      fotoCli = uRow?['foto_perfil_url']?.toString();
      final lista = await buscarPedidos(idU);
      if (!mounted) return;
      setState(() {
        todos = lista;
        carregando = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        erro = 'Não foi possível carregar seus pedidos.';
        carregando = false;
      });
    }
  }

  Future<List<PedidoCliente>> buscarPedidos(int idUsuario) async {
    // Prazo de entrega vencido → cancela e manda para a devolução (v0_19).
    await SolicitacoesService.verificarPrazosVencidos();
    final linhas = await db
        .from('solicitacoes')
        .select(
          'id_solicitacao, data_solicitacao, data_agendada, hora_agendada, valor_final, fk_profissional, fk_grupo_empresa, fk_servico_prof, fk_servico_temp, fk_status, tipo_execucao, etapa_solicitacao',
        )
        .eq('fk_usuario', idUsuario)
        .order('data_solicitacao', ascending: false);
    if (linhas.isEmpty) return [];
    final idsStatus = <int>{};
    final idsServ = <int>{};
    final idsServTemp = <int>{};
    for (final r in linhas) {
      final a = (r['fk_status'] as num?)?.toInt();
      final b = (r['fk_servico_prof'] as num?)?.toInt();
      final c = (r['fk_servico_temp'] as num?)?.toInt();
      if (a != null) idsStatus.add(a);
      if (b != null) idsServ.add(b);
      if (c != null) idsServTemp.add(c);
    }
    final Map<int, String> statusMap = {};
    if (idsStatus.isNotEmpty) {
      final sRows = await db
          .from('status')
          .select('id_status, status')
          .inFilter('id_status', idsStatus.toList());
      for (final s in sRows) {
        final id = (s['id_status'] as num?)?.toInt();
        if (id != null) statusMap[id] = (s['status'] ?? '').toString();
      }
    }
    final Map<int, Map<String, dynamic>> servMap = {};
    if (idsServ.isNotEmpty) {
      final vRows = await db
          .from('servicos_profissional')
          .select(
            'id_servico_prof, titulo, valor, imagem_url, fk_profissional, fk_grupo_empresa, fk_oficios, fk_funcao',
          )
          .inFilter('id_servico_prof', idsServ.toList());
      for (final v in vRows) {
        final id = (v['id_servico_prof'] as num?)?.toInt();
        if (id != null) servMap[id] = Map<String, dynamic>.from(v);
      }
    }
    if (idsServTemp.isNotEmpty) {
      final tRows = await db
          .from('servicos_chat_temporarios')
          .select(
            'id_servico_temp, titulo, valor, imagem_url, fk_profissional, fk_grupo_empresa, fk_oficios, fk_funcao',
          )
          .inFilter('id_servico_temp', idsServTemp.toList());
      for (final v in tRows) {
        final id = (v['id_servico_temp'] as num?)?.toInt();
        if (id != null) servMap[id] = Map<String, dynamic>.from(v);
      }
    }
    final idsAvaliadosCliente = <int>{};
    try {
      final idsSolicitacoes = linhas
          .map((linha) => (linha['id_solicitacao'] as num?)?.toInt())
          .whereType<int>()
          .toList();
      if (idsSolicitacoes.isNotEmpty) {
        final avaliacoes = await db
            .from('avaliacoes_solicitacao')
            .select('fk_solicitacao, tipo_avaliacao')
            .eq('fk_avaliador', idUsuario)
            .inFilter('fk_solicitacao', idsSolicitacoes);
        final tiposPorSolicitacao = <int, Set<String>>{};
        for (final avaliacao in avaliacoes) {
          final id = (avaliacao['fk_solicitacao'] as num?)?.toInt();
          if (id == null) continue;
          tiposPorSolicitacao
              .putIfAbsent(id, () => <String>{})
              .add((avaliacao['tipo_avaliacao'] ?? '').toString());
        }
        for (final entry in tiposPorSolicitacao.entries) {
          if (entry.value.contains('servico') &&
              entry.value.contains('profissional')) {
            idsAvaliadosCliente.add(entry.key);
          }
        }
      }
    } catch (_) {}
    final aux = await carregarAuxiliar(servMap, linhas);
    return montarLista(linhas, statusMap, servMap, aux, idsAvaliadosCliente);
  }

  Future<Map<String, dynamic>> carregarAuxiliar(
    Map<int, Map<String, dynamic>> servMap,
    List<dynamic> linhas,
  ) async {
    final idsOf = <int>{};
    final idsGrupo = <int>{};
    final idsProf = <int>{};
    for (final r in linhas) {
      final idS = ((r['fk_servico_prof'] ?? r['fk_servico_temp']) as num?)
          ?.toInt();
      final sv = idS == null ? null : servMap[idS];
      final idFn = (sv?['fk_funcao'] as num?)?.toInt();
      if (idFn != null) idsOf.add(idFn);
      final g = (r['fk_grupo_empresa'] as num?)?.toInt();
      final p = (r['fk_profissional'] as num?)?.toInt();
      if (g != null) idsGrupo.add(g);
      if (p != null) idsProf.add(p);
      final gs = (sv?['fk_grupo_empresa'] as num?)?.toInt();
      final ps = (sv?['fk_profissional'] as num?)?.toInt();
      if (gs != null) idsGrupo.add(gs);
      if (ps != null) idsProf.add(ps);
    }
    // funcMap/corMap são indexados por id_funcao (servico.fk_funcao).
    final Map<int, String> funcMap = {};
    final Map<int, String> corMap = {};
    if (idsOf.isNotEmpty) {
      final oRows = await db
          .from('funcoes')
          .select(kColunasFuncaoComoOficio)
          .inFilter('id_funcao', idsOf.toList());
      for (final o in oRows) {
        final id = (o['id_funcao'] as num?)?.toInt();
        if (id == null) continue;
        funcMap[id] = (o['funcao'] ?? '').toString();
        corMap[id] = (o['cor'] ?? o['cod_cor'] ?? '').toString();
      }
    }
    final Map<int, Map<String, dynamic>> grupos = {};
    if (idsGrupo.isNotEmpty) {
      final gRows = await db
          .from('grupo_empresa')
          .select(
            'id_grupo_empresa, nome_empresa, tag_empresa, cor_tag_empresa, foto_url_empresa',
          )
          .inFilter('id_grupo_empresa', idsGrupo.toList());
      for (final g in gRows) {
        final id = (g['id_grupo_empresa'] as num?)?.toInt();
        if (id != null) grupos[id] = Map<String, dynamic>.from(g);
      }
    }
    final Map<int, int> userPorProf = {};
    final Map<int, int> grupoPorProf = {};
    // O cliente não lê dados_profissionais (RLS): passa pela função do
    // servidor prestadores_publicos (que já traz nome e foto).
    final Map<int, Map<String, dynamic>> usersProf = {};
    if (idsProf.isNotEmpty) {
      final prestadores = await PrestadorPublicoService.buscarVarios(
        idsProfissional: idsProf,
      );
      final dRows = prestadores.profissionais.values;
      for (final d in dRows) {
        final iu = (d['fk_usuario'] as num?)?.toInt();
        if (iu != null && d['nome'] != null) {
          usersProf[iu] = {
            'id_usuario': iu,
            'nome': d['nome'],
            'foto_perfil_url': d['foto_perfil_url'],
          };
        }
      }
      for (final d in dRows) {
        final id = (d['id_profissional'] as num?)?.toInt();
        if (id == null) continue;
        final iu = (d['fk_usuario'] as num?)?.toInt();
        if (iu != null) userPorProf[id] = iu;
        final gg = (d['fk_grupo_empresa'] as num?)?.toInt();
        if (gg != null) {
          grupoPorProf[id] = gg;
          idsGrupo.add(gg);
        }
      }
    }
    final extras = idsGrupo.where((e) => !grupos.containsKey(e)).toList();
    if (extras.isNotEmpty) {
      final g2 = await db
          .from('grupo_empresa')
          .select(
            'id_grupo_empresa, nome_empresa, tag_empresa, cor_tag_empresa, foto_url_empresa',
          )
          .inFilter('id_grupo_empresa', extras);
      for (final g in g2) {
        final id = (g['id_grupo_empresa'] as num?)?.toInt();
        if (id != null) grupos[id] = Map<String, dynamic>.from(g);
      }
    }
    final faltamUsuarios = userPorProf.values
        .where((id) => !usersProf.containsKey(id))
        .toSet()
        .toList();
    if (faltamUsuarios.isNotEmpty) {
      final uRows = await db
          .from('usuarios')
          .select('id_usuario, nome, foto_perfil_url')
          .inFilter('id_usuario', faltamUsuarios);
      for (final u in uRows) {
        final id = (u['id_usuario'] as num?)?.toInt();
        if (id != null) usersProf[id] = Map<String, dynamic>.from(u);
      }
    }
    return {
      'func': funcMap,
      'cor': corMap,
      'grupos': grupos,
      'userPorProf': userPorProf,
      'grupoPorProf': grupoPorProf,
      'usersProf': usersProf,
    };
  }

  List<PedidoCliente> montarLista(
    List<dynamic> linhas,
    Map<int, String> statusMap,
    Map<int, Map<String, dynamic>> servMap,
    Map<String, dynamic> aux,
    Set<int> idsAvaliadosCliente,
  ) {
    final funcMap = Map<int, String>.from(aux['func'] as Map);
    final corMap = Map<int, String>.from(aux['cor'] as Map);
    final grupos = Map<int, Map<String, dynamic>>.from(aux['grupos'] as Map);
    final userPorProf = Map<int, int>.from(aux['userPorProf'] as Map);
    final grupoPorProf = Map<int, int>.from(aux['grupoPorProf'] as Map);
    final usersProf = Map<int, Map<String, dynamic>>.from(
      aux['usersProf'] as Map,
    );
    final out = <PedidoCliente>[];
    for (final r in linhas) {
      final idSol = (r['id_solicitacao'] as num?)?.toInt();
      if (idSol == null) continue;
      final idSt = (r['fk_status'] as num?)?.toInt();
      final st = idSt == null ? '' : (statusMap[idSt] ?? '');
      final idS = ((r['fk_servico_prof'] ?? r['fk_servico_temp']) as num?)
          ?.toInt();
      final sv = idS == null ? null : servMap[idS];
      var titulo = (sv?['titulo'] ?? '').toString().trim();
      if (titulo.isEmpty) titulo = 'Serviço';
      final imgRaw = (sv?['imagem_url'] ?? '').toString().trim();
      final vServ = (sv?['valor'] as num?)?.toDouble();
      var func = '';
      String? corOf;
      final idFn = (sv?['fk_funcao'] as num?)?.toInt();
      if (idFn != null) {
        func = funcMap[idFn] ?? '';
        corOf = corMap[idFn];
      }
      final idG =
          (r['fk_grupo_empresa'] as num?)?.toInt() ??
          (sv?['fk_grupo_empresa'] as num?)?.toInt();
      final idP =
          (r['fk_profissional'] as num?)?.toInt() ??
          (sv?['fk_profissional'] as num?)?.toInt();
      var nomeP = 'Profissional';
      String? fotoP;
      String? tagE;
      String? corTag;
      if (idG != null && grupos.containsKey(idG)) {
        final g = grupos[idG]!;
        final nm = (g['nome_empresa'] ?? '').toString().trim();
        nomeP = nm.isNotEmpty ? nm : 'Empresa';
        final f = (g['foto_url_empresa'] ?? '').toString().trim();
        fotoP = f.isNotEmpty ? f : null;
        final tg = (g['tag_empresa'] ?? '').toString().trim();
        tagE = tg.isNotEmpty ? tg : null;
        corTag = (g['cor_tag_empresa'] ?? '').toString().trim();
      } else if (idP != null) {
        final iu = userPorProf[idP];
        final u = iu == null ? null : usersProf[iu];
        final nm = (u?['nome'] ?? '').toString().trim();
        nomeP = nm.isNotEmpty ? nm : 'Profissional';
        final f = (u?['foto_perfil_url'] ?? '').toString().trim();
        fotoP = f.isNotEmpty ? f : null;
        final ga = grupoPorProf[idP];
        if (ga != null && grupos.containsKey(ga)) {
          final g = grupos[ga]!;
          final tg = (g['tag_empresa'] ?? '').toString().trim();
          tagE = tg.isNotEmpty ? tg : null;
          corTag = (g['cor_tag_empresa'] ?? '').toString().trim();
        }
      }
      final vFinal =
          double.tryParse((r['valor_final'] ?? '').toString()) ?? vServ ?? 0;
      out.add(
        PedidoCliente(
          id: idSol,
          status: st,
          titulo: titulo,
          prestador: nomeP,
          valor: vFinal,
          dataAg: r['data_agendada']?.toString(),
          horaAg: r['hora_agendada']?.toString(),
          dataSolicitacao: r['data_solicitacao']?.toString(),
          img: imgRaw.isNotEmpty ? imgRaw : null,
          funcao: func.isNotEmpty ? func : null,
          corOficio: corOf,
          fotoPrest: fotoP,
          tagEmp: tagE,
          corTag: corTag,
          idProf: idP,
          idGrupo: idG,
          fkStatus: idSt,
          tipoExecucao: (r['tipo_execucao'] ?? '').toString(),
          etapaSolicitacao: (r['etapa_solicitacao'] as num?)?.toInt() ?? 0,
          avaliadoCliente: idsAvaliadosCliente.contains(idSol),
        ),
      );
    }
    return out;
  }

  bool ehAberto(String s) {
    final v = s.trim().toLowerCase();
    if (v.isEmpty) return true;
    if (v.contains('cancel')) return false;
    if (v.contains('recus')) return false;
    if (v.contains('conclu')) return false;
    if (v.contains('finaliz')) return false;
    if (v == 'pago') return false;
    if (v.contains('aguardando cliente')) return false;
    if (v.contains('aguardando pagamento')) return false;
    if (v.contains('andamento')) return false;
    if (v.contains('execu')) return false;
    return true;
  }

  bool ehAndamento(String s) {
    final v = s.trim().toLowerCase();
    if (v.contains('cancel')) return false;
    if (v.contains('conclu')) return false;
    if (v.contains('recus')) return false;
    if (v.contains('finaliz')) return false;
    return v.contains('andamento') ||
        v.contains('execu') ||
        v == 'pago' ||
        v.contains('aguardando cliente') ||
        v.contains('aguardando pagamento') ||
        v.contains('aceito') ||
        v.contains('aprovado');
  }

  bool ehAguardandoPagamento(PedidoCliente p) {
    if (p.fkStatus == 2) return true;
    final v = p.status.trim().toLowerCase();
    if (v.contains('aguardando pagamento')) return true;
    if (v.contains('aceito') || v.contains('aprovado')) return false;
    return false;
  }

  bool ehConcluido(String s) {
    final v = s.trim().toLowerCase();
    return v.contains('conclu') ||
        v.contains('finaliz') ||
        v.contains('cancel');
  }

  bool _concluido(PedidoCliente p) {
    final v = p.status.trim().toLowerCase();
    return p.fkStatus == 6 || v.contains('conclu') || v.contains('finaliz');
  }

  Widget _divisorConcluidos() => Padding(
    padding: const EdgeInsets.fromLTRB(4, 10, 4, 14),
    child: Row(
      children: [
        const Expanded(child: Divider(color: Color(0xFFD1D5DB))),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Row(
            children: [
              const Icon(
                Icons.task_alt_rounded,
                size: 16,
                color: Color(0xFF16A34A),
              ),
              const SizedBox(width: 6),
              Text(
                'Concluídos',
                style: TextStyle(
                  color: Colors.grey.shade600,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        const Expanded(child: Divider(color: Color(0xFFD1D5DB))),
      ],
    ),
  );

  bool ehRecusado(String s) {
    return s.trim().toLowerCase().contains('recus');
  }

  List<PedidoCliente> get listaFiltrada {
    var lista = filtro == FiltroPedido.todos
        ? todos.where((p) => !ehRecusado(p.status)).toList()
        : todos;
    if (filtro == FiltroPedido.emAberto) {
      lista = lista.where((p) => ehAberto(p.status)).toList();
    }
    if (filtro == FiltroPedido.emAndamento) {
      lista = lista.where((p) => ehAndamento(p.status)).toList();
    }
    if (filtro == FiltroPedido.concluidos) {
      lista = lista.where((p) => ehConcluido(p.status)).toList();
    }
    if (filtro == FiltroPedido.recusados) {
      lista = lista.where((p) => ehRecusado(p.status)).toList();
    }
    final t = termo.trim().toLowerCase();
    if (t.isNotEmpty) {
      lista = lista
          .where(
            (p) =>
                p.titulo.toLowerCase().contains(t) ||
                p.prestador.toLowerCase().contains(t) ||
                p.status.toLowerCase().contains(t),
          )
          .toList();
    }
    return lista;
  }

  int get qtdAberto => todos.where((p) => ehAberto(p.status)).length;
  int get qtdAndamento => todos.where((p) => ehAndamento(p.status)).length;
  int get qtdConcl => todos.where((p) => ehConcluido(p.status)).length;
  int get qtdRecusados => todos.where((p) => ehRecusado(p.status)).length;

  String rotuloValor(PedidoCliente p) {
    final s = p.status.trim().toLowerCase();
    if (s.contains('conclu') || s.contains('finaliz') || s == 'pago') {
      return 'Total pago';
    }
    if (s.contains('andamento') || s.contains('execu')) return 'Valor fechado';
    return 'Valor Total';
  }

  void irPara(int index) {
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
    } else if (index == 4) {
      AppNavigationUtil.navegarAba(
        context,
        TelaMeuPerfilClientePage(isVisitante: widget.isVisitante),
        isHome: false,
      );
    }
  }

  void abrirConversa(PedidoCliente p) {
    final ehEmp = p.idGrupo != null;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => TelaChatProfissional(
          nomeProfissional: p.prestador,
          fotoProfissional: p.fotoPrest ?? '',
          oficioPrincipal: (p.funcao ?? '').isNotEmpty
              ? p.funcao!
              : 'Atendimento',
          idProfissional: ehEmp ? null : p.idProf,
          idGrupoEmpresa: ehEmp ? p.idGrupo : null,
          idSolicitacao: p.id,
        ),
      ),
    );
  }

  Future<void> abrirPagamento(PedidoCliente p) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => PagamentoPedidoPage(
          idSolicitacao: p.id,
          tituloServico: p.titulo,
          profissional: p.prestador,
          valor: p.valor,
          dataAgendada: p.dataAg,
          horaAgendada: p.horaAg,
        ),
      ),
    );
    if (mounted) await carregar(loading: false);
  }

  Future<void> abrirQrcodePix(PedidoCliente p) async {
    StripePagamentoStatus? pagamento;
    try {
      pagamento = await StripePagamentoService.consultarStatus(
        idSolicitacao: p.id,
      );
    } catch (_) {}
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => QrcodePixPage(
          idSolicitacao: p.id,
          tituloServico: p.titulo,
          profissional: p.prestador,
          valor: p.valor,
          paymentIntentId: pagamento?.paymentIntentId,
          pixCopiaECola: pagamento?.pixCopiaECola,
          pixQrCodeUrl: pagamento?.pixQrCodeUrl,
        ),
      ),
    );
    if (mounted) await carregar(loading: false);
  }

  Future<void> _avaliarPedidoCliente(int idSolicitacao) async {
    final resposta = await mostrarAvaliacaoBottomSheet(
      context,
      avaliandoCliente: true,
    );
    if (resposta == null || !mounted) return;
    try {
      await db.rpc(
        'registrar_avaliacoes_cliente',
        params: {
          'p_id_solicitacao': idSolicitacao,
          'p_nota_servico': resposta.notaServico,
          'p_comentario_servico': resposta.comentarioServico,
          'p_nota_profissional': resposta.notaProfissional,
          'p_comentario_profissional': resposta.comentarioProfissional,
        },
      );
      await carregar(loading: false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Avaliações enviadas. Obrigado!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceFirst('Exception: ', '')),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> confirmarConclusao(PedidoCliente pedido) async {
    if (pedido.status.trim().toLowerCase() != 'aguardando cliente' ||
        !confirmandoConclusao.add(pedido.id)) {
      return;
    }
    setState(() {});
    try {
      final confirmar = await showModalBottomSheet<bool>(
        context: context,
        backgroundColor: Colors.transparent,
        isScrollControlled: true,
        builder: (sheetContext) => SafeArea(
          child: Container(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 20),
                const Icon(
                  Icons.check_circle_outline,
                  color: Color(0xFF168A52),
                  size: 42,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Confirmar conclusão?',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Confirme que recebeu o serviço e que ele foi finalizado.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: muted, fontSize: 14),
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton(
                    onPressed: () => Navigator.pop(sheetContext, true),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF168A52),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text('Confirmar entrega/final'),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: TextButton(
                    onPressed: () => Navigator.pop(sheetContext, false),
                    child: const Text('Voltar'),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      if (confirmar != true || !mounted) return;

      await db.rpc(
        'confirmar_conclusao_solicitacao',
        params: {'p_id_solicitacao': pedido.id},
      );
      StripePagamentoService.liberarPagamento(pedido.id);
      await carregar(loading: false);
      if (mounted) await _avaliarPedidoCliente(pedido.id);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceFirst('Exception: ', '')),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      confirmandoConclusao.remove(pedido.id);
      if (mounted) setState(() {});
    }
  }

  String fmtValor(double v) {
    final parts = v.toStringAsFixed(2).split('.');
    final ip = parts[0];
    final b = StringBuffer();
    for (var i = 0; i < ip.length; i++) {
      final pos = ip.length - i;
      b.write(ip[i]);
      if (pos > 1 && pos % 3 == 1) b.write('.');
    }
    return 'R\$ ${b.toString()},${parts[1]}';
  }

  @override
  Widget build(BuildContext context) {
    if (!carregando && !widget.isVisitante) {
      tutorialDaTela(
        chave: 'meus_pedidos',
        passos: () => [
          PassoTutorial(
            'Aqui ficam todos os seus pedidos. Use estes filtros para ver os '
            'abertos, os em andamento e os concluídos.',
            alvo: chaveTut('filtros'),
            raio: 12,
          ),
          PassoTutorial(
            'Este resumo mostra como estão os seus pedidos.',
            alvo: chaveTut('resumo'),
          ),
          PassoTutorial(
            'Toque em um pedido para abrir a etapa dele: pagamento, '
            'acompanhamento, chat e muito mais.',
            alvo: chaveTut('lista'),
          ),
        ],
      );
    }
    return AppBackHandler(
      child: Scaffold(
        backgroundColor: fundo,
        body: SafeArea(
          child: Column(
            children: [
              cabecalho(),
              if (buscaAtiva) campoBusca(),
              alvoTut('filtros', pills()),
              Expanded(key: chaveTut('lista'), child: corpo()),
            ],
          ),
        ),
        bottomNavigationBar: BottomNavigationBarCliente(
          currentIndex: 3,
          onReselecionarAbaAtual: (_) => carregar(loading: false),
          onTap: irPara,
        ),
      ),
    );
  }

  Widget corpo() {
    if (carregando) {
      return const SkeletonPage(layout: SkeletonLayout.cards);
    }
    if (erro != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, color: Colors.grey.shade400, size: 48),
            const SizedBox(height: 12),
            const Text('Erro ao carregar pedidos.'),
            TextButton(
              onPressed: () => carregar(),
              child: const Text('Tentar novamente'),
            ),
          ],
        ),
      );
    }
    return RefreshIndicator(
      color: azul,
      onRefresh: () => carregar(loading: false),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          alvoTut('resumo', visaoGeral()),
          const SizedBox(height: 12),
          // Em aberto/andamento primeiro; concluídos por último, depois de
          // uma divisória.
          for (final p in listaFiltrada.where((p) => !_concluido(p))) card(p),
          if (listaFiltrada.any(_concluido)) ...[
            _divisorConcluidos(),
            for (final p in listaFiltrada.where(_concluido)) card(p),
          ],
          if (listaFiltrada.isEmpty) vazio(),
        ],
      ),
    );
  }

  Widget cabecalho() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 16, 4),
      child: Row(
        children: [
          IconButton(
            onPressed: () =>
                AppNavigationUtil.tratarBotaoVoltar(context, isHome: false),
            icon: const Icon(Icons.arrow_back, color: azul, size: 26),
          ),
          const Text(
            'Pedidos',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: azul,
            ),
          ),
          const Spacer(),
          BotaoAjuda(
            cor: azul,
            passos: () => passosAjuda(
              reserva: () => explicacaoDaTela(
                context,
                tela: 'Aqui ficam todos os seus pedidos.',
                conteudo: [
                  'Filtre por situação e toque em um pedido para abrir a etapa dele.',
                ],
                rodape: 56,
              ),
            ),
          ),
          IconButton(
            onPressed: () => setState(() {
              buscaAtiva = !buscaAtiva;
              if (!buscaAtiva) {
                buscaCtrl.clear();
                termo = '';
              }
            }),
            icon: const Icon(Icons.search, color: azul, size: 24),
          ),
          // Contador real de notificações; toque abre as notificações.
          const SinoNotificacoes(cor: azul, tamanho: 24),
          const SizedBox(width: 4),
          InkWell(
            customBorder: const CircleBorder(),
            onTap: () => AppNavigationUtil.navegarAba(
              context,
              const TelaMeuPerfilClientePage(),
              isHome: false,
            ),
            child: avatarCli(),
          ),
        ],
      ),
    );
  }

  Widget avatarCli() {
    final f = (fotoCli ?? '').trim();
    if (f.isNotEmpty) {
      return ClipOval(
        child: ImagemApp(child: Image.network(
          f,
          width: 36,
          height: 36,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => avatarIni(),
        )),
      );
    }
    return avatarIni();
  }

  Widget avatarIni() {
    return CorOriginal(interface: true, child: Container(
      width: 36,
      height: 36,
      alignment: Alignment.center,
      decoration: const BoxDecoration(color: azul, shape: BoxShape.circle),
      child: Text(
        obterIniciais(nomeCli),
        style: const TextStyle(
          color: Colors.white,
          fontSize: 13,
          fontWeight: FontWeight.bold,
        ),
      ),
    ));
  }

  Widget campoBusca() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: TextField(
        controller: buscaCtrl,
        autofocus: true,
        onChanged: (v) => setState(() => termo = v),
        decoration: InputDecoration(
          hintText: 'Buscar por serviço ou prestador...',
          prefixIcon: const Icon(Icons.search, color: azul),
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey.shade200),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey.shade200),
          ),
        ),
      ),
    );
  }

  Widget pills() {
    final items = [
      (
        FiltroPedido.todos,
        'Todos',
        todos.where((p) => !ehRecusado(p.status)).length,
      ),
      (FiltroPedido.emAberto, 'Em Aberto', qtdAberto),
      (FiltroPedido.emAndamento, 'Em Andamento', qtdAndamento),
      (FiltroPedido.concluidos, 'Concluído', qtdConcl),
      (FiltroPedido.recusados, 'Recusados', qtdRecusados),
    ];
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final fl = items[i].$1;
          final rot = items[i].$2;
          final qtd = items[i].$3;
          final ativo = filtro == fl;
          return GestureDetector(
            onTap: () => setState(() => filtro = fl),
            child: CorOriginal(interface: true, ativo: ativo, child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color: ativo ? azul : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: ativo ? azul : const Color(0xFFE2E8F0),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    rot,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: ativo ? Colors.white : escuro,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    width: 18,
                    height: 18,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: ativo
                          ? Colors.white.withValues(alpha: 0.3)
                          : const Color(0xFFF1F5F9),
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '$qtd',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: ativo ? Colors.white : muted,
                      ),
                    ),
                  ),
                ],
              ),
            )),
          );
        },
      ),
    );
  }

  Widget visaoGeral() {
    final qtd = qtdAndamento;
    final txt = qtd == 0
        ? 'Você não tem atendimentos em atividade hoje'
        : qtd == 1
        ? 'Você tem 1 atendimento em atividade hoje'
        : 'Você tem $qtd atendimentos em atividade hoje';
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(
              color: Color(0xFFE0F2FE),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.receipt_long_outlined,
              color: azul,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Visão Geral dos Pedidos',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: escuro,
                  ),
                ),
                const SizedBox(height: 2),
                Text(txt, style: const TextStyle(fontSize: 12, color: muted)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget vazio() {
    return Padding(
      padding: const EdgeInsets.only(top: 48),
      child: Column(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: const BoxDecoration(
              color: Color(0xFFE8F6FD),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.receipt_long_outlined,
              size: 36,
              color: azul,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Nenhum pedido por aqui',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: escuro,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            termo.trim().isNotEmpty
                ? 'Nenhum pedido corresponde à sua busca.'
                : 'Quando você solicitar um serviço, ele aparecerá aqui.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: Colors.grey.shade500),
          ),
        ],
      ),
    );
  }

  FluxoSolicitacao _fluxo(PedidoCliente p) => FluxoSolicitacao(
    tipoExecucao: p.tipoExecucao,
    fkStatus: p.fkStatus,
    etapa: p.etapaSolicitacao,
    statusTexto: p.status,
  );

  /// Decide a tela do cliente por modalidade + status + etapa, para que um
  /// status compartilhado (ex.: 34, 35, 38) não abra a tela de outro fluxo.
  void _aoClicarPedido(PedidoCliente p) {
    late final Widget destino;
    switch (_fluxo(p).destinoCliente) {
      case DestinoCliente.atendimentoNoLocal:
        destino = AtendimentoNoLocalClientePage(idSolicitacao: p.id);
        break;
      case DestinoCliente.deslocamentoCliente:
        destino = TelaDeslocamentoClientePage(idSolicitacao: p.id);
        break;
      case DestinoCliente.acompanharDeslocamento:
        destino = AcompanharDeslocamentoPage(idSolicitacao: p.id);
        break;
      case DestinoCliente.confirmarRetirada:
        destino = ConfirmarRetiradaClientePage(idSolicitacao: p.id);
        break;
      case DestinoCliente.detalhes:
        destino = _concluido(p)
            ? ServicoConcluidoClientePage(idSolicitacao: p.id)
            : DetalhesPedidoPage(idSolicitacao: p.id, pedidoResumo: p);
        break;
    }
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => destino))
        .then((_) => carregar(loading: false));
  }

  /// Texto do botão principal do card, coerente com a tela que será aberta.
  String _rotuloBotaoCard(PedidoCliente p) {
    switch (_fluxo(p).destinoCliente) {
      case DestinoCliente.atendimentoNoLocal:
        return 'Atendimento no local';
      case DestinoCliente.deslocamentoCliente:
        return 'Meu trajeto';
      case DestinoCliente.acompanharDeslocamento:
        return 'Acompanhar';
      case DestinoCliente.confirmarRetirada:
        return 'Retirar produto';
      case DestinoCliente.detalhes:
        return 'Ver Detalhes';
    }
  }

  Widget card(PedidoCliente p) {
    final e = estiloStatus(p.status, p.fkStatus, _fluxo(p));
    final ag = textoSolicitado(p);
    return InkWell(
      onTap: () => _aoClicarPedido(p),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                tagStatus(e),
                const SizedBox(width: 10),
                if (ag.isNotEmpty)
                  Flexible(
                    child: Text(
                      ag,
                      textAlign: TextAlign.right,
                      style: const TextStyle(fontSize: 11, color: muted),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                imgServ(p),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              p.titulo,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: escuro,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          CorOriginal(interface: true, child: Container(
                            width: 16,
                            height: 16,
                            decoration: const BoxDecoration(
                              color: azul,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.check,
                              color: Colors.white,
                              size: 10,
                            ),
                          )),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        p.prestador,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12.5, color: muted),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          if ((p.tagEmp ?? '').trim().isNotEmpty)
                            miniTag(
                              '#${p.tagEmp!.trim()}',
                              CorOficio.parse(p.corTag),
                            ),
                          if ((p.funcao ?? '').isNotEmpty)
                            miniTag(p.funcao!, CorOficio.parse(p.corOficio)),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        rotuloValor(p),
                        style: const TextStyle(fontSize: 11, color: muted),
                      ),
                      Text(
                        fmtValor(p.valor),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF1D4F91),
                        ),
                      ),
                    ],
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () => abrirConversa(p),
                  icon: const Icon(Icons.chat_outlined, size: 15),
                  label: const Text('Conversar'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: escuro,
                    side: BorderSide(color: Colors.grey.shade300),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                CorOriginal(interface: true, child: ElevatedButton(
                  onPressed: () => _aoClicarPedido(p),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: azul,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  child: Text(_rotuloBotaoCard(p)),
                )),
              ],
            ),
            if (p.fkStatus != 6 &&
                (p.status.trim().toLowerCase() == 'aceito' ||
                    ehAguardandoPagamento(p))) ...[
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 42,
                child: CorOriginal(interface: true, child: FilledButton.icon(
                  onPressed: () => ehAguardandoPagamento(p)
                      ? abrirQrcodePix(p)
                      : abrirPagamento(p),
                  icon: const Icon(Icons.payments_outlined, size: 17),
                  label: Text(
                    ehAguardandoPagamento(p)
                        ? 'Terminar Pagamento'
                        : 'Realizar pagamento',
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: azul,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                )),
              ),
            ],
            if (p.status.trim().toLowerCase() == 'aguardando cliente') ...[
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 42,
                child: FilledButton.icon(
                  onPressed: confirmandoConclusao.contains(p.id)
                      ? null
                      : () => confirmarConclusao(p),
                  icon: confirmandoConclusao.contains(p.id)
                      ? const SizedBox(
                          width: 17,
                          height: 17,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.check_circle_outline, size: 17),
                  label: Text(
                    confirmandoConclusao.contains(p.id)
                        ? 'Confirmando...'
                        : 'Confirmar entrega/final',
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF168A52),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
            if ((p.status.toLowerCase().contains('conclu') ||
                    p.status.toLowerCase().contains('finaliz')) &&
                !p.avaliadoCliente) ...[
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 42,
                child: FilledButton.icon(
                  onPressed: () => _avaliarPedidoCliente(p.id),
                  icon: const Icon(Icons.star_outline_rounded, size: 18),
                  label: const Text('Avaliar'),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF168A52),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget tagStatus(StatusEstilo e) {
    Widget tag = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: e.fundo,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: e.borda),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(e.icone, size: 12, color: e.texto),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              e.rotulo,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: e.texto,
              ),
            ),
          ),
        ],
      ),
    );

    if (e.piscar) {
      return AnimatedBuilder(
        animation: _piscarController,
        builder: (context, child) {
          return Opacity(
            opacity: 0.40 + (0.60 * _piscarController.value),
            child: child,
          );
        },
        child: tag,
      );
    }
    return tag;
  }

  Widget miniTag(String txt, Color base) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: CorOficio.corFundo(base),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        txt,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: CorOficio.corTexto(base),
        ),
      ),
    );
  }

  Widget imgServ(PedidoCliente p) {
    final u = (p.img ?? '').trim();
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        width: 64,
        height: 64,
        child: u.isNotEmpty
            ? ImagemApp(child: Image.network(
                u,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => phServ(p),
              ))
            : phServ(p),
      ),
    );
  }

  Widget phServ(PedidoCliente p) {
    return Container(
      color: CorOficio.parse(p.corOficio),
      alignment: Alignment.center,
      child: Text(
        obterIniciais(p.titulo),
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: 16,
        ),
      ),
    );
  }

  /// Rótulo/ícone de cada caso + cor única do status (utils/cor_status.dart,
  /// a mesma de meus_servicos_solicitados e da tela de mensagens).
  StatusEstilo estiloStatus(
    String status, [
    int? fkStatus,
    FluxoSolicitacao? fluxo,
  ]) {
    final base = _estiloStatusBase(status, fkStatus, fluxo);
    final cor = EstiloStatus.de(
      fkStatus: fkStatus,
      tipoExecucao: fluxo?.modalidade.valorBanco,
      etapa: fluxo?.etapa ?? 0,
      statusTexto: status,
    );
    return StatusEstilo(
      rotulo: base.rotulo,
      fundo: cor.fundo,
      texto: cor.texto,
      borda: cor.borda,
      icone: base.icone,
      piscar: base.piscar,
    );
  }

  StatusEstilo _estiloStatusBase(
    String status, [
    int? fkStatus,
    FluxoSolicitacao? fluxo,
  ]) {
    final s = status.trim().toLowerCase();
    final st = fkStatus ?? 0;

    // Status reaproveitados entre modalidades: o texto depende do fluxo.
    if (fluxo != null && st != 6) {
      if (fluxo.aguardandoRetirada) {
        return const StatusEstilo(
          rotulo: 'Pronto para retirada',
          fundo: Color(0xFFDCFCE7),
          texto: Color(0xFF15803D),
          borda: Color(0xFFBBF7D0),
          icone: Icons.storefront_outlined,
        );
      }
      if (fluxo.clienteDeslocando) {
        return const StatusEstilo(
          rotulo: 'Levando ao profissional',
          fundo: azul,
          texto: Colors.white,
          borda: azul,
          icone: Icons.directions_walk,
          piscar: true,
        );
      }
      if (fluxo.devolucaoChegou) {
        return const StatusEstilo(
          rotulo: 'Devolução no local',
          fundo: azul,
          texto: Colors.white,
          borda: azul,
          icone: Icons.place_rounded,
        );
      }
      if (fluxo.profissionalChegou && fluxo.modalidade.ehDomicilio) {
        return const StatusEstilo(
          rotulo: 'Atendimento no local',
          fundo: azul,
          texto: Colors.white,
          borda: azul,
          icone: Icons.home_repair_service_outlined,
        );
      }
      if (fluxo.estaPago && fluxo.modalidade.clienteLevaProduto) {
        return const StatusEstilo(
          rotulo: 'Pago • leve o produto',
          fundo: Color(0xFFFEF9C3),
          texto: Color(0xFF854D0E),
          borda: Color(0xFFFDE68A),
          icone: Icons.storefront_outlined,
        );
      }
    }

    if (st == 6) {
      return const StatusEstilo(
        rotulo: 'Concluído',
        fundo: Color(0xFFF1F5F9),
        texto: Color(0xFF334155),
        borda: Color(0xFFE2E8F0),
        icone: Icons.check_circle_outline,
      );
    }

    if (st == 37) {
      return const StatusEstilo(
        rotulo: 'No local',
        fundo: azul,
        texto: Colors.white,
        borda: azul,
        icone: Icons.place_rounded,
      );
    }
    if (st == 36) {
      return const StatusEstilo(
        rotulo: 'Em Deslocamento',
        fundo: azul,
        texto: Colors.white,
        borda: azul,
        icone: Icons.two_wheeler,
        piscar: true,
      );
    }
    if (st == 35) {
      return const StatusEstilo(
        rotulo: 'Aguardando Deslocamento',
        fundo: Color(0xFFFFF7ED),
        texto: Color(0xFFC2410C),
        borda: Color(0xFFFED7AA),
        icone: Icons.local_shipping_outlined,
      );
    }

    if (st == 34 || s.contains('chegou')) {
      return const StatusEstilo(
        rotulo: 'Profissional chegou',
        fundo: azul,
        texto: Colors.white,
        borda: azul,
        icone: Icons.place_rounded,
        piscar: false,
      );
    }

    if (st == 33 || s.contains('deslocando') || s.contains('a caminho')) {
      return const StatusEstilo(
        rotulo: 'Profissional a caminho',
        fundo: azul,
        texto: Colors.white,
        borda: azul,
        icone: Icons.two_wheeler,
        piscar: true,
      );
    }

    if (st == 32 || s.contains('aguardando deslocamento')) {
      return const StatusEstilo(
        rotulo: 'Aguardando deslocamento',
        fundo: Color(0xFFFFF7ED),
        texto: Color(0xFFC2410C),
        borda: Color(0xFFFED7AA),
        icone: Icons.local_shipping_outlined,
      );
    }

    if (st == 1 ||
        s == 'aberto' ||
        s == 'pendente' ||
        s == 'novo' ||
        s == 'aguardando profissional') {
      return const StatusEstilo(
        rotulo: 'Aberto',
        fundo: Color(0xFFE0F2FE),
        texto: Color(0xFF0284C7),
        borda: Color(0xFFBAE6FD),
        icone: Icons.hourglass_top_outlined,
      );
    }
    if (s.contains('recus')) {
      return const StatusEstilo(
        rotulo: 'Recusado',
        fundo: Color(0xFFFEE2E2),
        texto: Color(0xFFB91C1C),
        borda: Color(0xFFFECACA),
        icone: Icons.close_outlined,
      );
    }
    if (s.contains('cancel')) {
      return const StatusEstilo(
        rotulo: 'Cancelado',
        fundo: Color(0xFFFEE2E2),
        texto: Color(0xFFB91C1C),
        borda: Color(0xFFFECACA),
        icone: Icons.cancel_outlined,
      );
    }
    if (s.contains('aguardando cliente')) {
      return const StatusEstilo(
        rotulo: 'Aguardando Cliente',
        fundo: Color(0xFFFFF7E8),
        texto: Color(0xFF76521B),
        borda: Color(0xFFF4D7A1),
        icone: Icons.mark_email_unread_outlined,
      );
    }
    if (s.contains('conclu') || s.contains('finaliz')) {
      return const StatusEstilo(
        rotulo: 'Concluído com sucesso',
        fundo: Color(0xFFF1F5F9),
        texto: Color(0xFF334155),
        borda: Color(0xFFE2E8F0),
        icone: Icons.check_circle_outline,
      );
    }
    if (s.contains('andamento') || s.contains('execu')) {
      return const StatusEstilo(
        rotulo: 'Em andamento',
        fundo: Color(0xFF0B3B5B),
        texto: Colors.white,
        borda: Color(0xFF0B3B5B),
        icone: Icons.autorenew,
      );
    }
    if (s.contains('aceito') || s.contains('aprovado')) {
      return const StatusEstilo(
        rotulo: 'Aceito',
        fundo: Color(0xFFDCFCE7),
        texto: Color(0xFF15803D),
        borda: Color(0xFFBBF7D0),
        icone: Icons.check_circle_outline,
      );
    }
    if (s.contains('pagamento') || s == 'pago') {
      final pago = s.contains('pago') && !s.contains('aguard');
      return StatusEstilo(
        rotulo: pago ? 'Pago' : 'Aguardando Pagamento',
        fundo: const Color(0xFFFEF9C3),
        texto: const Color(0xFF854D0E),
        borda: const Color(0xFFFDE68A),
        icone: Icons.payments_outlined,
      );
    }
    return const StatusEstilo(
      rotulo: 'Aguardando profissional',
      fundo: Color(0xFFE0F2FE),
      texto: Color(0xFF0284C7),
      borda: Color(0xFFBAE6FD),
      icone: Icons.hourglass_top_outlined,
    );
  }
}

class StatusEstilo {
  final String rotulo;
  final Color fundo;
  final Color texto;
  final Color borda;
  final IconData icone;
  final bool piscar;
  const StatusEstilo({
    required this.rotulo,
    required this.fundo,
    required this.texto,
    required this.borda,
    required this.icone,
    this.piscar = false,
  });
}
