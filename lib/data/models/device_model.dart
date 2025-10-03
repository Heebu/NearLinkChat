class DeviceModel {
  final String id;
  final String name;
  final String ipAddress;

  DeviceModel({
    required this.id,
    required this.name,
    required this.ipAddress,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'ipAddress': ipAddress,
  };

  factory DeviceModel.fromJson(Map<String, dynamic> json) => DeviceModel(
    id: json['id'],
    name: json['name'],
    ipAddress: json['ipAddress'],
  );
}
