import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';

import '../../core/app_export.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/custom_bottom_bar.dart';
import './widgets/achievement_insights_widget.dart';
import './widgets/ai_reasoning_widget.dart';
import './widgets/personality_card_widget.dart';
import './widgets/prediction_cards_widget.dart';
import './widgets/recommendations_widget.dart';
import './widgets/spending_pattern_widget.dart';

/// Insights Dashboard screen delivering AI-powered financial personality analysis
/// and spending recommendations through engaging mobile interface
class InsightsDashboard extends StatefulWidget {
  const InsightsDashboard({super.key});

  @override
  State<InsightsDashboard> createState() => _InsightsDashboardState();
}

class _InsightsDashboardState extends State<InsightsDashboard> {
  int _currentBottomNavIndex = 3; // Insights tab
  final ScrollController _scrollController = ScrollController();

  // Mock data for financial personality
  final Map<String, dynamic> _personalityData = {
    "type": "Goal Crusher",
    "description":
        "You're disciplined with clear financial objectives and consistently work towards achieving them.",
    "illustration":
        "https://images.unsplash.com/photo-1576670263020-7842552c87d0",
  };

  // Mock data for spending patterns
  final List<Map<String, dynamic>> _weeklySpendingData = [
    {"day": "Monday", "amount": 2500.0},
    {"day": "Tuesday", "amount": 1800.0},
    {"day": "Wednesday", "amount": 3200.0},
    {"day": "Thursday", "amount": 2100.0},
    {"day": "Friday", "amount": 4500.0},
    {"day": "Saturday", "amount": 3800.0},
    {"day": "Sunday", "amount": 2200.0},
  ];

  final List<Map<String, dynamic>> _categorySpendingData = [
    {"category": "Food & Dining", "amount": 8500.0},
    {"category": "Transport", "amount": 4200.0},
    {"category": "Shopping", "amount": 3800.0},
    {"category": "Entertainment", "amount": 2100.0},
    {"category": "Utilities", "amount": 1900.0},
  ];

  // Mock data for AI reasoning
  final List<Map<String, dynamic>> _aiReasoningData = [
    {
      "transaction": "Uber Ride",
      "amount": "KES 450",
      "status": "completed",
      "reasoning":
          "I rounded up your KES 447 Uber ride to KES 500, saving KES 53. This fits your balanced savings profile and won't impact your daily budget significantly.",
      "confidence": 92,
      "timestamp": "2 hours ago",
    },
    {
      "transaction": "Grocery Shopping",
      "amount": "KES 1,250",
      "status": "completed",
      "reasoning":
          "Your KES 1,247 grocery bill was rounded to KES 1,300, adding KES 53 to savings. This aligns with your goal of saving KES 15,000 this month.",
      "confidence": 88,
      "timestamp": "5 hours ago",
    },
    {
      "transaction": "Coffee Purchase",
      "amount": "KES 200",
      "status": "pending",
      "reasoning":
          "Small purchase of KES 185 rounded to KES 200. Micro-savings like this help build your emergency fund without affecting daily spending habits.",
      "confidence": 95,
      "timestamp": "1 day ago",
    },
  ];

  // Mock data for recommendations
  final List<Map<String, dynamic>> _recommendationsData = [
    {
      "title": "Increase AI Aggression",
      "description":
          "Based on your spending patterns, you can handle more aggressive roundups without impacting your lifestyle.",
      "category": "AI",
      "priority": "High",
      "impact": "+KES 2,500/month",
    },
    {
      "title": "Set Weekend Spending Alerts",
      "description":
          "Your Friday-Sunday spending is 40% higher. Consider setting alerts to maintain awareness.",
      "category": "Spending",
      "priority": "Medium",
      "impact": "Better control",
    },
    {
      "title": "Create Food Budget Goal",
      "description":
          "Food & Dining represents 35% of your spending. A dedicated goal could help optimize this category.",
      "category": "Goals",
      "priority": "Medium",
      "impact": "+KES 1,800/month",
    },
    {
      "title": "Enable Smart Notifications",
      "description":
          "Get personalized insights when unusual spending patterns are detected.",
      "category": "AI",
      "priority": "Low",
      "impact": "Better insights",
    },
  ];

