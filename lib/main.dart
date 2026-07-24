import 'package:flutter/material.dart';
import 'components/pages/onboarding/landing_page.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'components/pages/layout.dart';
import 'services/location_service.dart';
import 'package:geolocator/geolocator.dart';
import 'package:tiffynz/services/notification_service.dart';
import 'package:tiffynz/services/auth_service.dart';
import 'dart:async';
import 'package:tiffynz/utils/route_observer.dart';
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: 'https://kiyqwgkzqmsxzssxawau.supabase.co',
    anonKey:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImtpeXF3Z2t6cW1zeHpzc3hhd2F1Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3Nzc4NzA5MTcsImV4cCI6MjA5MzQ0NjkxN30.hQqR5WNF1b4ZnKLquFpET_wAEAEGMAEmchP2mb0xkMs',
  );

  // Initialize in background — do NOT await so it never blocks runApp.
  unawaited(NotificationService().initializeNotifications());
  unawaited(AuthService.initGoogleSignIn());

  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  bool _isLoggedIn = false;
  StreamSubscription<AuthState>? _authSubscription;
  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }

  @override
  initState() {
    super.initState();
    _checkAuthStatus();
    _listenToAuthChanges();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _ensureLocationAccess();
    });
  }
  final LocationService _locationService = LocationService();

  Future<void> _ensureLocationAccess() async {
    // 1) Ensure location services are enabled
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    await Geolocator.isLocationServiceEnabled();
    await Geolocator.checkPermission();
    await Geolocator.requestPermission();
    if (!serviceEnabled) {
      final open = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          title: const Text('Enable location services'),
          content: const Text('Location services are disabled. Please enable them to use location features.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.of(ctx).pop(true);
              },
              child: const Text('Open settings'),
            ),
          ],
        ),
      );

      if (open == true) {
        await Geolocator.openLocationSettings();
        // allow user time to enable then re-check
        await Future.delayed(const Duration(seconds: 1));
        serviceEnabled = await Geolocator.isLocationServiceEnabled();
      }
    }

    // 2) Ensure permission granted
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.deniedForever) {
      // Prompt to open app settings
      final openApp = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          title: const Text('Location permission required'),
          content: const Text('Location permission is permanently denied. Please enable it in app settings.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.of(ctx).pop(true);
              },
              child: const Text('Open settings'),
            ),
          ],
        ),
      );

      if (openApp == true) {
        await Geolocator.openAppSettings();
      }
    }

    // Optionally you can store or react to the final state here; for now we just ensure user is prompted.
  }
  Future<void> _checkAuthStatus() async {
    final user = Supabase.instance.client.auth.currentUser;
    setState(() {
      _isLoggedIn = user != null;
    });
    // If already logged in on cold start, ensure the realtime channel is active.
    if (user != null) {
      unawaited(NotificationService().resubscribeForCurrentUser());
    }
  }

  /// Listen to Supabase auth state changes so the realtime notification channel
  /// is always tied to the correct user — re-subscribes on login, cleans up on
  /// sign-out.
  void _listenToAuthChanges() {
    _authSubscription = Supabase.instance.client.auth.onAuthStateChange.listen(
      (data) {
        final event = data.event;
        final user = data.session?.user;

        setState(() {
          _isLoggedIn = user != null;
        });

        if (event == AuthChangeEvent.signedIn && user != null) {
          unawaited(NotificationService().resubscribeForCurrentUser());
        } else if (event == AuthChangeEvent.signedOut) {
          unawaited(NotificationService().unsubscribeOnSignOut());
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      navigatorKey: navigatorKey,
      title: 'Tiffynz',
      navigatorObservers: [routeObserver],
      home: _isLoggedIn
          ? const LayoutPage()
          : const LandingPage(),
    );
  }
}
