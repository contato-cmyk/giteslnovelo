
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:frontend/services/auth_service.dart'; // Importa o AuthService para pegar o token

class UsinaService {
  static const String _baseUrl = 'http://localhost:3000'; // Base URL do seu backend

  Future<bool> registrarUsina({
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
    final token = await AuthService.getToken();
    if (token == null) {
      print('Token não encontrado. Usuário não autenticado.');
      return false;
    }

    final response = await http.post(
      Uri.parse('$_baseUrl/usinas'),
      headers: <String, String>{
        'Content-Type': 'application/json; charset=UTF-8',
        'Authorization': 'Bearer $token', // Envia o token no cabeçalho
      },
      body: jsonEncode(<String, dynamic>{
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
      }),
    );

    if (response.statusCode == 201) {
      print('Usina registrada com sucesso!');
      return true;
    } else {
      print('Falha ao registrar usina: ${response.body}');
      return false;
    }
  }

  Future<Map<String, dynamic>?> getUsinaSummary() async {
    final token = await AuthService.getToken();
    if (token == null) {
      print('Token não encontrado. Usuário não autenticado.');
      return null;
    }

    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/usinas/summary'),
        headers: <String, String>{
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        print('Falha ao obter resumo das usinas: ${response.body}');
        return null;
      }
    } catch (e) {
      print('Erro de conexão ao obter resumo das usinas: $e');
      return null;
    }
  }
}
