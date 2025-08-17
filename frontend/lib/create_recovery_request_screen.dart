import 'package:flutter/material.dart';
import '../services/usina_service.dart';
import '../services/recovery_service.dart';

class CreateRecoveryRequestScreen extends StatefulWidget {
  const CreateRecoveryRequestScreen({Key? key}) : super(key: key);

  @override
  _CreateRecoveryRequestScreenState createState() => _CreateRecoveryRequestScreenState();
}

class _CreateRecoveryRequestScreenState extends State<CreateRecoveryRequestScreen> {
  final _usinaService = UsinaService();
  final _recoveryService = RecoveryService();
  bool _isLoading = true;
  List<Map<String, dynamic>> _usinas = [];
  String? _selectedUsinaId;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadUsinas();
  }

  Future<void> _loadUsinas() async {
    try {
      final usinas = await _usinaService.getUsinas();
      setState(() {
        _usinas = usinas;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _createRecoveryRequest() async {
    if (_selectedUsinaId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Por favor, selecione uma usina.')),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      await _recoveryService.createRecoveryRequest(_selectedUsinaId!);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Solicitação de recuperação criada com sucesso!')),
      );
      Navigator.of(context).pop();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro: $e')),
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
        title: const Text('Criar Solicitação de Recuperação'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? Center(child: Text(_errorMessage!))
              : Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                      DropdownButtonFormField<String>(
                        value: _selectedUsinaId,
                        hint: const Text('Selecione uma usina'),
                        onChanged: (value) {
                          setState(() {
                            _selectedUsinaId = value;
                          });
                        },
                        items: _usinas.map((usina) {
                          return DropdownMenuItem<String>(
                            value: usina['id'] as String,
                            child: Text(usina['nome_usina']),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 20),
                      ElevatedButton(
                        onPressed: _createRecoveryRequest,
                        child: const Text('Criar Solicitação'),
                      ),
                    ],
                  ),
                ),
    );
  }
}