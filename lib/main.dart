import 'package:flutter/material.dart';
import 'package:near_link/ui/screens/splash/splash_view.dart';
import 'package:stacked_services/stacked_services.dart';
import 'app/app.router.dart';
import 'core/constants/light_theme.dart';
import 'logic/managers/connection_manager.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize any necessary services (e.g. sockets, Firebase)
  await ConnectionManager.initialize();
  runApp(const NearLinkApp());
}

class NearLinkApp extends StatelessWidget {
  const NearLinkApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NearLink',
      debugShowCheckedModeBanner: false,
      theme: lightTheme,
      darkTheme: darkTheme,
      themeMode: ThemeMode.system,
      home: SplashView(),
    );
  }
}
