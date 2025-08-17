import 'package:flutter/material.dart';
import './services/recovery_service.dart';

class RecoveryRequestDetailsScreen extends StatefulWidget {
  final String requestId;

  const RecoveryRequestDetailsScreen({Key? key, required this.requestId}) : super(key: key);

  @override
  _RecoveryRequestDetailsScreenState createState() => _RecoveryRequestDetailsScreenState();
}

class _RecoveryRequestDetailsScreenState extends State<RecoveryRequestDetailsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _descriptionController = TextEditingController();
  final _estimatedValueController = TextEditingController();
  final _recoveryService = RecoveryService();

  bool _isLoading = true;
  Map<String, dynamic>? _requestDetails;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadRequestDetails();
  }

  Future<void> _loadRequestDetails() async {
    try {
      final details = await _recoveryService.getRecoveryRequestDetails(widget.requestId);
      setState(() {
        _requestDetails = details;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Erro ao carregar detalhes da solicitação: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _submitProposal() async {
    if (_formKey.currentState!.validate()) {
      final description = _descriptionController.text;
      final estimatedValue = double.tryParse(_estimatedValueController.text);

      try {
        await _recoveryService.submitProposal(widget.requestId, description, estimatedValue);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Proposta enviada com sucesso!')),
        );
        Navigator.of(context).pop();
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao enviar proposta: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detalhes da Solicitação'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? Center(child: Text(_errorMessage!))
              : Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: ListView(
                    children: [
                      const Text('Detalhes da Usina:', style: TextStyle(fontWeight: FontWeight.bold)),
                      Text('Nome da Usina: ${_requestDetails!['nome_usina']}'),
                      Text('Capacidade: ${_requestDetails!['capacidade_kwp']} kWp'),
                      const SizedBox(height: 20),
                      const Text('Enviar Proposta:', style: TextStyle(fontWeight: FontWeight.bold)),
                      Form(
                        key: _formKey,
                        child: Column(
                          children: [
                            TextFormField(
                              controller: _descriptionController,
                              decoration: const InputDecoration(labelText: 'Descrição da Proposta'),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Por favor, insira a descrição';
                                }
                                return null;
                              },
                            ),
                            TextFormField(
                              controller: _estimatedValueController,
                              decoration: const InputDecoration(labelText: 'Valor Estimado'),
                              keyboardType: TextInputType.number,
                            ),
                            const SizedBox(height: 20),
                            ElevatedButton(
                              onPressed: _submitProposal,
                              child: const Text('Enviar Proposta'),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
    );
  }
}
