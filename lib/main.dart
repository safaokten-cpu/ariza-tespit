import 'package:flutter/material.dart';

import 'l10n/app_strings.dart';
import 'screens/home_shell.dart';
import 'screens/login_screen.dart';
import 'services/auth_service.dart';
import 'services/settings_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final settings = SettingsService();
  final auth = AuthService();
  await settings.init();
  await auth.init();
  runApp(ArizaTespitApp(settings: settings, auth: auth));
}

class ArizaTespitApp extends StatelessWidget {
  const ArizaTespitApp({
    super.key,
    required this.settings,
    required this.auth,
  });

  final SettingsService settings;
  final AuthService auth;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([settings, auth]),
      builder: (context, _) {
        final startScreen = settings.onboardingDone || auth.isSignedIn
            ? HomeShell(settings: settings, auth: auth)
            : LoginScreen(settings: settings, auth: auth);
        return MaterialApp(
          title: AppStrings.t('app_title'),
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: settings.themeMode,
          home: startScreen,
        );
      },
    );
  }
}
