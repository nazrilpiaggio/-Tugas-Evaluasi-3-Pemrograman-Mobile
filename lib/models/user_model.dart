class UserModel {
  final String id, nama, email, role;
  final String? deviceId;
  UserModel({required this.id, required this.nama, required this.email, required this.role, this.deviceId});
  factory UserModel.fromMap(Map<String, dynamic> m) => UserModel(
      id: m['user_id'], nama: m['nama'] ?? '', email: m['email'] ?? '', role: m['role'] ?? 'customer', deviceId: m['device_id']);
}
