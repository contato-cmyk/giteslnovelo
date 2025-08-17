import 'package:supabase_flutter/supabase_flutter.dart';

class RecoveryService {
  final SupabaseClient _client = Supabase.instance.client;

  Future<List<Map<String, dynamic>>> getRecoveryRequests() async {
    final response = await _client
        .from('RecoveryRequests')
        .select('*, UsinaFotovoltaica(nome_usina, capacidade_kwp, latitude, longitude)')
        .eq('status', 'open');

    return (response as List<dynamic>).cast<Map<String, dynamic>>();
  }

  Future<Map<String, dynamic>> getRecoveryRequestDetails(String requestId) async {
    final response = await _client
        .from('RecoveryRequests')
        .select('*, UsinaFotovoltaica(*)')
        .eq('id', requestId)
        .single();

    return response as Map<String, dynamic>;
  }

  Future<void> submitProposal(String requestId, String description, double? estimatedValue) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw Exception('Usuário não autenticado.');
    }

    final providerResponse = await _client
        .from('ServiceProviders')
        .select('id')
        .eq('user_id', user.id)
        .single();

    final providerId = providerResponse['id'];

    await _client.from('Proposals').insert({
      'request_id': requestId,
      'provider_id': providerId,
      'description': description,
      'estimated_value': estimatedValue,
    });
  }

  Future<List<Map<String, dynamic>>> getProposals(String requestId) async {
    final response = await _client
        .from('Proposals')
        .select('*, ServiceProviders(company_name)')
        .eq('request_id', requestId);

    return (response as List<dynamic>).cast<Map<String, dynamic>>();
  }

  Future<void> acceptProposal(String proposalId) async {
    await _client.rpc('accept_proposal', params: {'p_proposal_id': proposalId});
  }

  Future<void> createRecoveryRequest(String usinaId) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw Exception('Usuário não autenticado.');
    }

    await _client.from('RecoveryRequests').insert({
      'usina_id': usinaId,
      'requester_id': user.id,
    });
  }

  Future<List<Map<String, dynamic>>> getOpenRecoveryRequests() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw Exception('Usuário não autenticado.');
    }

    final response = await _client
        .from('RecoveryRequests')
        .select('id')
        .eq('requester_id', user.id)
        .eq('status', 'open');

    return (response as List<dynamic>).cast<Map<String, dynamic>>();
  }
}
