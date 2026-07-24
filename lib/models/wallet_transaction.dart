// lib/models/wallet_transaction.dart
import 'package:flutter/material.dart';

class WalletTransaction {
  final String id;
  final String uid; // Changed from userId to match your schema
  final String title;
  final String? description;
  final double amount;
  final TransactionType type;
  final TransactionStatus status;
  final DateTime createdAt;
  final String? orderId;
  final String? subscriptionId;
  final String? razorpayPaymentId;

  WalletTransaction({
    required this.id,
    required this.uid,
    required this.title,
    this.description,
    required this.amount,
    required this.type,
    required this.status,
    required this.createdAt,
    this.orderId,
    this.subscriptionId,
    this.razorpayPaymentId,
  });

  String get formattedDate {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final transactionDate = DateTime(createdAt.year, createdAt.month, createdAt.day);

    if (transactionDate == today) {
      return 'Today, ${_formatTime(createdAt)}';
    } else if (transactionDate == yesterday) {
      return 'Yesterday, ${_formatTime(createdAt)}';
    } else {
      return '${_formatDate(createdAt)}, ${_formatTime(createdAt)}';
    }
  }

  String get formattedAmount {
    final sign = type == TransactionType.credit ? '+' : '-';
    return '$sign₹${amount.abs().toStringAsFixed(2)}';
  }

  Color get amountColor {
    return type == TransactionType.credit ? Colors.green : Colors.red;
  }

  IconData get icon {
    return type == TransactionType.credit ? Icons.arrow_downward : Icons.arrow_upward;
  }

  Color get iconBackgroundColor {
    return type == TransactionType.credit ? Colors.green.shade50 : Colors.red.shade50;
  }

  Color get iconColor {
    return type == TransactionType.credit ? Colors.green : Colors.red;
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'uid': uid,
      'title': title,
      'description': description,
      'amount': amount,
      'type': type.toString().split('.').last,
      'status': status.toString().split('.').last,
      'created_at': createdAt.toIso8601String(),
      'order_id': orderId,
      'subscription_id': subscriptionId,
      'razorpay_payment_id': razorpayPaymentId,
    };
  }

  factory WalletTransaction.fromMap(Map<String, dynamic> map) {
    return WalletTransaction(
      id: map['id'],
      uid: map['uid'],
      title: map['title'],
      description: map['description'],
      amount: (map['amount'] as num).toDouble(),
      type: map['type'] == 'credit' ? TransactionType.credit : TransactionType.debit,
      status: _parseStatus(map['status']),
      createdAt: DateTime.parse(map['created_at']),
      orderId: map['order_id'],
      subscriptionId: map['subscription_id'],
      razorpayPaymentId: map['razorpay_payment_id'],
    );
  }

  static TransactionStatus _parseStatus(String? status) {
    switch (status) {
      case 'pending':
        return TransactionStatus.pending;
      case 'completed':
        return TransactionStatus.completed;
      case 'failed':
        return TransactionStatus.failed;
      case 'refunded':
        return TransactionStatus.refunded;
      default:
        return TransactionStatus.completed;
    }
  }

  String _formatDate(DateTime date) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  String _formatTime(DateTime time) {
    final hour = time.hour % 12 == 0 ? 12 : time.hour % 12;
    final minute = time.minute.toString().padLeft(2, '0');
    final ampm = time.hour < 12 ? 'AM' : 'PM';
    return '$hour:$minute $ampm';
  }
}

enum TransactionType { credit, debit }
enum TransactionStatus { pending, completed, failed, refunded }