import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:frontend/services/auth_service.dart';

class BlockchainService {
  final String _baseUrl = 'http://localhost:3000/api'; // Ajuste conforme a URL do seu backend

  Future<double?> getESLNoveloTokenBalance() async {
    final token = await AuthService.getToken();
    if (token == null) {
      print('Token de autenticação não encontrado.');
      return null;
    }

    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/token-balance'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return double.tryParse(data['tokenBalance'].toString());
      } else {
        print('Falha ao carregar saldo do token: ${response.statusCode} ${response.body}');
        return null;
      }
    } catch (e) {
      print('Erro ao conectar com o serviço de blockchain: $e');
      return null;
    }
  }

  Future<bool> sendESLNoveloToken(String recipientAddress, double amount) async {
    final token = await AuthService.getToken();
    if (token == null) {
      print('Token de autenticação não encontrado.');
      return false;
    }

    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/send-token'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: json.encode({
          'recipientAddress': recipientAddress,
          'amount': amount,
        }),
      );

      if (response.statusCode == 200) {
        print('Tokens enviados com sucesso: ${response.body}');
        return true;
      } else {
        print('Falha ao enviar tokens: ${response.statusCode} ${response.body}');
        return false;
      }
    } catch (e) {
      print('Erro ao enviar tokens: $e');
      return false;
    }
  }

  Future<List<dynamic>?> getESLNoveloTransactionHistory() async {
    final token = await AuthService.getToken();
    if (token == null) {
      print('Token de autenticação não encontrado.');
      return null;
    }

    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/transaction-history'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data['transactionHistory'];
      } else {
        print('Falha ao carregar histórico de transações: ${response.statusCode} ${response.body}');
        return null;
      }
    } catch (e) {
      print('Erro ao conectar com o serviço de histórico de transações: $e');
      return null;
    }
  }
}
