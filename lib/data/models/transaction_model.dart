class TransactionModel {
  final String id;
  final String? userId;
  final String phoneNumber;
  final double amountSpent;
  final double amountSaved;
  final double roundedTo;
  final String? aiReason;
  final String status; // 'pending', 'completed', 'failed'
  final String? mpesaTransactionId;
  final DateTime createdAt;

  TransactionModel({
    required this.id,
    this.userId,
    required this.phoneNumber,
    required this.amountSpent,
    required this.amountSaved,
    required this.roundedTo,
    this.aiReason,
    required this.status,
    this.mpesaTransactionId,
    required this.createdAt,
  });

  // From Supabase JSON
  factory TransactionModel.fromJson(Map<String, dynamic> json) {
    return TransactionModel(
      id: json['id'] as String,
      userId: json['user_id'] as String?,
      phoneNumber: json['phone_number'] as String,
      amountSpent: _parseDouble(json['amount_spent']),
      amountSaved: _parseDouble(json['amount_saved']),
      roundedTo: _parseDouble(json['rounded_to']),
      aiReason: json['ai_reason'] as String?,
      status: json['status'] as String? ?? 'pending',
      mpesaTransactionId: json['mpesa_transaction_id'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  // To Supabase JSON
  Map<String, dynamic> toJson() {
    // ✅ FIX: Don't include 'id' if it's empty - let Supabase auto-generate
    final json = <String, dynamic>{
      'user_id': userId,
      'phone_number': phoneNumber,
      'amount_spent': amountSpent,
      'amount_saved': amountSaved,
      'rounded_to': roundedTo,
      'ai_reason': aiReason,
      'status': status,
      'mpesa_transaction_id': mpesaTransactionId,
      'created_at': createdAt.toIso8601String(),
    };

    // Only include ID if it's not empty (for updates, not inserts)
    if (id.isNotEmpty) {
      json['id'] = id;
    }

    return json;
  }

  // Helper to parse numbers safely
  static double _parseDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }

  TransactionModel copyWith({
    String? id,
    String? userId,
    String? phoneNumber,
    double? amountSpent,
    double? amountSaved,
    double? roundedTo,
    String? aiReason,
    String? status,
    String? mpesaTransactionId,
    DateTime? createdAt,
  }) {
    return TransactionModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      amountSpent: amountSpent ?? this.amountSpent,
      amountSaved: amountSaved ?? this.amountSaved,
      roundedTo: roundedTo ?? this.roundedTo,
      aiReason: aiReason ?? this.aiReason,
      status: status ?? this.status,
      mpesaTransactionId: mpesaTransactionId ?? this.mpesaTransactionId,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  String toString() {
    return 'Transaction(id: $id, spent: $amountSpent, saved: $amountSaved, status: $status)';
  }
}
