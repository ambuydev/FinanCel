import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'auth_controller.dart';

class BiometricLockWrapper extends ConsumerStatefulWidget {
  final Widget child;

  const BiometricLockWrapper({
    super.key,
    required this.child,
  });

  @override
  ConsumerState<BiometricLockWrapper> createState() => _BiometricLockWrapperState();
}

class _BiometricLockWrapperState extends ConsumerState<BiometricLockWrapper> {
  bool _isUnlocked = false;
  bool _isAuthenticating = false;

  @override
  void initState() {
    super.initState();
    _checkAndPromptBiometrics();
  }

  Future<void> _checkAndPromptBiometrics() async {
    final bioService = ref.read(biometricServiceProvider);
    final enabled = await bioService.isBiometricEnabled();

    if (!enabled) {
      if (mounted) setState(() => _isUnlocked = true);
      return;
    }

    _authenticate();
  }

  Future<void> _authenticate() async {
    if (_isAuthenticating) return;
    setState(() => _isAuthenticating = true);

    final bioService = ref.read(biometricServiceProvider);
    final success = await bioService.authenticate(
      localizedReason: 'Por favor, autentícate para acceder a FinanCel.',
    );

    if (mounted) {
      setState(() {
        _isUnlocked = success;
        _isAuthenticating = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isUnlocked) {
      return widget.child;
    }

    return Scaffold(
      backgroundColor: Colors.indigo.shade900,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircleAvatar(
                radius: 48,
                backgroundColor: Colors.white24,
                child: Icon(Icons.lock, size: 48, color: Colors.white),
              ),
              const SizedBox(height: 24),
              const Text(
                'FinanCel Bloqueado',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
              ),
              const SizedBox(height: 12),
              const Text(
                'Los datos del hogar están protegidos por autenticación biométrica.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 32),
              ElevatedButton.icon(
                onPressed: _isAuthenticating ? null : _authenticate,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  backgroundColor: Colors.tealAccent.shade400,
                  foregroundColor: Colors.black,
                ),
                icon: const Icon(Icons.fingerprint),
                label: Text(_isAuthenticating ? 'Verificando...' : 'Desbloquear'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
