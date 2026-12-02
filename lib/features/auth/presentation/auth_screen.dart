import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'auth_controller.dart';
import '../../hogar/presentation/household_controller.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _loginFormKey = GlobalKey<FormState>();
  final _signUpFormKey = GlobalKey<FormState>();

  final _emailLoginController = TextEditingController();
  final _passwordLoginController = TextEditingController();

  final _nameSignUpController = TextEditingController();
  final _emailSignUpController = TextEditingController();
  final _passwordSignUpController = TextEditingController();
  final _householdNameSignUpController = TextEditingController(text: 'Mi Hogar');
  final _resetEmailController = TextEditingController();

  @override
  void dispose() {
    _emailLoginController.dispose();
    _passwordLoginController.dispose();
    _nameSignUpController.dispose();
    _emailSignUpController.dispose();
    _passwordSignUpController.dispose();
    _householdNameSignUpController.dispose();
    _resetEmailController.dispose();
    super.dispose();
  }

  void _submitLogin() async {
    if (!_loginFormKey.currentState!.validate()) return;

    await ref.read(authControllerProvider.notifier).signIn(
          email: _emailLoginController.text.trim(),
          password: _passwordLoginController.text.trim(),
        );

    final state = ref.read(authControllerProvider);
    if (state.hasError && mounted) {
      final msg = state.error.toString().replaceAll('Exception: ', '');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: Colors.red.shade800),
      );
    }
  }

  void _submitSignUp() async {
    if (!_signUpFormKey.currentState!.validate()) return;

    await ref.read(authControllerProvider.notifier).signUp(
          email: _emailSignUpController.text.trim(),
          password: _passwordSignUpController.text.trim(),
          displayName: _nameSignUpController.text.trim(),
          householdName: _householdNameSignUpController.text.trim(),
        );

    final state = ref.read(authControllerProvider);
    if (state.hasError && mounted) {
      final msg = state.error.toString().replaceAll('Exception: ', '');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: Colors.red.shade800),
      );
    }
  }

  void _submitGoogleSignIn() async {
    final googleUser = await ref.read(authControllerProvider.notifier).signInWithGoogle();

    final state = ref.read(authControllerProvider);
    if (state.hasError && mounted) {
      final msg = state.error.toString().replaceAll('Exception: ', '');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: Colors.red.shade800),
      );
      return;
    }

    if (googleUser != null) {
      final hogRepo = ref.read(householdRepositoryProvider);
      final personal = await hogRepo.ensurePersonalHousehold(googleUser);
      ref.read(currentHouseholdIdProvider.notifier).setHouseholdId(personal.id);
    }
  }

  void _submitDemoSignIn() async {
    await ref.read(authControllerProvider.notifier).signInAnonymously();

    final state = ref.read(authControllerProvider);
    if (state.hasError && mounted) {
      final msg = state.error.toString().replaceAll('Exception: ', '');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: Colors.red.shade800),
      );
    }
  }

  void _showForgotPasswordDialog() {
    _resetEmailController.text = _emailLoginController.text.trim();

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.lock_reset, color: Colors.indigo),
              SizedBox(width: 8),
              Text('Restablecer Contraseña'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Ingresa tu correo electrónico para recibir el enlace de restablecimiento:'),
              const SizedBox(height: 16),
              TextField(
                controller: _resetEmailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Correo Electrónico *',
                  prefixIcon: Icon(Icons.email),
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () async {
                final email = _resetEmailController.text.trim();
                if (email.isEmpty || !email.contains('@')) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Por favor ingresa un correo válido.')),
                  );
                  return;
                }

                Navigator.of(context).pop();

                await ref.read(authControllerProvider.notifier).sendPasswordResetEmail(email);

                final state = ref.read(authControllerProvider);
                if (state.hasError && mounted) {
                  final msg = state.error.toString().replaceAll('Exception: ', '');
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(msg), backgroundColor: Colors.red.shade800),
                  );
                } else if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Se envió un correo a $email con instrucciones de restablecimiento.'),
                      backgroundColor: Colors.green.shade800,
                    ),
                  );
                }
              },
              child: const Text('Enviar Correo'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    final isLoading = authState.isLoading;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('FinanCel - Autenticación'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Iniciar Sesión'),
              Tab(text: 'Registrarse'),
            ],
          ),
        ),
        body: isLoading
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(
                children: [
                  // Tab 1: Iniciar Sesión
                  SingleChildScrollView(
                    padding: const EdgeInsets.all(24.0),
                    child: Form(
                      key: _loginFormKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Icon(Icons.account_balance_wallet, size: 70, color: Colors.indigo),
                          const SizedBox(height: 16),
                          Text(
                            'Bienvenido a FinanCel',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Presupuesto del Hogar para Uruguay',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.grey),
                          ),
                          const SizedBox(height: 24),

                          // Google Sign-In Button
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              side: const BorderSide(color: Colors.indigo),
                            ),
                            icon: const Icon(Icons.g_mobiledata, size: 30, color: Colors.indigo),
                            label: const Text('Continuar con Google', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.indigo)),
                            onPressed: _submitGoogleSignIn,
                          ),
                          const SizedBox(height: 20),
                          const Row(
                            children: [
                              Expanded(child: Divider()),
                              Padding(
                                padding: EdgeInsets.symmetric(horizontal: 8.0),
                                child: Text('O ingresa con Email', style: TextStyle(fontSize: 12, color: Colors.grey)),
                              ),
                              Expanded(child: Divider()),
                            ],
                          ),
                          const SizedBox(height: 20),

                          TextFormField(
                            controller: _emailLoginController,
                            keyboardType: TextInputType.emailAddress,
                            decoration: const InputDecoration(
                              labelText: 'Correo Electrónico *',
                              prefixIcon: Icon(Icons.email),
                              border: OutlineInputBorder(),
                            ),
                            validator: (val) => val == null || !val.contains('@') ? 'Ingrese un email válido' : null,
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _passwordLoginController,
                            obscureText: true,
                            decoration: const InputDecoration(
                              labelText: 'Contraseña *',
                              prefixIcon: Icon(Icons.lock),
                              border: OutlineInputBorder(),
                            ),
                            validator: (val) => val == null || val.length < 6 ? 'Mínimo 6 caracteres' : null,
                          ),
                          const SizedBox(height: 8),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: _showForgotPasswordDialog,
                              child: const Text('¿Olvidaste tu contraseña?'),
                            ),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                            onPressed: _submitLogin,
                            child: const Text('Iniciar Sesión con Email', style: TextStyle(fontSize: 16)),
                          ),
                          const SizedBox(height: 24),
                          const Divider(),
                          TextButton.icon(
                            onPressed: _submitDemoSignIn,
                            icon: const Icon(Icons.play_circle_outline, color: Colors.teal),
                            label: const Text('Explorar FinanCel en Modo Demo', style: TextStyle(color: Colors.teal, fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Tab 2: Registrarse
                  SingleChildScrollView(
                    padding: const EdgeInsets.all(24.0),
                    child: Form(
                      key: _signUpFormKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Crear nueva cuenta de Hogar',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 16),

                          // Google Sign-In Button on Signup Tab
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              side: const BorderSide(color: Colors.indigo),
                            ),
                            icon: const Icon(Icons.g_mobiledata, size: 30, color: Colors.indigo),
                            label: const Text('Registrarse con Google', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.indigo)),
                            onPressed: _submitGoogleSignIn,
                          ),
                          const SizedBox(height: 20),
                          const Row(
                            children: [
                              Expanded(child: Divider()),
                              Padding(
                                padding: EdgeInsets.symmetric(horizontal: 8.0),
                                child: Text('O regístrate con Email', style: TextStyle(fontSize: 12, color: Colors.grey)),
                              ),
                              Expanded(child: Divider()),
                            ],
                          ),
                          const SizedBox(height: 20),

                          TextFormField(
                            controller: _nameSignUpController,
                            decoration: const InputDecoration(
                              labelText: 'Nombre Completo *',
                              prefixIcon: Icon(Icons.person),
                              border: OutlineInputBorder(),
                            ),
                            validator: (val) => val == null || val.trim().isEmpty ? 'Ingrese su nombre' : null,
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _emailSignUpController,
                            keyboardType: TextInputType.emailAddress,
                            decoration: const InputDecoration(
                              labelText: 'Correo Electrónico *',
                              prefixIcon: Icon(Icons.email),
                              border: OutlineInputBorder(),
                            ),
                            validator: (val) => val == null || !val.contains('@') ? 'Ingrese un email válido' : null,
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _passwordSignUpController,
                            obscureText: true,
                            decoration: const InputDecoration(
                              labelText: 'Contraseña *',
                              prefixIcon: Icon(Icons.lock),
                              border: OutlineInputBorder(),
                            ),
                            validator: (val) => val == null || val.length < 6 ? 'Mínimo 6 caracteres' : null,
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _householdNameSignUpController,
                            decoration: const InputDecoration(
                              labelText: 'Nombre del Hogar *',
                              prefixIcon: Icon(Icons.home),
                              border: OutlineInputBorder(),
                            ),
                            validator: (val) => val == null || val.trim().isEmpty ? 'Ingrese el nombre de su hogar' : null,
                          ),
                          const SizedBox(height: 24),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                            onPressed: _submitSignUp,
                            child: const Text('Registrarse y Crear Hogar', style: TextStyle(fontSize: 16)),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
