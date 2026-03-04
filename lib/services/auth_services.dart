import 'package:firebase_auth/firebase_auth.dart';
import 'firebase_service.dart';

class AuthService {
  Future<bool> login(String email, String password) async {
    try {
      final user = await FirebaseService.signInWithEmail(email, password);
      return user != null;
    } catch (e) {
      return false;
    }
  }

  Future<bool> signUp(String email, String password) async {
    try {
      final user = await FirebaseService.signUpWithEmail(email, password);
      return user != null;
    } catch (e) {
      return false;
    }
  }

  Future<void> logout() async {
    await FirebaseService.signOut();
  }

  bool isUserLoggedIn() {
    return FirebaseService.getCurrentUser() != null;
  }
}