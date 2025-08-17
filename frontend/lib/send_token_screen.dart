import 'package:flutter/material.dart';
import 'package:frontend/services/blockchain_service.dart';

class SendTokenScreen extends StatefulWidget {
  const SendTokenScreen({super.key});

  @override
  State<SendTokenScreen> createState() => _SendTokenScreenState();
}

class _SendTokenScreenState extends State<SendTokenScreen> {
  final TextEditingController _recipientController = TextEditingController();
  final TextEditingController _amountController = TextEditingController();
  final BlockchainService _blockchainService = BlockchainService();
  bool _isLoading = false;
  double _tokenBalance = 0.0;

  @override
  void initState() {
    super.initState();
    _loadTokenBalance();
  }

  Future<void> _loadTokenBalance() async {
    final balance = await _blockchainService.getESLNoveloTokenBalance();
    if (mounted) {
      setState(() {
        _tokenBalance = balance ?? 0.0;
      });
    }
  }

  Future<void> _sendTokens() async {
    setState(() {
      _isLoading = true;
    });

    final recipientAddress = _recipientController.text;
    final amount = double.tryParse(_amountController.text);

    if (recipientAddress.isEmpty || amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Por favor, insira um endereço e uma quantidade válidos.')),
      );
      setState(() {
        _isLoading = false;
      });
      return;
    }

    try {
      await _blockchainService.sendESLNoveloToken(recipientAddress, amount);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tokens enviados com sucesso!')),
      );
      _recipientController.clear();
      _amountController.clear();
      _loadTokenBalance(); // Refresh balance after sending
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro: ${e.toString()}')),
      );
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
        title: const Text('Enviar ESL KWh Token'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Seu Saldo: ${_tokenBalance.toStringAsFixed(2)} ESLKWH',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _recipientController,
              decoration: const InputDecoration(
                labelText: 'Endereço do Destinatário',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _amountController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Quantidade (KWh)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 24),
            _isLoading
                ? const Center(child: CircularProgressIndicator())
                : ElevatedButton(
                    onPressed: _sendTokens,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: const Text('Enviar Tokens', style: TextStyle(fontSize: 18)),
                  ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _recipientController.dispose();
    _amountController.dispose();
    super.dispose();
  }
}
