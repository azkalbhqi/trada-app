import 'package:flutter/material.dart';
import '../core/config/app_config.dart';
import '../core/theme/app_theme.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import '../services/auth_service.dart';
import '../widgets/trada_widgets.dart';
import 'login_screen.dart';

class ProfileTab extends StatefulWidget {
  final AuthUser user;
  final ValueChanged<AuthUser> onUserUpdated;

  const ProfileTab({
    super.key,
    required this.user,
    required this.onUserUpdated,
  });

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  bool _syncing = false;
  bool _loggingOut = false;
  String _apiUrl = '';

  @override
  void initState() {
    super.initState();
    _loadServerUrl();
  }

  Future<void> _loadServerUrl() async {
    final url = await AppConfig.getApiBaseUrl();
    if (mounted) setState(() => _apiUrl = url);
  }

  Future<void> _syncProfile() async {
    setState(() => _syncing = true);
    try {
      final fresh = await AuthService.instance.getMe();
      if (!mounted) return;
      widget.onUserUpdated(fresh);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profile & session refreshed.'),
          backgroundColor: AppColors.surfaceElevated,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppColors.borderStrong),
        ),
        title: Text('Sign Out', style: AppTheme.subhead()),
        content: const JustifiedBodyText(
          'Are you sure you want to sign out of your TRADA portal session? Your saved access and refresh tokens will be cleared from this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Cancel',
              style: AppTheme.caption(AppColors.textSecondary),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: AppColors.textPrimary,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    setState(() => _loggingOut = true);
    await AuthService.instance.logout();
    if (!mounted) return;

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    final initial = user.username.isNotEmpty
        ? user.username[0].toUpperCase()
        : 'T';
    final joined = user.createdAt != null
        ? '${user.createdAt!.toLocal().year}-${user.createdAt!.toLocal().month.toString().padLeft(2, '0')}-${user.createdAt!.toLocal().day.toString().padLeft(2, '0')}'
        : '--';

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        // Identity Card
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
            boxShadow: AppShadows.mediumGlow,
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.16),
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.primary, width: 1.5),
                      boxShadow: AppShadows.subtleGlow,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      initial,
                      style: AppTheme.headline(AppColors.primaryHover),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(user.username, style: AppTheme.headline()),
                        const SizedBox(height: 2),
                        Text(
                          user.email,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.bodySmall(AppColors.textSecondary),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(
                              color: AppColors.primary.withValues(alpha: 0.35),
                            ),
                          ),
                          child: Text(
                            'ROLE: ${user.role.toUpperCase()}',
                            style: AppTheme.overline(AppColors.primaryHover)
                                .copyWith(fontSize: 10),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const JustifiedBodyText(
                'Your TRADA User Portal account is authenticated via Supabase Auth with automatic refresh token rotation enabled so you stay signed in across app restarts.',
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Account Details Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'ACCOUNT & SESSION DETAILS',
                style: AppTheme.overline(AppColors.textMuted),
              ),
              const SizedBox(height: 12),
              _ProfileRow(label: 'User ID', value: '#${user.id}'),
              _ProfileRow(label: 'Username', value: user.username),
              _ProfileRow(label: 'Email', value: user.email),
              _ProfileRow(label: 'Access Level', value: user.role.toUpperCase()),
              _ProfileRow(label: 'Member Since', value: joined),
              const _ProfileRow(
                label: 'Auto-Login',
                value: 'Enabled (Refresh Token)',
                valueColor: AppColors.success,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Server & Actions Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'TERMINAL CONNECTION',
                style: AppTheme.overline(AppColors.textMuted),
              ),
              const SizedBox(height: 8),
              Text(
                _apiUrl.isEmpty ? AppConfig.platformDefaultUrl : _apiUrl,
                style: AppTheme.mono(size: 12, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _syncing ? null : _syncProfile,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primaryHover,
                        side: const BorderSide(color: AppColors.primary),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      icon: _syncing
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.primaryHover,
                              ),
                            )
                          : const Icon(Icons.sync_rounded, size: 16),
                      label: const Text('Sync Session'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        await showServerConfigDialog(context);
                        ApiClient.instance.clearCache();
                        await _loadServerUrl();
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.textPrimary,
                        side: const BorderSide(color: AppColors.borderStrong),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      icon: const Icon(Icons.dns_outlined, size: 16),
                      label: const Text('Server URL'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),

        // Logout Button
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            boxShadow: _loggingOut ? null : AppShadows.lossGlow,
          ),
          child: ElevatedButton.icon(
            onPressed: _loggingOut ? null : _logout,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: AppColors.textPrimary,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            icon: _loggingOut
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.textPrimary,
                    ),
                  )
                : const Icon(Icons.logout_rounded, size: 18),
            label: Text(
              _loggingOut ? 'SIGNING OUT...' : 'SIGN OUT',
              style: AppTheme.overline(AppColors.textPrimary)
                  .copyWith(fontSize: 12),
            ),
          ),
        ),
      ],
    );
  }
}

class _ProfileRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _ProfileRow({
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: AppTheme.bodySmall(AppColors.textSecondary)),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.mono(
                size: 12,
                weight: FontWeight.w700,
                color: valueColor ?? AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
