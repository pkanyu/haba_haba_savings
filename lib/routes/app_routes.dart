import 'package:flutter/material.dart';

import '../presentation/splash_screen/splash_screen.dart';
import '../presentation/authentication/authentication_screen.dart';
import '../presentation/main_dashboard/main_dashboard.dart';
import '../presentation/analytics_dashboard/analytics_dashboard.dart';
import '../presentation/withdrawal/withdrawal_screen.dart';
import '../presentation/insights_dashboard/insights_dashboard.dart';
import '../presentation/transaction_history/transaction_history_screen.dart';

/// App route constants and route map
class AppRoutes {
  // Route names
  static const String initial = splashScreen;
  static const String splashScreen = '/splash-screen';
  static const String authentication = '/authentication';
  static const String mainDashboard = '/main-dashboard';
  static const String analyticsDashboard = '/analytics-dashboard';
  static const String withdrawalFlow = '/withdrawal-flow';
  static const String insightsDashboard = '/insights-dashboard';
  static const String transactionDetails = '/transaction-details';
  static const String transactionHistory = '/transaction-history';

  // Route map
  static Map<String, WidgetBuilder> get routes => {
        splashScreen: (context) => const SplashScreen(),
        authentication: (context) => const AuthenticationScreen(),
        mainDashboard: (context) => const MainDashboard(),
        analyticsDashboard: (context) => const AnalyticsDashboard(),
        withdrawalFlow: (context) => const WithdrawalScreen(),
        insightsDashboard: (context) => const InsightsDashboard(),
        transactionDetails: (context) => const TransactionHistoryScreen(),
        transactionHistory: (context) => const TransactionHistoryScreen(),
      };

  // Named route generator
  static Route<dynamic>? onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case splashScreen:
        return MaterialPageRoute(
          builder: (_) => const SplashScreen(),
          settings: settings,
        );
      case authentication:
        return MaterialPageRoute(
          builder: (_) => const AuthenticationScreen(),
          settings: settings,
        );
      case mainDashboard:
        return MaterialPageRoute(
          builder: (_) => const MainDashboard(),
          settings: settings,
        );
      case analyticsDashboard:
        return MaterialPageRoute(
          builder: (_) => const AnalyticsDashboard(),
          settings: settings,
        );
      case withdrawalFlow:
        return MaterialPageRoute(
          builder: (_) => const WithdrawalScreen(),
          settings: settings,
        );
      case insightsDashboard:
        return MaterialPageRoute(
          builder: (_) => const InsightsDashboard(),
          settings: settings,
        );
      case transactionDetails:
      case transactionHistory:
        return MaterialPageRoute(
          builder: (_) => const TransactionHistoryScreen(),
          settings: settings,
        );
      default:
        return MaterialPageRoute(
          builder: (_) => const SplashScreen(),
          settings: settings,
        );
    }
  }
}
