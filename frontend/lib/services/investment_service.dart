import 'dart:convert';
import 'dart:math';
import 'package:http/http.dart' as http;

class InvestmentService {
  static const Map<String, Map<String, double>> _capitalCoordinates = {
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
  };

  static const double _defaultAnnualInflationRate = 0.05;
  static const double _defaultOMCostInflationRate = 0.03;
  static const double _defaultSolarIrradiationKwhPerKwpPerDay = 4.5;

  static List<String> getStates() {
    return _capitalCoordinates.keys.toList()..sort();
  }

  Future<double> getSolarIrradiation(String state) async {
    final coordinates = _capitalCoordinates[state.toUpperCase()];
    if (coordinates == null) {
      return _defaultSolarIrradiationKwhPerKwpPerDay;
    }

    final lat = coordinates['lat'];
    final lon = coordinates['lon'];
    final uri = Uri.parse('http://localhost:3000/api/solar-radiation?lat=$lat&lon=$lon');

    try {
      final response = await http.get(uri);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['average_daily_radiation_kwh'];
      } else {
        return _defaultSolarIrradiationKwhPerKwpPerDay;
      }
    } catch (e) {
      return _defaultSolarIrradiationKwhPerKwpPerDay;
    }
  }

  Future<Map<String, double>> getAneelTariff(String state, String investmentProfile, {String? distributor, String? tariffGroup}) async {
    String url = 'http://localhost:3000/api/aneel-tariff?state=$state&investmentProfile=$investmentProfile';
    if (distributor != null) {
      url += '&distributor=$distributor';
    }
    if (tariffGroup != null) {
      url += '&tariffGroup=$tariffGroup';
    }
    final uri = Uri.parse(url);

    try {
      final response = await http.get(uri);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'te': (data['te'] as num?)?.toDouble() ?? 0.40,
          'tusd': (data['tusd'] as num?)?.toDouble() ?? 0.40,
        };
      } else {
        return {'te': 0.40, 'tusd': 0.40}; // Fallback
      }
    } catch (e) {
      return {'te': 0.40, 'tusd': 0.40}; // Fallback
    }
  }

  Future<List<String>> getDistributors(String state, String investmentProfile) async {
    final uri = Uri.parse('http://localhost:3000/api/aneel-tariffs/distributors?state=$state&investmentProfile=$investmentProfile');
    try {
      final response = await http.get(uri);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return List<String>.from(data['distributors']);
      } else {
        return [];
      }
    } catch (e) {
      return [];
    }
  }

  Future<List<String>> getTariffGroups(String state, String investmentProfile, String distributor) async {
    final uri = Uri.parse('http://localhost:3000/api/aneel-tariffs/tariff-groups?state=$state&investmentProfile=$investmentProfile&distributor=$distributor');
    try {
      final response = await http.get(uri);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return List<String>.from(data['tariffGroups']);
      } else {
        return [];
      }
    } catch (e) {
      return [];
    }
  }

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