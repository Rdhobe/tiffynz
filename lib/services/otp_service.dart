// OTP login is disabled. Code kept for reference.
//
// import 'package:supabase_flutter/supabase_flutter.dart';
//
// class OtpService {
//   final GoTrueClient auth = Supabase.instance.client.auth;
//
//   /// SEND OTP
//   Future<void> sendOtp({
//     required String phone,
//     required Function() onCodeSent,
//     required Function(String error) onError,
//   }) async {
//     try {
//       await auth.signInWithOtp(phone: "+91$phone");
//       onCodeSent();
//     } catch (e) {
//       onError(e.toString());
//       print(e.toString());
//     }
//   }
//
//   /// VERIFY OTP
//   Future<AuthResponse?> verifyOtp(String phone, String otp) async {
//     try {
//       final response = await auth.verifyOTP(
//         type: OtpType.sms,
//         phone: "+91$phone",
//         token: otp,
//       );
//       return response;
//     } catch (e) {
//       print(e);
//       return null;
//     }
//   }
//
//   /// LOGOUT
//   Future<void> logout() async {
//     await auth.signOut();
//   }
//
//   /// CURRENT USER
//   User? getCurrentUser() {
//     return auth.currentUser;
//   }
// }
