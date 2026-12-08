import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Dados públicos de quem oferece um serviço (profissional e/ou loja):
/// identidade, nome/foto e o que ele aceita (pagamento e realização).
///
/// O cliente não lê a tabela `dados_profissionais` (RLS), por isso a leitura
/// passa pela função do servidor `prestadores_publicos` (SQL entregue junto,
/// `prestadores_publicos.sql`). Se a função ainda não existir no banco, cai
/// na leitura direta das tabelas (funciona para o próprio dono da conta).
class PrestadorPublicoService {
  PrestadorPublicoService._();

  static SupabaseClient get _db => Supabase.instance.client;

  /// Um prestador. Os mapas vêm vazios quando nada foi encontrado.
  static Future<PrestadorPublico> buscar({
    int? idProfissional,
    int? idGrupoEmpresa,
  }) async {
    final r = await buscarVarios(
      idsProfissional: [?idProfissional],
      idsGrupoEmpresa: [?idGrupoEmpresa],
    );
    return PrestadorPublico(
      profissional: idProfissional == null
          ? const {}
          : r.profissionais[idProfissional] ?? const {},
      grupo: idGrupoEmpresa == null
          ? const {}
          : r.grupos[idGrupoEmpresa] ?? const {},
    );
  }

  /// Vários prestadores de uma vez (listas de pedidos).
  static Future<
    ({
      Map<int, Map<String, dynamic>> profissionais,
      Map<int, Map<String, dynamic>> grupos,
    })
  >
  buscarVarios({
    Iterable<int> idsProfissional = const [],
    Iterable<int> idsGrupoEmpresa = const [],
  }) async {
    final idsP = idsProfissional.toSet().toList();
    final idsG = idsGrupoEmpresa.toSet().toList();
    final profissionais = <int, Map<String, dynamic>>{};
    final grupos = <int, Map<String, dynamic>>{};
    if (idsP.isEmpty && idsG.isEmpty) {
      return (profissionais: profissionais, grupos: grupos);
    }

    // 1. Função do servidor (passa pela RLS só com os campos públicos).
    try {
      final r = await _db.rpc(
        'prestadores_publicos',
        params: {'p_ids_profissional': idsP, 'p_ids_grupo': idsG},
      );
      final mapa = r is Map ? r : null;
      for (final p in _lista(mapa?['profissionais'])) {
        final id = (p['id_profissional'] as num?)?.toInt();
        if (id != null) profissionais[id] = p;
      }
      for (final g in _lista(mapa?['grupos'])) {
        final id = (g['id_grupo_empresa'] as num?)?.toInt();
        if (id != null) grupos[id] = g;
      }
    } catch (e) {
      debugPrint('[prestador] rode o prestadores_publicos.sql: $e');
    }

    // 2. O que faltou: leitura direta (dono da conta / banco sem a função).
    final faltaP = idsP.where((id) => !profissionais.containsKey(id)).toList();
    if (faltaP.isNotEmpty) {
      try {
        final rows = await _db
            .from('dados_profissionais')
            .select(
              'id_profissional, fk_usuario, fk_grupo_empresa, fk_perfil, '
              'pagamento_aceito, condicoes_parcela, metodo_entrega',
            )
            .inFilter('id_profissional', faltaP);
        final idsU = <int>{
          for (final r in rows)
            if (r['fk_usuario'] != null) (r['fk_usuario'] as num).toInt(),
        };
        final usuarios = <int, Map<String, dynamic>>{};
        if (idsU.isNotEmpty) {
          try {
            final us = await _db
                .from('usuarios')
                .select('id_usuario, nome, foto_perfil_url')
                .inFilter('id_usuario', idsU.toList());
            for (final u in us) {
              usuarios[(u['id_usuario'] as num).toInt()] = u;
            }
          } catch (_) {}
        }
        for (final r in rows) {
          final id = (r['id_profissional'] as num?)?.toInt();
          if (id == null) continue;
          final u = usuarios[(r['fk_usuario'] as num?)?.toInt() ?? -1];
          profissionais[id] = {
            ...Map<String, dynamic>.from(r),
            'nome': u?['nome'],
            'foto_perfil_url': u?['foto_perfil_url'],
          };
        }
      } catch (e) {
        debugPrint('[prestador] dados_profissionais: $e');
      }
    }

    final faltaG = idsG.where((id) => !grupos.containsKey(id)).toList();
    if (faltaG.isNotEmpty) {
      try {
        final rows = await _db
            .from('grupo_empresa')
            .select(
              'id_grupo_empresa, nome_empresa, tag_empresa, cor_tag_empresa, '
              'foto_url_empresa, descricao_empresa, fk_perfil, '
              'pagamento_aceito, condicoes_parcela, metodo_entrega_empresa',
            )
            .inFilter('id_grupo_empresa', faltaG);
        for (final r in rows) {
          final id = (r['id_grupo_empresa'] as num?)?.toInt();
          if (id != null) grupos[id] = Map<String, dynamic>.from(r);
        }
      } catch (e) {
        debugPrint('[prestador] grupo_empresa: $e');
      }
    }

    return (profissionais: profissionais, grupos: grupos);
  }

  static List<Map<String, dynamic>> _lista(dynamic raw) {
    if (raw is! List) return const [];
    return [
      for (final e in raw)
        if (e is Map) Map<String, dynamic>.from(e),
    ];
  }
}

class PrestadorPublico {
  const PrestadorPublico({required this.profissional, required this.grupo});

  /// Colunas de `dados_profissionais` + `nome` e `foto_perfil_url` do usuário.
  final Map<String, dynamic> profissional;

  /// Colunas públicas de `grupo_empresa`.
  final Map<String, dynamic> grupo;

  bool get temGrupo => grupo.isNotEmpty;

  int? get fkUsuario => (profissional['fk_usuario'] as num?)?.toInt();
  int? get fkPerfil => (profissional['fk_perfil'] as num?)?.toInt();

  /// Pagamento aceito pela conta que oferece o serviço (loja ou profissional).
  dynamic get pagamentoAceito =>
      temGrupo ? grupo['pagamento_aceito'] : profissional['pagamento_aceito'];

  String? get condicoesParcela =>
      (temGrupo
              ? grupo['condicoes_parcela']
              : profissional['condicoes_parcela'])
          ?.toString();

  dynamic get metodoEntrega => temGrupo
      ? grupo['metodo_entrega_empresa']
      : profissional['metodo_entrega'];
}
