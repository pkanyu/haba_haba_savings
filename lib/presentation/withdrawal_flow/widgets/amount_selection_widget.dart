import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sizer/sizer.dart';

import '../../../core/app_export.dart';

class AmountSelectionWidget extends StatefulWidget {
  final double availableBalance;
  final Function(double) onAmountSelected;
  final double? selectedAmount;
  final bool isDemoMode;

  const AmountSelectionWidget({
    super.key,
    required this.availableBalance,
    required this.onAmountSelected,
    this.selectedAmount,
    this.isDemoMode = false,
  });

  @override
  State<AmountSelectionWidget> createState() => _AmountSelectionWidgetState();
}

class _AmountSelectionWidgetState extends State<AmountSelectionWidget> {
  final TextEditingController _amountController = TextEditingController();
  final FocusNode _amountFocusNode = FocusNode();
  double? _selectedAmount;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _selectedAmount = widget.selectedAmount;
    if (_selectedAmount != null) {
      _amountController.text = _selectedAmount!.toStringAsFixed(0);
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _amountFocusNode.dispose();
    super.dispose();
  }

  void _selectPresetAmount(double percentage) {
    final amount = (widget.availableBalance * percentage).roundToDouble();
    setState(() {
      _selectedAmount = amount;
      _amountController.text = amount.toStringAsFixed(0);
      _errorMessage = null;
    });
    widget.onAmountSelected(amount);
    HapticFeedback.lightImpact();
  }

  void _onCustomAmountChanged(String value) {
    if (value.isEmpty) {
      setState(() {
        _selectedAmount = null;
        _errorMessage = null;
      });
      return;
    }

    final amount = double.tryParse(value);
    if (amount == null) {
      setState(() {
        _errorMessage = 'Please enter a valid amount';
      });
      return;
    }

    if (amount < 10) {
      setState(() {
        _errorMessage = 'Minimum withdrawal amount is KES 10';
      });
      return;
    }

    if (amount > widget.availableBalance) {
      setState(() {
        _errorMessage = 'Amount exceeds available balance';
      });
      return;
    }

    setState(() {
      _selectedAmount = amount;
      _errorMessage = null;
    });
    widget.onAmountSelected(amount);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Available Balance Card
        Container(
          width: double.infinity,
          padding: EdgeInsets.all(4.w),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                AppTheme.primary,
                AppTheme.primary.withValues(alpha: 0.8),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: AppTheme.primary.withValues(alpha: 0.3),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            children: [
              Text(
                'Available Balance',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: AppTheme.surface,
                  fontWeight: FontWeight.w500,
                ),
              ),
              SizedBox(height: 1.h),
              Text(
                'KES ${widget.availableBalance.toStringAsFixed(2)}',
                style: theme.textTheme.headlineMedium?.copyWith(
                  color: AppTheme.surface,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (widget.isDemoMode) ...[
                SizedBox(height: 1.h),
                Container(
                  padding:
                      EdgeInsets.symmetric(horizontal: 3.w, vertical: 0.5.h),
                  decoration: BoxDecoration(
                    color: AppTheme.surface.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Demo Mode',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppTheme.surface,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),

        SizedBox(height: 4.h),

        // Quick Amount Selection
        Text(
          'Quick Select',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        SizedBox(height: 2.h),

        Row(
          children: [
            _buildPresetButton(context, '25%', 0.25),
            SizedBox(width: 2.w),
            _buildPresetButton(context, '50%', 0.50),
            SizedBox(width: 2.w),
            _buildPresetButton(context, '75%', 0.75),
            SizedBox(width: 2.w),
            _buildPresetButton(context, '100%', 1.0),
          ],
        ),

        SizedBox(height: 4.h),

        // Custom Amount Input
        Text(
          'Custom Amount',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        SizedBox(height: 2.h),

        TextFormField(
          controller: _amountController,
          focusNode: _amountFocusNode,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(8),
          ],
          onChanged: _onCustomAmountChanged,
          decoration: InputDecoration(
            hintText: 'Enter amount in KES',
            prefixText: 'KES ',
            prefixStyle: theme.textTheme.bodyLarge?.copyWith(
              fontWeight: FontWeight.w600,
              color: colorScheme.onSurface,
            ),
            errorText: _errorMessage,
            suffixIcon: _amountController.text.isNotEmpty
                ? IconButton(
                    icon: CustomIconWidget(
                      iconName: 'clear',
                      size: 20,
                      color: colorScheme.onSurface.withValues(alpha: 0.6),
                    ),
                    onPressed: () {
                      _amountController.clear();
                      setState(() {
                        _selectedAmount = null;
                        _errorMessage = null;
                      });
                    },
                  )
                : null,
          ),
          style: theme.textTheme.bodyLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),

        SizedBox(height: 3.h),

        // Processing Fee Information
        Container(
          padding: EdgeInsets.all(3.w),
          decoration: BoxDecoration(
            color: colorScheme.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: colorScheme.outline.withValues(alpha: 0.2),
            ),
          ),
          child: Row(
            children: [
              CustomIconWidget(
                iconName: 'info_outline',
                size: 20,
                color: AppTheme.secondary,
              ),
              SizedBox(width: 3.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Processing Fee',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: 0.5.h),
                    Text(
                      _selectedAmount != null && _selectedAmount! > 0
                          ? 'KES ${_calculateProcessingFee(_selectedAmount!).toStringAsFixed(2)}'
                          : 'KES 0.00',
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

        if (_selectedAmount != null && _selectedAmount! > 0) ...[
          SizedBox(height: 2.h),
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(3.w),
            decoration: BoxDecoration(
              color: AppTheme.success.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppTheme.success.withValues(alpha: 0.3),
              ),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Withdrawal Amount:',
                      style: theme.textTheme.bodyMedium,
                    ),
                    Text(
                      'KES ${_selectedAmount!.toStringAsFixed(2)}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 0.5.h),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Processing Fee:',
                      style: theme.textTheme.bodyMedium,
                    ),
                    Text(
                      'KES ${_calculateProcessingFee(_selectedAmount!).toStringAsFixed(2)}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                Divider(height: 2.h),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'You will receive:',
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppTheme.success,
                      ),
                    ),
                    Text(
                      'KES ${(_selectedAmount! - _calculateProcessingFee(_selectedAmount!)).toStringAsFixed(2)}',
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppTheme.success,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildPresetButton(
      BuildContext context, String label, double percentage) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final amount = (widget.availableBalance * percentage).roundToDouble();
    final isSelected = _selectedAmount == amount;

    return Expanded(
      child: GestureDetector(
        onTap: () => _selectPresetAmount(percentage),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          padding: EdgeInsets.symmetric(vertical: 2.h),
          decoration: BoxDecoration(
            color: isSelected ? AppTheme.primary : colorScheme.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected
                  ? AppTheme.primary
                  : colorScheme.outline.withValues(alpha: 0.3),
              width: isSelected ? 2 : 1,
            ),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: AppTheme.primary.withValues(alpha: 0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Column(
            children: [
              Text(
                label,
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: isSelected ? AppTheme.surface : colorScheme.onSurface,
                ),
              ),
              SizedBox(height: 0.5.h),
              Text(
                'KES ${amount.toStringAsFixed(0)}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: isSelected
                      ? AppTheme.surface.withValues(alpha: 0.8)
                      : colorScheme.onSurface.withValues(alpha: 0.7),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  double _calculateProcessingFee(double amount) {
    // Processing fee calculation: 1% with minimum of KES 5 and maximum of KES 50
    final fee = amount * 0.01;
    return fee.clamp(5.0, 50.0);
  }
}
