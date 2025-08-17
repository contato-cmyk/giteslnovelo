
import 'package:supabase_flutter/supabase_flutter.dart';

class UsinaService {
  final SupabaseClient _client = Supabase.instance.client;

  Future<void> registrarUsina({
    required String nomeUsina,
    required double capacidadeKwp,
    required double latitude,
    required double longitude,
    String? dataInstalacao,
    String? fabricanteModulo,
    String? modeloModulo,
    int? quantidadeModulos,
    double? potenciaModuloUnitarioWp,
    String? fabricanteInversor,
    String? modeloInversor,
    int? quantidadeInversores,
    String? resultadosComissionamento,
    String? dataComissionamento,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw Exception('Usuário não autenticado.');
    }

    await _client.from('UsinaFotovoltaica').insert({
      'proprietario_id': user.id,
      'nome_usina': nomeUsina,
      'capacidade_kwp': capacidadeKwp,
      'latitude': latitude,
      'longitude': longitude,
      'data_instalacao': dataInstalacao,
      'fabricante_modulo': fabricanteModulo,
      'modelo_modulo': modeloModulo,
      'quantidade_modulos': quantidadeModulos,
      'potencia_modulo_unitario_wp': potenciaModuloUnitarioWp,
      'fabricante_inversor': fabricanteInversor,
      'modelo_inversor': modeloInversor,
      'quantidade_inversores': quantidadeInversores,
      'resultados_comissionamento': resultadosComissionamento,
      'data_comissionamento': dataComissionamento,
    });
  }

  Future<Map<String, dynamic>?> getUsinaSummary() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return null;
    }

    final response = await _client
        .from('UsinaFotovoltaica')
        .select('id, capacidade_kwp')
        .eq('proprietario_id', user.id);


    final usinas = response as List<dynamic>;
    final totalUsinas = usinas.length;
    final totalKwp = usinas.fold(0.0, (sum, usina) => sum + usina['capacidade_kwp']);
    final valuation = totalKwp * 1000;

    return {
      'totalUsinas': totalUsinas,
      'valuation': valuation,
    };
  }

  Future<List<Map<String, dynamic>>> getUsinas() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw Exception('Usuário não autenticado.');
    }

    final response = await _client
        .from('UsinaFotovoltaica')
        .select('id, nome_usina')
        .eq('proprietario_id', user.id);

    return (response as List<dynamic>).cast<Map<String, dynamic>>();
  }
}
