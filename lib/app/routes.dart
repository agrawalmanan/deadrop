import 'package:flutter/material.dart';
import '../features/home/screens/home_screen.dart';
import '../features/auth/screens/login_screen.dart';
import '../features/safe_route/safe_route_screen.dart';

class AppRoutes {
  static Map<String, WidgetBuilder> get routes {
    return {
      '/home': (context) => const HomeScreen(),
      '/login': (context) => const LoginScreen(),
      '/safe-route': (context) => const SafeRouteScreen(),
    };
  }
}