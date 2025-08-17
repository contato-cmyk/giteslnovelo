import 'package:supabase_flutter/supabase_flutter.dart';

class BlockchainService {
  final SupabaseClient _client = Supabase.instance.client;

  Future<double?> getESLNoveloTokenBalance() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return null;
    }
    try {
      // Na v2, `select().single()` retorna o objeto Map diretamente ou lança um erro.
      final data = await _client
          .from('user_tokens')
          .select('balance')
          .eq('user_id', user.id)
          .single();

      return (data['balance'] as num).toDouble();
    } catch (e) {
      print('Erro ao carregar saldo do token: $e');
      return null;
    }
  }

  Future<bool> sendESLNoveloToken(String recipientEmail, double amount) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw Exception('Usuário não autenticado.');
    }

    try {
      // Encontra o ID do usuário destinatário pelo email
      final recipientData = await _client
          .from('profiles')
          .select('id')
          .eq('username', recipientEmail) // Assumindo que username é o email
          .single();

      final recipientUserId = recipientData['id'];

      // Chama a função SQL transfer_tokens
      await _client.rpc('transfer_tokens', params: {
        'p_from_user_id': user.id,
        'p_to_user_id': recipientUserId,
        'p_amount': amount,
      });

      return true;
    } catch (e) {
      print('Erro ao enviar tokens: $e');
      // Lança a exceção para que a UI possa tratá-la
      throw Exception('Falha ao enviar tokens: ${e.toString()}');
    }
  }

  // Para tokenização interna, o histórico de transações exigiria uma tabela de log dedicada.
  // Por enquanto, retornaremos uma lista vazia ou simplificaremos.
  Future<List<dynamic>?> getESLNoveloTransactionHistory() async {
    // TODO: Implementar uma tabela de log de transações no Supabase para um histórico adequado
    return []; // Retornando lista vazia por enquanto
  }
}