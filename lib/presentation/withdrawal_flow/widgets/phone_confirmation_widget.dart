import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sizer/sizer.dart';

import '../../../core/app_export.dart';

class PhoneConfirmationWidget extends StatefulWidget {
  final String primaryPhoneNumber;
  final List<String> savedPhoneNumbers;
  final Function(String) onPhoneSelected;
  final String? selectedPhone;
  final bool isDemoMode;

  const PhoneConfirmationWidget({
    super.key,
    required this.primaryPhoneNumber,
    required this.savedPhoneNumbers,
    required this.onPhoneSelected,
    this.selectedPhone,
    this.isDemoMode = false,
  });

  @override
  State<PhoneConfirmationWidget> createState() =>
      _PhoneConfirmationWidgetState();
}

class _PhoneConfirmationWidgetState extends State<PhoneConfirmationWidget> {
  String? _selectedPhone;
  bool _showDropdown = false;

  @override
  void initState() {
    super.initState();
    _selectedPhone = widget.selectedPhone ?? widget.primaryPhoneNumber;
  }

  void _selectPhone(String phone) {
    setState(() {
      _selectedPhone = phone;
      _showDropdown = false;
    });
    widget.onPhoneSelected(phone);
    HapticFeedback.lightImpact();
  }

  String _formatPhoneNumber(String phone) {
    // Format Kenyan phone numbers: +254 XXX XXX XXX
    if (phone.startsWith('+254')) {
      final digits = phone.substring(4);
      if (digits.length == 9) {
        return '+254 ${digits.substring(0, 3)} ${digits.substring(3, 6)} ${digits.substring(6)}';
      }
    }
    return phone;
  }

