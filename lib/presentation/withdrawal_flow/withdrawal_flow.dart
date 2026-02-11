import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sizer/sizer.dart';

import '../../core/app_export.dart';
import './widgets/amount_selection_widget.dart';
import './widgets/phone_confirmation_widget.dart';
import './widgets/processing_widget.dart';
import './widgets/progress_indicator_widget.dart';
import './widgets/success_confirmation_widget.dart';

class WithdrawalFlow extends StatefulWidget {
  const WithdrawalFlow({super.key});

  @override
  State<WithdrawalFlow> createState() => _WithdrawalFlowState();
}

class _WithdrawalFlowState extends State<WithdrawalFlow> {
  final PageController _pageController = PageController();
  int _currentStep = 0;
  bool _isDemoMode = true; // Default to demo mode

  // Form data
  double? _selectedAmount;
  String? _selectedPhone;
  String? _transactionId;
  bool _isProcessingComplete = false;
  bool _isTransactionSuccessful = false;

  // Mock data
  final double _availableBalance = 2847.50;
  final String _primaryPhoneNumber = '+254712345678';
  final List<String> _savedPhoneNumbers = [
    '+254712345678',
    '+254798765432',
    '+254701234567',
  ];

  final List<String> _stepLabels = [
    'Amount',
    'Phone',
    'Processing',
    'Complete',
  ];

