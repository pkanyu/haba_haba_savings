import 'dart:math';

import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';

import '../../../core/app_export.dart';

/// Gradient background widget with animated particles for splash screen
class GradientBackgroundWidget extends StatefulWidget {
  /// Child widget to display over the gradient
  final Widget child;

  const GradientBackgroundWidget({
    super.key,
    required this.child,
  });

  @override
  State<GradientBackgroundWidget> createState() =>
      _GradientBackgroundWidgetState();
}

class _GradientBackgroundWidgetState extends State<GradientBackgroundWidget>
    with TickerProviderStateMixin {
  late AnimationController _particleController;
  late Animation<double> _particleAnimation;

  @override
  void initState() {
    super.initState();
    _initializeParticleAnimation();
  }

  void _initializeParticleAnimation() {
    _particleController = AnimationController(
      duration: const Duration(seconds: 4),
      vsync: this,
    );

    _particleAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _particleController,
      curve: Curves.linear,
    ));

    _particleController.repeat();
  }

  @override
  void dispose() {
    _particleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 100.w,
      height: 100.h,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppTheme.primary,
            AppTheme.primary.withValues(alpha: 0.8),
            AppTheme.success,
          ],
          stops: const [0.0, 0.6, 1.0],
        ),
      ),
      child: Stack(
        children: [
          _buildAnimatedParticles(),
          _buildTrustElements(),
          SafeArea(
            child: widget.child,
          ),
        ],
      ),
    );
  }

  Widget _buildAnimatedParticles() {
    return AnimatedBuilder(
      animation: _particleAnimation,
      builder: (context, child) {
        return CustomPaint(
          size: Size(100.w, 100.h),
          painter: ParticlesPainter(_particleAnimation.value),
        );
      },
    );
  }

  Widget _buildTrustElements() {
    return Positioned.fill(
      child: Stack(
        children: [
          // Top right security badge
          Positioned(
            top: 15.h,
            right: 8.w,
            child: Container(
              padding: EdgeInsets.all(2.w),
              decoration: BoxDecoration(
                color: AppTheme.lightTheme.colorScheme.surface
                    .withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: CustomIconWidget(
                iconName: 'security',
                color: AppTheme.lightTheme.colorScheme.surface
                    .withValues(alpha: 0.6),
                size: 5.w,
              ),
            ),
          ),
          // Bottom left financial badge
          Positioned(
            bottom: 20.h,
            left: 8.w,
            child: Container(
              padding: EdgeInsets.all(2.w),
              decoration: BoxDecoration(
                color: AppTheme.lightTheme.colorScheme.surface
                    .withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: CustomIconWidget(
                iconName: 'account_balance',
                color: AppTheme.lightTheme.colorScheme.surface
                    .withValues(alpha: 0.6),
                size: 5.w,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Custom painter for animated particles effect
class ParticlesPainter extends CustomPainter {
  final double animationValue;

  ParticlesPainter(this.animationValue);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.1)
      ..style = PaintingStyle.fill;

    // Draw floating particles
    for (int i = 0; i < 15; i++) {
      final x = (size.width * 0.1) +
          (i * size.width * 0.06) +
          (20 * (animationValue + i * 0.1).remainder(1.0));
      final y = (size.height * 0.2) +
          (i * size.height * 0.04) +
          (30 * (animationValue * 0.8 + i * 0.15).remainder(1.0));

      final radius = 2.0 + (i % 3);
      canvas.drawCircle(Offset(x, y), radius, paint);
    }

    // Draw subtle wave patterns
    final wavePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.05)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    final path = Path();
    for (int wave = 0; wave < 3; wave++) {
      path.reset();
      final waveOffset = animationValue * 100 + wave * 50;

      for (double x = 0; x <= size.width; x += 10) {
        final y = size.height * 0.3 +
            wave * size.height * 0.2 +
            20 * sin(x / 100 + waveOffset / 100);

        x == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
      }

      canvas.drawPath(path, wavePaint);
    }
  }

  @override
  bool shouldRepaint(ParticlesPainter oldDelegate) {
    return oldDelegate.animationValue != animationValue;
  }
}
