import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // Import for TextInputFormatter
import 'package:frontend/services/investment_service.dart';
import 'package:frontend/services/auth_service.dart';
import 'package:frontend/services/report_generator.dart'; // Import the new report generator
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:intl/intl.dart';
import 'package:mask_text_input_formatter/mask_text_input_formatter.dart';

class InvestmentCalculatorScreen extends StatefulWidget {
  const InvestmentCalculatorScreen({super.key});

  @override
  State<InvestmentCalculatorScreen> createState() => _InvestmentCalculatorScreenState();
}

class _InvestmentCalculatorScreenState extends State<InvestmentCalculatorScreen> {
  final _formKey = GlobalKey<FormState>();
  String? _investmentProfile;
  String? _selectedState; // Novo estado para o valor selecionado no dropdown
  String? _selectedDistributor; // Novo estado para a distribuidora selecionada
  String? _selectedTariffGroup; // Novo estado para o grupo tarifário selecionado
  int? _connectionYear;
  bool _showAdvancedOptions = false;
  bool _manualTariffInputEnabled = false; // New state for manual input toggle
  String? _tariffNotFoundMessage; // New state for tariff not found message

  final TextEditingController _investmentSizeController = TextEditingController();
  final TextEditingController _monthlyConsumptionController = TextEditingController();
  final TextEditingController _averageTariffController = TextEditingController();

  // New Controllers for advanced options
  final TextEditingController _systemCostPerKwpController = TextEditingController();
  final TextEditingController _annualDegradationRateController = TextEditingController();
  final TextEditingController _systemLossFactorController = TextEditingController();
  final TextEditingController _annualOMCostPerKwpController = TextEditingController();

  final InvestmentService _investmentService = InvestmentService();
  Map<String, double>? _calculationResults;
  String? _llmSuggestion;

  bool _isLoading = false;
  List<String> _distributors = []; // Lista de distribuidoras para o dropdown
  List<String> _tariffGroups = []; // Lista de grupos tarifários para o dropdown

  // Formatadores de máscara
  final _currencyFormatter = NumberTextInputFormatter(); // Usar formatador personalizado para moeda

  final _percentageFormatter = MaskTextInputFormatter(
    mask: '##,##',
    filter: {"#": RegExp(r'[0-9]')},
    type: MaskAutoCompletionType.lazy,
  );

  final _tariffFormatter = MaskTextInputFormatter(
    mask: '#.###,##',
    filter: {"#": RegExp(r'[0-9]')},
    type: MaskAutoCompletionType.lazy,
  );

