import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/config/app_config.dart';
import '../core/theme/app_theme.dart';
import '../models/models.dart';

class JustifiedBodyText extends StatelessWidget {
  final String text;
  final TextStyle? style;
  final int? maxLines;
  final TextOverflow? overflow;

  const JustifiedBodyText(
    this.text, {
    super.key,
    this.style,
    this.maxLines,
    this.overflow,
  });

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      textAlign: TextAlign.justify,
      maxLines: maxLines,
      overflow: overflow,
      style: style ?? AppTheme.body(),
    );
  }
}

class StatusBadge extends StatelessWidget {
  final String status;

  const StatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final lower = status.toLowerCase();
    final Color color;
    switch (lower) {
      case 'profit':
        color = AppColors.success;
        break;
      case 'loss':
      case 'cancelled':
        color = AppColors.error;
        break;
      case 'running':
        color = AppColors.warning;
        break;
      default:
        color = AppColors.primaryHover;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        status.toUpperCase(),
        style: AppTheme.overline(color).copyWith(fontSize: 10),
      ),
    );
  }
}

class SignalCard extends StatelessWidget {
  final TradingSignal signal;

  const SignalCard({super.key, required this.signal});

  @override
  Widget build(BuildContext context) {
    final isLong = signal.isLong;
    final dirColor = isLong ? AppColors.success : AppColors.error;
    final rr = signal.riskRewardLabel;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        signal.symbol,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.subhead(AppColors.textPrimary),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: dirColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(
                          color: dirColor.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isLong
                                ? Icons.trending_up_rounded
                                : Icons.trending_down_rounded,
                            size: 12,
                            color: dirColor,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            signal.type.toUpperCase(),
                            style: AppTheme.overline(dirColor)
                                .copyWith(fontSize: 10),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (rr != null) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceElevated,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    '1:$rr',
                    style: AppTheme.mono(
                      size: 11,
                      weight: FontWeight.w700,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
              ],
              StatusBadge(status: signal.status),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _PriceStat(
                    label: 'ENTRY',
                    value: formatRawNumber(signal.entryPrice),
                    color: AppColors.textPrimary,
                  ),
                ),
                Expanded(
                  child: _PriceStat(
                    label: 'TAKE PROFIT',
                    value: formatRawNumber(signal.tpPrice),
                    color: AppColors.success,
                  ),
                ),
                Expanded(
                  child: _PriceStat(
                    label: 'STOP LOSS',
                    value: formatRawNumber(signal.slPrice),
                    color: AppColors.error,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Analyst: ${signal.sender}',
                style: AppTheme.caption(AppColors.textSecondary),
              ),
              Text(
                formatRelativeDate(signal.createdAt),
                style: AppTheme.mono(
                  size: 11,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PriceStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _PriceStat({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTheme.overline(AppColors.textMuted).copyWith(fontSize: 9),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          overflow: TextOverflow.ellipsis,
          style: AppTheme.mono(
            size: 13,
            weight: FontWeight.w700,
            color: color,
          ),
        ),
      ],
    );
  }
}

class FearGreedGaugeWidget extends StatelessWidget {
  final FearAndGreedData? data;

  const FearGreedGaugeWidget({super.key, this.data});

  @override
  Widget build(BuildContext context) {
    final val = data?.value;
    final clamped = (val ?? 50).clamp(0, 100);
    final Color statusColor;
    if (val == null) {
      statusColor = AppColors.textMuted;
    } else if (clamped >= 60) {
      statusColor = AppColors.success;
    } else if (clamped <= 40) {
      statusColor = AppColors.error;
    } else {
      statusColor = AppColors.warning;
    }

    return Column(
      children: [
        SizedBox(
          height: 110,
          width: 210,
          child: CustomPaint(
            painter: _FearGreedPainter(
              value: val != null ? clamped / 100.0 : 0.5,
              indicatorColor: statusColor,
            ),
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  val?.toString() ?? '--',
                  style: AppTheme.mono(
                    size: 32,
                    weight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: statusColor.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: statusColor.withValues(alpha: 0.35)),
          ),
          child: Text(
            data?.valueClassification ?? 'Market Sentiment',
            style: AppTheme.caption(statusColor).copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _FearGreedPainter extends CustomPainter {
  final double value;
  final Color indicatorColor;

  _FearGreedPainter({required this.value, required this.indicatorColor});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height - 8);
    final radius = math.min(size.width / 2 - 12, size.height - 16);
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..color = AppColors.surfaceElevated
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(rect, math.pi, math.pi, false, trackPaint);

    final gradientPaint = Paint()
      ..shader = const SweepGradient(
        startAngle: math.pi,
        endAngle: math.pi * 2,
        colors: [
          AppColors.error,
          AppColors.warning,
          AppColors.secondary,
          AppColors.success,
        ],
      ).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      rect,
      math.pi,
      math.pi * value.clamp(0.02, 1.0),
      false,
      gradientPaint,
    );

    final angle = math.pi + math.pi * value.clamp(0.0, 1.0);
    final knobPos = Offset(
      center.dx + radius * math.cos(angle),
      center.dy + radius * math.sin(angle),
    );
    canvas.drawCircle(
      knobPos,
      7,
      Paint()..color = AppColors.textPrimary,
    );
    canvas.drawCircle(
      knobPos,
      4,
      Paint()..color = indicatorColor,
    );
  }

  @override
  bool shouldRepaint(covariant _FearGreedPainter oldDelegate) =>
      oldDelegate.value != value || oldDelegate.indicatorColor != indicatorColor;
}

class TradaSkeletonBox extends StatelessWidget {
  final double height;
  final double? width;
  final double radius;

  const TradaSkeletonBox({
    super.key,
    this.height = 120,
    this.width,
    this.radius = 12,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      width: width,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: AppColors.border),
      ),
    );
  }
}

Future<void> showServerConfigDialog(BuildContext context) async {
  final currentUrl = await AppConfig.getApiBaseUrl();
  if (!context.mounted) return;
  final controller = TextEditingController(text: currentUrl);

  await showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.borderStrong),
      ),
      title: Text('Backend Server URL', style: AppTheme.subhead()),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          JustifiedBodyText(
            'Configure the TradaBackend API endpoint used by this mobile portal. Use 10.0.2.2:5000 for Android Emulator or your LAN/Vercel URL for physical devices.',
            style: AppTheme.bodySmall(AppColors.textSecondary),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: controller,
            style: AppTheme.mono(size: 12),
            decoration: const InputDecoration(
              hintText: 'http://10.0.2.2:5000',
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () async {
            await AppConfig.setApiBaseUrl('');
            if (ctx.mounted) Navigator.pop(ctx);
          },
          child: Text(
            'Reset Default',
            style: AppTheme.caption(AppColors.textSecondary),
          ),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: AppColors.textPrimary,
          ),
          onPressed: () async {
            await AppConfig.setApiBaseUrl(controller.text);
            if (ctx.mounted) Navigator.pop(ctx);
          },
          child: const Text('Save'),
        ),
      ],
    ),
  );
}

