import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme/app_theme.dart';

/// =====================================================================
/// UI KIT TANIJAGUNG — Komponen dasar Design System & Mikro-Interaksi
/// Semua animasi bebas Timer (berbasis AnimationController + Interval)
/// dan otomatis dimatikan saat "Kurangi animasi" aktif di sistem.
/// =====================================================================

/// Kartu permukaan Hallmark: 1px hairline border atau shadow, tidak keduanya (Gate F24).
class SoftCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? color;
  final Gradient? gradient;
  final List<BoxShadow>? shadows;
  final VoidCallback? onTap;

  const SoftCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.md),
    this.radius = AppRadius.lg,
    this.color,
    this.gradient,
    this.shadows,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final borderRadius = BorderRadius.circular(radius);
    final useCustomShadow = shadows != null;

    Widget content = Container(
      decoration: BoxDecoration(
        color: gradient == null ? (color ?? colors.surface) : null,
        gradient: gradient,
        borderRadius: borderRadius,
        boxShadow: useCustomShadow ? shadows : null,
        border: (gradient == null && !useCustomShadow)
            ? Border.all(color: colors.border, width: 1)
            : null,
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: borderRadius,
        clipBehavior: Clip.antiAlias,
        child: onTap == null
            ? Padding(padding: padding, child: child)
            : InkWell(
                onTap: () {
                  HapticFeedback.lightImpact();
                  onTap!();
                },
                borderRadius: borderRadius,
                child: Padding(padding: padding, child: child),
              ),
      ),
    );

    if (onTap != null) {
      content = PressableScale(onTap: null, child: content);
    }
    return content;
  }
}

/// Efek tekan: skala 0.97 + haptic ringan. Membungkus widget apa pun.
/// Jika [onTap] diisi, widget ini juga menangani ketukan.
class PressableScale extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double pressedScale;
  final bool haptic;

  const PressableScale({
    super.key,
    required this.child,
    this.onTap,
    this.pressedScale = 0.97,
    this.haptic = true,
  });

  @override
  State<PressableScale> createState() => _PressableScaleState();
}

class _PressableScaleState extends State<PressableScale> {
  bool _pressed = false;

  void _set(bool v) {
    if (_pressed != v && mounted) setState(() => _pressed = v);
  }

  @override
  Widget build(BuildContext context) {
    final reduce = AppMotion.reduceMotion(context);
    return Listener(
      onPointerDown: (_) {
        _set(true);
        if (widget.haptic) HapticFeedback.selectionClick();
      },
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: widget.onTap == null
            ? null
            : () {
                if (widget.haptic) HapticFeedback.lightImpact();
                widget.onTap!();
              },
        child: AnimatedScale(
          scale: (_pressed && !reduce) ? widget.pressedScale : 1.0,
          duration: AppMotion.fast,
          curve: AppMotion.standard,
          child: widget.child,
        ),
      ),
    );
  }
}

/// Animasi masuk bertahap (fade + slide-up). Jeda = index × 60 ms.
/// Tidak memakai Timer: jeda diwujudkan lewat Interval dalam satu controller.
class StaggeredEntrance extends StatefulWidget {
  final Widget child;
  final int index;
  final Duration itemDuration;
  final Duration step;
  final double offsetY;

  const StaggeredEntrance({
    super.key,
    required this.child,
    this.index = 0,
    this.itemDuration = const Duration(milliseconds: 360),
    this.step = AppMotion.staggerStep,
    this.offsetY = 20,
  });

  @override
  State<StaggeredEntrance> createState() => _StaggeredEntranceState();
}

class _StaggeredEntranceState extends State<StaggeredEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _t;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    final delayMs = widget.step.inMilliseconds * widget.index.clamp(0, 12);
    final totalMs = delayMs + widget.itemDuration.inMilliseconds;
    _ctrl = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: totalMs),
    );
    _t = CurvedAnimation(
      parent: _ctrl,
      curve: Interval(delayMs / totalMs, 1.0, curve: AppMotion.standard),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (AppMotion.reduceMotion(context)) {
      _ctrl.value = 1.0;
    } else {
      _ctrl.forward();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _t,
      child: widget.child,
      builder: (context, child) => Opacity(
        opacity: _t.value,
        child: Transform.translate(
          offset: Offset(0, (1 - _t.value) * widget.offsetY),
          child: child,
        ),
      ),
    );
  }
}

