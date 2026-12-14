import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../data/app_data_repository.dart';
import '../services/auth_service.dart';
import '../services/notification_service.dart';
import 'home_screen.dart';
import 'login_screen.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key, this.dataRepository, this.reminderService});

  final AppDataRepository? dataRepository;
  final TaskReminderService? reminderService;

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late Future<bool> _sessionCheck;

  @override
  void initState() {
    super.initState();
    _sessionCheck = _validateSession();
  }

  Future<bool> _validateSession() async {
    _debugAuth('Validasi sesi dimulai');
    try {
      await AuthService.debugTokenStatus();
      await AuthService.getMe();
      _debugAuth('GET /auth/me berhasil; membuka Home');
      return true;
    } on AuthException catch (error) {
      _debugAuth('Sesi ditolak HTTP ${error.statusCode}: ${error.message}');
      return false;
    } catch (error) {
      _debugAuth('Validasi sesi gagal (${error.runtimeType}): $error');
      rethrow;
    }
  }

  void _debugAuth(String message) {
    if (kDebugMode) debugPrint('[AUTH DEBUG] $message');
  }

  void _retry() {
    setState(() {
      _sessionCheck = _validateSession();
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _sessionCheck,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError) {
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.wifi_off_rounded, size: 56),
                    const SizedBox(height: 16),
                    const Text(
                      'Tidak dapat terhubung ke server.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Periksa koneksi internet dan pastikan backend aktif.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: _retry,
                      child: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        if (snapshot.data == true) {
          return HomeScreen(
            dataRepository: widget.dataRepository,
            reminderService: widget.reminderService,
          );
        }

        return const LoginScreen();
      },
    );
  }
}
