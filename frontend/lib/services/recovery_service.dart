import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

class RecoveryService {
  final SupabaseClient _client = Supabase.instance.client;
  final String _edgeFunctionUrl = 'https://negflugekarwfgcjabgh.supabase.co/functions/v1/recovery-flow';
  
  // Chave pública do Supabase, necessária para chamadas de API via HTTP
  final String _apiKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im5lZ2ZsdWdla2Fyd2ZnY2phYmdoIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTUyODY2NjEsImV4cCI6MjA3MDg2MjY2MX0.26l2AxQME8bmSz-I2ZWMTc9MLv17VT-bH1yWB0xx8jQ';

  // Nova função que consome a Edge Function
  Future<List<Map<String, dynamic>>> getRecoveryPlans() async {
    final token = _client.auth.currentSession?.accessToken;
    if (token == null) {
      throw Exception('Sessão de usuário inválida.');
    }

    final response = await http.get(
      Uri.parse(_edgeFunctionUrl),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
        'apikey': _apiKey,
      },
    );

    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(utf8.decode(response.bodyBytes));
      return data.cast<Map<String, dynamic>>();
    } else {
      final errorBody = jsonDecode(response.body);
      throw Exception('Falha ao carregar os planos de recuperação: ${errorBody['error']}');
    }
  }

  // --- Funções antigas restauradas para a aplicação compilar ---

  Future<void> createRecoveryRequest(String usinaId, double investmentNeeded, String lossJustification) async {
    final user = _client.auth.currentUser;
    if (user == null) throw Exception('Usuário não autenticado.');
    await _client.from('recovery_requests').insert({
      'usina_id': usinaId,
      'requester_id': user.id,
      'investment_needed': investmentNeeded,
      'loss_justification': lossJustification,
    });
  }

  Future<List<Map<String, dynamic>>> getOpenRecoveryRequests() async {
    final user = _client.auth.currentUser;
    if (user == null) throw Exception('Usuário não autenticado.');
    final response = await _client.from('recovery_requests').select('id').eq('requester_id', user.id).eq('status', 'open');
    return (response as List<dynamic>).cast<Map<String, dynamic>>();
  }

  Future<List<Map<String, dynamic>>> getRecoveryRequests() async {
    final response = await _client.from('recovery_requests').select('*, usina_fotovoltaica(nome_usina)').eq('status', 'open');
    return (response as List<dynamic>).cast<Map<String, dynamic>>();
  }

  Future<Map<String, dynamic>> getRecoveryRequestDetails(String requestId) async {
    return await _client.from('recovery_requests').select('*, usina_fotovoltaica(*)').eq('id', requestId).single();
  }

  Future<void> submitProposal(String requestId, String description, double? estimatedValue) async {
    final user = _client.auth.currentUser;
    if (user == null) throw Exception('Usuário não autenticado.');
    final providerResponse = await _client.from('service_providers').select('id').eq('user_id', user.id).single();
    final providerId = providerResponse['id'];
    await _client.from('proposals').insert({
      'request_id': requestId,
      'provider_id': providerId,
      'description': description,
      'estimated_value': estimatedValue,
    });
  }

  Future<List<Map<String, dynamic>>> getProposals(String requestId) async {
    final response = await _client.from('proposals').select('*, service_providers(company_name)').eq('request_id', requestId);
    return (response as List<dynamic>).cast<Map<String, dynamic>>();
  }

  Future<void> acceptProposal(String proposalId) async {
    await _client.rpc('accept_proposal', params: {'p_proposal_id': proposalId});
  }
}