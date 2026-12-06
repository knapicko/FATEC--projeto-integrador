import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Cores e contatos do suporte (mesmo azul do restante do app).
class SuporteVisual {
  SuporteVisual._();

  static const azul = Color(0xFF0FB3FF);
  static const azulEscuro = Color(0xFF0B6FA8);
  static const fundo = Color(0xFFF3F7FA);
  static const textoEscuro = Color(0xFF1A1A1A);
  static const textoMuted = Color(0xFF64748B);

  static const email = 'equipe.consertaja@gmail.com';
  static const mascote = 'assets/images/caixa/caixa_normal.png';
  static const mascoteFalando = 'assets/images/caixa/caixa_falando_aberto.png';
}

/// Uma fala na conversa com o assistente virtual.
class FalaAssistente {
  FalaAssistente({
    required this.autor,
    required this.conteudo,
    this.porAudio = false,
    this.sugerirAtendente = false,
    this.erro = false,
  });

  /// 'usuario' ou 'bot'.
  final String autor;
  final String conteudo;
  final bool porAudio;
  final bool sugerirAtendente;
  final bool erro;

  bool get doUsuario => autor == 'usuario';

  Map<String, dynamic> toJson() => {'autor': autor, 'conteudo': conteudo};
}

class RespostaAssistente {
  RespostaAssistente({
    required this.resposta,
    this.transcricao,
    this.sugerirAtendente = false,
  });

  final String resposta;
  final String? transcricao;
  final bool sugerirAtendente;
}

class AtendimentoSuporte {
  AtendimentoSuporte({
    required this.id,
    required this.assunto,
    required this.status,
    required this.criadoEm,
    this.ultimaMensagem,
    this.ultimaMensagemEm,
    this.naoLidas = 0,
    this.adminNome,
  });

  final int id;
  final String assunto;
  final String status;
  final DateTime criadoEm;
  final String? ultimaMensagem;
  final DateTime? ultimaMensagemEm;
  final int naoLidas;
  final String? adminNome;

  bool get encerrado => status == 'encerrado';
  String get protocolo => '#${id.toString().padLeft(6, '0')}';

  String get rotuloStatus => switch (status) {
    'aguardando' => 'Aguardando atendente',
    'em_atendimento' => 'Em atendimento',
    _ => 'Encerrado',
  };

  factory AtendimentoSuporte.fromMap(Map<String, dynamic> m) {
    DateTime? data(Object? v) =>
        v == null ? null : DateTime.tryParse(v.toString())?.toLocal();
    return AtendimentoSuporte(
      id: (m['id_atendimento'] as num).toInt(),
      assunto: m['assunto']?.toString() ?? 'Atendimento',
      status: m['status']?.toString() ?? 'aguardando',
      criadoEm: data(m['criado_em']) ?? DateTime.now(),
      ultimaMensagem: m['ultima_mensagem']?.toString(),
      ultimaMensagemEm: data(m['ultima_mensagem_em']),
      naoLidas: (m['nao_lidas_usuario'] as num?)?.toInt() ?? 0,
      adminNome: m['admin_nome']?.toString(),
    );
  }
}

class MensagemSuporte {
  MensagemSuporte({
    required this.id,
    required this.autor,
    required this.conteudo,
    required this.criadoEm,
    this.autorNome,
    this.historico = false,
  });

  final int id;

  /// 'usuario' | 'admin' | 'bot' | 'sistema'
  final String autor;
  final String conteudo;
  final DateTime criadoEm;
  final String? autorNome;
  final bool historico;

  factory MensagemSuporte.fromMap(Map<String, dynamic> m) => MensagemSuporte(
    id: (m['id_mensagem'] as num).toInt(),
    autor: m['autor']?.toString() ?? 'sistema',
    conteudo: m['conteudo']?.toString() ?? '',
    criadoEm:
        DateTime.tryParse(m['criado_em']?.toString() ?? '')?.toLocal() ??
        DateTime.now(),
    autorNome: m['autor_nome']?.toString(),
    historico: m['historico'] == true,
  );
}

class SuporteService {
  SuporteService._();

  static SupabaseClient get _db => Supabase.instance.client;

  static Map<String, dynamic>? _perfilCache;

  /// Nome e tipo de conta de quem está logado (para o assistente e o
  /// atendente saberem com quem falam).
  static Future<Map<String, dynamic>> perfil() async {
    if (_perfilCache != null) return _perfilCache!;
    final uid = _db.auth.currentUser?.id;
    if (uid == null) return const {};
    try {
      final row = await _db
          .from('usuarios')
          .select('nome, tipo_conta')
          .eq('auth_id', uid)
          .maybeSingle();
      final tipo = row?['tipo_conta']?.toString().toLowerCase() ?? '';
      _perfilCache = {
        'nome': row?['nome']?.toString().split(' ').first,
        'perfil': tipo.contains('prof') || tipo.contains('empresa')
            ? 'profissional'
            : 'cliente',
      };
    } catch (_) {
      _perfilCache = const {};
    }
    return _perfilCache!;
  }

