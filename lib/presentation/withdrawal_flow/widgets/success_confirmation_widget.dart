import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sizer/sizer.dart';

import '../../../core/app_export.dart';

class SuccessConfirmationWidget extends StatefulWidget {
  final double amount;
  final String phoneNumber;
  final String transactionId;
  final bool isDemoMode;
  final VoidCallback? onViewHistory;
  final VoidCallback? onSetNewGoal;
  final VoidCallback? onShareAchievement;
  final VoidCallback? onBackToDashboard;

  const SuccessConfirmationWidget({
    super.key,
    required this.amount,
    required this.phoneNumber,
    required this.transactionId,
    this.isDemoMode = false,
    this.onViewHistory,
    this.onSetNewGoal,
    this.onShareAchievement,
    this.onBackToDashboard,
  });

  @override
  State<SuccessConfirmationWidget> createState() =>
      _SuccessConfirmationWidgetState();
}

class _SuccessConfirmationWidgetState extends State<SuccessConfirmationWidget>
    with TickerProviderStateMixin {
  late AnimationController _confettiController;
  late AnimationController _checkController;
  late AnimationController _bounceController;

  late Animation<double> _checkAnimation;
  late Animation<double> _bounceAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _startCelebration();
  }

  void _initializeAnimations() {
    _confettiController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    );

    _checkController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _bounceController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );

    _checkAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _checkController,
      curve: Curves.elasticOut,
    ));

    _bounceAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _bounceController,
      curve: Curves.bounceOut,
    ));

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _bounceController,
      curve: Curves.easeIn,
    ));
  }

  void _startCelebration() async {
    // Start confetti animation
    _confettiController.forward();

    // Delay for dramatic effect
    await Future.delayed(const Duration(milliseconds: 300));

    // Start check mark animation
    _checkController.forward();

    // Start bounce animation for content
    await Future.delayed(const Duration(milliseconds: 200));
    _bounceController.forward();

    // Haptic feedback for success
    HapticFeedback.mediumImpact();
  }

  @override
  void dispose() {
    _confettiController.dispose();
    _checkController.dispose();
    _bounceController.dispose();
    super.dispose();
  }

  String _formatPhoneNumber(String phone) {
    if (phone.startsWith('+254')) {
      final digits = phone.substring(4);
      if (digits.length == 9) {
        return '+254 ${digits.substring(0, 3)} ${digits.substring(3, 6)} ${digits.substring(6)}';
      }
    }
    return phone;
  }

  void _copyTransactionId() {
    Clipboard.setData(ClipboardData(text: widget.transactionId));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Transaction ID copied to clipboard'),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
    HapticFeedback.lightImpact();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return SingleChildScrollView(
      child: Column(
        children: [
          SizedBox(height: 2.h),

          // Confetti and Success Animation
          Stack(
            alignment: Alignment.center,
            children: [
              // Confetti Effect (simplified visual representation)
              AnimatedBuilder(
                animation: _confettiController,
                builder: (context, child) {
                  return Container(
                    width: 100.w,
                    height: 20.h,
                    child: CustomPaint(
                      painter: _ConfettiPainter(_confettiController.value),
                    ),
                  );
                },
              ),

              // Success Check Mark
              AnimatedBuilder(
                animation: _checkAnimation,
                builder: (context, child) {
                  return Transform.scale(
                    scale: _checkAnimation.value,
                    child: Container(
                      width: 25.w,
                      height: 25.w,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: [
                            AppTheme.success,
                            AppTheme.success.withValues(alpha: 0.8),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.success.withValues(alpha: 0.4),
                            blurRadius: 20,
                            spreadRadius: 5,
                          ),
                        ],
                      ),
                      child: CustomIconWidget(
                        iconName: 'check',
                        size: 40,
                        color: AppTheme.surface,
                      ),
                    ),
                  );
                },
              ),
            ],
          ),

          SizedBox(height: 4.h),

          // Success Message
          AnimatedBuilder(
            animation: _fadeAnimation,
            builder: (context, child) {
              return Opacity(
                opacity: _fadeAnimation.value,
                child: Column(
                  children: [
                    Text(
                      'Withdrawal Successful!',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppTheme.success,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: 1.h),
                    Text(
                      widget.isDemoMode
                          ? 'Demo transaction completed successfully'
                          : 'Your money is on its way to your M-Pesa account',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurface.withValues(alpha: 0.7),
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              );
            },
          ),

          SizedBox(height: 4.h),

          // Transaction Summary Card
          AnimatedBuilder(
            animation: _bounceAnimation,
            builder: (context, child) {
              return Transform.scale(
                scale: _bounceAnimation.value,
                child: Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(4.w),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppTheme.success.withValues(alpha: 0.1),
                        AppTheme.success.withValues(alpha: 0.05),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppTheme.success.withValues(alpha: 0.3),
                      width: 2,
                    ),
                  ),
                  child: Column(
                    children: [
                      Text(
                        'Transaction Summary',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: AppTheme.success,
                        ),
                      ),
                      SizedBox(height: 3.h),
                      _buildSummaryRow(
                        context,
                        'Amount Withdrawn',
                        'KES ${widget.amount.toStringAsFixed(2)}',
                        'account_balance_wallet',
                      ),
                      SizedBox(height: 2.h),
                      _buildSummaryRow(
                        context,
                        'Destination',
                        _formatPhoneNumber(widget.phoneNumber),
                        'phone_android',
                      ),
                      SizedBox(height: 2.h),
                      _buildSummaryRow(
                        context,
                        'Processing Fee',
                        'KES ${_calculateProcessingFee(widget.amount).toStringAsFixed(2)}',
                        'receipt',
                      ),
                      SizedBox(height: 2.h),
                      _buildSummaryRow(
                        context,
                        'You Received',
                        'KES ${(widget.amount - _calculateProcessingFee(widget.amount)).toStringAsFixed(2)}',
                        'trending_up',
                        isHighlighted: true,
                      ),
                      SizedBox(height: 3.h),
                      Divider(color: AppTheme.success.withValues(alpha: 0.3)),
                      SizedBox(height: 2.h),
                      GestureDetector(
                        onTap: _copyTransactionId,
                        child: Container(
                          padding: EdgeInsets.all(3.w),
                          decoration: BoxDecoration(
                            color: AppTheme.surface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: colorScheme.outline.withValues(alpha: 0.2),
                            ),
                          ),
                          child: Row(
                            children: [
                              CustomIconWidget(
                                iconName: 'receipt_long',
                                size: 20,
                                color: AppTheme.success,
                              ),
                              SizedBox(width: 3.w),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Transaction ID',
                                      style:
                                          theme.textTheme.bodySmall?.copyWith(
                                        color: colorScheme.onSurface
                                            .withValues(alpha: 0.6),
                                      ),
                                    ),
                                    SizedBox(height: 0.5.h),
                                    Text(
                                      widget.transactionId,
                                      style:
                                          theme.textTheme.bodyMedium?.copyWith(
                                        fontWeight: FontWeight.w600,
                                        fontFamily: 'monospace',
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              CustomIconWidget(
                                iconName: 'content_copy',
                                size: 18,
                                color: colorScheme.onSurface
                                    .withValues(alpha: 0.6),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),

          SizedBox(height: 4.h),

          // SMS Notification Info
          Container(
            padding: EdgeInsets.all(3.w),
            decoration: BoxDecoration(
              color: AppTheme.secondary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppTheme.secondary.withValues(alpha: 0.2),
              ),
            ),
            child: Row(
              children: [
                CustomIconWidget(
                  iconName: 'message',
                  size: 20,
                  color: AppTheme.secondary,
                ),
                SizedBox(width: 3.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'M-Pesa Confirmation',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: AppTheme.secondary,
                        ),
                      ),
                      SizedBox(height: 0.5.h),
                      Text(
                        widget.isDemoMode
                            ? 'Demo: No SMS will be sent'
                            : 'You will receive an SMS confirmation from M-Pesa within 5 minutes',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurface.withValues(alpha: 0.7),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          SizedBox(height: 6.h),

          // Quick Actions
          Text(
            'What\'s Next?',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 3.h),

          Row(
            children: [
              Expanded(
                child: _buildQuickActionButton(
                  context,
                  'View History',
                  'history',
                  AppTheme.secondary,
                  widget.onViewHistory ??
                      () =>
                          Navigator.pushNamed(context, '/transaction-details'),
                ),
              ),
              SizedBox(width: 3.w),
              Expanded(
                child: _buildQuickActionButton(
                  context,
                  'Set New Goal',
                  'flag',
                  AppTheme.primary,
                  widget.onSetNewGoal ??
                      () => Navigator.pushNamed(context, '/main-dashboard'),
                ),
              ),
            ],
          ),

          SizedBox(height: 3.h),

          // Share Achievement Button
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: widget.onShareAchievement ??
                  () {
                    // Share functionality would be implemented here
                    HapticFeedback.lightImpact();
                  },
              style: OutlinedButton.styleFrom(
                padding: EdgeInsets.symmetric(vertical: 2.h),
                side: BorderSide(color: AppTheme.accent),
                foregroundColor: AppTheme.accent,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CustomIconWidget(
                    iconName: 'share',
                    size: 20,
                    color: AppTheme.accent,
                  ),
                  SizedBox(width: 2.w),
                  Text(
                    'Share Achievement',
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),

          SizedBox(height: 3.h),

          // Back to Dashboard Button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: widget.onBackToDashboard ??
                  () => Navigator.pushNamed(context, '/main-dashboard'),
              style: ElevatedButton.styleFrom(
                padding: EdgeInsets.symmetric(vertical: 2.h),
              ),
              child: Text(
                'Back to Dashboard',
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),

          SizedBox(height: 4.h),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(
    BuildContext context,
    String label,
    String value,
    String iconName, {
    bool isHighlighted = false,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Row(
      children: [
        Container(
          padding: EdgeInsets.all(1.5.w),
          decoration: BoxDecoration(
            color: isHighlighted
                ? AppTheme.success.withValues(alpha: 0.2)
                : AppTheme.surface,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: isHighlighted
                  ? AppTheme.success.withValues(alpha: 0.4)
                  : colorScheme.outline.withValues(alpha: 0.2),
            ),
          ),
          child: CustomIconWidget(
            iconName: iconName,
            size: 16,
            color: isHighlighted
                ? AppTheme.success
                : colorScheme.onSurface.withValues(alpha: 0.6),
          ),
        ),
        SizedBox(width: 3.w),
        Expanded(
          child: Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurface.withValues(alpha: 0.7),
            ),
          ),
        ),
        Text(
          value,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: isHighlighted ? AppTheme.success : colorScheme.onSurface,
          ),
        ),
      ],
    );
  }

  Widget _buildQuickActionButton(
    BuildContext context,
    String label,
    String iconName,
    Color color,
    VoidCallback onTap,
  ) {
    final theme = Theme.of(context);

    return GestureDetector(
      onTap: () {
        onTap();
        HapticFeedback.lightImpact();
      },
      child: Container(
        padding: EdgeInsets.all(4.w),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: color.withValues(alpha: 0.3),
          ),
        ),
        child: Column(
          children: [
            Container(
              padding: EdgeInsets.all(3.w),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: CustomIconWidget(
                iconName: iconName,
                size: 24,
                color: color,
              ),
            ),
            SizedBox(height: 2.h),
            Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: color,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  double _calculateProcessingFee(double amount) {
    final fee = amount * 0.01;
    return fee.clamp(5.0, 50.0);
  }
}

// Custom painter for confetti effect
class _ConfettiPainter extends CustomPainter {
  final double progress;

  _ConfettiPainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;

    // Create confetti particles
    final colors = [
      AppTheme.primary,
      AppTheme.secondary,
      AppTheme.success,
      AppTheme.warning,
      AppTheme.accent,
    ];

    for (int i = 0; i < 20; i++) {
      final x = (size.width * (i % 5) / 5) + (size.width * 0.1 * progress);
      final y = size.height * progress * (1 + (i % 3) * 0.3);

      paint.color = colors[i % colors.length].withValues(alpha: 1 - progress);

      canvas.drawCircle(
        Offset(x, y),
        3 + (i % 3),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
