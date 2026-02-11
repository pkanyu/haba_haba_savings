import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';

import '../../../core/app_export.dart';

/// Interactive LineChart showing savings progression over time
class SavingsLineChartWidget extends StatefulWidget {
  final String selectedPeriod;

  const SavingsLineChartWidget({
    super.key,
    required this.selectedPeriod,
  });

  @override
  State<SavingsLineChartWidget> createState() => _SavingsLineChartWidgetState();
}

class _SavingsLineChartWidgetState extends State<SavingsLineChartWidget> {
  int touchedIndex = -1;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      margin: EdgeInsets.symmetric(horizontal: 4.w, vertical: 2.h),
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Savings Progression',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: colorScheme.onSurface,
                    ),
              ),
              CustomIconWidget(
                iconName: 'trending_up',
                color: AppTheme.success,
                size: 5.w,
              ),
            ],
          ),
          SizedBox(height: 3.h),
          Container(
            height: 25.h,
            child: Semantics(
              label:
                  "Savings progression line chart showing ${widget.selectedPeriod.toLowerCase()}ly savings growth",
              child: LineChart(
                _buildLineChartData(colorScheme),
              ),
            ),
          ),
        ],
      ),
    );
  }

  LineChartData _buildLineChartData(ColorScheme colorScheme) {
    final spots = _getSavingsSpots();

    return LineChartData(
      gridData: FlGridData(
        show: true,
        drawVerticalLine: false,
        horizontalInterval: 2000,
        getDrawingHorizontalLine: (value) {
          return FlLine(
            color: colorScheme.outline.withValues(alpha: 0.1),
            strokeWidth: 1,
          );
        },
      ),
      titlesData: FlTitlesData(
        show: true,
        rightTitles: const AxisTitles(
          sideTitles: SideTitles(showTitles: false),
        ),
        topTitles: const AxisTitles(
          sideTitles: SideTitles(showTitles: false),
        ),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 30,
            interval: 1,
            getTitlesWidget: (value, meta) {
              return _buildBottomTitle(value.toInt(), colorScheme);
            },
          ),
        ),
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            interval: 2000,
            reservedSize: 50,
            getTitlesWidget: (value, meta) {
              return _buildLeftTitle(value, colorScheme);
            },
          ),
        ),
      ),
      borderData: FlBorderData(
        show: false,
      ),
      minX: 0,
      maxX: spots.length.toDouble() - 1,
      minY: 0,
      maxY: 14000,
      lineBarsData: [
        LineChartBarData(
          spots: spots,
          isCurved: true,
          gradient: LinearGradient(
            colors: [
              colorScheme.primary,
              colorScheme.primary.withValues(alpha: 0.8),
            ],
          ),
          barWidth: 3,
          isStrokeCapRound: true,
          dotData: FlDotData(
            show: true,
            getDotPainter: (spot, percent, barData, index) {
              return FlDotCirclePainter(
                radius: touchedIndex == index ? 6 : 4,
                color: colorScheme.primary,
                strokeWidth: 2,
                strokeColor: colorScheme.surface,
              );
            },
          ),
          belowBarData: BarAreaData(
            show: true,
            gradient: LinearGradient(
              colors: [
                colorScheme.primary.withValues(alpha: 0.2),
                colorScheme.primary.withValues(alpha: 0.05),
              ],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
        ),
      ],
      lineTouchData: LineTouchData(
        enabled: true,
        touchCallback: (FlTouchEvent event, LineTouchResponse? touchResponse) {
          setState(() {
            if (touchResponse != null && touchResponse.lineBarSpots != null) {
              touchedIndex = touchResponse.lineBarSpots!.first.spotIndex;
            } else {
              touchedIndex = -1;
            }
          });
        },
        touchTooltipData: LineTouchTooltipData(
          tooltipBgColor: colorScheme.inverseSurface,
          tooltipRoundedRadius: 8,
          getTooltipItems: (List<LineBarSpot> touchedBarSpots) {
            return touchedBarSpots.map((barSpot) {
              return LineTooltipItem(
                'KES ${barSpot.y.toStringAsFixed(0)}',
                TextStyle(
                  color: colorScheme.onInverseSurface,
                  fontWeight: FontWeight.w600,
                  fontSize: 12.sp,
                ),
              );
            }).toList();
          },
        ),
      ),
    );
  }

  List<FlSpot> _getSavingsSpots() {
    switch (widget.selectedPeriod) {
      case 'Week':
        return [
          const FlSpot(0, 1200),
          const FlSpot(1, 2100),
          const FlSpot(2, 3400),
          const FlSpot(3, 4200),
          const FlSpot(4, 5800),
          const FlSpot(5, 7200),
          const FlSpot(6, 8500),
        ];
      case 'Year':
        return [
          const FlSpot(0, 2000),
          const FlSpot(1, 4500),
          const FlSpot(2, 6800),
          const FlSpot(3, 8200),
          const FlSpot(4, 9800),
          const FlSpot(5, 11200),
          const FlSpot(6, 12450),
          const FlSpot(7, 13100),
          const FlSpot(8, 13800),
          const FlSpot(9, 14200),
          const FlSpot(10, 14600),
          const FlSpot(11, 15000),
        ];
      case 'Month':
      default:
        return [
          const FlSpot(0, 1500),
          const FlSpot(1, 2800),
          const FlSpot(2, 4200),
          const FlSpot(3, 5600),
          const FlSpot(4, 7100),
          const FlSpot(5, 8400),
          const FlSpot(6, 9800),
          const FlSpot(7, 11200),
          const FlSpot(8, 12450),
        ];
    }
  }

  Widget _buildBottomTitle(int value, ColorScheme colorScheme) {
    String title = '';
    switch (widget.selectedPeriod) {
      case 'Week':
        final days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
        title = value < days.length ? days[value] : '';
        break;
      case 'Year':
        final months = [
          'Jan',
          'Feb',
          'Mar',
          'Apr',
          'May',
          'Jun',
          'Jul',
          'Aug',
          'Sep',
          'Oct',
          'Nov',
          'Dec'
        ];
        title = value < months.length ? months[value] : '';
        break;
      case 'Month':
      default:
        title = '${value * 3 + 1}';
        break;
    }

    return Text(
      title,
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: colorScheme.onSurface.withValues(alpha: 0.6),
          ),
    );
  }

  Widget _buildLeftTitle(double value, ColorScheme colorScheme) {
    return Text(
      '${(value / 1000).toStringAsFixed(0)}K',
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: colorScheme.onSurface.withValues(alpha: 0.6),
          ),
    );
  }
}