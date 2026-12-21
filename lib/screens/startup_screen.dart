/// The first thing on screen: loads the settings, connects to Supabase and
/// restores the saved login. Then it hands over to KoderzApp.
library;

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../app.dart';
import '../config/app_config.dart';
import '../services/auth_service.dart';
import '../state/auth_controller.dart';
import '../widgets/app_button.dart';
import '../widgets/form.dart';

class StartupScreen extends StatefulWidget {
  const StartupScreen({super.key, required this.theme});

  final ThemeData theme;

  @override
  State<StartupScreen> createState() => _StartupScreenState();
}

class _StartupScreenState extends State<StartupScreen> {
  AuthController? _controller;
  String? _problem;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    final client = http.Client();
    try {
      final settings = await AppConfig.loadSupabaseSettings(client);
      final auth = await SupabaseAuthService.connect(settings);
      if (!mounted) return;
      setState(() {
        _controller = AuthController(
          auth: auth,
          apiBaseUrl: AppConfig.apiBaseUrl,
        );
      });
    } catch (error) {
      debugPrint('Start-up failed: $error');
      if (!mounted) return;
      setState(() {
        _problem = error is ConfigException
            ? error.message
            : 'Koderz could not start. Please try again.';
      });
    } finally {
      client.close();
    }
  }

  void _retry() {
    setState(() => _problem = null);
    _start();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    return controller == null
        ? KoderzApp(
            theme: widget.theme,
            home: _Waiting(problem: _problem, onRetry: _retry),
          )
        : ChangeNotifierProvider.value(
            value: controller,
            child: KoderzApp(key: const ValueKey('app'), theme: widget.theme),
          );
  }
}

class _Waiting extends StatelessWidget {
  const _Waiting({required this.problem, required this.onRetry});

  final String? problem;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final problem = this.problem;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const Logo(size: 34),
                const SizedBox(height: 24),
                if (problem == null)
                  const CircularProgressIndicator()
                else ...[
                  ErrorAlert(problem),
                  const SizedBox(height: 12),
                  // Help for the developer, not for students.
                  if (kDebugMode)
                    const Text(
                      'Start it with "npm run dev" in the backend folder. '
                      'In Chrome, this app must run on port 5500, because the '
                      'server only answers addresses that it knows.',
                    ),
                  const SizedBox(height: 20),
                  AppButton('Try again', onPressed: onRetry),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
