import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';

import '../../../core/app_export.dart';

/// Widget displaying AI predictions with confidence indicators
class PredictionCardsWidget extends StatelessWidget {
  final List<Map<String, dynamic>> predictions;
  final VoidCallback? onViewDetails;

  const PredictionCardsWidget({
    super.key,
    required this.predictions,
    this.onViewDetails,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      width: double.infinity,
      margin: EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.h),
      padding: EdgeInsets.all(4.w),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: colorScheme.shadow,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(1.5.w),
                    decoration: BoxDecoration(
                      color: AppTheme.warning.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: CustomIconWidget(
                      iconName: 'auto_graph',
                      color: AppTheme.warning,
                      size: 20,
                    ),
                  ),
                  SizedBox(width: 3.w),
                  Text(
                    'Savings Predictions',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              GestureDetector(
                onTap: onViewDetails,
                child: Text(
                  'Details',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppTheme.accent,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 2.h),

          // Predictions grid
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 3.w,
              mainAxisSpacing: 2.h,
              childAspectRatio: 1.2,
            ),
            itemCount: predictions.length,
            itemBuilder: (context, index) {
              return _buildPredictionCard(context, predictions[index]);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildPredictionCard(
      BuildContext context, Map<String, dynamic> prediction) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final confidence = prediction['confidence'] as int;

    return Container(
      padding: EdgeInsets.all(3.w),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            _getScenarioColor(prediction['scenario'] as String)
                .withValues(alpha: 0.1),
            _getScenarioColor(prediction['scenario'] as String)
                .withValues(alpha: 0.05),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _getScenarioColor(prediction['scenario'] as String)
              .withValues(alpha: 0.2),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Scenario header
          Row(
            children: [
              CustomIconWidget(
                iconName: _getScenarioIcon(prediction['scenario'] as String),
                color: _getScenarioColor(prediction['scenario'] as String),
                size: 16,
              ),
              SizedBox(width: 1.w),
              Expanded(
                child: Text(
                  prediction['scenario'] as String,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: _getScenarioColor(prediction['scenario'] as String),
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          SizedBox(height: 1.h),

          // Predicted amount
          Text(
            prediction['amount'] as String,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: colorScheme.onSurface,
            ),
          ),
          SizedBox(height: 0.5.h),

          // Time period
          Text(
            prediction['period'] as String,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurface.withValues(alpha: 0.6),
            ),
          ),
          const Spacer(),

          // Confidence indicator
          Row(
            children: [
              Expanded(
                child: Container(
                  height: 4,
                  decoration: BoxDecoration(
                    color: colorScheme.outline.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(2),
                  ),
                  child: FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: confidence / 100,
                    child: Container(
                      decoration: BoxDecoration(
                        color: _getConfidenceColor(confidence),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(width: 2.w),
              Text(
                '$confidence%',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: _getConfidenceColor(confidence),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Color _getScenarioColor(String scenario) {
    switch (scenario.toLowerCase()) {
      case 'conservative':
        return AppTheme.success;
      case 'balanced':
        return AppTheme.primary;
      case 'aggressive':
        return AppTheme.warning;
      case 'optimistic':
        return AppTheme.accent;
      default:
        return AppTheme.neutralMedium;
    }
  }

  String _getScenarioIcon(String scenario) {
    switch (scenario.toLowerCase()) {
      case 'conservative':
        return 'shield';
      case 'balanced':
        return 'balance';
      case 'aggressive':
        return 'trending_up';
      case 'optimistic':
        return 'star';
      default:
        return 'auto_graph';
    }
  }

  Color _getConfidenceColor(int confidence) {
    if (confidence >= 80) return AppTheme.success;
    if (confidence >= 60) return AppTheme.warning;
    return AppTheme.error;
  }
}
