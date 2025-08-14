import 'package:flutter/material.dart';
import 'package:frontend/services/blockchain_service.dart';
import 'package:intl/intl.dart';

class TransactionHistoryScreen extends StatefulWidget {
  const TransactionHistoryScreen({super.key});

  @override
  State<TransactionHistoryScreen> createState() => _TransactionHistoryScreenState();
}

class _TransactionHistoryScreenState extends State<TransactionHistoryScreen> {
  final BlockchainService _blockchainService = BlockchainService();
  List<dynamic> _transactions = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchTransactionHistory();
  }

  Future<void> _fetchTransactionHistory() async {
    try {
      final history = await _blockchainService.getESLNoveloTransactionHistory();
      if (history != null) {
        setState(() {
          _transactions = history;
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro ao carregar histórico de transações: \$e')),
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
        title: const Text('Histórico de Transações'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _transactions.isEmpty
              ? const Center(child: Text('Nenhuma transação encontrada.'))
              : ListView.builder(
                  padding: const EdgeInsets.all(8.0),
                  itemCount: _transactions.length,
                  itemBuilder: (context, index) {
                    final transaction = _transactions[index];
                    final isSent = transaction['type'] == 'sent';
                    final icon = isSent ? Icons.arrow_upward : Icons.arrow_downward;
                    final color = isSent ? Colors.red : Colors.green;

                    return Card(
                      margin: const EdgeInsets.symmetric(vertical: 4.0),
                      child: ListTile(
                        leading: Icon(icon, color: color),
                        title: Text(
                          '${isSent ? 'Enviado para' : 'Recebido de'}: ${transaction['to'] == '0x0000000000000000000000000000000000000000' ? 'Contrato' : (isSent ? transaction['to'] : transaction['from'])}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Quantidade: ${transaction['amount']} ESLKWH'),
                            Text('Data: ${DateFormat('dd/MM/yyyy HH:mm').format(DateTime.parse(transaction['timestamp']))}'),
                            Text('Hash: ${transaction['hash'].substring(0, 10)}...'),
                          ],
                        ),
                        isThreeLine: true,
                      ),
                    );
                  },
                ),
    );
  }
}