  /// Pergunta ao assistente virtual (texto ou áudio WAV).
  static Future<RespostaAssistente> perguntar({
    required List<FalaAssistente> historico,
    String? mensagem,
    List<int>? audioWav,
  }) async {
    final p = await perfil();
    try {
      final resp = await _db.functions.invoke(
        'assistente-suporte',
        body: {
          'historico': [
            for (final f in historico)
              if (!f.erro) f.toJson(),
          ],
          'mensagem': ?mensagem,
          if (audioWav != null) 'audio_base64': base64Encode(audioWav),
          if (audioWav != null) 'audio_mime': 'audio/wav',
          'nome': ?p['nome'],
          'perfil': ?p['perfil'],
        },
      );
      final data = resp.data is String
          ? jsonDecode(resp.data as String)
          : resp.data;
      return RespostaAssistente(
        resposta: data['resposta']?.toString() ?? '',
        transcricao: data['transcricao']?.toString(),
        sugerirAtendente: data['sugerir_atendente'] == true,
      );
    } on FunctionException catch (e) {
      final detalhes = e.details;
      final erro = detalhes is Map ? detalhes['erro']?.toString() : null;
      final tecnico = detalhes is Map
          ? [detalhes['codigo'], detalhes['detalhe']]
                .where((v) => v != null && '$v'.isNotEmpty)
                .join(' · ')
          : '$detalhes';
      final espera = detalhes is Map ? detalhes['aguardar_segundos'] : null;
      throw AssistenteIndisponivel(
        erro ?? 'O assistente está indisponível agora.',
        detalhe: 'HTTP ${e.status}${tecnico.isEmpty ? '' : ' · $tecnico'}',
        aguardarSegundos: espera is num ? espera.toInt() : null,
      );
    } catch (e) {
      throw AssistenteIndisponivel(
        'Não consegui falar com o assistente. Verifique sua internet.',
        detalhe: e.toString(),
      );
    }
  }

  /// Abre (ou reaproveita) o atendimento humano e devolve o id.
  static Future<int> abrirAtendimento({
    String assunto = 'Atendimento',
    String? categoria,
    List<FalaAssistente> historico = const [],
  }) async {
    final p = await perfil();
    final id = await _db.rpc(
      'suporte_abrir_atendimento',
      params: {
        'p_assunto': assunto,
        'p_categoria': categoria,
        'p_perfil': p['perfil'],
        'p_historico': [
          for (final f in historico)
            if (!f.erro) f.toJson(),
        ],
      },
    );
    return (id as num).toInt();
  }

  static Future<List<AtendimentoSuporte>> meusAtendimentos() async {
    final uid = _db.auth.currentUser?.id;
    if (uid == null) return [];
    final rows = await _db
        .from('suporte_atendimentos')
        .select()
        .eq('auth_id', uid)
        .order('criado_em', ascending: false)
        .limit(30);
    return [for (final r in rows) AtendimentoSuporte.fromMap(r)];
  }

  static Stream<AtendimentoSuporte?> atendimento(int id) {
    return _db
        .from('suporte_atendimentos')
        .stream(primaryKey: ['id_atendimento'])
        .eq('id_atendimento', id)
        .map(
          (rows) =>
              rows.isEmpty ? null : AtendimentoSuporte.fromMap(rows.first),
        );
  }

  static Stream<List<MensagemSuporte>> mensagens(int id) {
    return _db
        .from('suporte_mensagens')
        .stream(primaryKey: ['id_mensagem'])
        .eq('fk_atendimento', id)
        // O padrão do stream é decrescente: aqui o chat precisa da mais
        // antiga primeiro (a mais nova fica embaixo).
        .order('id_mensagem', ascending: true)
        .map((rows) {
          final lista = [for (final r in rows) MensagemSuporte.fromMap(r)];
          // Mensagens gravadas juntas (histórico do assistente) têm o mesmo
          // horário; o id garante a ordem em que foram enviadas.
          lista.sort((a, b) => a.id.compareTo(b.id));
          return lista;
        });
  }

  static Future<void> enviar(int idAtendimento, String texto) async {
    final p = await perfil();
    await _db.from('suporte_mensagens').insert({
      'fk_atendimento': idAtendimento,
      'autor': 'usuario',
      'autor_nome': p['nome'],
      'conteudo': texto,
    });
  }

  static Future<void> marcarLido(int id) async {
    try {
      await _db.rpc('suporte_marcar_lido', params: {'p_id': id});
    } catch (_) {}
  }

  static Future<void> encerrar(int id) async {
    await _db.rpc('suporte_encerrar_atendimento', params: {'p_id': id});
  }
}

class AssistenteIndisponivel implements Exception {
  AssistenteIndisponivel(this.mensagem, {this.detalhe, this.aguardarSegundos});
  final String mensagem;

  /// Motivo técnico (status HTTP, resposta da IA). Usado no aviso de
  /// diagnóstico da tela do assistente.
  final String? detalhe;

  /// Quanto tempo esperar antes de mandar outra mensagem (limite da IA).
  final int? aguardarSegundos;
  @override
  String toString() => mensagem;
}
