import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Tab bar variants for different contexts
enum CustomTabBarVariant {
  /// Standard tab bar for analytics sections
  standard,

  /// Segmented control style for binary choices
  segmented,

  /// Scrollable tabs for multiple options
  scrollable,

  /// Chip-style tabs for filters
  chips,
}

/// Tab item data structure
class CustomTabItem {
  final String label;
  final IconData? icon;
  final String? route;
  final Widget? badge;

  const CustomTabItem({
    required this.label,
    this.icon,
    this.route,
    this.badge,
  });
}

/// Production-ready custom tab bar implementing Contemporary Financial Minimalism
/// Provides flexible tabbed navigation for analytics and content organization
class CustomTabBar extends StatefulWidget {
  /// The variant of the tab bar to display
  final CustomTabBarVariant variant;

  /// List of tab items
  final List<CustomTabItem> tabs;

  /// Currently selected index
  final int selectedIndex;

  /// Callback when tab is selected
  final ValueChanged<int>? onTabSelected;

  /// Whether tabs should be scrollable
  final bool isScrollable;

  /// Custom background color
  final Color? backgroundColor;

  /// Custom indicator color
  final Color? indicatorColor;

  /// Whether to show icons
  final bool showIcons;

  /// Tab alignment for scrollable tabs
  final TabAlignment? tabAlignment;

  const CustomTabBar({
    super.key,
    this.variant = CustomTabBarVariant.standard,
    required this.tabs,
    this.selectedIndex = 0,
    this.onTabSelected,
    this.isScrollable = false,
    this.backgroundColor,
    this.indicatorColor,
    this.showIcons = false,
    this.tabAlignment,
  });

  /// Factory constructor for analytics tabs
  factory CustomTabBar.analytics({
    Key? key,
    int selectedIndex = 0,
    ValueChanged<int>? onTabSelected,
  }) {
    return CustomTabBar(
      key: key,
      variant: CustomTabBarVariant.standard,
      selectedIndex: selectedIndex,
      onTabSelected: onTabSelected,
      tabs: const [
        CustomTabItem(
          label: 'Overview',
          icon: Icons.dashboard_outlined,
          route: '/analytics-dashboard',
        ),
        CustomTabItem(
          label: 'Savings',
          icon: Icons.savings_outlined,
        ),
        CustomTabItem(
          label: 'Spending',
          icon: Icons.trending_down_outlined,
        ),
        CustomTabItem(
          label: 'Goals',
          icon: Icons.flag_outlined,
        ),
      ],
      showIcons: true,
    );
  }

  /// Factory constructor for insights tabs
  factory CustomTabBar.insights({
    Key? key,
    int selectedIndex = 0,
    ValueChanged<int>? onTabSelected,
  }) {
    return CustomTabBar(
      key: key,
      variant: CustomTabBarVariant.scrollable,
      selectedIndex: selectedIndex,
      onTabSelected: onTabSelected,
      isScrollable: true,
      tabs: const [
        CustomTabItem(
          label: 'AI Insights',
          icon: Icons.psychology_outlined,
          route: '/insights-dashboard',
        ),
        CustomTabItem(
          label: 'Trends',
          icon: Icons.trending_up_outlined,
        ),
        CustomTabItem(
          label: 'Recommendations',
          icon: Icons.lightbulb_outline,
        ),
        CustomTabItem(
          label: 'Predictions',
          icon: Icons.auto_graph_outlined,
        ),
        CustomTabItem(
          label: 'Reports',
          icon: Icons.assessment_outlined,
        ),
      ],
      showIcons: true,
    );
  }

  /// Factory constructor for segmented control
  factory CustomTabBar.segmented({
    Key? key,
    required List<CustomTabItem> tabs,
    int selectedIndex = 0,
    ValueChanged<int>? onTabSelected,
  }) {
    return CustomTabBar(
      key: key,
      variant: CustomTabBarVariant.segmented,
      tabs: tabs,
      selectedIndex: selectedIndex,
      onTabSelected: onTabSelected,
    );
  }

  /// Factory constructor for filter chips
  factory CustomTabBar.chips({
    Key? key,
    required List<CustomTabItem> tabs,
    int selectedIndex = 0,
    ValueChanged<int>? onTabSelected,
  }) {
    return CustomTabBar(
      key: key,
      variant: CustomTabBarVariant.chips,
      tabs: tabs,
      selectedIndex: selectedIndex,
      onTabSelected: onTabSelected,
      isScrollable: true,
    );
  }

  @override
  State<CustomTabBar> createState() => _CustomTabBarState();
}

