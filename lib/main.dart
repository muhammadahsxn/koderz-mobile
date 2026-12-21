/// Starts the app. The real start-up work (settings, Supabase) happens in
/// StartupScreen, so that a problem there shows a message and not a blank page.
library;

import 'package:material_ui/material_ui.dart';

import 'config/theme.dart';
import 'screens/startup_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(StartupScreen(theme: buildTheme()));
}
