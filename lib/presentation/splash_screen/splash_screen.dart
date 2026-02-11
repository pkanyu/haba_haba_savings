import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sizer/sizer.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/app_export.dart';
import '../../data/services/auth_service.dart';
import '../../data/services/sms_service.dart';
import '../../providers/transaction_provider.dart';
import '../../providers/user_provider.dart';
import '../splash_screen/widgets/animated_logo_widget.dart';
import '../splash_screen/widgets/gradient_background_widget.dart';
import '../splash_screen/widgets/loading_indicator_widget.dart';

/// Splash screen with initialization flow
/// 1. Check authentication status
/// 2. If authenticated: load data, go to dashboard
/// 3. If not authenticated: go to auth screen
///
/// NOTE: Historical SMS transactions are NOT imported as "saved"
/// Only real-time transactions trigger the savings flow
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;

  double _progress = 0.0;
  String _statusText = 'Starting up...';
  bool _hasError = false;
  String _errorMessage = '';

  final SmsService _smsService = SmsService();

  @override
  void initState() {
    super.initState();

    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
    );

    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.0, 0.5, curve: Curves.easeOut),
      ),
    );

    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.0, 0.5, curve: Curves.elasticOut),
      ),
    );

    _animationController.forward();

    Future.delayed(const Duration(milliseconds: 800), () {
      _initializeApp();
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _initializeApp() async {
    try {
      // Step 1: Check authentication
      _updateProgress(0.2, 'Checking authentication...');
      await Future.delayed(const Duration(milliseconds: 300));

      final isAuthenticated = AuthService.instance.isAuthenticated;

      if (!isAuthenticated) {
        _updateProgress(1.0, 'Welcome!');
        await Future.delayed(const Duration(milliseconds: 500));

        if (mounted) {
          Navigator.pushReplacementNamed(context, AppRoutes.authentication);
        }
        return;
      }

      // Step 2: Load user profile
      _updateProgress(0.4, 'Loading your profile...');
      final profile = await AuthService.instance.getUserProfile();

      if (profile == null) {
        throw Exception('Could not load user profile');
      }

      if (mounted) {
        final userProvider = context.read<UserProvider>();
        userProvider.setUserFromProfile(profile);
      }

      // Step 3: Check SMS permissions (but DON'T import history)
      _updateProgress(0.5, 'Checking permissions...');
      final hasPermissions = await _smsService.hasPermissions();

      if (hasPermissions) {
        print('✅ SMS permissions granted');
        // Record the first launch time if not already set
        await _recordFirstLaunchTime();
      } else {
        print('📱 SMS permissions not granted yet');
      }

      // Step 4: Load existing transactions from database
      _updateProgress(0.7, 'Loading your savings...');
      if (mounted && profile.phoneNumber != null) {
        final transactionProvider = context.read<TransactionProvider>();
        await transactionProvider.loadTransactions(
            phoneNumber: profile.phoneNumber!);
      }

      // Step 5: Connect to real-time updates
      _updateProgress(0.9, 'Connecting...');
      if (mounted) {
        context.read<TransactionProvider>().subscribeToRealTimeUpdates();
      }

      // Complete!
      _updateProgress(1.0, 'Welcome back!');
      await Future.delayed(const Duration(milliseconds: 500));

      if (mounted) {
        Navigator.pushReplacementNamed(context, AppRoutes.mainDashboard);
      }
    } catch (e) {
      print('❌ Initialization error: $e');
      setState(() {
        _hasError = true;
        _errorMessage = e.toString();
      });
    }
  }

  /// Record the first launch time - transactions before this should NOT be counted
  Future<void> _recordFirstLaunchTime() async {
    final prefs = await SharedPreferences.getInstance();
    final existingTime = prefs.getString('first_launch_time');

    if (existingTime == null) {
      // First time launching - record the timestamp
      final now = DateTime.now().toIso8601String();
      await prefs.setString('first_launch_time', now);
      print('📅 First launch recorded: $now');
    } else {
      print('📅 App first launched at: $existingTime');
    }
  }

  void _updateProgress(double progress, String status) {
    if (mounted) {
      setState(() {
        _progress = progress;
        _statusText = status;
      });
    }
  }

  void _retry() {
    setState(() {
      _hasError = false;
      _errorMessage = '';
      _progress = 0.0;
      _statusText = 'Retrying...';
    });
    _initializeApp();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GradientBackgroundWidget(
        child: SafeArea(
          child: AnimatedBuilder(
            animation: _animationController,
            builder: (context, child) {
              return Opacity(
                opacity: _fadeAnimation.value,
                child: Transform.scale(
                  scale: _scaleAnimation.value,
                  child: child,
                ),
              );
            },
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Spacer(flex: 2),
                  const AnimatedLogoWidget(),
                  SizedBox(height: 3.h),
                  Text(
                    'Haba Haba',
                    style: TextStyle(
                      fontSize: 24.sp,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      letterSpacing: 1.5,
                    ),
                  ),
                  Text(
                    'SAVINGS',
                    style: TextStyle(
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w300,
                      color: Colors.white.withOpacity(0.9),
                      letterSpacing: 4,
                    ),
                  ),
                  SizedBox(height: 1.h),
                  Text(
                    'Haba Haba, Ujaza Kibaba',
                    style: TextStyle(
                      fontSize: 10.sp,
                      fontStyle: FontStyle.italic,
                      color: Colors.white.withOpacity(0.7),
                    ),
                  ),
                  const Spacer(flex: 2),
                  if (_hasError)
                    _buildErrorWidget()
                  else
                    LoadingIndicatorWidget(
                      progress: _progress,
                      statusText: _statusText,
                    ),
                  const Spacer(flex: 1),
                  Text(
                    'v1.0.0',
                    style: TextStyle(
                      fontSize: 9.sp,
                      color: Colors.white.withOpacity(0.5),
                    ),
                  ),
                  SizedBox(height: 2.h),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildErrorWidget() {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 8.w),
      padding: EdgeInsets.all(4.w),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.red.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Icon(Icons.error_outline, color: Colors.red[300], size: 8.w),
          SizedBox(height: 2.h),
          Text(
            'Oops! Something went wrong',
            style: TextStyle(
              fontSize: 12.sp,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
          SizedBox(height: 1.h),
          Text(
            _errorMessage,
            style: TextStyle(
              fontSize: 10.sp,
              color: Colors.white.withOpacity(0.7),
            ),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          SizedBox(height: 2.h),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TextButton(
                onPressed: _retry,
                style: TextButton.styleFrom(
                  backgroundColor: Colors.white.withOpacity(0.2),
                  padding:
                      EdgeInsets.symmetric(horizontal: 6.w, vertical: 1.5.h),
                ),
                child: Text(
                  'Try Again',
                  style: TextStyle(color: Colors.white, fontSize: 11.sp),
                ),
              ),
              SizedBox(width: 4.w),
              TextButton(
                onPressed: () {
                  Navigator.pushReplacementNamed(
                      context, AppRoutes.mainDashboard);
                },
                child: Text(
                  'Continue',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.8),
                    fontSize: 11.sp,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
