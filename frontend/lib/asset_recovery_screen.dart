import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'services/recovery_service.dart';

class AssetRecoveryScreen extends StatefulWidget {
  const AssetRecoveryScreen({Key? key}) : super(key: key);

  @override
  _AssetRecoveryScreenState createState() => _AssetRecoveryScreenState();
}

class _AssetRecoveryScreenState extends State<AssetRecoveryScreen> {
  final RecoveryService _recoveryService = RecoveryService();
  // late Future<List<dynamic>> _recoveryPlansFuture; // Commented out

  @override
  void initState() {
    super.initState();
    // _loadRecoveryPlans(); // Commented out
  }

  // void _loadRecoveryPlans() { // Commented out
  //   setState(() {
  //     _recoveryPlansFuture = _recoveryService.getRecoveryPlans();
  //   });
  // }

  // void _showInvestDialog(String planId, double valorEstimado, double valorArrecadado) { // Commented out
  //   final _investmentController = TextEditingController();
  //   final _formKey = GlobalKey<FormState>();

  //   showDialog(
  //     context: context,
  //     builder: (context) {
  //       return AlertDialog(
  //         title: const Text('Investir no Plano'),
  //         content: Form(
  //           key: _formKey,
  //           child: Column(
  //             mainAxisSize: MainAxisSize.min,
  //             children: [
  //               Text('Meta: ${NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$').format(valorEstimado)}'),
  //               Text('Arrecadado: ${NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$').format(valorArrecadado)}'),
  //               const SizedBox(height: 20),
  //               TextFormField(
  //                 controller: _investmentController,
  //                 keyboardType: const TextInputType.numberWithOptions(decimal: true),
  //                 decoration: const InputDecoration(
  //                   labelText: 'Valor do Investimento (R\$)',
  //                   border: OutlineInputBorder(),
  //                 ),
  //                 validator: (value) {
  //                   if (value == null || value.isEmpty) {
  //                     return 'Por favor, insira um valor.';
  //                   }
  //                   final amount = double.tryParse(value.replaceAll('.', '').replaceAll(',', '.'));
  //                   if (amount == null || amount <= 0) {
  //                     return 'O valor deve ser positivo.';
  //                   }
  //                   if (amount > (valorEstimado - valorArrecadado)) {
  //                     return 'O valor ultrapassa a meta restante.';
  //                   }
  //                   return null;
  //                 },
  //               ),
  //             ],
  //           ),
  //         ),
  //         actions: [
  //           TextButton(
  //             onPressed: () => Navigator.of(context).pop(),
  //             child: const Text('Cancelar'),
  //           ),
  //           ElevatedButton(
  //             onPressed: () async {
  //               if (_formKey.currentState!.validate()) {
  //                 final amount = double.parse(_investmentController.text.replaceAll('.', '').replaceAll(',', '.'));
  //                 try {
  //                   await _recoveryService.investInPlan(planId, amount);
  //                   Navigator.of(context).pop();
  //                   ScaffoldMessenger.of(context).showSnackBar(
  //                     const SnackBar(content: Text('Investimento realizado com sucesso!')),
  //                   );
  //                   _loadRecoveryPlans(); // Recarrega a lista
  //                 } catch (e) {
  //                   Navigator.of(context).pop();
  //                   ScaffoldMessenger.of(context).showSnackBar(
  //                     SnackBar(content: Text('Erro: $e')),
  //                   );
  //                 }
  //               }
  //             },
  //             child: const Text('Confirmar'),
  //           ),
  //         ],
  //       );
  //     },
  //   );
  // }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Recuperação de Ativos'),
        // actions: [ // Commented out
        //   IconButton(
        //     icon: const Icon(Icons.refresh),
        //     onPressed: _loadRecoveryPlans,
        //   ),
        // ],
      ),
      body: const Center(
        child: Text('Funcionalidade de Recuperação de Ativos em Desenvolvimento.'),
      ),
      // body: FutureBuilder<List<dynamic>>( // Commented out
      //   future: _recoveryPlansFuture,
      //   builder: (context, snapshot) {
      //     if (snapshot.connectionState == ConnectionState.waiting) {
      //       return const Center(child: CircularProgressIndicator());
      //     }
      //     if (snapshot.hasError) {
      //       return Center(child: Text('Erro ao carregar planos: ${snapshot.error}'));
      //     }
      //     if (!snapshot.hasData || snapshot.data!.isEmpty) {
      //       return const Center(child: Text('Nenhum plano de recuperação disponível no momento.'));
      //     }

      //     final plans = snapshot.data!;

      //     return ListView.builder(
      //       padding: const EdgeInsets.all(8.0),
      //       itemCount: plans.length,
      //       itemBuilder: (context, index) {
      //         final plan = plans[index];
      //         final valorEstimado = double.parse(plan['valor_estimado'].toString());
      //         final valorArrecadado = double.parse(plan['valor_arrecadado'].toString());
      //         final progress = valorEstimado > 0 ? valorArrecadado / valorEstimado : 0.0;

      //         return Card(
      //           elevation: 4,
      //           margin: const EdgeInsets.symmetric(vertical: 8.0),
      //           child: Padding(
      //             padding: const EdgeInsets.all(16.0),
      //             child: Column(
      //               crossAxisAlignment: CrossAxisAlignment.start,
      //               children: [
      //                 Text(
      //                   plan['nome_usina'] ?? 'Nome da Usina Indisponível',
      //                   style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
      //                 ),
      //                 const SizedBox(height: 8),
      //                 Text('Capacidade: ${plan['capacidade_kwp']} kWp'),
      //                 const SizedBox(height: 8),
      //                 Text(
      //                   'Descrição: ${plan['descricao_servicos']}',
      //                   style: Theme.of(context).textTheme.bodyMedium,
      //                 ),
      //                 const SizedBox(height: 16),
      //                 LinearProgressIndicator(
      //                   value: progress,
      //                   minHeight: 10,
      //                   backgroundColor: Colors.grey[300],
      //                   valueColor: const AlwaysStoppedAnimation<Color>(Colors.green),
      //                 ),
      //                 const SizedBox(height: 8),
      //                 Row(
      //                   mainAxisAlignment: MainAxisAlignment.spaceBetween,
      //                   children: [
      //                     Text(NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$').format(valorArrecadado)),
      //                     Text('Meta: ${NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$').format(valorEstimado)}'),
      //                   ],
      //                 ),
      //                 const SizedBox(height: 16),
      //                 Align(
      //                   alignment: Alignment.centerRight,
      //                   child: ElevatedButton(
      //                     onPressed: () => _showInvestDialog(plan['id'], valorEstimado, valorArrecadado),
      //                     child: const Text('Investir Agora'),
      //                   ),
      //                 ),
      //               ],
      //             ),
      //           ),
      //         );
      //       },
      //     );
      //   },
      // ),
    );
  }
}
