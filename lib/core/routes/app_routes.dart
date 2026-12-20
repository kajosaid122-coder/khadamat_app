import 'package:flutter/material.dart';

import '../../providers/auth_provider.dart';
import '../../ui/auth/login_screen.dart';
import '../../ui/auth/register_screen.dart';
import '../../ui/auth/verify_email_screen.dart';
import '../../ui/home/add_listing_screen.dart';
import '../../ui/home/home_screen.dart';
import '../../ui/onboarding/onboarding_screen.dart';
import '../../ui/splash/splash_screen.dart';

class AppRoutes {
  AppRoutes._();

  static const splash = '/';
  static const onboarding = '/onboarding';
  static const login = '/login';
  static const register = '/register';
  static const verify = '/verify';
  static const home = '/home';
  static const addListing = '/add';

  static Map<String, WidgetBuilder> get routes => {
        splash: (_) => const SplashScreen(),
        onboarding: (_) => const OnboardingScreen(),
        login: (_) => const LoginScreen(),
        register: (_) => const RegisterScreen(),
        verify: (_) => const VerifyEmailScreen(),
        home: (_) => const HomeScreen(),
        addListing: (_) => const AddListingScreen(),
      };

  /// Where to go once we know who the user is.
  static String landingFor(AuthProvider auth) {
    if (!auth.signedIn) return login;
    if (!auth.emailVerified) return verify;
    return home;
  }
}
