import 'package:flutter/material.dart';
import './services/recovery_service.dart';
import './recovery_request_details_screen.dart';

class RecoveryRequestListScreen extends StatefulWidget {
  const RecoveryRequestListScreen({Key? key}) : super(key: key);

  @override
  _RecoveryRequestListScreenState createState() => _RecoveryRequestListScreenState();
}

class _RecoveryRequestListScreenState extends State<RecoveryRequestListScreen> {
  final _recoveryService = RecoveryService();
  bool _isLoading = true;
  List<Map<String, dynamic>> _recoveryRequests = [];
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadRecoveryRequests();
  }

  Future<void> _loadRecoveryRequests() async {
    try {
      final requests = await _recoveryService.getRecoveryRequests();
      setState(() {
        _recoveryRequests = requests;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Erro ao carregar solicitações: $e';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Solicitações de Recuperação'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? Center(child: Text(_errorMessage!))
              : ListView.builder(
                  itemCount: _recoveryRequests.length,
                  itemBuilder: (context, index) {
                    final request = _recoveryRequests[index];
                    return ListTile(
                      title: Text(request['nome_usina']),
                      subtitle: Text('Capacidade: ${request['capacidade_kwp']} kWp'),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => RecoveryRequestDetailsScreen(requestId: request['id']),
                          ),
                        );
                      },
                    );
                  },
                ),
    );
  }
}
