import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_color.dart';
import '../../../data/models/call_log_model.dart';
import '../../../data/repositories/chat_repository.dart';
import '../call/call_view.dart';

class CallHistoryView extends StatelessWidget {
  final bool embedded;
  const CallHistoryView({super.key, this.embedded = false});

  String _formatDate(DateTime dt) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final date = DateTime(dt.year, dt.month, dt.day);

    if (date == today) {
      return DateFormat.Hm().format(dt);
    } else if (date == today.subtract(const Duration(days: 1))) {
      return 'Yesterday ${DateFormat.Hm().format(dt)}';
    } else {
      return DateFormat('dd/MM HH:mm').format(dt);
    }
  }

  @override
  Widget build(BuildContext context) {
    final content = FutureBuilder<List<CallLogModel>>(
      future: ChatRepository().getCallHistory(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: AppColors.primary));
        }
        
        final logs = snapshot.data ?? [];
        if (logs.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.call_outlined, size: 60, color: AppColors.textSecondary.withValues(alpha: 0.3)),
                const SizedBox(height: 16),
                Text(
                  "No call history yet",
                  style: GoogleFonts.poppins(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 8),
                Text(
                  "Your recent calls will appear here",
                  style: GoogleFonts.poppins(color: AppColors.textSecondary.withValues(alpha: 0.6), fontSize: 13),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          itemCount: logs.length,
          itemBuilder: (context, index) {
            final log = logs.reversed.toList()[index];
            return Container(
              margin: const EdgeInsets.only(bottom: 4),
              child: Material(
                color: Colors.transparent,
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  leading: CircleAvatar(
                    radius: 22,
                    backgroundColor: log.wasAccepted 
                        ? AppColors.primary.withValues(alpha: 0.15) 
                        : AppColors.error.withValues(alpha: 0.15),
                    child: Icon(
                      log.isIncoming ? Icons.call_received : Icons.call_made,
                      color: log.wasAccepted ? AppColors.primary : AppColors.error,
                      size: 20,
                    ),
                  ),
                  title: Text(
                    log.peerName.isNotEmpty ? log.peerName : log.peerIp,
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontWeight: FontWeight.w500,
                      fontSize: 15,
                    ),
                  ),
                  subtitle: Row(
                    children: [
                      Icon(
                        log.isIncoming ? Icons.south_west : Icons.north_east,
                        size: 14,
                        color: log.wasAccepted ? AppColors.primary : AppColors.error,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        _formatDate(log.timestamp),
                        style: GoogleFonts.poppins(color: AppColors.textSecondary, fontSize: 12),
                      ),
                    ],
                  ),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => CallView(
                          peerIp: log.peerIp,
                          peerName: log.peerName,
                          isVideo: log.isVideo,
                        ),
                      ),
                    );
                  },
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (log.wasAccepted)
                        Text(
                          log.duration,
                          style: GoogleFonts.poppins(color: AppColors.textSecondary, fontSize: 12),
                        )
                      else
                        Text(
                          "Missed",
                          style: GoogleFonts.poppins(color: AppColors.error, fontSize: 12),
                        ),
                      const SizedBox(height: 4),
                      Icon(
                        log.isVideo ? Icons.videocam : Icons.call,
                        size: 20,
                        color: AppColors.primary,
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    if (embedded) return content;

    return Scaffold(
      backgroundColor: AppColors.darkBackground,
      appBar: AppBar(
        backgroundColor: AppColors.darkSurface,
        title: Text(
          "Call History",
          style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: content,
    );
  }
}
