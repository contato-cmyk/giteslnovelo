import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:frontend/services/investment_service.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:intl/intl.dart';
import 'package:mask_text_input_formatter/mask_text_input_formatter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class InvestmentCalculatorScreen extends StatefulWidget {
  const InvestmentCalculatorScreen({super.key});

  @override
  State<InvestmentCalculatorScreen> createState() => _InvestmentCalculatorScreenState();
}

class _InvestmentCalculatorScreenState extends State<InvestmentCalculatorScreen> {
  final _formKey = GlobalKey<FormState>();
  final InvestmentService _investmentService = InvestmentService();

  String? _selectedDistributor;
  String? _selectedTariffGroup;
  String? _selectedState; // Para irradiação solar
  int? _connectionYear;
  bool _showAdvancedOptions = false;

  List<String> _allDistributors = [];
  List<String> _tariffGroups = [];
  List<String> _states = [];

  final TextEditingController _investmentSizeController = TextEditingController();
  final TextEditingController _monthlyConsumptionController = TextEditingController();
  final TextEditingController _averageTariffController = TextEditingController();
  final TextEditingController _systemCostPerKwpController = TextEditingController();
  final TextEditingController _annualDegradationRateController = TextEditingController();
  final TextEditingController _systemLossFactorController = TextEditingController();
  final TextEditingController _annualOMCostPerKwpController = TextEditingController();

  Map<String, dynamic>? _calculationResults;
  String? _llmSuggestion;
  bool _isLoading = false;
  double _solarIrradiation = 4.5; // Valor padrão

  final String _investmentSimulatorUrl = 'https://negflugekarwfgcjabgh.supabase.co/functions/v1/investment-simulator';
  final String _supabaseAnonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im5lZ2ZsdWdla2Fyd2ZnY2phYmdoIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTUyODY2NjEsImV4cCI6MjA3MDg2MjY2MX0.26l2AxQME8bmSz-I2ZWMTc9MLv17VT-bH1yWB0xx8jQ';

  final _currencyFormatter = NumberTextInputFormatter();
  final _tariffFormatter = MaskTextInputFormatter(mask: '#.###,##', filter: {"#": RegExp(r'[0-9]')}, type: MaskAutoCompletionType.lazy);

  @override
  void initState() {
    super.initState();
    _loadInitialData();
    _systemCostPerKwpController.text = _currencyFormatter.formatEditUpdate(TextEditingValue.empty, const TextEditingValue(text: '500000')).text;
    _annualDegradationRateController.text = '0,5';
    _systemLossFactorController.text = '20,0';
    _annualOMCostPerKwpController.text = _currencyFormatter.formatEditUpdate(TextEditingValue.empty, const TextEditingValue(text: '5000')).text;
  }

