import 'package:flutter/material.dart';
import '../../../core/constants/app_color.dart';
import '../../../logic/managers/connection_manager.dart';
import '../connect/connect_view.dart';
import '../home/home_view.dart';

class SplashView extends StatefulWidget {
  const SplashView({super.key});

  @override
  State<SplashView> createState() => _SplashViewState();
}

class _SplashViewState extends State<SplashView> {
  @override
  void initState() {
    super.initState();
    _initApp();
  }

  Future<void> _initApp() async {
    await Future.delayed(const Duration(seconds: 2)); // splash duration
    final mode = await ConnectionManager.detectMode();

    if (!mounted) return;

    if (mode == ConnectionMode.online) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const HomeView()),
      );
    } else if (mode == ConnectionMode.local) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const ConnectView()),
      );
    } else {
      _showNoConnectionDialog();
    }
  }

  void _showNoConnectionDialog() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('No Connection'),
        content: const Text(
          'No Wi-Fi or Internet detected.\nPlease enable Wi-Fi or connect to a hotspot.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _initApp();
            },
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primary,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.wifi_tethering_rounded,
              size: 100,
              color: Colors.white,
            ),
            const SizedBox(height: 16),
            const Text(
              'NearLink',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Colors.white,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 32),
            const CircularProgressIndicator(
              color: Colors.white,
              strokeWidth: 3,
            ),
          ],
        ),
      ),
    );
  }
}