String formatRawNumber(double? val) {
  if (val == null) return '-';
  if (val == val.roundToDouble()) {
    return val.toStringAsFixed(0);
  }
  return val.toString();
}

String formatPrice(double? val, {String prefix = '\$', int maxDecimals = 6}) {
  if (val == null) return '--';
  final abs = val.abs();
  final decimals = abs >= 1000
      ? 2
      : abs >= 1
          ? 2
          : maxDecimals;
  final fixed = val.toStringAsFixed(decimals);
  final parts = fixed.split('.');
  final intPart = parts[0].replaceAllMapped(
    RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
    (m) => '${m[1]},',
  );
  if (parts.length == 1) return '$prefix$intPart';
  final dec = parts[1].replaceFirst(RegExp(r'0+$'), '');
  if (dec.isEmpty) return '$prefix$intPart';
  return '$prefix$intPart.$dec';
}

String formatCompactMoney(double? val) {
  if (val == null) return '--';
  final abs = val.abs();
  if (abs >= 1e12) return '\$${(val / 1e12).toStringAsFixed(2)}T';
  if (abs >= 1e9) return '\$${(val / 1e9).toStringAsFixed(2)}B';
  if (abs >= 1e6) return '\$${(val / 1e6).toStringAsFixed(2)}M';
  if (abs >= 1e3) return '\$${(val / 1e3).toStringAsFixed(2)}K';
  return '\$${val.toStringAsFixed(2)}';
}

String formatRelativeDate(DateTime? dt) {
  if (dt == null) return '';
  final local = dt.toLocal();
  final diff = DateTime.now().difference(local);
  if (diff.inMinutes < 1) return 'Just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  if (diff.inDays < 7) return '${diff.inDays}d ago';
  final m = local.month.toString().padLeft(2, '0');
  final d = local.day.toString().padLeft(2, '0');
  return '${local.year}-$m-$d';
}
