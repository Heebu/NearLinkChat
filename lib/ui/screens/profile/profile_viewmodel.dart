import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:stacked/stacked.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import '../../../data/sources/local_data_source.dart';
import '../../../core/services/socket_service.dart';

class ProfileViewModel extends BaseViewModel {
  final LocalDataSource _dataSource = LocalDataSource();
  final ImagePicker _imagePicker = ImagePicker();

  String _name = '';
  String get name => _name;

  String _about = 'Hey there! I am using NearLink';
  String get about => _about;

  String? _avatarPath;
  String? get avatarPath => _avatarPath;

  String _localIp = 'Unknown';
  String get localIp => _localIp;

  Future<void> init() async {
    setBusy(true);
    _name = await _dataSource.getUserName() ?? '';
    _about = await _dataSource.getAbout();
    _avatarPath = await _dataSource.getProfileImage();
    _localIp = await _getLocalIp();
    setBusy(false);
  }

  Future<String> _getLocalIp() async {
    try {
      final interfaces = await NetworkInterface.list(type: InternetAddressType.IPv4);
      for (var iface in interfaces) {
        for (var addr in iface.addresses) {
          if (!addr.isLoopback) return addr.address;
        }
      }
    } catch (_) {}
    return 'Unknown';
  }

  Future<void> updateName(String newName) async {
    _name = newName;
    await _dataSource.saveUserName(newName);
    try {
      FlutterBackgroundService().invoke('set_name', {'name': newName});
    } catch (_) {}
    await SocketService().broadcastProfileUpdate();
    notifyListeners();
  }

  Future<void> updateAbout(String newAbout) async {
    _about = newAbout;
    await _dataSource.saveAbout(newAbout);
    notifyListeners();
  }

  Future<void> pickImage(ImageSource source) async {
    try {
      final XFile? pickedFile = await _imagePicker.pickImage(
        source: source,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 85,
      );
      if (pickedFile != null) {
        // Copy to app directory for persistence
        final appDir = await getApplicationDocumentsDirectory();
        final fileName = 'profile_avatar_${DateTime.now().millisecondsSinceEpoch}${p.extension(pickedFile.path)}';
        final savedPath = p.join(appDir.path, fileName);
        await File(pickedFile.path).copy(savedPath);

        // Delete old avatar if exists
        if (_avatarPath != null) {
          try {
            final oldFile = File(_avatarPath!);
            if (await oldFile.exists()) await oldFile.delete();
          } catch (_) {}
        }

        _avatarPath = savedPath;
        await _dataSource.saveProfileImage(savedPath);
        await SocketService().broadcastProfileUpdate();
        notifyListeners();
      }
    } catch (e) {
      setError('Failed to pick image: $e');
    }
  }

  Future<void> removeAvatar() async {
    if (_avatarPath != null) {
      try {
        final file = File(_avatarPath!);
        if (await file.exists()) await file.delete();
      } catch (_) {}
    }
    _avatarPath = null;
    await _dataSource.saveProfileImage('');
    await SocketService().broadcastProfileUpdate();
    notifyListeners();
  }
}
