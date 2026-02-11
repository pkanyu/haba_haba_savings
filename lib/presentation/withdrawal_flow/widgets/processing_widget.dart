import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';

import '../../../core/app_export.dart';

class ProcessingWidget extends StatefulWidget {
  final double amount;
  final String phoneNumber;
  final bool isDemoMode;
  final VoidCallback? onCancel;
  final Function(bool success, String? transactionId)? onProcessingComplete;

  const ProcessingWidget({
    super.key,
    required this.amount,
    required this.phoneNumber,
    this.isDemoMode = false,
    this.onCancel,
    this.onProcessingComplete,
  });

  @override
  State<ProcessingWidget> createState() => _ProcessingWidgetState();
}

class _ProcessingWidgetState extends State<ProcessingWidget>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late AnimationController _rotationController;
  late Animation<double> _pulseAnimation;
  late Animation<double> _rotationAnimation;

  String _currentStatus = 'Initiating withdrawal...';
  int _currentStep = 0;
  bool _canCancel = true;
  bool _isProcessing = true;

  final List<String> _processingSteps = [
    'Initiating withdrawal...',
    'Connecting to M-Pesa...',
    'Verifying account details...',
    'Processing payment...',
    'Finalizing transaction...',
  ];

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _startProcessing();
  }

  void _initializeAnimations() {
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );

    _rotationController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    );

    _pulseAnimation = Tween<double>(
      begin: 0.8,
      end: 1.2,
    ).animate(CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOut,
    ));

    _rotationAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _rotationController,
      curve: Curves.linear,
    ));

    _pulseController.repeat(reverse: true);
    _rotationController.repeat();
  }

  void _startProcessing() async {
    for (int i = 0; i < _processingSteps.length; i++) {
      if (!_isProcessing) break;

      setState(() {
        _currentStep = i;
        _currentStatus = _processingSteps[i];
        _canCancel = i < 3; // Can cancel until payment processing starts
      });

      // Simulate processing time
      await Future.delayed(Duration(
        milliseconds: widget.isDemoMode ? 1500 : 3000,
      ));
    }

    if (_isProcessing) {
      // Simulate success/failure
      final isSuccess =
          widget.isDemoMode ? true : DateTime.now().millisecond % 10 != 0;

      if (isSuccess) {
        _handleSuccess();
      } else {
        _handleFailure();
      }
    }
  }

  void _handleSuccess() {
    setState(() {
      _isProcessing = false;
      _canCancel = false;
    });

    final transactionId = 'TXN${DateTime.now().millisecondsSinceEpoch}';
    widget.onProcessingComplete?.call(true, transactionId);
  }

  void _handleFailure() {
    setState(() {
      _isProcessing = false;
      _canCancel = false;
      _currentStatus = 'Transaction failed. Please try again.';
    });

    widget.onProcessingComplete?.call(false, null);
  }

  void _cancelTransaction() {
    setState(() {
      _isProcessing = false;
    });
    widget.onCancel?.call();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _rotationController.dispose();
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Column(
      children: [
        SizedBox(height: 4.h),

        // Processing Animation
        Center(
          child: AnimatedBuilder(
            animation: _pulseAnimation,
            builder: (context, child) {
              return Transform.scale(
                scale: _pulseAnimation.value,
                child: Container(
                  width: 30.w,
                  height: 30.w,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [
                        AppTheme.primary,
                        AppTheme.secondary,
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.primary.withValues(alpha: 0.4),
                        blurRadius: 20,
                        spreadRadius: 5,
                      ),
                    ],
                  ),
                  child: AnimatedBuilder(
                    animation: _rotationAnimation,
                    builder: (context, child) {
                      return Transform.rotate(
                        angle: _rotationAnimation.value * 2 * 3.14159,
                        child: CustomIconWidget(
                          iconName: 'sync',
                          size: 40,
                          color: AppTheme.surface,
                        ),
                      );
                    },
                  ),
                ),
              );
            },
          ),
        ),

        SizedBox(height: 4.h),

        // Status Text
        Text(
          _currentStatus,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
          textAlign: TextAlign.center,
        ),

        SizedBox(height: 2.h),

        // Progress Indicator
        Container(
          width: 80.w,
          height: 6,
          decoration: BoxDecoration(
            color: colorScheme.outline.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(3),
          ),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 500),
            width: 80.w * ((_currentStep + 1) / _processingSteps.length),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [AppTheme.primary, AppTheme.secondary],
              ),
              borderRadius: BorderRadius.circular(3),
            ),
          ),
        ),

        SizedBox(height: 1.h),

        Text(
          'Step ${_currentStep + 1} of ${_processingSteps.length}',
          style: theme.textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurface.withValues(alpha: 0.6),
          ),
        ),

        SizedBox(height: 6.h),

        // Transaction Details Card
        Container(
          width: double.infinity,
          padding: EdgeInsets.all(4.w),
          decoration: BoxDecoration(
            color: colorScheme.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: colorScheme.outline.withValues(alpha: 0.2),
            ),
          ),
          child: Column(
            children: [
              Text(
                'Transaction Details',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(height: 3.h),
              _buildDetailRow(
                context,
                'Amount',
                'KES ${widget.amount.toStringAsFixed(2)}',
                'account_balance_wallet',
              ),
              SizedBox(height: 2.h),
              _buildDetailRow(
                context,
                'Destination',
                _formatPhoneNumber(widget.phoneNumber),
                'phone_android',
              ),
              SizedBox(height: 2.h),
              _buildDetailRow(
                context,
                'Processing Fee',
                'KES ${_calculateProcessingFee(widget.amount).toStringAsFixed(2)}',
                'receipt',
              ),
              SizedBox(height: 2.h),
              _buildDetailRow(
                context,
                'You will receive',
                'KES ${(widget.amount - _calculateProcessingFee(widget.amount)).toStringAsFixed(2)}',
                'trending_up',
                isHighlighted: true,
              ),
            ],
          ),
        ),

        SizedBox(height: 4.h),

        // Estimated Time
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
                iconName: 'schedule',
                size: 20,
                color: AppTheme.secondary,
              ),
              SizedBox(width: 3.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Estimated Completion Time',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppTheme.secondary,
                      ),
                    ),
                    SizedBox(height: 0.5.h),
                    Text(
                      widget.isDemoMode
                          ? 'Demo: Instant completion'
                          : 'Within 5 minutes',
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

        SizedBox(height: 4.h),

        // Cancel Button
        if (_canCancel && _isProcessing)
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: _cancelTransaction,
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: AppTheme.error),
                foregroundColor: AppTheme.error,
                padding: EdgeInsets.symmetric(vertical: 2.h),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CustomIconWidget(
                    iconName: 'cancel',
                    size: 20,
                    color: AppTheme.error,
                  ),
                  SizedBox(width: 2.w),
                  Text(
                    'Cancel Transaction',
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildDetailRow(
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
                ? AppTheme.success.withValues(alpha: 0.1)
                : colorScheme.surface,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: isHighlighted
                  ? AppTheme.success.withValues(alpha: 0.3)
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

  double _calculateProcessingFee(double amount) {
    final fee = amount * 0.01;
    return fee.clamp(5.0, 50.0);
  }
}