  String _getPhoneLabel(String phone) {
    if (phone == widget.primaryPhoneNumber) {
      return 'Primary M-Pesa';
    }
    return 'M-Pesa Account';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header
        Row(
          children: [
            CustomIconWidget(
              iconName: 'phone_android',
              size: 24,
              color: AppTheme.primary,
            ),
            SizedBox(width: 3.w),
            Text(
              'M-Pesa Account',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),

        SizedBox(height: 3.h),

        // Selected Phone Display
        Container(
          width: double.infinity,
          padding: EdgeInsets.all(4.w),
          decoration: BoxDecoration(
            color: colorScheme.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppTheme.primary.withValues(alpha: 0.3),
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: AppTheme.primary.withValues(alpha: 0.1),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(2.w),
                    decoration: BoxDecoration(
                      color: AppTheme.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: CustomIconWidget(
                      iconName: 'account_balance_wallet',
                      size: 20,
                      color: AppTheme.primary,
                    ),
                  ),
                  SizedBox(width: 3.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _getPhoneLabel(_selectedPhone!),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurface.withValues(alpha: 0.7),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        SizedBox(height: 0.5.h),
                        Text(
                          _formatPhoneNumber(_selectedPhone!),
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (widget.savedPhoneNumbers.length > 1)
                    GestureDetector(
                      onTap: () {
                        setState(() {
                          _showDropdown = !_showDropdown;
                        });
                        HapticFeedback.lightImpact();
                      },
                      child: Container(
                        padding: EdgeInsets.all(2.w),
                        decoration: BoxDecoration(
                          color: colorScheme.surface,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: colorScheme.outline.withValues(alpha: 0.3),
                          ),
                        ),
                        child: CustomIconWidget(
                          iconName: _showDropdown
                              ? 'keyboard_arrow_up'
                              : 'keyboard_arrow_down',
                          size: 20,
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ),
                ],
              ),
              if (widget.isDemoMode) ...[
                SizedBox(height: 2.h),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 1.h),
                  decoration: BoxDecoration(
                    color: AppTheme.warning.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: AppTheme.warning.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      CustomIconWidget(
                        iconName: 'info_outline',
                        size: 16,
                        color: AppTheme.warning,
                      ),
                      SizedBox(width: 2.w),
                      Expanded(
                        child: Text(
                          'Demo Mode: No actual M-Pesa transaction will occur',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppTheme.warning,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),

        // Dropdown Options
        if (_showDropdown && widget.savedPhoneNumbers.length > 1) ...[
          SizedBox(height: 2.h),
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: colorScheme.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: colorScheme.outline.withValues(alpha: 0.2),
              ),
              boxShadow: [
                BoxShadow(
                  color: colorScheme.shadow,
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              children: widget.savedPhoneNumbers.map((phone) {
                final isSelected = phone == _selectedPhone;
                final isLast = phone == widget.savedPhoneNumbers.last;

                return GestureDetector(
                  onTap: () => _selectPhone(phone),
                  child: Container(
                    padding: EdgeInsets.all(4.w),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppTheme.primary.withValues(alpha: 0.1)
                          : Colors.transparent,
                      borderRadius: BorderRadius.only(
                        topLeft: phone == widget.savedPhoneNumbers.first
                            ? const Radius.circular(12)
                            : Radius.zero,
                        topRight: phone == widget.savedPhoneNumbers.first
                            ? const Radius.circular(12)
                            : Radius.zero,
                        bottomLeft:
                            isLast ? const Radius.circular(12) : Radius.zero,
                        bottomRight:
                            isLast ? const Radius.circular(12) : Radius.zero,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: EdgeInsets.all(1.5.w),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppTheme.primary.withValues(alpha: 0.2)
                                : colorScheme.surface,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: isSelected
                                  ? AppTheme.primary.withValues(alpha: 0.3)
                                  : colorScheme.outline.withValues(alpha: 0.2),
                            ),
                          ),
                          child: CustomIconWidget(
                            iconName: 'account_balance_wallet',
                            size: 16,
                            color: isSelected
                                ? AppTheme.primary
                                : colorScheme.onSurface.withValues(alpha: 0.6),
                          ),
                        ),
                        SizedBox(width: 3.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _getPhoneLabel(phone),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: isSelected
                                      ? AppTheme.primary
                                      : colorScheme.onSurface
                                          .withValues(alpha: 0.6),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              SizedBox(height: 0.5.h),
                              Text(
                                _formatPhoneNumber(phone),
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: isSelected
                                      ? AppTheme.primary
                                      : colorScheme.onSurface,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (isSelected)
                          CustomIconWidget(
                            iconName: 'check_circle',
                            size: 20,
                            color: AppTheme.primary,
                          ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],

        SizedBox(height: 4.h),

        // M-Pesa Information
        Container(
          padding: EdgeInsets.all(4.w),
          decoration: BoxDecoration(
            color: AppTheme.secondary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: AppTheme.secondary.withValues(alpha: 0.2),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CustomIconWidget(
                    iconName: 'security',
                    size: 20,
                    color: AppTheme.secondary,
                  ),
                  SizedBox(width: 2.w),
                  Text(
                    'Secure M-Pesa Transfer',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppTheme.secondary,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 2.h),
              _buildInfoRow(
                context,
                'Processing Time',
                'Instant to 5 minutes',
                'schedule',
              ),
              SizedBox(height: 1.h),
              _buildInfoRow(
                context,
                'Transaction Limit',
                'KES 10 - KES 70,000',
                'account_balance',
              ),
              SizedBox(height: 1.h),
              _buildInfoRow(
                context,
                'Confirmation',
                'SMS notification sent',
                'message',
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildInfoRow(
      BuildContext context, String label, String value, String iconName) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Row(
      children: [
        CustomIconWidget(
          iconName: iconName,
          size: 16,
          color: colorScheme.onSurface.withValues(alpha: 0.6),
        ),
        SizedBox(width: 2.w),
        Expanded(
          child: Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurface.withValues(alpha: 0.7),
            ),
          ),
        ),
        Text(
          value,
          style: theme.textTheme.bodySmall?.copyWith(
            fontWeight: FontWeight.w600,
            color: colorScheme.onSurface,
          ),
        ),
      ],
    );
  }
}
