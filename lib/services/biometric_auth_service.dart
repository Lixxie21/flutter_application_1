import 'package:local_auth/local_auth.dart';
import 'package:flutter/services.dart';

class BiometricAuthService {
  final LocalAuthentication _localAuth = LocalAuthentication();

  // Verificar si hay biometría disponible
  Future<bool> isBiometricAvailable() async {
    try {
      return await _localAuth.canCheckBiometrics &&
          await _localAuth.isDeviceSupported();
    } on PlatformException catch (e) {
      print('Error checking biometrics: $e');
      return false;
    }
  }

  // Obtener tipos de biometría disponibles
  Future<List<BiometricType>> getAvailableBiometrics() async {
    try {
      return await _localAuth.getAvailableBiometrics();
    } on PlatformException catch (e) {
      print('Error getting biometrics: $e');
      return [];
    }
  }

  // Autenticar con huella/rostro
  Future<bool> authenticateWithBiometrics() async {
    try {
      final authenticated = await _localAuth.authenticate(
        localizedReason: 'Autentícate para acceder a tus notas privadas',
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
        ),
      );
      return authenticated;
    } on PlatformException catch (e) {
      print('Error authenticating: $e');
      return false;
    }
  }

  // Obtener nombre del método biométrico
  String getBiometricName(List<BiometricType> biometrics) {
    if (biometrics.contains(BiometricType.face)) {
      return 'reconocimiento facial';
    } else if (biometrics.contains(BiometricType.fingerprint)) {
      return 'huella digital';
    } else {
      return 'biometría';
    }
  }
}