  @override
  void dispose() {
    _investmentSizeController.dispose();
    _monthlyConsumptionController.dispose();
    _averageTariffController.dispose();
    _systemCostPerKwpController.dispose();
    _annualDegradationRateController.dispose();
    _systemLossFactorController.dispose();
    _annualOMCostPerKwpController.dispose();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    setState(() => _isLoading = true);
    try {
      _states = InvestmentService.getStates();
      _allDistributors = await _investmentService.getAllDistributors();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erro ao carregar dados iniciais: ${e.toString()}')));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _fetchTariffGroups(String distributor) async {
    setState(() {
      _isLoading = true;
      _tariffGroups = [];
      _selectedTariffGroup = null;
      _averageTariffController.clear();
    });
    try {
      final fetchedTariffGroups = await _investmentService.getTariffGroups(distributor);
      setState(() {
        _tariffGroups = fetchedTariffGroups;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erro ao buscar grupos tarifários: ${e.toString()}')));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _fetchAneelTariff(String distributor, String tariffGroup) async {
    setState(() {
      _isLoading = true;
      _averageTariffController.clear();
    });
    try {
      final tariffData = await _investmentService.getAneelTariff(distributor, tariffGroup);
      final totalTariff = (tariffData['te'] ?? 0.0) + (tariffData['tusd'] ?? 0.0);
      _averageTariffController.text = totalTariff.toStringAsFixed(4).replaceAll('.', ',');
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erro ao buscar tarifa da ANEEL: ${e.toString()}')));
    } finally {
      setState(() => _isLoading = false);
    }
  }
  
  Future<void> _fetchSolarIrradiation(String state) async {
    setState(() => _isLoading = true);
    try {
      final irradiation = await _investmentService.getSolarIrradiation(state);
      setState(() {
        _solarIrradiation = irradiation;
      });
       ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Índice solarimétrico para $state: ${_solarIrradiation.toStringAsFixed(2)} kWh/kWp/dia')));
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erro ao buscar índice solarimétrico: ${e.toString()}')));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _runSimulation() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _calculationResults = null;
      _llmSuggestion = null;
    });

    try {
      final session = Supabase.instance.client.auth.currentSession;
      if (session == null) {
        throw Exception('Sessão expirada. Por favor, faça login novamente.');
      }

      final requestBody = {
        'distributor': _selectedDistributor,
        'tariffGroup': _selectedTariffGroup,
        'state': _selectedState,
        'connectionYear': _connectionYear,
        'investmentSize': _currencyFormatter.getUnmaskedValue(_investmentSizeController.text),
        'monthlyConsumptionKwh': double.tryParse(_monthlyConsumptionController.text) ?? 0.0,
        'averageTariff': double.tryParse(_averageTariffController.text.replaceAll(',', '.')) ?? 0.0,
        'solarIrradiation': _solarIrradiation,
        'systemCostPerKwp': _showAdvancedOptions ? _currencyFormatter.getUnmaskedValue(_systemCostPerKwpController.text) : 5000.0,
        'annualDegradationRate': _showAdvancedOptions ? (double.tryParse(_annualDegradationRateController.text.replaceAll(',', '.')) ?? 0.5) / 100 : 0.005,
        'systemLossFactor': _showAdvancedOptions ? 1 - ((double.tryParse(_systemLossFactorController.text.replaceAll(',', '.')) ?? 20.0) / 100) : 0.80,
        'annualOMCostPerKwp': _showAdvancedOptions ? _currencyFormatter.getUnmaskedValue(_annualOMCostPerKwpController.text) : 50.0,
      };

      final response = await http.post(
        Uri.parse(_investmentSimulatorUrl),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${session.accessToken}',
          'apikey': _supabaseAnonKey,
        },
        body: json.encode(requestBody),
      );

      if (response.statusCode == 200) {
        final responseBody = json.decode(utf8.decode(response.bodyBytes));
        setState(() {
          _calculationResults = responseBody;
          _llmSuggestion = responseBody['llmSuggestion'];
        });
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Cálculo de investimento realizado com sucesso!')));
      } else {
        final errorBody = json.decode(utf8.decode(response.bodyBytes));
        throw Exception('Falha ao calcular investimento: ${errorBody['error'] ?? 'Erro desconhecido'}');
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erro ao calcular investimento: ${e.toString()}')));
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
        title: const Text('Calculadora de Investimento'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              DropdownButtonFormField<String>(
                value: _selectedDistributor,
                decoration: const InputDecoration(labelText: 'Companhia de Energia'),
                items: _allDistributors.map<DropdownMenuItem<String>>((String value) => DropdownMenuItem<String>(value: value, child: Text(value))).toList(),
                onChanged: (String? newValue) async {
                  if (newValue != null) {
                    setState(() => _selectedDistributor = newValue);
                    await _fetchTariffGroups(newValue);
                  }
                },
                validator: (value) => value == null ? 'Selecione a companhia' : null,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _selectedTariffGroup,
                decoration: const InputDecoration(labelText: 'Grupo Tarifário'),
                items: _tariffGroups.map<DropdownMenuItem<String>>((String value) => DropdownMenuItem<String>(value: value, child: Text(value))).toList(),
                onChanged: (String? newValue) async {
                  if (newValue != null && _selectedDistributor != null) {
                    setState(() => _selectedTariffGroup = newValue);
                    await _fetchAneelTariff(_selectedDistributor!, newValue);
                  }
                },
                validator: (value) => value == null ? 'Selecione o grupo tarifário' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _averageTariffController,
                decoration: InputDecoration(labelText: r'Tarifa Vigente (R$/kWh)'),
                keyboardType: TextInputType.number,
                inputFormatters: [_tariffFormatter],
                readOnly: true, // Tarifa é sempre buscada
                validator: (value) => value!.isEmpty ? 'Campo obrigatório' : null,
              ),
              const SizedBox(height: 16),
              const Divider(),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8.0),
                child: Text('Localização do Investimento', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
              DropdownButtonFormField<String>(
                value: _selectedState,
                decoration: const InputDecoration(labelText: 'Estado (UF)'),
                items: _states.map<DropdownMenuItem<String>>((String value) => DropdownMenuItem<String>(value: value, child: Text(value))).toList(),
                onChanged: (String? newValue) async {
                  if (newValue != null) {
                    setState(() => _selectedState = newValue);
                    await _fetchSolarIrradiation(newValue);
                  }
                },
                validator: (value) => value == null ? 'Selecione o estado' : null,
              ),
              const SizedBox(height: 16),
              // TODO: Adicionar seletor de cidade, que depende de uma fonte de dados de cidades por estado.
              const Divider(),
              const SizedBox(height: 16),
              DropdownButtonFormField<int>(
                value: _connectionYear,
                decoration: const InputDecoration(labelText: 'Ano de Conexão (Lei 14.300)'),
                items: List.generate(11, (index) => DateTime.now().year - 8 + index).map<DropdownMenuItem<int>>((int year) => DropdownMenuItem<int>(value: year, child: Text(year.toString()))).toList(),
                onChanged: (int? newValue) => setState(() => _connectionYear = newValue),
                validator: (value) => value == null ? 'Selecione o ano' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _investmentSizeController,
                decoration: const InputDecoration(labelText: r'Tamanho do Investimento (R$)'),
                keyboardType: TextInputType.number,
                inputFormatters: [_currencyFormatter],
                validator: (value) => value!.isEmpty ? 'Campo obrigatório' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _monthlyConsumptionController,
                decoration: const InputDecoration(labelText: 'Consumo Médio Mensal (kWh)'),
                keyboardType: TextInputType.number,
                validator: (value) => value!.isEmpty ? 'Campo obrigatório' : null,
              ),
              const SizedBox(height: 16),
              ExpansionTile(
                title: const Text('Opções Avançadas de Cálculo'),
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                    child: Column(
                      children: [
                        TextFormField(
                          controller: _systemCostPerKwpController,
                          decoration: const InputDecoration(labelText: r'Custo do Sistema por kWp (R$)'),
                          keyboardType: TextInputType.number,
                          inputFormatters: [_currencyFormatter],
                          validator: (value) => value!.isEmpty ? 'Campo obrigatório' : null,
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _annualDegradationRateController,
                          decoration: const InputDecoration(labelText: 'Taxa de Degradação Anual (%)'),
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9,]'))],
                          validator: (value) => value!.isEmpty ? 'Campo obrigatório' : null,
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _systemLossFactorController,
                          decoration: const InputDecoration(labelText: 'Fator de Perdas do Sistema (%)'),
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9,]'))],
                          validator: (value) => value!.isEmpty ? 'Campo obrigatório' : null,
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _annualOMCostPerKwpController,
                          decoration: const InputDecoration(labelText: r'Custo Anual de O&M por kWp (R$)'),
                          keyboardType: TextInputType.number,
                          inputFormatters: [_currencyFormatter],
                          validator: (value) => value!.isEmpty ? 'Campo obrigatório' : null,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 32),
              if (_isLoading)
                const Center(child: CircularProgressIndicator())
              else
                ElevatedButton(
                  onPressed: _runSimulation,
                  child: const Text('Calcular Investimento'),
                ),
              const SizedBox(height: 32),
              if (_calculationResults != null) ...[
                const Text('Resultados do Cálculo:', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                Text('ROI Estimado: ${NumberFormat.percentPattern().format((_calculationResults!['roi'] ?? 0.0) / 100)}', style: const TextStyle(fontSize: 16)),
                Text('Tempo de Retorno (Payback): ${(_calculationResults!['paybackYears'] ?? 0.0).toStringAsFixed(1)} anos', style: const TextStyle(fontSize: 16)),
                Text('LCOE: R\$ ${(_calculationResults!['lcoe'] ?? 0.0).toStringAsFixed(2)}/kWh', style: const TextStyle(fontSize: 16)),
                const SizedBox(height: 20),
                const Text('Sugestão de Investimento (LLM):', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                Text(_llmSuggestion ?? 'Nenhuma sugestão disponível.', style: const TextStyle(fontSize: 16, fontStyle: FontStyle.italic)),
                const SizedBox(height: 20),
                ElevatedButton.icon(
                  icon: const Icon(Icons.picture_as_pdf),
                  label: const Text('Baixar Relatório (PDF)'),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.red[700], foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 12), textStyle: const TextStyle(fontSize: 18)),
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Geração de PDF ainda não implementada na nuvem.')),
                    );
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class NumberTextInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    if (newValue.text.isEmpty) {
      return newValue.copyWith(text: '');
    }

    String newText = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');

    if (newText.isEmpty) {
      return newValue.copyWith(text: '');
    }

    double value = double.parse(newText) / 100;

    final formatter = NumberFormat.currency(
      locale: 'pt_BR',
      symbol: 'R\$ ',
      decimalDigits: 2,
    );

    String formattedText = formatter.format(value);

    return newValue.copyWith(
      text: formattedText,
      selection: TextSelection.collapsed(offset: formattedText.length),
    );
  }

  double getUnmaskedValue(String text) {
    String cleanText = text.replaceAll(RegExp(r'[^0-9,]'), '').replaceAll(',', '.');
    return double.tryParse(cleanText) ?? 0.0;
  }
}