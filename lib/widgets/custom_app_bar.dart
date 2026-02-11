import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

/// Custom app bar variants for different screen contexts
enum CustomAppBarVariant {
  /// Standard app bar with back button and title
  standard,

  /// Dashboard app bar with profile and notifications
  dashboard,

  /// Transaction app bar with close button and actions
  transaction,

  /// Analytics app bar with tab integration
  analytics,
}

/// Production-ready custom app bar implementing Contemporary Financial Minimalism
/// Provides consistent navigation experience across the fintech application
class CustomAppBar extends StatelessWidget implements PreferredSizeWidget {
  /// The variant of the app bar to display
  final CustomAppBarVariant variant;

  /// The title text to display
  final String? title;

  /// Whether to show the back button (auto-detected if null)
  final bool? showBackButton;

  /// Custom leading widget (overrides back button)
  final Widget? leading;

  /// List of action widgets
  final List<Widget>? actions;

  /// Callback for back button press
  final VoidCallback? onBackPressed;

  /// Whether the app bar should be transparent
  final bool transparent;

  /// Custom background color
  final Color? backgroundColor;

  /// Whether to show elevation shadow
  final bool showElevation;

  const CustomAppBar({
    super.key,
    this.variant = CustomAppBarVariant.standard,
    this.title,
    this.showBackButton,
    this.leading,
    this.actions,
    this.onBackPressed,
    this.transparent = false,
    this.backgroundColor,
    this.showElevation = false,
  });

  /// Factory constructor for dashboard variant
  factory CustomAppBar.dashboard({
    Key? key,
    String? title,
    VoidCallback? onProfileTap,
    VoidCallback? onNotificationTap,
    int notificationCount = 0,
  }) {
    return CustomAppBar(
      key: key,
      variant: CustomAppBarVariant.dashboard,
      title: title,
      showBackButton: false,
      actions: [
        _NotificationButton(
          count: notificationCount,
          onTap: onNotificationTap,
        ),
        _ProfileButton(onTap: onProfileTap),
        const SizedBox(width: 8),
      ],
    );
  }

  /// Factory constructor for transaction variant
  factory CustomAppBar.transaction({
    Key? key,
    String? title,
    VoidCallback? onClose,
    List<Widget>? actions,
  }) {
    return CustomAppBar(
      key: key,
      variant: CustomAppBarVariant.transaction,
      title: title,
      leading: _CloseButton(onPressed: onClose),
      actions: actions,
      showElevation: true,
    );
  }

  /// Factory constructor for analytics variant
  factory CustomAppBar.analytics({
    Key? key,
    String? title,
    VoidCallback? onBackPressed,
  }) {
    return CustomAppBar(
      key: key,
      variant: CustomAppBarVariant.analytics,
      title: title,
      onBackPressed: onBackPressed,
      showElevation: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    // Determine if we should show back button
    final shouldShowBack = showBackButton ??
        (leading == null && ModalRoute.of(context)?.canPop == true);

    return AppBar(
      title: title != null ? _buildTitle(context) : null,
      leading: leading ?? (shouldShowBack ? _buildBackButton(context) : null),
      actions: actions,
      backgroundColor: transparent
          ? Colors.transparent
          : backgroundColor ?? _getBackgroundColor(colorScheme),
      foregroundColor: _getForegroundColor(colorScheme),
      elevation: showElevation ? 2 : 0,
      shadowColor: theme.shadowColor,
      surfaceTintColor: Colors.transparent,
      systemOverlayStyle: _getSystemOverlayStyle(context),
      automaticallyImplyLeading: false,
      centerTitle: variant == CustomAppBarVariant.transaction,
      titleSpacing: leading != null ? 0 : 16,
    );
  }

  Widget _buildTitle(BuildContext context) {
    return Text(
      title!,
      style: GoogleFonts.inter(
        fontSize: _getTitleFontSize(),
        fontWeight: FontWeight.w600,
        letterSpacing: -0.2,
      ),
    );
  }

  Widget _buildBackButton(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.arrow_back_ios, size: 20),
      onPressed: onBackPressed ?? () => Navigator.of(context).pop(),
      tooltip: 'Back',
    );
  }

  double _getTitleFontSize() {
    switch (variant) {
      case CustomAppBarVariant.dashboard:
        return 20;
      case CustomAppBarVariant.transaction:
        return 18;
      case CustomAppBarVariant.analytics:
        return 18;
      case CustomAppBarVariant.standard:
      default:
        return 18;
    }
  }

  Color _getBackgroundColor(ColorScheme colorScheme) {
    if (transparent) return Colors.transparent;
    return backgroundColor ?? colorScheme.surface;
  }

  Color _getForegroundColor(ColorScheme colorScheme) {
    return colorScheme.onSurface;
  }

  SystemUiOverlayStyle _getSystemOverlayStyle(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    return brightness == Brightness.light
        ? SystemUiOverlayStyle.dark
        : SystemUiOverlayStyle.light;
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}

/// Custom notification button with badge
class _NotificationButton extends StatelessWidget {
  final int count;
  final VoidCallback? onTap;

  const _NotificationButton({
    this.count = 0,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Stack(
      children: [
        IconButton(
          icon: const Icon(Icons.notifications_outlined, size: 24),
          onPressed:
              onTap ?? () => Navigator.pushNamed(context, '/main-dashboard'),
          tooltip: 'Notifications',
        ),
        if (count > 0)
          Positioned(
            right: 8,
            top: 8,
            child: Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: colorScheme.error,
                borderRadius: BorderRadius.circular(10),
              ),
              constraints: const BoxConstraints(
                minWidth: 16,
                minHeight: 16,
              ),
              child: Text(
                count > 99 ? '99+' : count.toString(),
                style: GoogleFonts.inter(
                  color: colorScheme.onError,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
      ],
    );
  }
}

/// Custom profile button
class _ProfileButton extends StatelessWidget {
  final VoidCallback? onTap;

  const _ProfileButton({this.onTap});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: CircleAvatar(
        radius: 16,
        backgroundColor: Theme.of(context).colorScheme.primary.withAlpha(26),
        child: Icon(
          Icons.person_outline,
          size: 20,
          color: Theme.of(context).colorScheme.primary,
        ),
      ),
      onPressed: onTap ?? () => Navigator.pushNamed(context, '/main-dashboard'),
      tooltip: 'Profile',
    );
  }
}

/// Custom close button for modal screens
class _CloseButton extends StatelessWidget {
  final VoidCallback? onPressed;

  const _CloseButton({this.onPressed});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.close, size: 24),
      onPressed: onPressed ?? () => Navigator.of(context).pop(),
      tooltip: 'Close',
    );
  }
}
