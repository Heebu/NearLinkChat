import 'package:flutter/material.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../../core/constants/app_color.dart';
import '../../../core/services/background_service.dart';
import '../../../core/services/socket_service.dart';
import '../../../core/services/file_server_service.dart';
import '../../../logic/managers/connection_manager.dart';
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

    // Request permissions before starting network services
    await [
      Permission.location,
      Permission.nearbyWifiDevices,
      Permission.notification,
    ].request();

    // Initialize services now that permissions are (hopefully) granted
    await initializeBackgroundService();
    await SocketService().init();
    await FileServerService.startServer();
    await ConnectionManager.initialize();

    // Get local IP from the UI isolate (reliable) and push it to the
    // background isolate (where NetworkInterface.list() can return empty).
    final localIp = await SocketService().getLocalIp();
    if (localIp != null) {
      FlutterBackgroundService().invoke('set_local_ip', {'ip': localIp});
    }

    final mode = await ConnectionManager.detectMode();

    if (!mounted) return;

    if (mode == ConnectionMode.local) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const HomeView()),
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
