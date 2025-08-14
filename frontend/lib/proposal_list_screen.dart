import 'package:flutter/material.dart';
import './services/recovery_service.dart';

class ProposalListScreen extends StatefulWidget {
  final String requestId;

  const ProposalListScreen({Key? key, required this.requestId}) : super(key: key);

  @override
  _ProposalListScreenState createState() => _ProposalListScreenState();
}

class _ProposalListScreenState extends State<ProposalListScreen> {
  final _recoveryService = RecoveryService();
  bool _isLoading = true;
  List<Map<String, dynamic>> _proposals = [];
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadProposals();
  }

  Future<void> _loadProposals() async {
    final result = await _recoveryService.getProposals(widget.requestId);
    setState(() {
      if (result['success']) {
        _proposals = List<Map<String, dynamic>>.from(result['data']);
      } else {
        _errorMessage = result['error'];
      }
      _isLoading = false;
    });
  }

  Future<void> _acceptProposal(String proposalId) async {
    final result = await _recoveryService.acceptProposal(proposalId);
    if (result['success']) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Proposta aceita com sucesso!')),
      );
      _loadProposals(); // Recarrega as propostas para atualizar o status
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro ao aceitar proposta: ${result['error']}')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Propostas Recebidas'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? Center(child: Text(_errorMessage!))
              : ListView.builder(
                  itemCount: _proposals.length,
                  itemBuilder: (context, index) {
                    final proposal = _proposals[index];
                    return ListTile(
                      title: Text(proposal['company_name']),
                      subtitle: Text(proposal['description']),
                      trailing: Text('R\$ ${proposal['estimated_value']}'),
                      onTap: () {
                        showDialog(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: Text(proposal['company_name']),
                            content: Text(proposal['description']),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.of(context).pop(),
                                child: const Text('Fechar'),
                              ),
                              ElevatedButton(
                                onPressed: () {
                                  _acceptProposal(proposal['id']);
                                  Navigator.of(context).pop();
                                },
                                child: const Text('Aceitar'),
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),
    );
  }
}
