import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'core/theme/app_theme.dart';
import 'core/constants/app_constants.dart';
import 'core/services/app_settings_controller.dart';
import 'core/services/firebase_service.dart';
import 'core/services/notification_service.dart';

// ── Screen Imports ──
import 'screens/splash/splash_screen.dart';
import 'screens/welcome/welcome_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/home/home_screen.dart';
import 'screens/profile/profile_screen.dart';
import 'screens/profile/edit_profile_screen.dart';
import 'screens/notification/notification_screen.dart';
import 'screens/history/trip_history_screen.dart';
import 'screens/booking/search_location_screen.dart';
import 'screens/booking/select_ride_screen.dart';
import 'screens/booking/searching_driver_screen.dart';
import 'screens/booking/driver_found_screen.dart';
import 'screens/booking/ride_tracking_screen.dart';
import 'screens/booking/ride_complete_screen.dart';
import 'screens/booking/rating_screen.dart';
import 'screens/chat/passenger_chat_screen.dart';
import 'screens/chat/chat_history_screen.dart';
import 'screens/profile/settings_screen.dart';
import 'screens/profile/payment_methods_screen.dart';
import 'screens/profile/payment_success_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await FirebaseService.instance.init();
  // Jangan blokir first frame bila layanan FCM/Play Services lambat merespons.
  unawaited(NotificationService.instance.init());

  // Lock orientation to portrait
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Set system UI overlay style (status bar)
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
      systemNavigationBarColor: AppColors.white,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );

  runApp(const KuyGoApp());
}

/// ──────────────────────────────────────────────
/// KuyGo Passenger App – Root Widget
/// ──────────────────────────────────────────────
class KuyGoApp extends StatelessWidget {
  const KuyGoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppSettingsController.instance,
      builder: (context, _) {
        final settings = AppSettingsController.instance;
        return MaterialApp(
          title: AppConstants.appName,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: settings.themeMode,
          navigatorKey: appNavigatorKey,

      // ── Initial Route ──
      initialRoute: AppConstants.splashRoute,

      // ── Named Routes ──
      routes: {
        AppConstants.splashRoute: (_) => const SplashScreen(),
        AppConstants.welcomeRoute: (_) => const WelcomeScreen(),
        AppConstants.loginRoute: (_) => const LoginScreen(),
        AppConstants.registerRoute: (_) => const RegisterScreen(),
        AppConstants.homeRoute: (_) => const HomeScreen(),
        AppConstants.profileRoute: (_) => const ProfileScreen(),
        AppConstants.editProfileRoute: (_) => const EditProfileScreen(),
        AppConstants.searchLocationRoute: (_) => const SearchLocationScreen(),
        AppConstants.selectRideRoute: (_) => const SelectRideScreen(),
        AppConstants.searchingDriverRoute: (_) => const SearchingDriverScreen(),
        AppConstants.driverFoundRoute: (_) => const DriverFoundScreen(),
        AppConstants.rideTrackingRoute: (_) => const RideTrackingScreen(),
        AppConstants.rideCompleteRoute: (_) => const RideCompleteScreen(),
        AppConstants.ratingRoute: (_) => const RatingScreen(),
        AppConstants.tripHistoryRoute: (_) => const TripHistoryScreen(),
        AppConstants.notificationRoute: (_) => const NotificationScreen(),
        AppConstants.chatHistoryRoute: (_) => const ChatHistoryScreen(),
        AppConstants.settingsRoute: (_) => const SettingsScreen(),
      },

      onGenerateRoute: (settings) {
        if (settings.name == AppConstants.chatRoute) {
          final rawArgs = settings.arguments;
          final args =
              rawArgs is Map<String, dynamic> ? rawArgs : <String, dynamic>{};
          return MaterialPageRoute(
            builder: (_) => PassengerChatScreen(
              driverName: args['driverName'] as String? ?? 'Ahmad Rizky',
              vehicleInfo: args['vehicleInfo'] as String? ?? 'Honda Vario 150 (Hitam)',
              plateNumber: args['plateNumber'] as String? ?? 'BL 4567 KY',
              sessionId: args['sessionId'] as String?,
              routeLabel: args['routeLabel'] as String?,
            ),
          );
        }
        if (settings.name == AppConstants.paymentMethodsRoute) {
          final rawArgs = settings.arguments;
          if (rawArgs is Map<String, dynamic>) {
            return MaterialPageRoute(
              settings: settings,
              builder: (_) => PaymentMethodsScreen(
                isCheckout: rawArgs['isCheckout'] as bool? ?? false,
                totalAmount: rawArgs['totalAmount'] as String? ?? 'Rp 12.000',
                nextRoute: rawArgs['nextRoute'] as String?,
              ),
            );
          }
          if (rawArgs is String && rawArgs.isNotEmpty) {
            return MaterialPageRoute(
              settings: settings,
              builder: (_) => PaymentMethodsScreen(
                isCheckout: true,
                totalAmount: rawArgs,
              ),
            );
          }
          return MaterialPageRoute(
            settings: settings,
            builder: (_) => const PaymentMethodsScreen(),
          );
        }
        if (settings.name == AppConstants.paymentSuccessRoute) {
          final rawArgs = settings.arguments;
          final args =
              rawArgs is Map<String, dynamic> ? rawArgs : <String, dynamic>{};
          return MaterialPageRoute(
            builder: (_) => PaymentSuccessScreen(
              totalAmount: args['totalAmount'] as String? ?? 'Rp 12.000',
              methodName: args['methodName'] as String?,
              nextRoute: args['nextRoute'] as String?,
            ),
          );
        }
        return null;
      },

      // ── Unknown Route Fallback ──
          onUnknownRoute: (settings) => MaterialPageRoute(
            builder: (_) => const Scaffold(
              body: Center(child: Text('Halaman tidak ditemukan')),
            ),
          ),
        );
      },
    );
  }
}
