import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/usina_service.dart';
import '../services/recovery_service.dart';

class CreateRecoveryRequestScreen extends StatefulWidget {
  const CreateRecoveryRequestScreen({Key? key}) : super(key: key);

  @override
  _CreateRecoveryRequestScreenState createState() =>
      _CreateRecoveryRequestScreenState();
}

class _CreateRecoveryRequestScreenState
    extends State<CreateRecoveryRequestScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usinaService = UsinaService();
  final _recoveryService = RecoveryService();
  bool _isLoading = true;
  List<Map<String, dynamic>> _usinas = [];
  String? _selectedUsinaId;
  String? _errorMessage;

  final _investmentNeededController = TextEditingController();
  final _lossJustificationController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadUsinas();
  }

  @override
  void dispose() {
    _investmentNeededController.dispose();
    _lossJustificationController.dispose();
    super.dispose();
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
    if (_formKey.currentState?.validate() != true) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final investmentNeeded = double.parse(_investmentNeededController.text.replaceAll('.', '').replaceAll(',', '.'));
      await _recoveryService.createRecoveryRequest(
        _selectedUsinaId!,
        investmentNeeded,
        _lossJustificationController.text,
      );
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Solicitação de recuperação criada com sucesso!')),
      );
      Navigator.of(context).pop();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro: $e')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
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
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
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
                              child: Text(usina['nome_usina'] ?? 'Nome não disponível'),
                            );
                          }).toList(),
                          validator: (value) =>
                              value == null ? 'Por favor, selecione uma usina.' : null,
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _investmentNeededController,
                          decoration: const InputDecoration(
                            labelText: 'Valor do Investimento Necessário (R\$)',
                            border: OutlineInputBorder(),
                          ),
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            // TODO: Add a currency formatter for better UX
                          ],
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Por favor, insira o valor do investimento.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _lossJustificationController,
                          decoration: const InputDecoration(
                            labelText: 'Justificativa (Prejuízo Estimado)',
                            hintText: 'Ex: Perda de R\$X em 10 anos por baixa eficiência.',
                            border: OutlineInputBorder(),
                          ),
                          maxLines: 5,
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Por favor, insira a justificativa.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 24),
                        ElevatedButton(
                          onPressed: _isLoading ? null : _createRecoveryRequest,
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                          ),
                          child: _isLoading
                              ? const CircularProgressIndicator(color: Colors.white)
                              : const Text('Criar Solicitação'),
                        ),
                      ],
                    ),
                  ),
                ),
    );
  }
}
