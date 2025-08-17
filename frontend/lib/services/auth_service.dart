import 'package:supabase_flutter/supabase_flutter.dart';

class AuthService {
  final GoTrueClient _auth = Supabase.instance.client.auth;

  Future<User?> signUp(String email, String password, {String? nome}) async {
    final AuthResponse res = await _auth.signUp(email: email, password: password, data: {'nome': nome});
    return res.user;
  }

  Future<User?> signIn(String email, String password) async {
    final AuthResponse res = await _auth.signInWithPassword(email: email, password: password);
    return res.user;
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }

  User? getCurrentUser() {
    return _auth.currentUser;
  }

  Future<String?> getUserRole() async {
    final user = _auth.currentUser;
    if (user == null) {
      return null;
    }

    final response = await Supabase.instance.client
        .from('profiles')
        .select('role')
        .eq('id', user.id)
        .single();

    return response['role'];
  }
}
