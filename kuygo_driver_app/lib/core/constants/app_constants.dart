/// ──────────────────────────────────────────────
/// KuyGo App Constants
/// ──────────────────────────────────────────────
class AppConstants {
  AppConstants._();

  // ── App Info ──
  static const String appName = 'KuyGo';
  static const String appTagline = 'Perjalananmu, Prioritas Kami';
  static const String appVersion = '1.0.0';

  // ── API ──
  static const String baseUrl = 'https://api.kuygo.com/v1';
  static const String wsUrl = 'wss://ws.kuygo.com/v1';
  static const int apiTimeout = 30; // seconds
  static const int wsReconnectDelay = 5; // seconds

  // ── API Endpoints ──
  static const String loginEndpoint = '/auth/login';
  static const String registerEndpoint = '/auth/register';
  static const String profileEndpoint = '/user/profile';
  static const String tripHistoryEndpoint = '/trips/history';
  static const String rideRequestEndpoint = '/rides/request';
  static const String rideStatusEndpoint = '/rides/status';
  static const String ratingEndpoint = '/rides/rating';
  static const String notificationsEndpoint = '/notifications';
  static const String searchLocationEndpoint = '/locations/search';

  // ── Asset Paths ──
  static const String assetImages = 'assets/images/';
  static const String assetIcons = 'assets/icons/';
  static const String assetAnimations = 'assets/animations/';

  // Common assets
  static const String logoImage = '${assetImages}logo.png';
  static const String logoWhiteImage = '${assetImages}logo_white.png';
  static const String splashImage = '${assetImages}splash.png';
  static const String welcomeImage = '${assetImages}welcome.png';
  static const String emptyStateImage = '${assetImages}empty_state.png';
  static const String avatarPlaceholder = '${assetImages}avatar_placeholder.png';
  static const String mapPlaceholder = '${assetImages}map_placeholder.png';

  // ── Route Names ──
  static const String splashRoute = '/';
  static const String welcomeRoute = '/welcome';
  static const String loginRoute = '/login';
  static const String registerRoute = '/register';
  static const String homeRoute = '/home';
  static const String profileRoute = '/profile';
  static const String editProfileRoute = '/edit-profile';
  static const String searchLocationRoute = '/search-location';
  static const String selectRideRoute = '/select-ride';
  static const String searchingDriverRoute = '/searching-driver';
  static const String driverFoundRoute = '/driver-found';
  static const String rideTrackingRoute = '/ride-tracking';
  static const String rideCompleteRoute = '/ride-complete';
  static const String ratingRoute = '/rating';
  static const String tripHistoryRoute = '/trip-history';
  static const String notificationRoute = '/notification';
  static const String chatRoute = '/passenger-chat';
  static const String chatHistoryRoute = '/chat-history';
  static const String settingsRoute = '/settings';
  static const String paymentMethodsRoute = '/payment-methods';
  static const String paymentSuccessRoute = '/payment-success';

  // ── Storage Keys ──
  static const String tokenKey = 'auth_token';
  static const String refreshTokenKey = 'refresh_token';
  static const String userDataKey = 'user_data';
  static const String onboardingKey = 'onboarding_complete';
  static const String themeKey = 'theme_mode';
  static const String languageKey = 'language';

  // ── Map Defaults (UNIMAL & Lhokseumawe, Aceh) ──
  static const double defaultLatitude = 5.1801; // Lhokseumawe / Unimal
  static const double defaultLongitude = 97.1424;
  static const double defaultZoom = 15.0;

  // ── Validation ──
  static const int minPasswordLength = 8;
  static const int maxNameLength = 50;
  static const int phoneMinLength = 10;
  static const int phoneMaxLength = 15;
  static const int otpLength = 6;

  // ── Ride Types ──
  static const String rideMotor = 'motor';
  static const String rideCar = 'car';
  static const String rideTaxi = 'taxi';

  // ── Duration (milliseconds) ──
  static const int splashDuration = 2500;
  static const int animationDuration = 300;
  static const int debounceDelay = 500;
}
