// OTP validation page is disabled. Code kept for reference.
//
// import 'package:flutter/material.dart';
// import 'package:supabase_flutter/supabase_flutter.dart';
// import 'package:tiffynz/components/pages/layout.dart';
// import 'package:tiffynz/services/otp_service.dart';
// import 'package:tiffynz/services/profile_services.dart';
// import 'complete_profile.dart';
//
// class OtpValidationPage extends StatefulWidget {
//   final String number;
//   const OtpValidationPage({super.key, required this.number});
//   @override
//   State<OtpValidationPage> createState() => _OtpValidationPageState();
// }
//
// class _OtpValidationPageState extends State<OtpValidationPage> {
//   late List<TextEditingController> controllers;
//   late List<FocusNode> focusNodes;
//   bool loading = false;
//
//   @override
//   void initState() {
//     super.initState();
//     controllers = List.generate(6, (_) => TextEditingController());
//     focusNodes = List.generate(6, (_) => FocusNode());
//   }
//
//   @override
//   void dispose() {
//     for (var c in controllers) c.dispose();
//     for (var f in focusNodes) f.dispose();
//     super.dispose();
//   }
//
//   Future<void> _verifyOtp() async {
//     String otp = controllers.map((e) => e.text).join();
//     if (otp.length != 6) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(content: Text("Enter valid OTP")),
//       );
//       return;
//     }
//     setState(() => loading = true);
//     try {
//       var response = await OtpService().verifyOtp(widget.number, otp);
//       setState(() => loading = false);
//       if (response != null) {
//         final user = Supabase.instance.client.auth.currentUser;
//         if (user != null) {
//           final hasProfile = await ProfileService().hasProfile(user.id);
//           Navigator.pushReplacement(
//             context,
//             MaterialPageRoute(
//               builder: (_) => hasProfile ? LayoutPage() : const CompleteProfilePage(),
//             ),
//           );
//         }
//       } else {
//         ScaffoldMessenger.of(context).showSnackBar(
//           const SnackBar(content: Text("Invalid OTP")),
//         );
//       }
//     } catch (e) {
//       setState(() => loading = false);
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(content: Text("Verification error: $e")),
//       );
//     }
//   }
//   // ... build omitted for brevity
// }
