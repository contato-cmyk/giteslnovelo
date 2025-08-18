import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/recovery_service.dart';

class InvestmentPlansScreen extends StatefulWidget {
  const InvestmentPlansScreen({Key? key}) : super(key: key);

  @override
  _InvestmentPlansScreenState createState() => _InvestmentPlansScreenState();
}

class _InvestmentPlansScreenState extends State<InvestmentPlansScreen> {
  final RecoveryService _recoveryService = RecoveryService();
  late Future<List<Map<String, dynamic>>> _plansFuture;

  @override
  void initState() {
    super.initState();
    _plansFuture = _recoveryService.getRecoveryPlans();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Planos de Investimento'),
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _plansFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Erro ao carregar planos: ${snapshot.error}'));
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('Nenhum plano de investimento disponível no momento.'));
          }

          final plans = snapshot.data!;
          final currencyFormat = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');

          return ListView.builder(
            padding: const EdgeInsets.all(8.0),
            itemCount: plans.length,
            itemBuilder: (context, index) {
              final plan = plans[index];
              final currentValue = (plan['current_value'] ?? 0.0).toDouble();
              final targetValue = (plan['target_value'] ?? 0.0).toDouble();
              final progress = targetValue > 0 ? currentValue / targetValue : 0.0;

              return Card(
                elevation: 4,
                margin: const EdgeInsets.symmetric(vertical: 8.0),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        plan['usina_fotovoltaica']?['nome_usina'] ?? 'Nome da Usina Indisponível',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${plan['usina_fotovoltaica']?['cidade'] ?? 'Cidade'} - ${plan['usina_fotovoltaica']?['estado'] ?? 'Estado'}',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Justificativa para o Investimento:',
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text(plan['loss_justification'] ?? 'Não informado'),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Meta: ${currencyFormat.format(targetValue)}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          Text(
                            '${(progress * 100).toStringAsFixed(1)}% atingido',
                            style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      LinearProgressIndicator(
                        value: progress,
                        minHeight: 10,
                      ),
                      const SizedBox(height: 16),
                      Align(
                        alignment: Alignment.centerRight,
                        child: ElevatedButton(
                          onPressed: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Fluxo de investimento ainda não implementado.')),
                            );
                          },
                          child: const Text('Investir Agora'),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}