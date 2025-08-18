import 'dart:convert';
import 'dart:math';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

class InvestmentService {
  // URL da Edge Function para lookups da calculadora
  final String _calculatorLookupsUrl = 'https://negflugekarwfgcjabgh.supabase.co/functions/v1/calculator-lookups';
  // Chave pública (anon key) do Supabase, necessária para chamadas de API
  final String _supabaseAnonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im5lZ2ZsdWdla2Fyd2ZnY2phYmdoIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTUyODY2NjEsImV4cCI6MjA3MDg2MjY2MX0.26l2AxQME8bmSz-I2ZWMTc9MLv17VT-bH1yWB0xx8jQ';

  static const double _defaultAnnualInflationRate = 0.05;
  static const double _defaultOMCostInflationRate = 0.03;
  static const double _defaultSolarIrradiationKwhPerKwpPerDay = 4.5;

  // Helper para fazer requisições autenticadas para as Edge Functions
  Future<Map<String, dynamic>> _fetchAuthenticated(String endpoint, {Map<String, String>? queryParams}) async {
    final session = Supabase.instance.client.auth.currentSession;
    if (session == null) {
      throw Exception('Sessão expirada. Por favor, faça login novamente.');
    }

    final uri = Uri.parse('$_calculatorLookupsUrl/$endpoint').replace(queryParameters: queryParams);

    final response = await http.get(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ${session.accessToken}',
        'apikey': _supabaseAnonKey,
      },
    );

