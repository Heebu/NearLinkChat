import '../sources/local_data_source.dart';

class UserRepository {
  final LocalDataSource _dataSource = LocalDataSource();

  Future<String?> getUserName() => _dataSource.getUserName();
  Future<void> saveUserName(String name) => _dataSource.saveUserName(name);
  Future<String?> getProfileImage() => _dataSource.getProfileImage();
  Future<void> saveProfileImage(String path) => _dataSource.saveProfileImage(path);
  Future<String> getAbout() => _dataSource.getAbout();
  Future<void> saveAbout(String about) => _dataSource.saveAbout(about);
  Future<void> savePeerProfile(String peerIp, {String? name, String? avatarPath}) =>
      _dataSource.savePeerProfile(peerIp, name: name, avatarPath: avatarPath);
  Future<String?> getPeerName(String peerIp) => _dataSource.getPeerName(peerIp);
  Future<String?> getPeerAvatar(String peerIp) => _dataSource.getPeerAvatar(peerIp);
}
