class PhotoModel {
  final String id, bookingId, path, status;
  final DateTime uploadedAt, expiredAt;
  PhotoModel({required this.id, required this.bookingId, required this.path, required this.status,
      required this.uploadedAt, required this.expiredAt});
  factory PhotoModel.fromMap(Map<String, dynamic> m) => PhotoModel(
      id: m['photo_id'], bookingId: m['booking_id'], path: m['file_url'], status: m['status'],
      uploadedAt: DateTime.parse(m['uploaded_at']), expiredAt: DateTime.parse(m['expired_at']));
  bool get isExpired => status == 'expired' || DateTime.now().isAfter(expiredAt);
}
