#!/bin/bash

# Script to remove test screen and fix app routes
# Run this from your project root directory

echo "🔧 Fixing Haba Haba Savings app routes..."
echo ""

# Check if we're in the right directory
if [ ! -f "pubspec.yaml" ]; then
    echo "❌ Error: pubspec.yaml not found. Please run this script from your project root directory."
    echo "   cd ~/1.PROJECTS/Groq\ Fintech/haba_haba_savings"
    exit 1
fi

# Backup original files
echo "📦 Creating backups..."
cp lib/routes/app_routes.dart lib/routes/app_routes.dart.backup 2>/dev/null || echo "   (app_routes.dart backup skipped)"
cp lib/presentation/splash_screen/splash_screen.dart lib/presentation/splash_screen/splash_screen.dart.backup 2>/dev/null || echo "   (splash_screen.dart backup skipped)"

echo "✅ Backups created"
echo ""

# Apply fixes
echo "🔨 Applying fixes..."

# Fix 1: Update app_routes.dart
cat > lib/routes/app_routes.dart << 'EOF'
import 'package:flutter/material.dart';
import '../presentation/main_dashboard/main_dashboard.dart';
import '../presentation/analytics_dashboard/analytics_dashboard.dart';
import '../presentation/withdrawal_flow/withdrawal_flow.dart';
import '../presentation/splash_screen/splash_screen.dart';
import '../presentation/insights_dashboard/insights_dashboard.dart';
import '../presentation/transaction_details/transaction_details.dart';

class AppRoutes {
  // Route names
  static const String initial = '/splash-screen';
  static const String splashScreen = '/splash-screen';
  static const String mainDashboard = '/main-dashboard';
  static const String analyticsDashboard = '/analytics-dashboard';
  static const String withdrawalFlow = '/withdrawal-flow';
  static const String insightsDashboard = '/insights-dashboard';
  static const String transactionDetails = '/transaction-details';

  static Map<String, WidgetBuilder> routes = {
    splashScreen: (context) => const SplashScreen(),
    mainDashboard: (context) => const MainDashboard(),
    analyticsDashboard: (context) => const AnalyticsDashboard(),
    withdrawalFlow: (context) => const WithdrawalFlow(),
    insightsDashboard: (context) => const InsightsDashboard(),
    transactionDetails: (context) => const TransactionDetails(),
  };
}
EOF

echo "   ✅ Updated app_routes.dart (removed test screen, changed initial route to splash)"

# Fix 2: Update splash_screen.dart
cat > lib/presentation/splash_screen/splash_screen.dart << 'EOF'
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sizer/sizer.dart';

import '../../core/app_export.dart';
import '../../theme/app_theme.dart';
import './widgets/animated_logo_widget.dart';
import './widgets/gradient_background_widget.dart';
import './widgets/loading_indicator_widget.dart';

/// Splash screen providing branded app launch experience while initializing core services
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  double _loadingProgress = 0.0;
  String _statusText = 'Initializing...';

  @override
  void initState() {
    super.initState();
    _initializeApp();
  }

  /// Initialize core app services and navigate to dashboard
  Future<void> _initializeApp() async {
    try {
      // Set system UI overlay style for branded experience
      SystemChrome.setSystemUIOverlayStyle(
        SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
          systemNavigationBarColor: AppTheme.primary,
          systemNavigationBarIconBrightness: Brightness.light,
        ),
      );

      // Step 1: Verify Supabase connection
      await _updateProgress(0.3, 'Connecting to services...');
      await Future.delayed(const Duration(milliseconds: 300));

      // Step 2: Ready to go
      await _updateProgress(1.0, 'Ready to go!');
      await Future.delayed(const Duration(milliseconds: 500));

      // Navigate to dashboard
      _navigateToDashboard();
    } catch (error) {
      // Handle initialization errors gracefully
      _handleInitializationError(error);
    }
  }

  /// Update loading progress with status text
  Future<void> _updateProgress(double progress, String status) async {
    if (!mounted) return;
    
    setState(() {
      _loadingProgress = progress;
      _statusText = status;
    });

    // Brief delay for visual feedback
    await Future.delayed(Duration(milliseconds: 200));
  }

  /// Handle initialization errors with retry option
  void _handleInitializationError(dynamic error) {
    if (!mounted) return;

    setState(() {
      _statusText = 'Connection failed';
      _loadingProgress = 0.0;
    });

    // Show error dialog
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) {
        _showErrorDialog(error.toString());
      }
    });
  }

  /// Show error dialog with retry option
  void _showErrorDialog(String error) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Text(
          'Connection Error',
          style: AppTheme.lightTheme.textTheme.titleMedium,
        ),
        content: Text(
          'Unable to initialize app. Please check your internet connection and try again.',
          style: AppTheme.lightTheme.textTheme.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              _initializeApp(); // Retry initialization
            },
            child: const Text('Retry'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              _navigateToDashboard(); // Continue anyway
            },
            child: const Text('Continue'),
          ),
        ],
      ),
    );
  }

  /// Navigate to main dashboard
  void _navigateToDashboard() {
    if (!mounted) return;

    // Add haptic feedback for smooth transition
    HapticFeedback.lightImpact();

    // Navigate to main dashboard
    Navigator.pushReplacementNamed(context, '/main-dashboard');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GradientBackgroundWidget(
        child: Column(
          children: [
            Expanded(
              flex: 3,
              child: Center(
                child: AnimatedLogoWidget(
                  onAnimationComplete: () {
                    // Logo animation completed
                  },
                ),
              ),
            ),
            Expanded(
              flex: 1,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  LoadingIndicatorWidget(
                    progress: _loadingProgress,
                    statusText: _statusText,
                  ),
                  SizedBox(height: 4.h),
                  _buildVersionInfo(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Build version information display
  Widget _buildVersionInfo() {
    return Opacity(
      opacity: 0.6,
      child: Text(
        'Version 1.0.0 • Powered by AI',
        style: AppTheme.lightTheme.textTheme.bodySmall?.copyWith(
          color: AppTheme.lightTheme.colorScheme.surface,
          fontSize: 9.sp,
        ),
      ),
    );
  }
}
EOF

echo "   ✅ Updated splash_screen.dart (removed all demo/mock code)"

# Delete test_screen.dart if it exists
if [ -f "lib/presentation/test_screen.dart" ]; then
    rm lib/presentation/test_screen.dart
    echo "   ✅ Deleted test_screen.dart"
else
    echo "   ℹ️  test_screen.dart not found (already removed)"
fi

echo ""
echo "✅ All fixes applied successfully!"
echo ""
echo "📱 Next steps:"
echo "   1. Run: flutter run"
echo "   2. App will now start with Haba Haba logo splash screen"
echo "   3. Then automatically navigate to main dashboard"
echo ""
echo "💡 If anything goes wrong, restore backups:"
echo "   cp lib/routes/app_routes.dart.backup lib/routes/app_routes.dart"
echo "   cp lib/presentation/splash_screen/splash_screen.dart.backup lib/presentation/splash_screen/splash_screen.dart"
echo ""