    if (response.statusCode == 200) {
      return jsonDecode(utf8.decode(response.bodyBytes));
    } else {
      final errorBody = jsonDecode(utf8.decode(response.bodyBytes));
      throw Exception('Falha ao buscar dados: ${errorBody['error'] ?? 'Erro desconhecido'}');
    }
  }

  // --- Funções de Lookup que chamam a Edge Function ---

  Future<List<String>> getAllDistributors() async {
    final response = await _fetchAuthenticated('all-distributors');
    return List<String>.from(response['distributors']);
  }

  Future<List<String>> getTariffGroups(String distributor) async {
    final Map<String, String> params = {
      'distributor': distributor,
    };
    final response = await _fetchAuthenticated('tariff-groups', queryParams: params);
    return List<String>.from(response['tariffGroups']);
  }

  Future<Map<String, double>> getAneelTariff(String distributor, String tariffGroup) async {
    final Map<String, String> params = {
      'distributor': distributor,
      'tariffGroup': tariffGroup,
    };
    final response = await _fetchAuthenticated('aneel-tariff', queryParams: params);
    return {
      'te': (response['te'] as num?)?.toDouble() ?? 0.0,
      'tusd': (response['tusd'] as num?)?.toDouble() ?? 0.0,
    };
  }

  static List<String> getStates() {
    // A lista de estados continua sendo útil para a seleção de localidade (irradiação solar)
    return ['AC', 'AL', 'AP', 'AM', 'BA', 'CE', 'DF', 'ES', 'GO', 'MA', 'MT', 'MS', 'MG', 'PA', 'PB', 'PR', 'PE', 'PI', 'RJ', 'RN', 'RS', 'RO', 'RR', 'SC', 'SP', 'SE', 'TO'];
  }

  Future<double> getSolarIrradiation(String state) async {
    // Mock de coordenadas para a Edge Function
    final Map<String, double> coordinates = {
      'AC': {'lat': -9.97, 'lon': -67.81},
      'AL': {'lat': -9.66, 'lon': -35.73},
      'AP': {'lat': 0.03, 'lon': -51.06},
      'AM': {'lat': -3.11, 'lon': -60.02},
      'BA': {'lat': -12.97, 'lon': -38.50},
      'CE': {'lat': -3.73, 'lon': -38.52},
      'DF': {'lat': -15.78, 'lon': -47.92},
      'ES': {'lat': -20.31, 'lon': -40.33},
      'GO': {'lat': -16.68, 'lon': -49.26},
      'MA': {'lat': -2.53, 'lon': -44.30},
      'MT': {'lat': -15.60, 'lon': -56.09},
      'MS': {'lat': -20.46, 'lon': -54.62},
      'MG': {'lat': -19.92, 'lon': -43.93},
      'PA': {'lat': -1.45, 'lon': -48.49},
      'PB': {'lat': -7.12, 'lon': -34.86},
      'PR': {'lat': -25.42, 'lon': -49.27},
      'PE': {'lat': -8.04, 'lon': -34.88},
      'PI': {'lat': -5.09, 'lon': -42.80},
      'RJ': {'lat': -22.90, 'lon': -43.17},
      'RN': {'lat': -5.78, 'lon': -35.20},
      'RS': {'lat': -30.03, 'lon': -51.22},
      'RO': {'lat': -8.76, 'lon': -63.90},
      'RR': {'lat': 2.82, 'lon': -60.67},
      'SC': {'lat': -27.59, 'lon': -48.54},
      'SP': {'lat': -23.55, 'lon': -46.63},
      'SE': {'lat': -10.94, 'lon': -37.07},
      'TO': {'lat': -10.21, 'lon': -48.36},
    }[state.toUpperCase()]!;

    final response = await _fetchAuthenticated('solar-irradiation', queryParams: {
      'lat': coordinates['lat']!.toString(),
      'lon': coordinates['lon']!.toString(),
    });
    return response['average_daily_radiation_kwh'] ?? _defaultSolarIrradiationKwhPerKwpPerDay;
  }

    

  // --- Lógica de Cálculo (permanece no frontend por enquanto) ---

  double _getFioBChargePercentage(int connectionYear) {
    if (connectionYear <= 2022) return 0.0; // Isento
    if (connectionYear == 2023) return 0.15;
    if (connectionYear == 2024) return 0.30;
    if (connectionYear == 2025) return 0.45;
    if (connectionYear == 2026) return 0.60;
    if (connectionYear == 2027) return 0.75;
    if (connectionYear == 2028) return 0.90;
    return 1.0; // 2029 em diante
  }

  Map<String, double> calculateInvestment({
    required double investmentSize,
    required double monthlyConsumptionKwh,
    required double averageTariff,
    required double solarIrradiationKwhPerKwpPerDay,
    required int connectionYear,
    required double tusd,
    required double te,
    required double systemCostPerKwp,
    required double annualDegradationRate,
    required double systemLossFactor,
    required double annualOMCostPerKwp,
    int projectionYears = 30,
  }) {
    final double estimatedKwpNeeded = monthlyConsumptionKwh / (solarIrradiationKwhPerKwpPerDay * systemLossFactor * 30);
    final double actualInvestment = max(investmentSize, estimatedKwpNeeded * systemCostPerKwp);

    double totalSavings = 0.0;
    int paybackYears = 0;

    final fioBChargePercentage = _getFioBChargePercentage(connectionYear);

    for (int year = 1; year <= projectionYears; year++) {
      final double annualGenerationKwh = (estimatedKwpNeeded * solarIrradiationKwhPerKwpPerDay * 365 * systemLossFactor) * pow(1 - annualDegradationRate, year - 1);
      
      final currentTusd = tusd * pow(1 + _defaultAnnualInflationRate, year - 1);
      final currentTe = te * pow(1 + _defaultAnnualInflationRate, year - 1);

      final fioBCost = annualGenerationKwh * currentTusd * fioBChargePercentage;
      final annualSavings = annualGenerationKwh * (currentTusd + currentTe) - fioBCost;

      final currentAnnualOMCost = annualOMCostPerKwp * estimatedKwpNeeded * pow(1 + _defaultOMCostInflationRate, year - 1);

      totalSavings += (annualSavings - currentAnnualOMCost);

      if (totalSavings >= actualInvestment && paybackYears == 0) {
        paybackYears = year;
      }
    }

    final double roi = ((totalSavings - actualInvestment) / actualInvestment) * 100;

    return {
      'roi': roi,
      'paybackYears': paybackYears.toDouble(),
    };
  }
}