  @override
  void initState() {
    super.initState();
    _selectedPhone = _primaryPhoneNumber;
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _nextStep() {
    if (_currentStep < 3) {
      setState(() {
        _currentStep++;
      });
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
      HapticFeedback.lightImpact();
    }
  }

  void _previousStep() {
    if (_currentStep > 0) {
      setState(() {
        _currentStep--;
      });
      _pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
      HapticFeedback.lightImpact();
    }
  }

  void _cancelWithdrawal() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel Withdrawal'),
        content: const Text(
            'Are you sure you want to cancel this withdrawal? All entered information will be lost.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Continue'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, '/main-dashboard');
            },
            style: TextButton.styleFrom(foregroundColor: AppTheme.error),
            child: const Text('Cancel Withdrawal'),
          ),
        ],
      ),
    );
  }

  void _onAmountSelected(double amount) {
    setState(() {
      _selectedAmount = amount;
    });
  }

  void _onPhoneSelected(String phone) {
    setState(() {
      _selectedPhone = phone;
    });
  }

  void _onProcessingComplete(bool success, String? transactionId) {
    setState(() {
      _isProcessingComplete = true;
      _isTransactionSuccessful = success;
      _transactionId = transactionId;
    });

    if (success) {
      _nextStep();
    } else {
      // Handle failure - could show error dialog or go back to previous step
      _showErrorDialog();
    }
  }

  void _showErrorDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            CustomIconWidget(
              iconName: 'error_outline',
              size: 24,
              color: AppTheme.error,
            ),
            SizedBox(width: 2.w),
            const Text('Transaction Failed'),
          ],
        ),
        content: const Text(
            'Your withdrawal could not be processed at this time. Please check your connection and try again.'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _previousStep(); // Go back to phone confirmation
            },
            child: const Text('Try Again'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, '/main-dashboard');
            },
            style: TextButton.styleFrom(foregroundColor: AppTheme.error),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  bool _canProceedToNextStep() {
    switch (_currentStep) {
      case 0: // Amount selection
        return _selectedAmount != null && _selectedAmount! > 0;
      case 1: // Phone confirmation
        return _selectedPhone != null && _selectedPhone!.isNotEmpty;
      case 2: // Processing
        return _isProcessingComplete;
      case 3: // Success
        return true;
      default:
        return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: Text(
          'Withdraw Savings',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        leading: _currentStep > 0 && _currentStep < 2
            ? IconButton(
                icon: CustomIconWidget(
                  iconName: 'arrow_back_ios',
                  size: 20,
                  color: colorScheme.onSurface,
                ),
                onPressed: _previousStep,
              )
            : IconButton(
                icon: CustomIconWidget(
                  iconName: 'close',
                  size: 24,
                  color: colorScheme.onSurface,
                ),
                onPressed: _cancelWithdrawal,
              ),
        actions: [
          // Demo Mode Toggle
          Container(
            margin: EdgeInsets.only(right: 4.w),
            padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 1.h),
            decoration: BoxDecoration(
              color: _isDemoMode
                  ? AppTheme.warning.withValues(alpha: 0.1)
                  : AppTheme.success.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: _isDemoMode
                    ? AppTheme.warning.withValues(alpha: 0.3)
                    : AppTheme.success.withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CustomIconWidget(
                  iconName: _isDemoMode ? 'science' : 'verified',
                  size: 16,
                  color: _isDemoMode ? AppTheme.warning : AppTheme.success,
                ),
                SizedBox(width: 1.w),
                Text(
                  _isDemoMode ? 'Demo' : 'Live',
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: _isDemoMode ? AppTheme.warning : AppTheme.success,
                  ),
                ),
              ],
            ),
          ),
        ],
        elevation: 0,
        backgroundColor: colorScheme.surface,
        surfaceTintColor: Colors.transparent,
      ),
      body: Column(
        children: [
          // Progress Indicator
          ProgressIndicatorWidget(
            currentStep: _currentStep,
            totalSteps: 4,
            stepLabels: _stepLabels,
          ),

          // Page Content
          Expanded(
            child: PageView(
              controller: _pageController,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                // Step 1: Amount Selection
                Padding(
                  padding: EdgeInsets.all(4.w),
                  child: AmountSelectionWidget(
                    availableBalance: _availableBalance,
                    onAmountSelected: _onAmountSelected,
                    selectedAmount: _selectedAmount,
                    isDemoMode: _isDemoMode,
                  ),
                ),

                // Step 2: Phone Confirmation
                Padding(
                  padding: EdgeInsets.all(4.w),
                  child: PhoneConfirmationWidget(
                    primaryPhoneNumber: _primaryPhoneNumber,
                    savedPhoneNumbers: _savedPhoneNumbers,
                    onPhoneSelected: _onPhoneSelected,
                    selectedPhone: _selectedPhone,
                    isDemoMode: _isDemoMode,
                  ),
                ),

                // Step 3: Processing
                Padding(
                  padding: EdgeInsets.all(4.w),
                  child: ProcessingWidget(
                    amount: _selectedAmount ?? 0,
                    phoneNumber: _selectedPhone ?? '',
                    isDemoMode: _isDemoMode,
                    onCancel: _cancelWithdrawal,
                    onProcessingComplete: _onProcessingComplete,
                  ),
                ),

                // Step 4: Success Confirmation
                Padding(
                  padding: EdgeInsets.all(4.w),
                  child: SuccessConfirmationWidget(
                    amount: _selectedAmount ?? 0,
                    phoneNumber: _selectedPhone ?? '',
                    transactionId: _transactionId ??
                        'DEMO_TXN_${DateTime.now().millisecondsSinceEpoch}',
                    isDemoMode: _isDemoMode,
                    onViewHistory: () =>
                        Navigator.pushNamed(context, '/transaction-details'),
                    onSetNewGoal: () =>
                        Navigator.pushNamed(context, '/main-dashboard'),
                    onShareAchievement: () {
                      // Share functionality would be implemented here
                      HapticFeedback.lightImpact();
                    },
                    onBackToDashboard: () =>
                        Navigator.pushNamed(context, '/main-dashboard'),
                  ),
                ),
              ],
            ),
          ),

          // Bottom Action Button
          if (_currentStep < 2)
            Container(
              padding: EdgeInsets.all(4.w),
              decoration: BoxDecoration(
                color: colorScheme.surface,
                boxShadow: [
                  BoxShadow(
                    color: colorScheme.shadow,
                    blurRadius: 8,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: SafeArea(
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _canProceedToNextStep() ? _nextStep : null,
                    style: ElevatedButton.styleFrom(
                      padding: EdgeInsets.symmetric(vertical: 2.h),
                      backgroundColor: _canProceedToNextStep()
                          ? AppTheme.primary
                          : colorScheme.outline.withValues(alpha: 0.3),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _currentStep == 0
                              ? 'Confirm Amount'
                              : 'Proceed to Withdrawal',
                          style: theme.textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: _canProceedToNextStep()
                                ? AppTheme.surface
                                : colorScheme.onSurface.withValues(alpha: 0.5),
                          ),
                        ),
                        SizedBox(width: 2.w),
                        CustomIconWidget(
                          iconName: 'arrow_forward_ios',
                          size: 16,
                          color: _canProceedToNextStep()
                              ? AppTheme.surface
                              : colorScheme.onSurface.withValues(alpha: 0.5),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