/// Angka yang menghitung naik (count-up) dari 0 (atau nilai sebelumnya) ke nilai akhir.
class AnimatedCountUp extends StatefulWidget {
  final double value;
  final String Function(double) formatter;
  final TextStyle? style;
  final Duration duration;

  const AnimatedCountUp({
    super.key,
    required this.value,
    required this.formatter,
    this.style,
    this.duration = const Duration(milliseconds: 520),
  });

  @override
  State<AnimatedCountUp> createState() => _AnimatedCountUpState();
}

class _AnimatedCountUpState extends State<AnimatedCountUp> {
  double _from = 0;

  @override
  void didUpdateWidget(covariant AnimatedCountUp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) _from = oldWidget.value;
  }

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      key: ValueKey(widget.value),
      tween: Tween(begin: _from, end: widget.value),
      duration: AppMotion.of(context, widget.duration),
      curve: AppMotion.decelerate,
      builder: (context, v, _) => Text(
        widget.formatter(v),
        style: widget.style,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

/// Badge status bersih tanpa animasi denyut berlebihan (Hallmark Craft § 5).
class PulseBadge extends StatelessWidget {
  final String label;
  final Color background;
  final Color foreground;
  final IconData? icon;

  const PulseBadge({
    super.key,
    required this.label,
    required this.background,
    required this.foreground,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: foreground),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontFamily: AppTheme.bodyFont,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: foreground,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

/// Ikon lonceng bersih tanpa goyangan dekoratif berulang (Hallmark Craft § 5).
class AnimatedBellIcon extends StatelessWidget {
  final bool animate;
  final Color? color;
  final double size;

  const AnimatedBellIcon({
    super.key,
    this.animate = false,
    this.color,
    this.size = 21,
  });

  @override
  Widget build(BuildContext context) {
    return Icon(
      animate
          ? Icons.notifications_active_outlined
          : Icons.notifications_none_rounded,
      color: color ?? context.appColors.textPrimary,
      size: size,
    );
  }
}

/// Pull-to-refresh bersih tanpa pill melayang berlebihan.
class SproutRefreshWrapper extends StatelessWidget {
  final Future<void> Function() onRefresh;
  final Widget child;

  const SproutRefreshWrapper({
    super.key,
    required this.onRefresh,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: AppTheme.darkGreen,
      backgroundColor: AppTheme.surfaceWhite,
      strokeWidth: 2.2,
      onRefresh: onRefresh,
      child: child,
    );
  }
}

/// Skeleton Shimmer halus untuk state memuat daftar (bukan spinner).
class SkeletonShimmer extends StatefulWidget {
  final double height;
  final double? width;
  final double radius;

  const SkeletonShimmer({
    super.key,
    this.height = 72,
    this.width,
    this.radius = AppRadius.lg,
  });

  @override
  State<SkeletonShimmer> createState() => _SkeletonShimmerState();
}

class _SkeletonShimmerState extends State<SkeletonShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (!AppMotion.reduceMotion(context)) {
      _ctrl.repeat(count: 3);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) {
        final t = _ctrl.value;
        return Container(
          height: widget.height,
          width: widget.width ?? double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.radius),
            gradient: LinearGradient(
              begin: Alignment(-1.0 + 2.0 * t, -0.2),
              end: Alignment(1.0 + 2.0 * t, 0.2),
              colors: [
                colors.border.withValues(alpha: 0.45),
                colors.surface,
                colors.border.withValues(alpha: 0.45),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Pembungkus Swipe-to-Delete dengan latar merah lembut & ikon sampah animatif.
class SwipeToDeleteWrapper extends StatelessWidget {
  final Key dismissKey;
  final Widget child;
  final Future<void> Function() onDelete;
  final String? confirmTitle;
  final String? confirmMessage;

  const SwipeToDeleteWrapper({
    super.key,
    required this.dismissKey,
    required this.child,
    required this.onDelete,
    this.confirmTitle,
    this.confirmMessage,
  });

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: dismissKey,
      direction: DismissDirection.endToStart,
      movementDuration: AppMotion.of(context, AppMotion.medium),
      confirmDismiss: (_) async {
        HapticFeedback.mediumImpact();
        if (confirmTitle == null) return true;
        final ok = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(confirmTitle!),
            content: Text(
              confirmMessage ?? 'Data yang dihapus tidak dapat dikembalikan.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Batal'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.dangerRed,
                ),
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Hapus'),
              ),
            ],
          ),
        );
        return ok == true;
      },
      onDismissed: (_) => onDelete(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 22),
        decoration: BoxDecoration(
          color: AppTheme.dangerLight,
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Hapus',
              style: TextStyle(
                fontFamily: AppTheme.headingFont,
                fontWeight: FontWeight.w800,
                color: AppTheme.dangerRed,
              ),
            ),
            SizedBox(width: 8),
            Icon(Icons.delete_outline_rounded, color: AppTheme.dangerRed),
          ],
        ),
      ),
      child: child,
    );
  }
}

