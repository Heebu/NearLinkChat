import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:http/http.dart' as http;
import '/core/utils/logger.dart';

class FileServerService {
  static HttpServer? _server;
  static const int port = 5053;
  static String? _attachmentsDir;

  static Future<void> startServer() async {
    if (_server != null) return;
    
    try {
      final dir = await getApplicationDocumentsDirectory();
      _attachmentsDir = p.join(dir.path, 'attachments');
      final attachDir = Directory(_attachmentsDir!);
      if (!await attachDir.exists()) {
        await attachDir.create(recursive: true);
      }

      _server = await HttpServer.bind(InternetAddress.anyIPv4, port);
      Logger.log("📁 FileServer running on port $port");

      _server!.listen((HttpRequest request) async {
        final uriPath = request.uri.path;
        if (uriPath.startsWith('/files/')) {
          final rawFilename = Uri.decodeComponent(uriPath.replaceFirst('/files/', ''));
          final filename = p.basename(rawFilename);
          final filePath = p.join(_attachmentsDir!, filename);
          final file = File(filePath);

          if (p.isWithin(_attachmentsDir!, file.path) && await file.exists()) {
            request.response.headers.add('Content-Type', 'application/octet-stream');
            await file.openRead().pipe(request.response);
          } else {
            request.response.statusCode = HttpStatus.notFound;
            request.response.write('File not found');
            await request.response.close();
          }
        } else {
          request.response.statusCode = HttpStatus.forbidden;
          request.response.write('Forbidden');
          await request.response.close();
        }
      });
    } catch (e) {
      Logger.log("❌ FileServer error: $e");
    }
  }

  static void stopServer() {
    _server?.close(force: true);
    _server = null;
  }

  static Future<String> getAttachmentsDirectory() async {
    if (_attachmentsDir == null) {
      final dir = await getApplicationDocumentsDirectory();
      _attachmentsDir = p.join(dir.path, 'attachments');
      final attachDir = Directory(_attachmentsDir!);
      if (!await attachDir.exists()) {
        await attachDir.create(recursive: true);
      }
    }
    return _attachmentsDir!;
  }

  /// Copies a file to the attachments directory so it can be served.
  /// Returns the filename.
  static Future<String> prepareFileForSending(String sourcePath) async {
    final attachDir = await getAttachmentsDirectory();
    final filename = "${DateTime.now().millisecondsSinceEpoch}_${p.basename(sourcePath)}";
    final destPath = p.join(attachDir, filename);
    await File(sourcePath).copy(destPath);
    return filename;
  }

  /// Downloads a file from a peer and returns the local path where it was saved.
  static Future<String?> downloadFile(String peerIp, String filename) async {
    try {
      final attachDir = await getAttachmentsDirectory();
      final destPath = p.join(attachDir, filename);
      
      // If already downloaded, just return it
      if (await File(destPath).exists()) return destPath;

      final url = Uri.parse('http://$peerIp:$port/files/${Uri.encodeComponent(filename)}');
      final response = await http.get(url);
      
      if (response.statusCode == 200) {
        final file = File(destPath);
        await file.writeAsBytes(response.bodyBytes);
        return destPath;
      } else {
        Logger.log("Failed to download file: HTTP ${response.statusCode}");
        return null;
      }
    } catch (e) {
      Logger.log("❌ Download error: $e");
      return null;
    }
  }
}
