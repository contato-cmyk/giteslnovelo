
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../services/auth_service.dart';

class DatabookScreen extends StatefulWidget {
  final String usinaId;
  final String usinaNome;

  const DatabookScreen({super.key, required this.usinaId, required this.usinaNome});

  @override
  State<DatabookScreen> createState() => _DatabookScreenState();
}

class _DatabookScreenState extends State<DatabookScreen> {
  // Lista de itens do checklist do Databook
  final List<Map<String, dynamic>> _checklistItems = [
    {'title': 'Nota Fiscal do Gerador', 'isCompleted': false},
    {'title': 'Projeto Técnico (ART)', 'isCompleted': false},
    {'title': 'Comprovante de Conexão com a Rede', 'isCompleted': false},
    {'title': 'Fotos e Vídeos da Instalação', 'isCompleted': false},
    {'title': 'Certificados de Equipamentos', 'isCompleted': false},
  ];

  bool _isLoading = false;

  double get _progress {
    final completedCount = _checklistItems.where((item) => item['isCompleted'] == true).length;
    return completedCount / _checklistItems.length;
  }

  int get _score {
    return (_progress * 100).toInt();
  }

  Future<void> _saveDatabook() async {
    setState(() {
      _isLoading = true;
    });

    final token = await AuthService.getToken();
    if (token == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Você não está autenticado.')),
      );
      setState(() {
        _isLoading = false;
      });
      return;
    }

    final url = Uri.parse('http://localhost:3000/usinas/${widget.usinaId}/databook');

    try {
      final response = await http.put(
        url,
        headers: {
          'Content-Type': 'application/json; charset=UTF-8',
          'Authorization': 'Bearer $token',
        },
        body: json.encode({
          'documentos_databook': _checklistItems,
          'pontuacao_databook': _score,
        }),
      );

      if (response.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Databook salvo com sucesso!')),
        );
        // Opcional: navegar para outra tela ou fechar esta.
        Navigator.of(context).pop(); // Volta para a tela anterior
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao salvar o databook: ${response.body}')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro de conexão: $e')),
      );
    }

    setState(() {
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Databook da Usina: ${widget.usinaNome}'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Complete o checklist para o Databook da sua usina:',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            LinearProgressIndicator(
              value: _progress,
              backgroundColor: Colors.grey[300],
              color: Colors.green,
            ),
            const SizedBox(height: 10),
            Text(
              '${(_progress * 100).toStringAsFixed(0)}% Completo',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 20),
            Expanded(
              child: ListView.builder(
                itemCount: _checklistItems.length,
                itemBuilder: (context, index) {
                  return CheckboxListTile(
                    title: Text(_checklistItems[index]['title']),
                    value: _checklistItems[index]['isCompleted'],
                    onChanged: (bool? newValue) {
                      setState(() {
                        _checklistItems[index]['isCompleted'] = newValue!;
                      });
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 20),
            _isLoading
                ? const Center(child: CircularProgressIndicator())
                : ElevatedButton(
                    onPressed: _saveDatabook,
                    child: const Text('Salvar Databook'),
                  ),
          ],
        ),
      ),
    );
  }
}
