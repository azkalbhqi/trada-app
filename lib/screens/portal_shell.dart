import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import 'info_tab.dart';
import 'login_screen.dart';
import 'market_tab.dart';
import 'news_tab.dart';
import 'profile_tab.dart';
import 'signals_tab.dart';

class PortalShell extends StatefulWidget {
  final AuthUser initialUser;

  const PortalShell({super.key, required this.initialUser});

  @override
  State<PortalShell> createState() => _PortalShellState();
}

class _PortalShellState extends State<PortalShell> {
  // Index 2 = Info (middle and main landing screen)
  int _currentIndex = 2;
  late AuthUser _user;

  @override
  void initState() {
    super.initState();
    _user = widget.initialUser;
    ApiClient.instance.onUnauthorized = _handleSessionExpired;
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

  @override
  Widget build(BuildContext context) {
    final pages = [
      const MarketTab(),
      const SignalsTab(),
      InfoTab(user: _user, onNavigateTab: _navigateToTab),
      const NewsTab(),
      ProfileTab(
        user: _user,
        onUserUpdated: (updated) => setState(() => _user = updated),
      ),
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        titleSpacing: 16,
        title: Row(
          children: [
            Image.asset(
              'assets/images/trada-logo.png',
              height: 28,
              fit: BoxFit.contain,
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _tabTitle(_currentIndex),
                  style: AppTheme.subhead(AppColors.textPrimary),
                ),
                Text(
                  'TRADA USER PORTAL',
                  style: AppTheme.overline(AppColors.primaryHover)
                      .copyWith(fontSize: 9),
                ),
              ],
            ),
          ],
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: AppColors.success,
                    shape: BoxShape.circle,
                    boxShadow: AppShadows.profitGlow,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  _user.username,
                  style: AppTheme.caption(AppColors.textPrimary),
                ),
              ],
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: AppColors.border),
        ),
      ),
      body: IndexedStack(
        index: _currentIndex,
        children: pages,
      ),
      bottomNavigationBar: _TradaBottomNav(
        currentIndex: _currentIndex,
        onSelect: _navigateToTab,
      ),
    );
  }

  String _tabTitle(int index) {
    switch (index) {
      case 0:
        return 'Markets';
      case 1:
        return 'Signals';
      case 2:
        return 'Market Info';
      case 3:
        return 'Global News';
      case 4:
        return 'Profile';
      default:
        return 'TRADA';
    }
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
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(top: BorderSide(color: AppColors.border, width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Row(
            children: [
              _NavItem(
                icon: Icons.bar_chart_rounded,
                label: 'Market',
                active: currentIndex == 0,
                onTap: () => onSelect(0),
              ),
              _NavItem(
                icon: Icons.trending_up_rounded,
                label: 'Signals',
                active: currentIndex == 1,
                onTap: () => onSelect(1),
              ),
              // Middle & Main Tab: Info
              Expanded(
                child: GestureDetector(
                  onTap: () => onSelect(2),
                  behavior: HitTestBehavior.opaque,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: currentIndex == 2
                              ? AppColors.primary
                              : AppColors.surfaceElevated,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: currentIndex == 2
                                ? AppColors.primaryHover
                                : AppColors.borderStrong,
                          ),
                          boxShadow: currentIndex == 2
                              ? AppShadows.mediumGlow
                              : null,
                        ),
                        child: Icon(
                          Icons.menu_book_rounded,
                          size: 20,
                          color: currentIndex == 2
                              ? AppColors.textPrimary
                              : AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Info',
                        style: AppTheme.overline(
                          currentIndex == 2
                              ? AppColors.primaryHover
                              : AppColors.textMuted,
                        ).copyWith(fontSize: 10),
                      ),
                    ],
                  ),
                ),
              ),
              _NavItem(
                icon: Icons.newspaper_rounded,
                label: 'News',
                active: currentIndex == 3,
                onTap: () => onSelect(3),
              ),
              _NavItem(
                icon: Icons.person_rounded,
                label: 'Profile',
                active: currentIndex == 4,
                onTap: () => onSelect(4),
              ),
            ],
          ),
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
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(
            color: active
                ? AppColors.primary.withValues(alpha: 0.12)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 20, color: color),
              const SizedBox(height: 4),
              Text(
                label,
                style: AppTheme.overline(color).copyWith(fontSize: 10),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
