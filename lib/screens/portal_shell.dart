import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import '../services/notification_service.dart';
import 'dashboard_tab.dart';
import 'info_tab.dart';
import 'login_screen.dart';
import 'market_tab.dart';
import 'news_tab.dart';
import 'notifications_page.dart';
import 'profile_tab.dart';
import 'signals_tab.dart';

class PortalShell extends StatefulWidget {
  final AuthUser initialUser;

  const PortalShell({super.key, required this.initialUser});

  @override
  State<PortalShell> createState() => _PortalShellState();
}

class _PortalShellState extends State<PortalShell> {
  // 0 = Dashboard (left), 1 = Market, 2 = Info (middle), 3 = Signals, 4 = News
  int _currentIndex = 0;
  late AuthUser _user;

  @override
  void initState() {
    super.initState();
    _user = widget.initialUser;
    ApiClient.instance.onUnauthorized = _handleSessionExpired;
    NotificationService.instance.onNavigateTab = _navigateToTab;
    final pendingTab = NotificationService.instance.consumePendingTab();
    if (pendingTab != null) {
      _currentIndex = pendingTab;
    }
  }

  @override
  void dispose() {
    if (NotificationService.instance.onNavigateTab == _navigateToTab) {
      NotificationService.instance.onNavigateTab = null;
    }
    super.dispose();
  }

  void _handleSessionExpired() {
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  void _navigateToTab(int index) {
    setState(() => _currentIndex = index);
  }

  void _openNotifications() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => NotificationsPage(onNavigateTab: _navigateToTab),
      ),
    );
  }

  void _openProfile() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            backgroundColor: AppColors.background,
            surfaceTintColor: Colors.transparent,
            title: Text('Profile', style: AppTheme.subhead()),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(1),
              child: Container(height: 1, color: AppColors.border),
            ),
          ),
          body: SafeArea(
            top: false,
            child: ProfileTab(
              user: _user,
              onUserUpdated: (updated) => setState(() => _user = updated),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      DashboardTab(user: _user, onNavigateTab: _navigateToTab),
      const MarketTab(),
      InfoTab(user: _user, onNavigateTab: _navigateToTab),
      const SignalsTab(),
      const NewsTab(),
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      extendBody: true,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        centerTitle: true,
        leadingWidth: 56,
        leading: Padding(
          padding: const EdgeInsets.only(left: 12),
          child: Center(
            child: InkWell(
              onTap: _openProfile,
              borderRadius: BorderRadius.circular(999),
              child: Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.border),
                ),
                child: const Icon(
                  Icons.person_outline_rounded,
                  size: 20,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ),
        ),
        title: Image.asset(
          'assets/images/trada-logo.png',
          height: 28,
          fit: BoxFit.contain,
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: InkWell(
                onTap: _openNotifications,
                borderRadius: BorderRadius.circular(999),
                child: Container(
                  width: 36,
                  height: 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Icon(
                    Icons.notifications_none_rounded,
                    size: 20,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: AppColors.border),
        ),
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: Padding(
          padding: EdgeInsets.only(
            bottom: 84 + MediaQuery.paddingOf(context).bottom,
          ),
          child: IndexedStack(
            index: _currentIndex,
            children: pages,
          ),
        ),
      ),
      bottomNavigationBar: _TradaBottomNav(
        currentIndex: _currentIndex,
        onSelect: _navigateToTab,
      ),
    );
  }
}

class _TradaBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onSelect;

  const _TradaBottomNav({
    required this.currentIndex,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.topCenter,
          children: [
            Container(
              height: 64,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppColors.borderStrong),
                boxShadow: AppShadows.subtleGlow,
              ),
              child: Row(
                children: [
                  _NavItem(
                    icon: Icons.dashboard_rounded,
                    label: 'Dashboard',
                    active: currentIndex == 0,
                    onTap: () => onSelect(0),
                  ),
                  _NavItem(
                    icon: Icons.bar_chart_rounded,
                    label: 'Market',
                    active: currentIndex == 1,
                    onTap: () => onSelect(1),
                  ),
                  const SizedBox(width: 68),
                  _NavItem(
                    icon: Icons.trending_up_rounded,
                    label: 'Signals',
                    active: currentIndex == 3,
                    onTap: () => onSelect(3),
                  ),
                  _NavItem(
                    icon: Icons.newspaper_rounded,
                    label: 'News',
                    active: currentIndex == 4,
                    onTap: () => onSelect(4),
                  ),
                ],
              ),
            ),
            // Raised Center Circular Button (Information)
            Positioned(
              top: -18,
              child: GestureDetector(
                onTap: () => onSelect(2),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: currentIndex == 2
                        ? AppColors.primary
                        : AppColors.surfaceElevated,
                    border: Border.all(
                      color: currentIndex == 2
                          ? AppColors.primaryHover
                          : AppColors.borderStrong,
                      width: 2,
                    ),
                    boxShadow: currentIndex == 2
                        ? AppShadows.largeGlow
                        : AppShadows.subtleGlow,
                  ),
                  child: Icon(
                    Icons.menu_book_rounded,
                    size: 24,
                    color: currentIndex == 2
                        ? AppColors.textPrimary
                        : AppColors.textSecondary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = active ? AppColors.primaryHover : AppColors.textMuted;
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.overline(color).copyWith(fontSize: 10),
            ),
          ],
        ),
      ),
    );
  }
}
