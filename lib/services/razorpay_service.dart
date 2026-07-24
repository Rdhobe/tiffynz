import 'package:flutter/material.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

class RazorpayService {
  late Razorpay _razorpay;

  final VoidCallback onSuccess;
  final Function(String) onError;
  final Function(String)? onExternalWallet;

  RazorpayService({
    required this.onSuccess,
    required this.onError,
    this.onExternalWallet,
  }) {
    _razorpay = Razorpay();

    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handlePaymentSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _handlePaymentError);
    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _handleExternalWallet);
  }

  void startPayment({
    required int amount,
    required String name,
    required String description,
    String? contact,
    String? email,
    String? orderId,
  }) {
    var options = {
      'key': 'rzp_test_SHAvtSIZSBOYlR',
      'amount': amount * 100, // Amount in paise
      'name': name,
      'description': description,
      'prefill': {
        'contact': contact ?? '',
        'email': email ?? '',
      },
      'theme': {'color': '#4CAF50'},
    };
    
    // Add order_id if provided (for production)
    if (orderId != null && orderId.isNotEmpty) {
      options['order_id'] = orderId;
    }

    _razorpay.open(options);
  }

  void _handlePaymentSuccess(PaymentSuccessResponse response) {
    onSuccess();
  }

  void _handlePaymentError(PaymentFailureResponse response) {
    onError(response.message ?? "Payment Failed");
  }

  void _handleExternalWallet(ExternalWalletResponse response) {
    onExternalWallet?.call(response.walletName ?? "");
  }

  void dispose() {
    _razorpay.clear();
  }
}