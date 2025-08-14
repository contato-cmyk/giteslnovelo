import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class RecoveryService {
  final String _baseUrl = 'http://localhost:3000'; // Replace with your backend URL
  final _storage = const FlutterSecureStorage();

  Future<Map<String, dynamic>> getRecoveryRequests() async {
    final token = await _storage.read(key: 'token');

    final response = await http.get(
      Uri.parse('$_baseUrl/api/recovery/requests'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      return {'success': true, 'data': jsonDecode(response.body)};
    } else {
      return {'success': false, 'error': jsonDecode(response.body)['error']};
    }
  }

  Future<Map<String, dynamic>> getRecoveryRequestDetails(String requestId) async {
    final token = await _storage.read(key: 'token');

    final response = await http.get(
      Uri.parse('$_baseUrl/api/recovery/requests/$requestId'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      return {'success': true, 'data': jsonDecode(response.body)};
    } else {
      return {'success': false, 'error': jsonDecode(response.body)['error']};
    }
  }

  Future<Map<String, dynamic>> submitProposal(String requestId, String description, double? estimatedValue) async {
    final token = await _storage.read(key: 'token');

    final response = await http.post(
      Uri.parse('$_baseUrl/api/recovery/requests/$requestId/proposals'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'description': description,
        'estimated_value': estimatedValue,
      }),
    );

    if (response.statusCode == 201) {
      return {'success': true, 'data': jsonDecode(response.body)};
    } else {
      return {'success': false, 'error': jsonDecode(response.body)['error']};
    }
  }

  Future<Map<String, dynamic>> getProposals(String requestId) async {
    final token = await _storage.read(key: 'token');

    final response = await http.get(
      Uri.parse('$_baseUrl/api/recovery/requests/$requestId/proposals'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      return {'success': true, 'data': jsonDecode(response.body)};
    } else {
      return {'success': false, 'error': jsonDecode(response.body)['error']};
    }
  }

  Future<Map<String, dynamic>> acceptProposal(String proposalId) async {
    final token = await _storage.read(key: 'token');

    final response = await http.post(
      Uri.parse('$_baseUrl/api/recovery/proposals/$proposalId/accept'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      return {'success': true, 'data': jsonDecode(response.body)};
    } else {
      return {'success': false, 'error': jsonDecode(response.body)['error']};
    }
  }
}
