import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'dart:convert';
import '../services/usina_service.dart';
import '../services/auth_service.dart';

class RegistroUsinaScreen extends StatefulWidget {
  const RegistroUsinaScreen({super.key});

  @override
  State<RegistroUsinaScreen> createState() => _RegistroUsinaScreenState();
}

class _RegistroUsinaScreenState extends State<RegistroUsinaScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nomeController = TextEditingController();
  final _capacidadeController = TextEditingController();
  final _latitudeController = TextEditingController();
  final _longitudeController = TextEditingController();
  final _dataInstalacaoController = TextEditingController();
  final _fabricanteModuloController = TextEditingController();
  final _modeloModuloController = TextEditingController();
  final _quantidadeModulosController = TextEditingController();
  final _potenciaModuloUnitarioController = TextEditingController();
  final _fabricanteInversorController = TextEditingController();
  final _modeloInversorController = TextEditingController();
  final _quantidadeInversoresController = TextEditingController();
  final _dataComissionamentoController = TextEditingController();

  bool _isLoading = false;
  final UsinaService _usinaService = UsinaService();
  String? _proficiencyStatus;

  // State for the new checklists
  final Map<String, String> _commissioningStatus = {};
  final Map<String, bool> _databookStatus = {};

  @override
  void initState() {
    super.initState();
    _loadProficiencyStatus();
  }

  Future<void> _loadProficiencyStatus() async {
    _proficiencyStatus = await AuthService.getProficiencyStatus();
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _nomeController.dispose();
    _capacidadeController.dispose();
    _latitudeController.dispose();
    _longitudeController.dispose();
    _dataInstalacaoController.dispose();
    _fabricanteModuloController.dispose();
    _modeloModuloController.dispose();
    _quantidadeModulosController.dispose();
    _potenciaModuloUnitarioController.dispose();
    _fabricanteInversorController.dispose();
    _modeloInversorController.dispose();
    _quantidadeInversoresController.dispose();
    _dataComissionamentoController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(BuildContext context, TextEditingController controller) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
    );
    if (picked != null) {
      setState(() {
        controller.text = DateFormat('yyyy-MM-dd').format(picked);
      });
    }
  }

  Future<void> _submitForm() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
      });

      // Generate the JSON from the checklists
      final Map<String, dynamic> checklistJson = {
        'comissionamento_nbr16274': _commissioningStatus,
        'validacao_databook': _databookStatus,
      };
      final String resultadosComissionamentoJson = json.encode(checklistJson);

      try {
        final success = await _usinaService.registrarUsina(
          nomeUsina: _nomeController.text,
          capacidadeKwp: double.parse(_capacidadeController.text),
          latitude: double.parse(_latitudeController.text),
          longitude: double.parse(_longitudeController.text),
          dataInstalacao: _dataInstalacaoController.text.isEmpty ? null : _dataInstalacaoController.text,
          fabricanteModulo: _fabricanteModuloController.text.isEmpty ? null : _fabricanteModuloController.text,
          modeloModulo: _modeloModuloController.text.isEmpty ? null : _modeloModuloController.text,
          quantidadeModulos: _quantidadeModulosController.text.isEmpty ? null : int.parse(_quantidadeModulosController.text),
          potenciaModuloUnitarioWp: _potenciaModuloUnitarioController.text.isEmpty ? null : double.parse(_potenciaModuloUnitarioController.text),
          fabricanteInversor: _fabricanteInversorController.text.isEmpty ? null : _fabricanteInversorController.text,
          modeloInversor: _modeloInversorController.text.isEmpty ? null : _modeloInversorController.text,
          quantidadeInversores: _quantidadeInversoresController.text.isEmpty ? null : int.parse(_quantidadeInversoresController.text),
          resultadosComissionamento: resultadosComissionamentoJson,
          dataComissionamento: _dataComissionamentoController.text.isEmpty ? null : _dataComissionamentoController.text,
        );

        if (success && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Usina registrada com sucesso!')),
          );
          Navigator.of(context).pushReplacementNamed('/dashboard');
        } else if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Erro ao registrar usina. Verifique os dados.')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Erro de conexão: $e')),
          );
        }
      }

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
        title: const Text('Registrar Usina Existente'),
      ),
      body: _proficiencyStatus != 'approved'
          ? _buildRestrictedView()
          : Padding(
              padding: const EdgeInsets.all(16.0),
              child: Form(
                key: _formKey,
                child: ListView(
                  children: [
                    _buildTextField(_nomeController, 'Nome da Usina'),
                    _buildTextField(_capacidadeController, 'Capacidade (kWp)', keyboardType: const TextInputType.numberWithOptions(decimal: true)),
                    _buildTextField(_latitudeController, 'Latitude', keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true)),
                    _buildTextField(_longitudeController, 'Longitude', keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true)),
                    _buildDateField(_dataInstalacaoController, 'Data de Instalação'),
                    _buildTextField(_fabricanteModuloController, 'Fabricante do Módulo', isOptional: true),
                    _buildTextField(_modeloModuloController, 'Modelo do Módulo', isOptional: true),
                    _buildTextField(_quantidadeModulosController, 'Quantidade de Módulos', keyboardType: TextInputType.number, isOptional: true),
                    _buildTextField(_potenciaModuloUnitarioController, 'Potência do Módulo Unitário (Wp)', keyboardType: const TextInputType.numberWithOptions(decimal: true), isOptional: true),
                    _buildTextField(_fabricanteInversorController, 'Fabricante do Inversor', isOptional: true),
                    _buildTextField(_modeloInversorController, 'Modelo do Inversor', isOptional: true),
                    _buildTextField(_quantidadeInversoresController, 'Quantidade de Inversores', keyboardType: TextInputType.number, isOptional: true),
                    _buildDateField(_dataComissionamentoController, 'Data de Comissionamento'),
                    const SizedBox(height: 24),
                    _buildCommissioningChecklist(),
                    const SizedBox(height: 24),
                    _buildDatabookChecklist(),
                    const SizedBox(height: 32),
                    _isLoading
                        ? const Center(child: CircularProgressIndicator())
                        : ElevatedButton(
                            onPressed: _submitForm,
                            style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
                            child: const Text('Salvar Usina'),
                          ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildRestrictedView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'Acesso restrito. Sua proficiência ainda não foi aprovada.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () {
                Navigator.pushNamed(context, '/proficiency_submission');
              },
              child: const Text('Enviar/Revisar Proficiência'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField(TextEditingController controller, String label, {TextInputType? keyboardType, bool isOptional = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: TextFormField(
        controller: controller,
        decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
        keyboardType: keyboardType,
        validator: (value) => (value!.isEmpty && !isOptional) ? 'Campo obrigatório' : null,
      ),
    );
  }

  Widget _buildDateField(TextEditingController controller, String label) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: TextFormField(
        controller: controller,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          suffixIcon: const Icon(Icons.calendar_today),
        ),
        readOnly: true,
        onTap: () => _selectDate(context, controller),
      ),
    );
  }

  Widget _buildCommissioningChecklist() {
    const items = {
      'documentacao': 'Verificação da Documentação',
      'inspecao_cc': 'Inspeção Visual - Lado CC',
      'inspecao_ca': 'Inspeção Visual - Lado CA',
      'aterramento': 'Aterramento e Equipotencialização',
      'sinalizacao': 'Sinalização e Segurança',
      'ensaio_continuidade': 'Ensaio Elétrico - Continuidade',
      'ensaio_polaridade': 'Ensaio Elétrico - Polaridade',
      'ensaio_tensao': 'Ensaio Elétrico - Tensão (Voc)',
      'ensaio_corrente': 'Ensaio Elétrico - Corrente (Isc)',
      'ensaio_isolamento': 'Ensaio Elétrico - Isolação CC',
    };

    return _buildChecklistContainer(
      title: 'Checklist de Comissionamento (NBR 16274)',
      children: items.entries.map((entry) {
        return _buildChecklistItem(
          title: entry.value,
          groupValue: _commissioningStatus[entry.key],
          onChanged: (value) {
            setState(() {
              _commissioningStatus[entry.key] = value!;
            });
          },
        );
      }).toList(),
    );
  }

  Widget _buildDatabookChecklist() {
    const items = {
      'registrado_cartorio': '1- Está registrado em cartório?',
      'relatorio_comissionamento': '2- Possui relatório de comissionamento?',
      'plano_manutencao': '3- Possui plano de manutenção?',
      'lista_epis': '4- Contém lista de EPI\'s e ferramentas?',
      'seguro_garantias': '5- Contém informações sobre seguro e garantias?',
      'diagramas_documentacao': '6- Possui todos os diagramas e documentos de homologação?',
      'manuais_equipamentos': '7- Contém os manuais e folhas de dados dos equipamentos?',
      'revisado_esl': '8- Foi revisado e validado pela equipe da ESL-NOVELO?',
    };

    return _buildChecklistContainer(
      title: 'Validação do Databook',
      children: items.entries.map((entry) {
        return _buildSwitchListItem(
          title: entry.value,
          value: _databookStatus[entry.key] ?? false,
          onChanged: (value) {
            setState(() {
              _databookStatus[entry.key] = value;
            });
          },
        );
      }).toList(),
    );
  }

  Widget _buildChecklistContainer({required String title, required List<Widget> children}) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const Divider(height: 20, thickness: 1),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _buildChecklistItem({required String title, required String? groupValue, required ValueChanged<String?> onChanged}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w500)),
          Row(
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              Radio<String>(value: 'Conforme', groupValue: groupValue, onChanged: onChanged),
              const Text('Conforme'),
              const SizedBox(width: 16),
              Radio<String>(value: 'Não Conforme', groupValue: groupValue, onChanged: onChanged),
              const Text('Não Conforme'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSwitchListItem({required String title, required bool value, required ValueChanged<bool> onChanged}) {
    return SwitchListTile(
      title: Text(title),
      value: value,
      onChanged: onChanged,
      dense: true,
      contentPadding: EdgeInsets.zero,
    );
  }
}