/// Helper untuk menampilkan snackbar bergaya toast yang meluncur halus dengan ikon centang.
void showSuccessToast(BuildContext context, String message) {
  if (!context.mounted) return;
  HapticFeedback.lightImpact();
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      duration: const Duration(milliseconds: 2200),
      content: Row(
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: const BoxDecoration(
              color: AppTheme.cornYellow,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check_rounded,
              size: 16,
              color: AppTheme.darkGreen,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontFamily: AppTheme.bodyFont,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Empty state bersih & fungsional sesuai Hallmark Gate 80 & Craft § 6
/// (Tanpa ilustrasi lukisan gundukan tanah/jagung bergoyang).
class CornEmptyState extends StatelessWidget {
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final IconData? actionIcon;
  final double illustrationSize;

  const CornEmptyState({
    super.key,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.actionIcon,
    this.illustrationSize = 48,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: colors.accentTint,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: colors.border),
            ),
            child: Icon(
              actionIcon ?? Icons.inbox_outlined,
              size: 20,
              color: AppTheme.darkGreen,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: AppTheme.headingFont,
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: colors.textPrimary,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: AppSpacing.xxs),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13.5,
                height: 1.5,
                color: colors.textSecondary,
              ),
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: AppSpacing.md),
            ElevatedButton.icon(
              onPressed: onAction,
              icon: Icon(actionIcon ?? Icons.add_rounded, size: 18),
              label: Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}

/// Placeholder kompatibilitas untuk CornFieldIllustration (Gate 80: tidak menggambar ilustrasi).
class CornFieldIllustration extends StatelessWidget {
  final double size;
  const CornFieldIllustration({super.key, this.size = 48});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppTheme.lightGreen,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: const Icon(
        Icons.landscape_outlined,
        color: AppTheme.darkGreen,
        size: 22,
      ),
    );
  }
}

/// Pembatas lebar konten agar layout tidak terlalu melebar di tablet.
class ResponsiveCenter extends StatelessWidget {
  final Widget child;
  final double maxWidth;

  const ResponsiveCenter({
    super.key,
    required this.child,
    this.maxWidth = AppSpacing.maxContentWidth,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}

/// Grid adaptif: 1 kolom di ponsel, 2 kolom di layar lebar (≥ 600 px).
class AdaptiveTwoColumn extends StatelessWidget {
  final List<Widget> children;
  final double spacing;

  const AdaptiveTwoColumn({
    super.key,
    required this.children,
    this.spacing = AppSpacing.md,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        if (c.maxWidth < AppSpacing.twoColumnBreakpoint) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (int i = 0; i < children.length; i++) ...[
                if (i > 0) SizedBox(height: spacing),
                children[i],
              ],
            ],
          );
        }
        final itemWidth = (c.maxWidth - spacing) / 2;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final child in children)
              SizedBox(width: itemWidth, child: child),
          ],
        );
      },
    );
  }
}

/// Judul bagian dengan aksi opsional di kanan.
class SectionHeader extends StatelessWidget {
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  const SectionHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: AppTextStyles.sectionTitle.copyWith(
              color: context.appColors.textPrimary,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (actionLabel != null && onAction != null)
          TextButton(onPressed: onAction, child: Text(actionLabel!)),
      ],
    );
  }
}
