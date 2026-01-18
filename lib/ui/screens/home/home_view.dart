import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:stacked/stacked.dart';
import '../../../core/constants/app_color.dart';
import '../discover/discover_view.dart';
import 'home_viewmodel.dart';
import 'package:google_fonts/google_fonts.dart';

class HomeView extends StackedView<HomeViewModel> {
  const HomeView({super.key});

  @override
  Widget builder(BuildContext context, HomeViewModel viewModel, Widget? child) {
    if (!viewModel.hasCheckedProfile) {
      viewModel.hasCheckedProfile = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        viewModel.init(context);
      });
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              _buildHeader(viewModel),
              const SizedBox(height: 40),

              // Status Card
              _buildStatusCard(viewModel),
              const SizedBox(height: 30),

              // Actions
              if (!viewModel.isConnected && !viewModel.isHosting) ...[
                _buildActionCard(
                  context,
                  title: "Start Hosting",
                  subtitle: "Create a room for others to join",
                  icon: Icons.wifi_tethering,
                  color: AppColors.primary,
                  onTap: viewModel.startHosting,
                ).animate().fade().slideY(begin: 0.2, end: 0, delay: 100.ms),
                const SizedBox(height: 16),
                _buildActionCard(
                  context,
                  title: "Join a Room",
                  subtitle: "Connect via IP address",
                  icon: Icons.link,
                  color: AppColors.accent,
                  onTap: () => _showConnectDialog(context, viewModel),
                ).animate().fade().slideY(begin: 0.2, end: 0, delay: 200.ms),
                const SizedBox(height: 16),
                _buildActionCard(
                  context,
                  title: "Scan Nearby",
                  subtitle: "Find devices on your network",
                  icon: Icons.radar,
                  color: Colors.blueAccent,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const DiscoveryView()),
                  ),
                ).animate().fade().slideY(begin: 0.2, end: 0, delay: 300.ms),
              ] else ...[
                // Active Connection Controls
                if (viewModel.isConnected)
                  _buildActiveConnectionControls(
                    context,
                    viewModel,
                  ).animate().fade().scale(),

                if (viewModel.isHosting && !viewModel.isConnected)
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.darkSurface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: AppColors.primary.withOpacity(0.3),
                      ),
                    ),
                    child: Column(
                      children: [
                        const CircularProgressIndicator(
                          color: AppColors.primary,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          "Hosting & Waiting...",
                          style: GoogleFonts.poppins(
                            color: Colors.white70,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ).animate().fade(),

                const SizedBox(height: 20),
                OutlinedButton.icon(
                  onPressed: viewModel.disconnect,
                  icon: const Icon(Icons.power_settings_new),
                  label: const Text("Disconnect / Stop Hosting"),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.error,
                    side: const BorderSide(color: AppColors.error),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                ).animate().fade(delay: 400.ms),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(HomeViewModel viewModel) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "NearLink",
          style: GoogleFonts.poppins(
            fontSize: 32,
            fontWeight: FontWeight.bold,
            color: AppColors.primary,
          ),
        ).animate().fade().slideX(),
        const SizedBox(height: 8),
        Text(
          "Secure Local Communication",
          style: GoogleFonts.poppins(fontSize: 16, color: Colors.grey),
        ).animate().fade(delay: 200.ms).slideX(),
      ],
    );
  }

  Widget _buildStatusCard(HomeViewModel viewModel) {
    final isOnline = viewModel.isConnected || viewModel.isHosting;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isOnline
            ? AppColors.secondary.withOpacity(0.2)
            : AppColors.darkSurface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isOnline ? AppColors.primary : Colors.white10,
        ),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Your IP Address",
                    style: GoogleFonts.poppins(
                      color: Colors.grey,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(
                        viewModel.localIp,
                        style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: viewModel.copyLocalIp,
                        child: const Icon(
                          Icons.copy,
                          size: 16,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: isOnline
                      ? AppColors.success.withOpacity(0.2)
                      : Colors.white10,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.circle,
                      size: 10,
                      color: isOnline ? AppColors.success : Colors.grey,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      viewModel.connectionStatus,
                      style: GoogleFonts.poppins(
                        color: isOnline ? AppColors.success : Colors.grey,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    ).animate().scale(delay: 300.ms);
  }

  Widget _buildActionCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Ink(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.darkSurface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.white10),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.2),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: GoogleFonts.poppins(
                      color: Colors.grey,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios,
              color: Colors.grey.shade700,
              size: 16,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActiveConnectionControls(
    BuildContext context,
    HomeViewModel viewModel,
  ) {
    return Column(
      children: [
        _buildActionCard(
          context,
          title: "Open Chat",
          subtitle: "Start messaging securely",
          icon: Icons.chat_bubble_rounded,
          color: AppColors.accent,
          onTap: () => viewModel.goToChat(
            context,
            "192.168.0.103",
          ), // TODO: Fix hardcoded IP
        ),
        const SizedBox(height: 16),
        _buildActionCard(
          context,
          title: "Voice Call",
          subtitle: "Start a private voice call",
          icon: Icons.phone_in_talk,
          color: Colors.orangeAccent,
          onTap: () => viewModel.startVoiceCall(context),
        ),
      ],
    );
  }

  Future<void> _showConnectDialog(
    BuildContext context,
    HomeViewModel viewModel,
  ) async {
    final controller = TextEditingController();
    final ip = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.darkSurface,
        title: Text(
          "Connect to Peer",
          style: GoogleFonts.poppins(color: Colors.white),
        ),
        content: TextField(
          controller: controller,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            labelText: "Enter Host IP",
            labelStyle: const TextStyle(color: Colors.grey),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.white24),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.primary),
            ),
          ),
          keyboardType: TextInputType.number,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text("Connect"),
          ),
        ],
      ),
    );
    if (ip != null && ip.isNotEmpty) {
      viewModel.connectToPeer(context, ip);
    }
  }

  @override
  HomeViewModel viewModelBuilder(BuildContext context) => HomeViewModel();
}
