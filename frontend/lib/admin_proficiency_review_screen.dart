import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AdminProficiencyReviewScreen extends StatefulWidget {
  const AdminProficiencyReviewScreen({super.key});

  @override
  _AdminProficiencyReviewScreenState createState() => _AdminProficiencyReviewScreenState();
}

class _AdminProficiencyReviewScreenState extends State<AdminProficiencyReviewScreen> {
  List<Map<String, dynamic>> _pendingUsers = [];
  bool _isLoading = true;
  String? _errorMessage;
  final SupabaseClient _client = Supabase.instance.client;

  @override
  void initState() {
    super.initState();
    _fetchPendingUsers();
  }

  Future<void> _fetchPendingUsers() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // Com a v2 do supabase-flutter, o `select` retorna os dados diretamente.
      // O tratamento de erros é feito com try/catch.
      final data = await _client
          .from('profiles')
          .select('id, full_name, username, proficiency_description, proficiency_status')
          .eq('proficiency_status', 'pending_review');

      // O resultado já é uma List<Map<String, dynamic>>
      setState(() {
        _pendingUsers = data;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Erro ao carregar usuários pendentes: $e';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _updateProficiencyStatus(String userId, bool approve) async {
    try {
      final newStatus = approve ? 'approved' : 'rejected';
      
      // Na v2, o `update` não retorna um objeto de resposta, ele apenas executa ou lança um erro.
      await _client
          .from('profiles')
          .update({'proficiency_status': newStatus, 'proficiency_reviewed_at': DateTime.now().toIso8601String()})
          .eq('id', userId);

      // Recarrega a lista para remover o usuário recém-revisado.
      await _fetchPendingUsers();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Usuário ${approve ? "aprovado" : "rejeitado"} com sucesso.')),
      );

    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro ao revisar proficiência: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Revisão de Proficiência (Admin)'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(_errorMessage!),
                      const SizedBox(height: 16),
                      ElevatedButton(onPressed: _fetchPendingUsers, child: const Text('Tentar Novamente')),
                    ],
                  ),
                )
              : _pendingUsers.isEmpty
                  ? const Center(child: Text('Nenhuma submissão pendente no momento.'))
                  : RefreshIndicator(
                      onRefresh: _fetchPendingUsers,
                      child: ListView.builder(
                        itemCount: _pendingUsers.length,
                        itemBuilder: (context, index) {
                          final user = _pendingUsers[index];
                          return Card(
                            margin: const EdgeInsets.all(8.0),
                            child: Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Nome: ${user['full_name'] ?? 'N/A'}', style: const TextStyle(fontWeight: FontWeight.bold)),
                                  Text('Email: ${user['username'] ?? 'N/A'}'), // Assuming username is email for now
                                  const SizedBox(height: 8),
                                  const Text('Descrição da Proficiência:', style: TextStyle(fontWeight: FontWeight.bold)),
                                  Text(user['proficiency_description'] ?? 'N/A'),
                                  const SizedBox(height: 16),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      ElevatedButton(
                                        onPressed: () => _updateProficiencyStatus(user['id'], true),
                                        style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                                        child: const Text('Aprovar'),
                                      ),
                                      const SizedBox(width: 8),
                                      ElevatedButton(
                                        onPressed: () => _updateProficiencyStatus(user['id'], false),
                                        style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                                        child: const Text('Rejeitar'),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
    );
  }
}