  // Mock data for predictions
  final List<Map<String, dynamic>> _predictionsData = [
    {
      "scenario": "Conservative",
      "amount": "KES 8,500",
      "period": "Next month",
      "confidence": 85,
    },
    {
      "scenario": "Balanced",
      "amount": "KES 12,200",
      "period": "Next month",
      "confidence": 78,
    },
    {
      "scenario": "Aggressive",
      "amount": "KES 16,800",
      "period": "Next month",
      "confidence": 65,
    },
    {
      "scenario": "Optimistic",
      "amount": "KES 45,000",
      "period": "Next 3 months",
      "confidence": 72,
    },
  ];

  // Mock data for achievements
  final List<Map<String, dynamic>> _achievementsData = [
    {
      "title": "Savings Streak",
      "category": "streak",
      "progress": 85.0,
      "completed": false,
    },
    {
      "title": "First \$1K",
      "category": "milestone",
      "progress": 100.0,
      "completed": true,
    },
    {
      "title": "Monthly Goal",
      "category": "goal",
      "progress": 67.0,
      "completed": false,
    },
    {
      "title": "Smart Saver",
      "category": "savings",
      "progress": 92.0,
      "completed": false,
    },
  ];

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: CustomAppBar.analytics(
        title: 'AI Insights',
        onBackPressed: () => Navigator.pushNamed(context, '/main-dashboard'),
      ),
      body: RefreshIndicator(
        onRefresh: _handleRefresh,
        color: AppTheme.primary,
        child: CustomScrollView(
          controller: _scrollController,
          slivers: [
            // Header with personality card
            SliverToBoxAdapter(
              child: PersonalityCardWidget(
                personalityType: _personalityData['type'] as String,
                description: _personalityData['description'] as String,
                illustrationUrl: _personalityData['illustration'] as String,
                onTap: _handlePersonalityTap,
              ),
            ),

            // Spending pattern analysis
            SliverToBoxAdapter(
              child: SpendingPatternWidget(
                weeklyData: _weeklySpendingData,
                categoryData: _categorySpendingData,
                onViewDetails: () =>
                    Navigator.pushNamed(context, '/analytics-dashboard'),
              ),
            ),

            // AI reasoning cards
            SliverToBoxAdapter(
              child: AiReasoningWidget(
                reasoningData: _aiReasoningData,
                onViewAll: () =>
                    Navigator.pushNamed(context, '/transaction-details'),
              ),
            ),

            // Personalized recommendations
            SliverToBoxAdapter(
              child: RecommendationsWidget(
                recommendations: _recommendationsData,
                onViewAll: _handleViewAllRecommendations,
              ),
            ),

            // Prediction cards
            SliverToBoxAdapter(
              child: PredictionCardsWidget(
                predictions: _predictionsData,
                onViewDetails: () =>
                    Navigator.pushNamed(context, '/analytics-dashboard'),
              ),
            ),

            // Achievement insights
            SliverToBoxAdapter(
              child: AchievementInsightsWidget(
                achievements: _achievementsData,
                onViewAll: () =>
                    Navigator.pushNamed(context, '/main-dashboard'),
              ),
            ),

            // Educational content section
            SliverToBoxAdapter(
              child: _buildEducationalSection(context),
            ),

            // Bottom padding for navigation
            SliverToBoxAdapter(
              child: SizedBox(height: 10.h),
            ),
          ],
        ),
      ),
      bottomNavigationBar: CustomBottomBar(
        currentIndex: _currentBottomNavIndex,
        onTap: _handleBottomNavTap,
        //showFAB: false,
        //TO DO
      ),
    );
  }

  Widget _buildEducationalSection(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      width: double.infinity,
      margin: EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.h),
      padding: EdgeInsets.all(4.w),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppTheme.accent.withValues(alpha: 0.1),
            AppTheme.accent.withValues(alpha: 0.05),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppTheme.accent.withValues(alpha: 0.2),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(1.5.w),
                decoration: BoxDecoration(
                  color: AppTheme.accent.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: CustomIconWidget(
                  iconName: 'school',
                  color: AppTheme.accent,
                  size: 20,
                ),
              ),
              SizedBox(width: 3.w),
              Text(
                'Understanding AI Insights',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          SizedBox(height: 2.h),
          _buildEducationalTip(
            context,
            'How AI Analyzes Your Spending',
            'Our AI examines your transaction patterns, timing, and amounts to make intelligent roundup decisions that align with your financial behavior.',
            'smart_toy',
          ),
          SizedBox(height: 1.h),
          _buildEducationalTip(
            context,
            'Confidence Scores Explained',
            'Higher confidence scores (80%+) indicate the AI is very certain about its decision. Lower scores suggest more conservative approaches.',
            'verified',
          ),
          SizedBox(height: 1.h),
          _buildEducationalTip(
            context,
            'Personality-Based Recommendations',
            'Your financial personality type influences the suggestions you receive, ensuring they match your saving style and goals.',
            'psychology',
          ),
        ],
      ),
    );
  }

  Widget _buildEducationalTip(
      BuildContext context, String title, String description, String iconName) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: EdgeInsets.all(1.w),
          decoration: BoxDecoration(
            color: AppTheme.accent.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(6),
          ),
          child: CustomIconWidget(
            iconName: iconName,
            color: AppTheme.accent,
            size: 16,
          ),
        ),
        SizedBox(width: 3.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurface,
                ),
              ),
              SizedBox(height: 0.5.h),
              Text(
                description,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurface.withValues(alpha: 0.7),
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _handleRefresh() async {
    // Simulate data refresh
    await Future.delayed(const Duration(seconds: 1));
    if (mounted) {
      setState(() {
        // Refresh data here in real implementation
      });
    }
  }

  void _handlePersonalityTap() {
    // Show detailed personality analysis
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _buildPersonalityDetailSheet(context),
    );
  }

  Widget _buildPersonalityDetailSheet(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      height: 70.h,
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          // Handle bar
          Container(
            width: 12.w,
            height: 4,
            margin: EdgeInsets.symmetric(vertical: 2.h),
            decoration: BoxDecoration(
              color: colorScheme.outline.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Content
          Expanded(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 4.w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Your Financial Personality',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 2.h),

                  // Personality details
                  Container(
                    padding: EdgeInsets.all(4.w),
                    decoration: BoxDecoration(
                      color: AppTheme.secondary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: [
                        Text(
                          _personalityData['type'] as String,
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: AppTheme.secondary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        SizedBox(height: 1.h),
                        Text(
                          'You demonstrate exceptional discipline in financial planning and consistently work towards your savings goals. Your approach to money management shows strategic thinking and long-term vision.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            height: 1.5,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),

                  SizedBox(height: 3.h),

                  // Share button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _handleSharePersonality,
                      icon: CustomIconWidget(
                        iconName: 'share',
                        color: AppTheme.surface,
                        size: 20,
                      ),
                      label: const Text('Share Your Personality'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _handleSharePersonality() {
    // Handle personality sharing
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Personality shared successfully!'),
        backgroundColor: AppTheme.success,
      ),
    );
  }

  void _handleViewAllRecommendations() {
    // Navigate to detailed recommendations view
    Navigator.pushNamed(context, '/insights-dashboard');
  }

  void _handleBottomNavTap(int index) {
    setState(() {
      _currentBottomNavIndex = index;
    });

    // Navigate based on selected tab
    switch (index) {
      case 0:
        Navigator.pushNamed(context, '/main-dashboard');
        break;
      case 1:
        Navigator.pushNamed(context, '/transaction-details');
        break;
      case 2:
        Navigator.pushNamed(context, '/analytics-dashboard');
        break;
      case 3:
        // Already on insights dashboard
        break;
      case 4:
        Navigator.pushNamed(context, '/withdrawal-flow');
        break;
    }
  }
}
