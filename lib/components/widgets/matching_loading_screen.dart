import 'package:flutter/material.dart';

/// Shows a centered spinner with a status message that updates as the
/// matching flow progresses (finding kitchen -> finding cluster -> forming
/// cluster). Pass the latest message in via [message]; the parent owns
/// the state and rebuilds this widget (or just updates a ValueNotifier).
class MatchingLoadingScreen extends StatelessWidget {
  final String message;

  const MatchingLoadingScreen({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(color: Colors.green),
            const SizedBox(height: 24),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: Text(
                message,
                key: ValueKey(message),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: Colors.grey.shade700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}