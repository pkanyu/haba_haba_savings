import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';

import '../../core/app_export.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/custom_bottom_bar.dart';
import './widgets/achievement_gallery_widget.dart';
import './widgets/ai_insights_widget.dart';
import './widgets/metrics_cards_widget.dart';
import './widgets/monthly_projections_widget.dart';
import './widgets/period_selector_widget.dart';
import './widgets/savings_line_chart_widget.dart';
import './widgets/savings_milestones_widget.dart';
import './widgets/spending_pie_chart_widget.dart';

/// Analytics Dashboard presenting comprehensive savings insights through interactive charts
/// and AI-powered analysis within bottom tab navigation (second tab active)
class AnalyticsDashboard extends StatefulWidget {
  const AnalyticsDashboard({super.key});

  @override
  State<AnalyticsDashboard> createState() => _AnalyticsDashboardState();
}

class _AnalyticsDashboardState extends State<AnalyticsDashboard>
    with TickerProviderStateMixin {
  String selectedPeriod = 'Month';
  bool isRefreshing = false;
  late ScrollController _scrollController;
  late AnimationController _fadeAnimationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _fadeAnimationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _fadeAnimationController,
      curve: Curves.easeOut,
    ));
    _fadeAnimationController.forward();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _fadeAnimationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: CustomAppBar.analytics(
        title: 'Analytics',
        onBackPressed: () => Navigator.pushNamed(context, '/main-dashboard'),
      ),
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: RefreshIndicator(
          onRefresh: _handleRefresh,
          color: colorScheme.primary,
          backgroundColor: colorScheme.surface,
          child: CustomScrollView(
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              // Sticky period selector
              SliverPersistentHeader(
                pinned: true,
                delegate: _PeriodSelectorDelegate(
                  child: Container(
                    color: colorScheme.surface,
                    child: PeriodSelectorWidget(
                      selectedPeriod: selectedPeriod,
                      onPeriodChanged: _handlePeriodChange,
                    ),
                  ),
                ),
              ),

              // Main content
              SliverList(
                delegate: SliverChildListDelegate([
                  // Key metrics cards
                  const MetricsCardsWidget(),

                  // Interactive LineChart
                  SavingsLineChartWidget(selectedPeriod: selectedPeriod),

                  // PieChart for spending categories
                  const SpendingPieChartWidget(),

                  // AI Insights section
                  const AIInsightsWidget(),

                  // Savings milestones timeline
                  const SavingsMilestonesWidget(),

                  // Monthly projections
                  const MonthlyProjectionsWidget(),

                  // Achievement gallery
                  const AchievementGalleryWidget(),

                  // Export functionality
                  _buildExportSection(context, colorScheme),

                  // Bottom padding for navigation
                  SizedBox(height: 12.h),
                ]),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: CustomBottomBar(
        currentIndex: 2, // Analytics tab active
        onTap: _handleBottomNavTap,
        //showFAB: false,
        //TO DO
      ),
    );
  }

  Widget _buildExportSection(BuildContext context, ColorScheme colorScheme) {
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
            children: [
              CustomIconWidget(
                iconName: 'file_download',
                color: colorScheme.primary,
                size: 6.w,
              ),
              SizedBox(width: 2.w),
              Text(
                'Export Analytics',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: colorScheme.onSurface,
                    ),
              ),
            ],
          ),
          SizedBox(height: 2.h),
          Text(
            'Generate detailed reports with charts and insights for your records.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurface.withValues(alpha: 0.7),
                ),
          ),
          SizedBox(height: 3.h),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _exportData('PDF'),
                  icon: CustomIconWidget(
                    iconName: 'picture_as_pdf',
                    color: colorScheme.primary,
                    size: 4.w,
                  ),
                  label: Text('Export PDF'),
                ),
              ),
              SizedBox(width: 3.w),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _exportData('CSV'),
                  icon: CustomIconWidget(
                    iconName: 'table_chart',
                    color: colorScheme.primary,
                    size: 4.w,
                  ),
                  label: Text('Export CSV'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _handleRefresh() async {
    setState(() {
      isRefreshing = true;
    });

    // Simulate data refresh
    await Future.delayed(const Duration(seconds: 2));

    setState(() {
      isRefreshing = false;
    });

    // Show success message
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Analytics updated successfully'),
        backgroundColor: AppTheme.success,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  void _handlePeriodChange(String period) {
    setState(() {
      selectedPeriod = period;
    });

    // Animate content update
    _fadeAnimationController.reset();
    _fadeAnimationController.forward();
  }

  void _handleBottomNavTap(int index) {
    switch (index) {
      case 0:
        Navigator.pushNamed(context, '/main-dashboard');
        break;
      case 1:
        Navigator.pushNamed(context, '/transaction-details');
        break;
      case 2:
        // Already on analytics dashboard
        break;
      case 3:
        Navigator.pushNamed(context, '/insights-dashboard');
        break;
      case 4:
        Navigator.pushNamed(context, '/withdrawal-flow');
        break;
    }
  }

  void _exportData(String format) {
    // Show loading dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(
              color: Theme.of(context).colorScheme.primary,
            ),
            SizedBox(height: 2.h),
            Text(
              'Generating $format report...',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );

    // Simulate export process
    Future.delayed(const Duration(seconds: 3), () {
      Navigator.of(context).pop(); // Close loading dialog

      // Show success dialog
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Row(
            children: [
              CustomIconWidget(
                iconName: 'check_circle',
                color: AppTheme.success,
                size: 6.w,
              ),
              SizedBox(width: 2.w),
              Text('Export Complete'),
            ],
          ),
          content: Text(
            'Your $format report has been generated and saved to your device.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text('Close'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                // Open file functionality would go here
              },
              child: Text('Open File'),
            ),
          ],
        ),
      );
    });
  }
}

/// Custom delegate for sticky period selector
class _PeriodSelectorDelegate extends SliverPersistentHeaderDelegate {
  final Widget child;

  _PeriodSelectorDelegate({required this.child});

  @override
  double get minExtent => 10.h;

  @override
  double get maxExtent => 10.h;

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    return child;
  }

  @override
  bool shouldRebuild(covariant SliverPersistentHeaderDelegate oldDelegate) {
    return false;
  }
}
