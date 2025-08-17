import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import './source_selection_screen.dart';
import './proficiency_submission_screen.dart'; 
import './admin_proficiency_review_screen.dart'; 
import './guia_aquisicao_screen.dart';
import './registro_usina_screen.dart';
import './login_screen.dart';
import './services/auth_service.dart';
import './asset_recovery_screen.dart';
import './dashboard_screen.dart'; 
import './investment_calculator_screen.dart';
import './send_token_screen.dart'; 
import './transaction_history_screen.dart';
import './log_production_screen.dart'; // Importa a nova tela

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://negflugekarwfgcjabgh.supabase.co',
    anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im5lZ2ZsdWdla2Fyd2ZnY2phYmdoIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTUyODY2NjEsImV4cCI6MjA3MDg2MjY2MX0.26l2AxQME8bmSz-I2ZWMTc9MLv17VT-bH1yWB0xx8jQ',
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ESL - NOVELO',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.green),
        useMaterial3: true,
      ),
      home: const SourceSelectionScreen(), // A nova tela inicial
      routes: {
        // A rota '/login' agora pode ser removida se a SourceSelectionScreen sempre
        // navegar para uma instância de LoginScreen com parâmetros.
        // No entanto, vamos mantê-la por enquanto para referência.
        '/login': (context) => const LoginScreen(selectedSource: 'default'), // Rota de fallback
        '/home': (context) => const DiagnosticoScreen(selectedSource: 'default'),
        '/guia_aquisicao': (context) => const GuiaAquisicaoScreen(),
        '/registro_usina': (context) => const RegistroUsinaScreen(),
        '/dashboard': (context) => const DashboardScreen(),
        '/investment_calculator': (context) => const InvestmentCalculatorScreen(),
        '/send_token': (context) => const SendTokenScreen(),
        '/transaction_history': (context) => const TransactionHistoryScreen(),
        '/asset_recovery': (context) => const AssetRecoveryScreen(),
        '/proficiency_submission': (context) => const ProficiencySubmissionScreen(),
        '/admin_proficiency_review': (context) => const AdminProficiencyReviewScreen(),
        '/log_production': (context) => const LogProductionScreen(), // Rota para a nova tela
      },
    );
  }
}

class DiagnosticoScreen extends StatelessWidget {
  final String selectedSource;
  const DiagnosticoScreen({super.key, required this.selectedSource});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('ESL - NOVELO'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await AuthService().signOut();
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(builder: (context) => const SourceSelectionScreen()),
              );
            },
          ),
        ],
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const Text(
                'Você já produz sua própria energia solar?',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 40),
              ElevatedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const RegistroUsinaScreen()),
                  );
                },
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: const Text('Sim, já produzo', style: TextStyle(fontSize: 18)),
              ),
              const SizedBox(height: 20),
              OutlinedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const GuiaAquisicaoScreen()),
                  );
                },
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: const Text('Não, mas quero produzir', style: TextStyle(fontSize: 18)),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () {
                  Navigator.pushNamed(context, '/dashboard');
                },
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: const Text('Ver Dashboard', style: TextStyle(fontSize: 18)),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () {
                  Navigator.pushNamed(context, '/investment_calculator'); // Button to navigate to investment calculator
                },
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: const Text('Calculadora de Investimento', style: TextStyle(fontSize: 18)),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () {
                  Navigator.pushNamed(context, '/send_token'); // Button to navigate to send token screen
                },
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: const Text('Enviar Tokens', style: TextStyle(fontSize: 18)),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () {
                  Navigator.pushNamed(context, '/transaction_history'); // Button to navigate to transaction history screen
                },
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: const Text('Histórico de Transações', style: TextStyle(fontSize: 18)),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () {
                  Navigator.pushNamed(context, '/asset_recovery'); // Button to navigate to asset recovery screen
                },
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: Colors.amber,
                ),
                child: const Text('Recuperação de Ativos', style: TextStyle(fontSize: 18)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}