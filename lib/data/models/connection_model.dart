class ConnectionModel {
  const ConnectionModel({
    required this.id,
    required this.senderEmail,
    required this.senderName,
    required this.recipientEmail,
    required this.recipientName,
    required this.status,
    required this.createdAt,
  });

  final String id;
  final String senderEmail;
  final String senderName;
  final String recipientEmail;
  final String recipientName;
  final String status;
  final DateTime createdAt;

  bool isPendingFor(String email) =>
      status == 'pending' && recipientEmail.toLowerCase() == email.toLowerCase();

  bool isInvitedBy(String email) =>
      status == 'pending' && senderEmail.toLowerCase() == email.toLowerCase();

  bool isConnectedFor(String email) {
    if (status != 'accepted') {
      return false;
    }
    final normalized = email.toLowerCase();
    return senderEmail.toLowerCase() == normalized ||
        recipientEmail.toLowerCase() == normalized;
  }

  String otherEmailFor(String email) {
    final normalized = email.toLowerCase();
    return senderEmail.toLowerCase() == normalized ? recipientEmail : senderEmail;
  }

  String otherNameFor(String email) {
    final normalized = email.toLowerCase();
    return senderEmail.toLowerCase() == normalized ? recipientName : senderName;
  }

  factory ConnectionModel.fromJson(Map<String, dynamic> json) {
    return ConnectionModel(
      id: '${json['id']}',
      senderEmail: '${json['sender_email'] ?? json['senderEmail']}',
      senderName: '${json['sender_name'] ?? json['senderName'] ?? ''}',
      recipientEmail:
          '${json['recipient_email'] ?? json['recipientEmail']}',
      recipientName:
          '${json['recipient_name'] ?? json['recipientName'] ?? ''}',
      status: '${json['status']}',
      createdAt: DateTime.parse('${json['created_at'] ?? json['createdAt']}'),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'sender_email': senderEmail,
      'sender_name': senderName,
      'recipient_email': recipientEmail,
      'recipient_name': recipientName,
      'status': status,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
