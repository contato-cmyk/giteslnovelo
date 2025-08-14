import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:frontend/services/auth_service.dart'; // Assuming AuthService is in services folder

class ProficiencySubmissionScreen extends StatefulWidget {
  const ProficiencySubmissionScreen({super.key});

  @override
  _ProficiencySubmissionScreenState createState() => _ProficiencySubmissionScreenState();
}

class _ProficiencySubmissionScreenState extends State<ProficiencySubmissionScreen> {
  final TextEditingController _descriptionController = TextEditingController();
  bool _isLoading = false;
  String? _errorMessage;
  String? _successMessage;

  Future<void> _submitProficiency() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _successMessage = null;
    });

    final String description = _descriptionController.text.trim();

    if (description.isEmpty) {
      setState(() {
        _errorMessage = 'Por favor, descreva sua usina com base no databook.';
        _isLoading = false;
      });
      return;
    }

    try {
      final token = await AuthService.getToken();
      if (token == null) {
        setState(() {
          _errorMessage = 'Você não está autenticado. Por favor, faça login novamente.';
          _isLoading = false;
        });
        // Optionally navigate to login screen
        return;
      }

      final response = await http.post(
        Uri.parse('http://localhost:3000/proficiency/submit-proficiency'), // Adjust URL as needed
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: json.encode({'description': description}),
      );

      if (response.statusCode == 200) {
        setState(() {
          _successMessage = 'Sua descrição foi enviada para revisão. Você será notificado sobre o status.';
        });
        // Optionally navigate to a pending screen or show a dialog
      } else {
        final errorData = json.decode(response.body);
        setState(() {
          _errorMessage = errorData['error'] ?? 'Erro ao enviar a descrição de proficiência.';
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
        title: const Text('Avaliação de Proficiência'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Para ter acesso completo às funcionalidades de gestão de usinas, por favor, descreva sua usina fotovoltaica com base no databook, abordando os seguintes pontos:',
              style: TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 10),
            const Text(
              '''- Situação atual
- Configuração das strings
- Nível de PR contratado
- Nível de PR mensurado
- Código do documento de comissionamento
- Quantidade de paradas inesperadas
- Quantidade de paradas programadas''',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
            ),
              const SizedBox(height: 20),
            TextField(
              controller: _descriptionController,
              maxLines: 10,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                labelText: 'Sua descrição da usina',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 20),
            _errorMessage != null
                ? Text(
                    _errorMessage!,
                    style: const TextStyle(color: Colors.red),
                  )
                : const SizedBox.shrink(),
            _successMessage != null
                ? Text(
                    _successMessage!,
                    style: const TextStyle(color: Colors.green),
                  )
                : const SizedBox.shrink(),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _isLoading ? null : _submitProficiency,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: _isLoading
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text('Enviar para Revisão', style: TextStyle(fontSize: 18)),
            ),
            const SizedBox(height: 20),
            const Text(
              'Enquanto sua proficiência não for aprovada, você terá acesso apenas à Calculadora de Investimento.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, fontStyle: FontStyle.italic),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pushNamed(context, '/investment_calculator');
              },
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: const Text('Ir para Calculadora de Investimento', style: TextStyle(fontSize: 18)),
            ),
          ],
        ),
      ),
    );
  }
}
