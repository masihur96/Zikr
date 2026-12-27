import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'screens/auth_screen.dart';
import 'screens/home_shell.dart';
import 'state/zikr_controller.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  final controller = ZikrController();
  await controller.init();

  runApp(ZikrApp(controller: controller));
}

/// Root Zikr Flutter application.
class ZikrApp extends StatelessWidget {
  const ZikrApp({super.key, required this.controller});

  final ZikrController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final themeMode =
            controller.isDarkMode ? ThemeMode.dark : ThemeMode.light;
        final darkColors =
            controller.isOledMode ? ZikrColors.oled : ZikrColors.dark;
        return MaterialApp(
          title: 'Zikr',
          debugShowCheckedModeBanner: false,
          theme: buildZikrTheme(ZikrColors.light),
          darkTheme: buildZikrTheme(darkColors),
          themeMode: themeMode,
          home: controller.hasStarted
              ? HomeShell(controller: controller)
              : AuthScreen(controller: controller),
        );
      },
    );
  }
}
