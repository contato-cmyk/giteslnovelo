import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart'; // Para formatação de data

// Modelo simples para representar uma usina
class UserUsina {
  final String id;
  final String nomeUsina;

  UserUsina({required this.id, required this.nomeUsina});

  factory UserUsina.fromJson(Map<String, dynamic> json) {
    return UserUsina(
      id: json['id'],
      nomeUsina: json['nome_usina'],
    );
  }
}

class LogProductionScreen extends StatefulWidget {
  const LogProductionScreen({super.key});

  @override
  _LogProductionScreenState createState() => _LogProductionScreenState();
}

class _LogProductionScreenState extends State<LogProductionScreen> {
  final _formKey = GlobalKey<FormState>();
  List<UserUsina> _usinas = [];
  UserUsina? _selectedUsina;
  bool _isLoading = true;
  String? _errorMessage;
  DateTime? _selectedDate;

  final TextEditingController _productionController = TextEditingController();
  final TextEditingController _dateController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchUserUsinas();
  }

  Future<void> _fetchUserUsinas() async {
    try {
      final response = await _getAuthenticated('/api/usinas');

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        setState(() {
          _usinas = data.map((json) => UserUsina.fromJson(json)).toList();
          _isLoading = false;
        });
      } else {
        throw Exception('Falha ao carregar usinas (código: ${response.statusCode})');
      }
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _submitProduction() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _isLoading = true);

    try {
      final body = {
        'producao_kwh': double.parse(_productionController.text),
        'data_leitura': _dateController.text,
      };

      final response = await _postAuthenticated('/api/usinas/${_selectedUsina!.id}/producao', body);

      if (response.statusCode == 201) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Produção registrada com sucesso! A tokenização será processada.')),
        );
        Navigator.of(context).pop(); // Volta para a tela anterior
      } else {
        final errorBody = json.decode(response.body);
        throw Exception('Falha ao registrar produção: ${errorBody['error'] ?? 'Erro desconhecido'}');
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<http.Response> _getAuthenticated(String endpoint) async {
    final session = Supabase.instance.client.auth.currentSession;
    if (session == null) throw Exception('Sessão expirada.');

    final host = 'localhost'; // Assumindo web para simplicidade, pode ser adaptado como na outra tela
    final baseUrl = "http://$host:3000";

    return http.get(
      Uri.parse('$baseUrl$endpoint'),
      headers: {
        'Authorization': 'Bearer ${session.accessToken}',
      },
    );
  }

  Future<http.Response> _postAuthenticated(String endpoint, Map<String, dynamic> body) async {
    final session = Supabase.instance.client.auth.currentSession;
    if (session == null) throw Exception('Sessão expirada.');

    final host = 'localhost';
    final baseUrl = "http://$host:3000";

    return http.post(
      Uri.parse('$baseUrl$endpoint'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ${session.accessToken}',
      },
      body: json.encode(body),
    );
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
        _dateController.text = DateFormat('yyyy-MM-dd').format(picked);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Registrar Produção de Energia'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? Center(child: Text(_errorMessage!))
              : Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_usinas.isEmpty)
                          const Center(
                            child: Text('Você ainda não possui usinas cadastradas.'),
                          )
                        else
                          DropdownButtonFormField<UserUsina>(
                            value: _selectedUsina,
                            decoration: const InputDecoration(labelText: 'Selecione a Usina'),
                            items: _usinas.map((usina) {
                              return DropdownMenuItem<UserUsina>(
                                value: usina,
                                child: Text(usina.nomeUsina),
                              );
                            }).toList(),
                            onChanged: (UserUsina? newValue) {
                              setState(() {
                                _selectedUsina = newValue;
                              });
                            },
                            validator: (value) => value == null ? 'Selecione uma usina' : null,
                          ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _productionController,
                          decoration: const InputDecoration(labelText: 'Produção (kWh)'),
                          keyboardType: TextInputType.number,
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Insira a produção';
                            }
                            if (double.tryParse(value) == null) {
                              return 'Insira um número válido';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _dateController,
                          decoration: const InputDecoration(
                            labelText: 'Data da Leitura',
                            suffixIcon: Icon(Icons.calendar_today),
                          ),
                          readOnly: true,
                          onTap: () => _selectDate(context),
                          validator: (value) => value == null || value.isEmpty ? 'Selecione a data' : null,
                        ),
                        const SizedBox(height: 32),
                        ElevatedButton(
                          onPressed: _selectedUsina == null ? null : _submitProduction,
                          child: const Text('Registrar e Tokenizar'),
                        ),
                      ],
                    ),
                  ),
                ),
    );
  }
}
