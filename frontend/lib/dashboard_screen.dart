import 'package:flutter/material.dart';
import 'package:frontend/services/usina_service.dart';
import 'package:frontend/services/blockchain_service.dart';
import 'package:frontend/services/recovery_service.dart';
import 'package:frontend/services/auth_service.dart';
import 'package:frontend/recovery_request_list_screen.dart';
import 'package:frontend/proposal_list_screen.dart';
import 'package:frontend/create_recovery_request_screen.dart';
import 'package:frontend/investment_plans_screen.dart';
import 'package:intl/intl.dart';
import 'dart:math';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final UsinaService _usinaService = UsinaService();
  final BlockchainService _blockchainService = BlockchainService();
  final RecoveryService _recoveryService = RecoveryService();
  final AuthService _authService = AuthService();
  int _totalUsinas = 0;
  double _valuation = 0.0;
  double _tokenBalance = 0.0;
  bool _isLoading = true;
  bool _isDemoMode = false;
  List<Map<String, dynamic>> _openRecoveryRequests = [];
  String? _userRole;

  // Demo data percentages
  double _demoResidentialPercentage = 0.0;
  double _demoCommercialPercentage = 0.0;
  double _demoIndustrialPercentage = 0.0;

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  Future<void> _loadDashboardData() async {
    setState(() {
      _isLoading = true;
    });

    if (_isDemoMode) {
      _generateDemoData();
      setState(() {
        _isLoading = false;
      });
      return;
    }

    try {
      final summary = await _usinaService.getUsinaSummary();
      final openRequests = await _recoveryService.getOpenRecoveryRequests();
      final userRole = await _authService.getUserRole();
      // final tokenBalance = await _blockchainService.getESLNoveloTokenBalance(); // I will comment this for now

      if (mounted) {
        setState(() {
          if (summary != null) {
            _totalUsinas = summary['totalUsinas'];
            _valuation = summary['valuation'];
          }
          _openRecoveryRequests = openRequests;
          _userRole = userRole;
          // if (tokenBalance != null) {
          //   _tokenBalance = tokenBalance;
          // }
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao carregar dados do dashboard: $e')),
        );
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _generateDemoData() {
    final random = Random();
    _totalUsinas = random.nextInt(500) + 100;
    _valuation = (random.nextDouble() * 5000000 + 1000000);
    _tokenBalance = (random.nextDouble() * 100000 + 10000);

    double r = random.nextDouble();
    double c = random.nextDouble();
    double i = random.nextDouble();
    double sum = r + c + i;

    _demoResidentialPercentage = (r / sum) * 100;
    _demoCommercialPercentage = (c / sum) * 100;
    _demoIndustrialPercentage = (i / sum) * 100;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: [
          Row(
            children: [
              const Text('Modo Demo'),
              Switch(
                value: _isDemoMode,
                onChanged: (value) {
                  setState(() {
                    _isDemoMode = value;
                  });
                  _loadDashboardData();
                },
              ),
            ],
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _buildUserDashboard(),
    );
  }

  Widget _buildUserDashboard() {
    return RefreshIndicator(
      onRefresh: _loadDashboardData,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: _buildUserDashboardContent(),
      ),
    );
  }

  Widget _buildUserDashboardContent() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Card(
            elevation: 4,
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildSummaryColumn('Total de Usinas', '$_totalUsinas', Colors.green),
                  _buildSummaryColumn('Valuation Estimado', NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$').format(_valuation), Colors.blue),
                  _buildSummaryColumn('ESL KWh Token', '${_tokenBalance.toStringAsFixed(2)} ESLKWH', Colors.purple),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          if (_isDemoMode) ...[
            const Text(
              'Distribuição por Perfil (Modo Demonstração)',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildDemoPercentageColumn('Residencial', _demoResidentialPercentage),
                _buildDemoPercentageColumn('Comercial', _demoCommercialPercentage),
                _buildDemoPercentageColumn('Industrial', _demoIndustrialPercentage),
              ],
            ),
            const SizedBox(height: 20),
          ],
          const Text(
            'Notícias e Informações do Setor',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 200,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _isDemoMode ? 5 : 3,
              itemBuilder: (context, index) {
                return Card(
                  margin: const EdgeInsets.only(right: 10),
                  child: Container(
                    width: 250,
                    padding: const EdgeInsets.all(10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _isDemoMode ? 'Notícia Fictícia ${index + 1}' : 'Notícia ${index + 1}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          _isDemoMode
                              ? 'Esta é uma descrição fictícia de uma notícia para demonstração.'
                              : 'Breve descrição da notícia relevante para o setor fotovoltaico.',
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const Spacer(),
                        Align(
                          alignment: Alignment.bottomRight,
                          child: TextButton(
                            onPressed: () {},
                            child: const Text('Ler Mais'),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 20),
          Center(
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12)),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const InvestmentPlansScreen()),
                );
              },
              child: const Text('Ver Planos de Investimento Disponíveis'),
            ),
          ),
          const SizedBox(height: 20),
          if (_userRole == 'service_provider')
            ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const RecoveryRequestListScreen()),
                );
              },
              child: const Text('Ver Solicitações de Recuperação'),
            ),
          if (_userRole == 'owner') ...[
            ElevatedButton(
              onPressed: () {
                Navigator.pushNamed(context, '/log_production');
              },
              child: const Text('Registrar Produção de Energia'),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const CreateRecoveryRequestScreen()),
                );
              },
              child: const Text('Criar Solicitação de Recuperação'),
            ),
            if (_openRecoveryRequests.isNotEmpty)
              const SizedBox(height: 20),
            if (_openRecoveryRequests.isNotEmpty)
              ElevatedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => ProposalListScreen(requestId: _openRecoveryRequests.first['id'])),
                  );
                },
                child: const Text('Ver Propostas Recebidas'),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildSummaryColumn(String title, String value, Color color) {
    return Flexible(
      child: Column(
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: color),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildDemoPercentageColumn(String title, double percentage) {
    return Column(
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
        ),
        Text(
          '${percentage.toStringAsFixed(1)}%',
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.deepOrange),
        ),
      ],
    );
  }
}