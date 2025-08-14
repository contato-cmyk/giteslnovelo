import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:frontend/services/auth_service.dart';

class AdminProficiencyReviewScreen extends StatefulWidget {
  const AdminProficiencyReviewScreen({super.key});

  @override
  _AdminProficiencyReviewScreenState createState() => _AdminProficiencyReviewScreenState();
}

class _AdminProficiencyReviewScreenState extends State<AdminProficiencyReviewScreen> {
  List<dynamic> _pendingUsers = [];
  bool _isLoading = true;
  String? _errorMessage;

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
      final token = await AuthService.getToken();
      if (token == null) {
        setState(() {
          _errorMessage = 'Você não está autenticado. Por favor, faça login novamente.';
          _isLoading = false;
        });
        return;
      }

      final response = await http.get(
        Uri.parse('http://localhost:3000/proficiency/pending-proficiencies'), // Adjust URL as needed
        headers: {
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        setState(() {
          _pendingUsers = json.decode(response.body);
        });
      } else {
        final errorData = json.decode(response.body);
        setState(() {
          _errorMessage = errorData['error'] ?? 'Erro ao carregar usuários pendentes.';
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Erro de conexão: $e';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _reviewProficiency(String userId, bool approve) async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final token = await AuthService.getToken();
      if (token == null) {
        setState(() {
          _errorMessage = 'Você não está autenticado. Por favor, faça login novamente.';
          _isLoading = false;
        });
        return;
      }

      final String endpoint = approve
          ? 'http://localhost:3000/proficiency/approve-proficiency/$userId'
          : 'http://localhost:3000/proficiency/reject-proficiency/$userId';

      final response = await http.post(
        Uri.parse(endpoint),
        headers: {
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Proficiência do usuário ${approve ? 'aprovada' : 'rejeitada'} com sucesso!')),
        );
        _fetchPendingUsers(); // Refresh the list
      } else {
        final errorData = json.decode(response.body);
        setState(() {
          _errorMessage = errorData['error'] ?? 'Erro ao revisar proficiência.';
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Erro de conexão: $e';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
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
              ? Center(child: Text(_errorMessage!))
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
                                  Text('Nome: ${user['nome']}', style: const TextStyle(fontWeight: FontWeight.bold)),
                                  Text('Email: ${user['email']}'),
                                  const SizedBox(height: 8),
                                  const Text('Descrição da Proficiência:', style: TextStyle(fontWeight: FontWeight.bold)),
                                  Text(user['proficiency_description'] ?? 'N/A'),
                                  const SizedBox(height: 16),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      ElevatedButton(
                                        onPressed: () => _reviewProficiency(user['id'], true),
                                        style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                                        child: const Text('Aprovar'),
                                      ),
                                      const SizedBox(width: 8),
                                      ElevatedButton(
                                        onPressed: () => _reviewProficiency(user['id'], false),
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
      floatingActionButton: FloatingActionButton(
        onPressed: _fetchPendingUsers,
        child: const Icon(Icons.refresh),
      ),
    );
  }
}
