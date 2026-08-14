import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:stacked/stacked.dart';
import '../../../core/constants/app_color.dart';
import 'discover_viewmodel.dart';
import '../chat/chat_view.dart';

class DiscoveryView extends StatelessWidget {
  const DiscoveryView({super.key});

  @override
  Widget build(BuildContext context) {
    return ViewModelBuilder<DiscoveryViewModel>.reactive(
      viewModelBuilder: () => DiscoveryViewModel(),
      onViewModelReady: (model) => model.init(),
      builder: (context, model, _) => Scaffold(
        backgroundColor: AppColors.darkBackground,
        appBar: AppBar(
          backgroundColor: AppColors.darkBackground,
          title: Text(
            'Nearby Devices',
            style: GoogleFonts.poppins(
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
          iconTheme: const IconThemeData(color: Colors.white),
        ),
        body: model.peers.isEmpty
            ? _buildScanningRadar()
            : ListView.builder(
                padding: const EdgeInsets.all(20),
                itemCount: model.peers.length,
                itemBuilder: (context, index) {
                  final peer = model.peers[index];
                  return _buildPeerCard(context, peer, index);
                },
              ),
      ),
    );
  }

  Widget _buildScanningRadar() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
                padding: const EdgeInsets.all(30),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.primary.withValues(alpha: 0.1),
                ),
                child: const Icon(
                  Icons.radar,
                  size: 40,
                  color: AppColors.primary,
                ),
              )
              .animate(onPlay: (c) => c.repeat())
              .scale(
                begin: const Offset(1, 1),
                end: const Offset(1.5, 1.5),
                duration: 2.seconds,
              )
              .fadeOut(duration: 2.seconds),
          const SizedBox(height: 30),
          Text(
                "Scanning for devices...",
                style: GoogleFonts.poppins(color: Colors.white70, fontSize: 16),
              )
              .animate(onPlay: (c) => c.repeat())
              .shimmer(duration: 1200.ms, color: AppColors.primary),
        ],
      ),
    );
  }

  Widget _buildPeerCard(
    BuildContext context,
    Map<String, String> peer,
    int index,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: AppColors.darkSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white10),
      ),
      child: Material(
        color: Colors.transparent,
        child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: CircleAvatar(
          backgroundColor: AppColors.primary.withValues(alpha: 0.1),
          radius: 25,
          child: Text(
            (peer["name"] ?? "Unknown")[0].toUpperCase(),
            style: GoogleFonts.poppins(
              color: AppColors.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        title: Text(
          peer["name"] ?? "Unknown Device",
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontWeight: FontWeight.w600,
            fontSize: 16,
          ),
        ),
        subtitle: Text(
          peer["ip"] ?? "",
          style: GoogleFonts.poppins(color: Colors.grey),
        ),
        trailing: Container(
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(12),
          ),
          child: IconButton(
            icon: const Icon(Icons.chat_bubble_outline, color: Colors.white),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ChatView(peerIp: peer["ip"]!, peerName: peer["name"]),
                ),
              );
            },
          ),
        ),
        ),
      ),
    ).animate().fade().slideX(delay: (100 * index).ms);
  }
}