  @override
  void initState() {
    super.initState();
    // Initialize controllers with default formatted values
    _systemCostPerKwpController.text = _currencyFormatter.formatEditUpdate(
      TextEditingValue.empty,
      const TextEditingValue(text: '500000'), // R$ 5.000,00
    ).text;
    _annualDegradationRateController.text = '0,5';
    _systemLossFactorController.text = '20,0';
    _annualOMCostPerKwpController.text = _currencyFormatter.formatEditUpdate(
      TextEditingValue.empty,
      const TextEditingValue(text: '5000'), // R$ 50,00
    ).text;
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

  Future<void> _fetchAneelTariff(String state, String profile, {String? distributor, String? tariffGroup}) async {
    setState(() {
      _isLoading = true;
      _averageTariffController.text = '';
      _tariffNotFoundMessage = null; // Clear previous message
    });
    try {
      final tariffData = await _investmentService.getAneelTariff(state, profile, distributor: distributor, tariffGroup: tariffGroup);
      final totalTariff = (tariffData['te'] ?? 0.0) + (tariffData['tusd'] ?? 0.0);
      _averageTariffController.text = totalTariff.toStringAsFixed(4).replaceAll('.', ',');
    } catch (e) {
      if (e.toString().contains('404')) {
        setState(() {
          _tariffNotFoundMessage = 'Tarifa não cadastrada para este estado/perfil/distribuidora.';
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao buscar tarifa da ANEEL: ${e.toString()}')),
        );
      }
      _averageTariffController.text = '';
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _fetchDistributors(String state, String profile) async {
    try {
      final fetchedDistributors = await _investmentService.getDistributors(state, profile);
      setState(() {
        _distributors = fetchedDistributors;
        _selectedDistributor = null;
        _tariffGroups = [];
        _selectedTariffGroup = null;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro ao buscar distribuidoras: ${e.toString()}')),
      );
    }
  }

  Future<void> _fetchTariffGroups(String state, String profile, String distributor) async {
    try {
      final fetchedTariffGroups = await _investmentService.getTariffGroups(state, profile, distributor);
      setState(() {
        _tariffGroups = fetchedTariffGroups;
        _selectedTariffGroup = null;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro ao buscar grupos tarifários: ${e.toString()}')),
      );
    }
  }

  Future<void> _fetchLlmSuggestion() async {
    final token = await AuthService.getToken();
    if (token == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Você não está autenticado para obter sugestões.')),
      );
      return;
    }

    try {
      final response = await http.post(
        Uri.parse('http://localhost:3000/llm/suggest-investment'),
        headers: <String, String>{
          'Content-Type': 'application/json; charset=UTF-8',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(<String, dynamic>{
          'investmentProfile': _investmentProfile,
          'state': _selectedState,
          'distributor': _selectedDistributor,
          'tariffGroup': _selectedTariffGroup,
          'investmentSize': _currencyFormatter.getUnmaskedValue(_investmentSizeController.text),
          'monthlyConsumptionKwh': double.tryParse(_monthlyConsumptionController.text) ?? 0.0,
          'averageTariff': double.tryParse(_averageTariffController.text.replaceAll(',', '.')) ?? 0.0,
          'roi': _calculationResults?['roi'] ?? 0.0,
          'paybackYears': _calculationResults?['paybackYears'] ?? 0.0,
          'connectionYear': _connectionYear,
          // Adicionando os novos campos para o LLM
          'systemCostPerKwp': _currencyFormatter.getUnmaskedValue(_systemCostPerKwpController.text),
          'annualDegradationRate': (double.tryParse(_annualDegradationRateController.text.replaceAll(',', '.')) ?? 0.5) / 100,
          'systemLossFactor': 1 - ((double.tryParse(_systemLossFactorController.text.replaceAll(',', '.')) ?? 20.0) / 100),
          'annualOMCostPerKwp': _currencyFormatter.getUnmaskedValue(_annualOMCostPerKwpController.text),
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          _llmSuggestion = data['suggestion'];
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao obter sugestão do LLM: ${response.body}')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro de conexão ao LLM: ${e.toString()}')),
      );
    }
  }

  void _calculateInvestment() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    setState(() {
      _isLoading = true;
      _calculationResults = null;
      _llmSuggestion = null;
    });

    try {
      final state = _selectedState;
      final profile = _investmentProfile;
      final distributor = _selectedDistributor;
      final tariffGroup = _selectedTariffGroup;
      final connectionYear = _connectionYear;

      if (!_manualTariffInputEnabled && (state == null || profile == null || distributor == null || tariffGroup == null)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Selecione Estado, Perfil, Distribuidora e Grupo Tarifário para calcular.')),
        );
        setState(() => _isLoading = false);
        return;
      }

      if (connectionYear == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Selecione o Ano de Conexão para calcular.')),
        );
        setState(() => _isLoading = false);
        return;
      }

      final investmentSize = _currencyFormatter.getUnmaskedValue(_investmentSizeController.text);
      final monthlyConsumption = double.parse(_monthlyConsumptionController.text);
      final averageTariff = double.parse(_averageTariffController.text.replaceAll(',', '.'));

      final systemCostPerKwp = _showAdvancedOptions ? _currencyFormatter.getUnmaskedValue(_systemCostPerKwpController.text) : 5000.0; // Default if not shown
      final annualDegradationRate = _showAdvancedOptions ? (double.tryParse(_annualDegradationRateController.text.replaceAll(',', '.')) ?? 0.5) / 100 : 0.005; // Default if not shown
      final systemLossFactor = _showAdvancedOptions ? 1 - ((double.tryParse(_systemLossFactorController.text.replaceAll(',', '.')) ?? 20.0) / 100) : 0.80; // Default if not shown
      final annualOMCostPerKwp = _showAdvancedOptions ? _currencyFormatter.getUnmaskedValue(_annualOMCostPerKwpController.text) : 50.0; // Default if not shown

      final solarIrradiation = await _investmentService.getSolarIrradiation(state!);
      
      // Use manual tariff if enabled, otherwise use fetched tariff
      Map<String, double> tariffData;
      if (_manualTariffInputEnabled) {
        tariffData = {'te': averageTariff / 2, 'tusd': averageTariff / 2}; // Simple split for manual input
      } else {
        tariffData = await _investmentService.getAneelTariff(state!, profile!, distributor: distributor, tariffGroup: tariffGroup);
      }

      final results = _investmentService.calculateInvestment(
        investmentSize: investmentSize,
        monthlyConsumptionKwh: monthlyConsumption,
        averageTariff: averageTariff,
        solarIrradiationKwhPerKwpPerDay: solarIrradiation,
        connectionYear: connectionYear,
        systemCostPerKwp: systemCostPerKwp,
        annualDegradationRate: annualDegradationRate,
        systemLossFactor: systemLossFactor,
        annualOMCostPerKwp: annualOMCostPerKwp,
        tusd: tariffData['tusd'] ?? 0.0,
        te: tariffData['te'] ?? 0.0,
      );

      setState(() {
        _calculationResults = results;
      });

      await _fetchLlmSuggestion();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cálculo de investimento realizado com sucesso!')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro ao calcular investimento: ${e.toString()}')),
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
        title: const Text('Calculadora de Investimento'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              SwitchListTile(
                title: const Text('Inserir Tarifa Manualmente'),
                value: _manualTariffInputEnabled,
                onChanged: (bool value) {
                  setState(() {
                    _manualTariffInputEnabled = value;
                    // Clear selections when switching to manual input
                    if (value) {
                      _selectedState = null;
                      _investmentProfile = null;
                      _selectedDistributor = null;
                      _distributors = [];
                      _tariffGroups = [];
                      _selectedTariffGroup = null;
                      _averageTariffController.text = '';
                      _tariffNotFoundMessage = null;
                    } else {
                      // Attempt to refetch tariff if switching back to auto and fields are selected
                      if (_selectedState != null && _investmentProfile != null) {
                        _fetchAneelTariff(_selectedState!, _investmentProfile!); 
                      }
                    }
                  });
                },
              ),
              const SizedBox(height: 16),
              if (!_manualTariffInputEnabled) ...[
                DropdownButtonFormField<String>(
                  value: _investmentProfile,
                  decoration: const InputDecoration(labelText: 'Perfil de Investimento'),
                  items: <String>['Residencial', 'Comercial', 'Industrial']
                      .map<DropdownMenuItem<String>>((String value) => DropdownMenuItem<String>(value: value, child: Text(value)))
                      .toList(),
                  onChanged: (String? newValue) async {
                    setState(() {
                      _investmentProfile = newValue;
                      _selectedDistributor = null;
                      _distributors = [];
                      _tariffGroups = [];
                      _selectedTariffGroup = null;
                      _tariffNotFoundMessage = null; // Clear message on profile change
                    });
                    if (newValue != null && _selectedState != null) {
                      await _fetchDistributors(_selectedState!, newValue);
                      await _fetchAneelTariff(_selectedState!, newValue);
                    }
                  },
                  validator: (value) => value == null ? 'Selecione o perfil' : null,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: _selectedState,
                  decoration: const InputDecoration(labelText: 'Estado (UF)'),
                  items: InvestmentService.getStates().map<DropdownMenuItem<String>>((String value) => DropdownMenuItem<String>(value: value, child: Text(value))).toList(),
                  onChanged: (String? newValue) async {
                    setState(() {
                      _selectedState = newValue;
                      _selectedDistributor = null;
                      _distributors = [];
                      _tariffGroups = [];
                      _selectedTariffGroup = null;
                      _tariffNotFoundMessage = null; // Clear message on state change
                    });
                    if (newValue != null && _investmentProfile != null) {
                      await _fetchDistributors(newValue, _investmentProfile!);
                      await _fetchAneelTariff(newValue, _investmentProfile!);
                    }
                  },
                  validator: (value) => value == null ? 'Selecione o estado' : null,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: _selectedDistributor,
                  decoration: const InputDecoration(labelText: 'Distribuidora'),
                  items: _distributors.map<DropdownMenuItem<String>>((String value) => DropdownMenuItem<String>(value: value, child: Text(value)))
                      .toList(),
                  onChanged: (String? newValue) async {
                    setState(() {
                      _selectedDistributor = newValue;
                      _tariffGroups = [];
                      _selectedTariffGroup = null;
                      _tariffNotFoundMessage = null; // Clear message on distributor change
                    });
                    if (newValue != null && _selectedState != null && _investmentProfile != null) {
                      await _fetchTariffGroups(_selectedState!, _investmentProfile!, newValue);
                      await _fetchAneelTariff(_selectedState!, _investmentProfile!, distributor: newValue);
                    }
                  },
                  validator: (value) => value == null ? 'Selecione a distribuidora' : null,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: _selectedTariffGroup,
                  decoration: const InputDecoration(labelText: 'Grupo Tarifário'),
                  items: _tariffGroups.map<DropdownMenuItem<String>>((String value) => DropdownMenuItem<String>(value: value, child: Text(value)))
                      .toList(),
                  onChanged: (String? newValue) async {
                    setState(() {
                      _selectedTariffGroup = newValue;
                      _tariffNotFoundMessage = null; // Clear message on tariff group change
                    });
                    if (newValue != null && _selectedState != null && _selectedDistributor != null && _investmentProfile != null) {
                      await _fetchAneelTariff(_selectedState!, _investmentProfile!, distributor: _selectedDistributor, tariffGroup: newValue);
                    }
                  },
                  validator: (value) => value == null ? 'Selecione o grupo tarifário' : null,
                ),
                const SizedBox(height: 16),
              ],
              TextFormField(
                controller: _averageTariffController,
                decoration: InputDecoration(
                  labelText: 'Tarifa Média (R\$/kWh)',
                  errorText: _tariffNotFoundMessage, // Display error message
                ),
                keyboardType: TextInputType.number,
                inputFormatters: [_tariffFormatter],
                readOnly: !_manualTariffInputEnabled, // Editable only if manual input is enabled
                validator: (value) => value!.isEmpty ? 'Campo obrigatório' : null,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<int>(
                value: _connectionYear,
                decoration: const InputDecoration(labelText: 'Ano de Conexão (Lei 14.300)'),
                items: List.generate(11, (index) => DateTime.now().year - 8 + index)
                    .map<DropdownMenuItem<int>>((int year) => DropdownMenuItem<int>(value: year, child: Text(year.toString())))
                    .toList(),
                onChanged: (int? newValue) {
                  setState(() {
                    _connectionYear = newValue;
                  });
                },
                validator: (value) => value == null ? 'Selecione o ano' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _investmentSizeController,
                decoration: const InputDecoration(labelText: 'Tamanho do Investimento (R\$)'),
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
              // ExpansionTile for advanced options
              ExpansionTile(
                title: const Text('Opções Avançadas de Cálculo'),
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                    child: Column(
                      children: [
                        TextFormField(
                          controller: _systemCostPerKwpController,
                          decoration: const InputDecoration(labelText: 'Custo do Sistema por kWp (R\$)'),
                          keyboardType: TextInputType.number,
                          inputFormatters: [_currencyFormatter],
                          validator: (value) => value!.isEmpty ? 'Campo obrigatório' : null,
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _annualDegradationRateController,
                          decoration: const InputDecoration(labelText: 'Taxa de Degradação Anual (%)'),
                           keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(RegExp(r'[0-9,]')),
                          ],
                          validator: (value) => value!.isEmpty ? 'Campo obrigatório' : null,
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _systemLossFactorController,
                          decoration: const InputDecoration(labelText: 'Fator de Perdas do Sistema (%)'),
                           keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(RegExp(r'[0-9,]')),
                          ],
                          validator: (value) => value!.isEmpty ? 'Campo obrigatório' : null,
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _annualOMCostPerKwpController,
                          decoration: const InputDecoration(labelText: 'Custo Anual de O&M por kWp (R\$)'),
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
                  onPressed: _calculateInvestment,
                  child: const Text('Calcular Investimento'),
                ),
              const SizedBox(height: 32),
              if (_calculationResults != null) ...[
                const Text(
                  'Resultados do Cálculo:',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                Text(
                  'ROI Estimado: ${NumberFormat.percentPattern().format(_calculationResults!['roi']! / 100)}',
                  style: const TextStyle(fontSize: 16),
                ),
                Text(
                  'Tempo de Retorno (Payback): ${_calculationResults!['paybackYears']!.toStringAsFixed(1)} anos',
                  style: const TextStyle(fontSize: 16),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Sugestão de Investimento (LLM):',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                Text(
                  _llmSuggestion ?? 'Nenhuma sugestão disponível.',
                  style: const TextStyle(fontSize: 16, fontStyle: FontStyle.italic),
                ),
                const SizedBox(height: 20),
                ElevatedButton.icon(
                  icon: const Icon(Icons.picture_as_pdf),
                  label: const Text('Gerar Relatório (PDF)'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red[700], // A different color to stand out
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    textStyle: const TextStyle(fontSize: 18),
                  ),
                  onPressed: () {
                    if (_calculationResults != null && _llmSuggestion != null) {
                      ReportGenerator.generateInvestmentReport(
                        investmentProfile: _investmentProfile!,
                        state: _selectedState!,
                        distributor: _selectedDistributor!,
                        tariffGroup: _selectedTariffGroup!,
                        investmentSize: _currencyFormatter.getUnmaskedValue(_investmentSizeController.text),
                        monthlyConsumptionKwh: double.tryParse(_monthlyConsumptionController.text) ?? 0.0,
                        averageTariff: double.tryParse(_averageTariffController.text.replaceAll(',', '.')) ?? 0.0,
                        connectionYear: _connectionYear!,
                        systemCostPerKwp: _currencyFormatter.getUnmaskedValue(_systemCostPerKwpController.text),
                        annualDegradationRate: (double.tryParse(_annualDegradationRateController.text.replaceAll(',', '.')) ?? 0.5) / 100,
                        systemLossFactor: (double.tryParse(_systemLossFactorController.text.replaceAll(',', '.')) ?? 20.0) / 100,
                        annualOMCostPerKwp: _currencyFormatter.getUnmaskedValue(_annualOMCostPerKwpController.text),
                        roi: _calculationResults!['roi']!,
                        paybackYears: _calculationResults!['paybackYears']!,
                        llmSuggestion: _llmSuggestion!,
                      );
                    }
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

// Custom TextInputFormatter for currency
class NumberTextInputFormatter extends TextInputFormatter {
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    if (newValue.text.length == 0) {
      return newValue.copyWith(text: '');
    }

    // Remove all non-numeric characters
    String newText = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');

    if (newText.isEmpty) {
      return newValue.copyWith(text: '');
    }

    double value = double.parse(newText) / 100; // Treat as cents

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