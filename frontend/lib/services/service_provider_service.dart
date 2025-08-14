import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class ServiceProviderService {
  final String _baseUrl = 'http://localhost:3000'; // Replace with your backend URL
  final _storage = const FlutterSecureStorage();

  Future<Map<String, dynamic>> registerServiceProvider(String companyName, String? cnpj, List<String> specialties, List<String> certifications) async {
    final token = await _storage.read(key: 'token');

    final response = await http.post(
      Uri.parse('$_baseUrl/api/service-providers/register'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'company_name': companyName,
        'cnpj': cnpj,
        'specialties': specialties,
        'certifications': certifications,
      }),
    );

    if (response.statusCode == 201) {
      return {'success': true, 'data': jsonDecode(response.body)};
    } else {
      return {'success': false, 'error': jsonDecode(response.body)['error']};
    }
  }
}
