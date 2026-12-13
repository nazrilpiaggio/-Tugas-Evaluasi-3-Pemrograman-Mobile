class PaymentModel {
  final String id, bookingId, type, method, status;
  final double amount;
  final String? proofUrl;
  final DateTime? paidAt;
  PaymentModel({required this.id, required this.bookingId, required this.type, required this.method,
      required this.status, required this.amount, this.proofUrl, this.paidAt});
  factory PaymentModel.fromMap(Map<String, dynamic> m) => PaymentModel(
      id: m['payment_id'], bookingId: m['booking_id'], type: m['type'], method: m['method'] ?? '',
      status: m['status'], amount: (m['amount'] as num).toDouble(), proofUrl: m['proof_url'],
      paidAt: m['paid_at'] == null ? null : DateTime.parse(m['paid_at']).toLocal());
}