class _CustomTabBarState extends State<CustomTabBar>
    with TickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: widget.tabs.length,
      vsync: this,
      initialIndex: widget.selectedIndex,
    );
    _tabController.addListener(_handleTabSelection);
  }

  @override
  void didUpdateWidget(CustomTabBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedIndex != widget.selectedIndex) {
      _tabController.animateTo(widget.selectedIndex);
    }
  }

  @override
  void dispose() {
    _tabController.removeListener(_handleTabSelection);
    _tabController.dispose();
    super.dispose();
  }

  void _handleTabSelection() {
    if (_tabController.indexIsChanging) return;

    final index = _tabController.index;
    widget.onTabSelected?.call(index);

    // Navigate to route if specified
    final tab = widget.tabs[index];
    if (tab.route != null) {
      Navigator.pushNamed(context, tab.route!);
    }
  }

  @override
  Widget build(BuildContext context) {
    switch (widget.variant) {
      case CustomTabBarVariant.segmented:
        return _buildSegmentedControl(context);
      case CustomTabBarVariant.chips:
        return _buildChipTabs(context);
      case CustomTabBarVariant.scrollable:
      case CustomTabBarVariant.standard:
      default:
        return _buildStandardTabBar(context);
    }
  }

  Widget _buildStandardTabBar(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: widget.backgroundColor ?? colorScheme.surface,
        border: Border(
          bottom: BorderSide(
            color: colorScheme.outline.withAlpha(51),
            width: 1,
          ),
        ),
      ),
      child: TabBar(
        controller: _tabController,
        tabs: widget.tabs.map((tab) => _buildTab(context, tab)).toList(),
        isScrollable: widget.isScrollable,
        tabAlignment: widget.tabAlignment,
        labelColor: widget.indicatorColor ?? colorScheme.primary,
        unselectedLabelColor: colorScheme.onSurface.withAlpha(153),
        indicatorColor: widget.indicatorColor ?? colorScheme.primary,
        indicatorWeight: 2,
        indicatorSize: TabBarIndicatorSize.label,
        labelStyle: GoogleFonts.inter(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.1,
        ),
        unselectedLabelStyle: GoogleFonts.inter(
          fontSize: 14,
          fontWeight: FontWeight.w400,
          letterSpacing: 0.1,
        ),
        overlayColor: WidgetStateProperty.all(
          colorScheme.primary.withAlpha(26),
        ),
      ),
    );
  }

  Widget _buildSegmentedControl(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: colorScheme.outline.withAlpha(51),
          width: 1,
        ),
      ),
      child: Row(
        children: widget.tabs.asMap().entries.map((entry) {
          final index = entry.key;
          final tab = entry.value;
          final isSelected = index == widget.selectedIndex;

          return Expanded(
            child: GestureDetector(
              onTap: () => _handleSegmentTap(index),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOut,
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: isSelected ? colorScheme.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  tab.label,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: isSelected
                        ? colorScheme.onPrimary
                        : colorScheme.onSurface,
                    letterSpacing: 0.1,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildChipTabs(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: widget.tabs.length,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final tab = widget.tabs[index];
          final isSelected = index == widget.selectedIndex;

          return FilterChip(
            label: Text(tab.label),
            selected: isSelected,
            onSelected: (selected) => _handleChipTap(index),
            backgroundColor: colorScheme.surface,
            selectedColor: colorScheme.primary.withAlpha(26),
            checkmarkColor: colorScheme.primary,
            labelStyle: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: isSelected ? colorScheme.primary : colorScheme.onSurface,
              letterSpacing: 0.1,
            ),
            side: BorderSide(
              color: isSelected
                  ? colorScheme.primary
                  : colorScheme.outline.withAlpha(51),
              width: 1,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
          );
        },
      ),
    );
  }

  Widget _buildTab(BuildContext context, CustomTabItem tab) {
    return Tab(
      icon: widget.showIcons && tab.icon != null
          ? Icon(tab.icon, size: 20)
          : null,
      text: tab.label,
      iconMargin: const EdgeInsets.only(bottom: 4),
    );
  }

  void _handleSegmentTap(int index) {
    setState(() {
      // Update selected index for segmented control
    });
    widget.onTabSelected?.call(index);

    final tab = widget.tabs[index];
    if (tab.route != null) {
      Navigator.pushNamed(context, tab.route!);
    }
  }

  void _handleChipTap(int index) {
    setState(() {
      // Update selected index for chips
    });
    widget.onTabSelected?.call(index);

    final tab = widget.tabs[index];
    if (tab.route != null) {
      Navigator.pushNamed(context, tab.route!);
    }
  }
}

/// Tab view content wrapper for use with CustomTabBar
class CustomTabView extends StatelessWidget {
  /// The tab controller to sync with
  final TabController? controller;

  /// List of tab content widgets
  final List<Widget> children;

  /// Physics for the tab view
  final ScrollPhysics? physics;

  const CustomTabView({
    super.key,
    this.controller,
    required this.children,
    this.physics,
  });

  @override
  Widget build(BuildContext context) {
    return TabBarView(
      controller: controller,
      physics: physics ?? const ClampingScrollPhysics(),
      children: children,
    );
  }
}
