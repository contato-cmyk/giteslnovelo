import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class AuthService {
  static const String _baseUrl = 'http://localhost:3000/auth';
  static const String _tokenKey = 'token';
  static const String _isAdminKey = 'isAdmin';
  static const String _proficiencyStatusKey = 'proficiencyStatus';

  // Salva o token
  static Future<void> _saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
  }

  // Pega o token
  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey);
  }

  // Salva o status de admin
  static Future<void> _saveIsAdmin(bool isAdmin) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_isAdminKey, isAdmin);
  }

  // Pega o status de admin
  static Future<bool?> getIsAdmin() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_isAdminKey);
  }

  // Salva o status de proficiência
  static Future<void> _saveProficiencyStatus(String status) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_proficiencyStatusKey, status);
  }

  // Pega o status de proficiência
  static Future<String?> getProficiencyStatus() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_proficiencyStatusKey);
  }

  // Apaga o token e outros dados (logout)
  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_isAdminKey);
    await prefs.remove(_proficiencyStatusKey);
  }

  // Método de Registro
  Future<bool> register(String nome, String email, String senha) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/register'),
      headers: <String, String>{
        'Content-Type': 'application/json; charset=UTF-8',
      },
      body: jsonEncode(<String, String>{
        'nome': nome,
        'email': email,
        'senha': senha,
      }),
    );

    if (response.statusCode == 201) {
      return true; // Registro bem-sucedido
    } else {
      // Você pode querer tratar os erros de forma mais específica aqui
      print('Falha no registro: ${response.body}');
      return false;
    }
  }

  // Método de Login
  Future<bool> login(String email, String senha) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/login'),
      headers: <String, String>{
        'Content-Type': 'application/json; charset=UTF-8',
      },
      body: jsonEncode(<String, String>{
        'email': email,
        'senha': senha,
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      await _saveToken(data['token']);
      await _saveIsAdmin(data['isAdmin'] ?? false); // Salva o status de admin
      await _saveProficiencyStatus(data['proficiencyStatus'] ?? 'not_submitted'); // Salva o status de proficiência
      return true; // Login bem-sucedido
    } else {
      print('Falha no login: ${response.body}');
      return false;
    }
  }
}