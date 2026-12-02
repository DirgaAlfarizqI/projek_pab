import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';

/// 1. Mark Identitas TaniJagung (Bebas Ilustrasi Kartun — Hallmark Gate 80)
/// Menampilkan lencana monogram tipografi "TJ" atau aset ikon resmi `assets/icon.png`.
class CornBrandLogo extends StatelessWidget {
  final double size;
  final bool showText;
  final bool showSlogan;
  final bool lightText;

  const CornBrandLogo({
    super.key,
    this.size = 44,
    this.showText = false,
    this.showSlogan = false,
    this.lightText = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: const Color(0xFF0E442E),
            borderRadius: BorderRadius.circular((size * 0.24).clamp(8.0, 14.0)),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.14),
              width: 1,
            ),
          ),
          alignment: Alignment.center,
          child: RichText(
            text: TextSpan(
              style: TextStyle(
                fontFamily: AppTheme.headingFont,
                fontSize: size * 0.38,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.5,
              ),
              children: const [
                TextSpan(
                  text: 'T',
                  style: TextStyle(color: Colors.white),
                ),
                TextSpan(
                  text: 'J',
                  style: TextStyle(color: Color(0xFFF9C334)),
                ),
              ],
            ),
          ),
        ),
        if (showText) ...[
          const SizedBox(height: 8),
          RichText(
            text: TextSpan(
              style: TextStyle(
                fontFamily: AppTheme.headingFont,
                fontSize: size * 0.34,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
              ),
              children: [
                TextSpan(
                  text: 'Tani',
                  style: TextStyle(
                    color: lightText ? Colors.white : AppTheme.primaryDarkGreen,
                  ),
                ),
                const TextSpan(
                  text: 'Jagung',
                  style: TextStyle(color: AppTheme.cornYellow),
                ),
              ],
            ),
          ),
        ],
        if (showSlogan) ...[
          const SizedBox(height: 4),
          Text(
            'Kelola usaha tani, raih panen maksimal',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w400,
              color: lightText
                  ? Colors.white.withValues(alpha: 0.88)
                  : AppTheme.textSecondary,
            ),
          ),
        ],
      ],
    );
  }
}

/// 2. Placeholder Foto Lahan Bersih (Tanpa Ilustrasi Kartun Bukit/Matahari — Hallmark Gate 80)
class CornFieldIllustrationBanner extends StatelessWidget {
  final double height;
  final BorderRadius? borderRadius;
  final Widget? child;
  final bool showBigCornCob;

  const CornFieldIllustrationBanner({
    super.key,
    this.height = 140,
    this.borderRadius,
    this.child,
    this.showBigCornCob = false,
  });

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? BorderRadius.circular(AppRadius.lg);
    return ClipRRect(
      borderRadius: radius,
      child: Container(
        height: height,
        width: double.infinity,
        decoration: BoxDecoration(
          color: AppTheme.lightGreen,
          borderRadius: radius,
          border: Border.all(color: AppTheme.borderColor),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.landscape_outlined,
                    size: 24,
                    color: AppTheme.primaryDarkGreen,
                  ),
                  if (height >= 110) ...[
                    const SizedBox(height: 6),
                    const Text(
                      'Belum ada foto lahan',
                      style: TextStyle(
                        fontFamily: AppTheme.bodyFont,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            ?child,
          ],
        ),
      ),
    );
  }
}

/// 3. Foto Profil Pengguna Modern (Mendukung Foto Galeri/Kamera, Data URI Web, atau Inisial Nama Pengguna)
class FarmerAvatarIllustration extends StatelessWidget {
  final double size;
  final bool withTablet;
  final String? customImagePath;
  final String? userName;
  final bool showEditBadge;

  const FarmerAvatarIllustration({
    super.key,
    this.size = 64,
    this.withTablet = false,
    this.customImagePath,
    this.userName,
    this.showEditBadge = false,
  });

  bool _isDataUri(String? path) {
    if (path == null) return false;
    return path.trim().startsWith('data:image/');
  }

  Uint8List? _decodeDataUri(String path) {
    try {
      final commaIdx = path.indexOf(',');
      if (commaIdx == -1) return null;
      return UriData.parse(path).contentAsBytes();
    } catch (_) {
      return null;
    }
  }

  bool _hasValidFile(String? path) {
    if (path == null || path.trim().isEmpty) return false;
    if (_isDataUri(path)) return true;
    if (kIsWeb) return false;
    try {
      return File(path).existsSync();
    } catch (_) {
      return false;
    }
  }

  String _extractInitials(String? rawName) {
    final cleaned = (rawName ?? '').trim();
    if (cleaned.isEmpty) return '';
    final parts = cleaned
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '';
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }
    return '${parts.first.substring(0, 1)}${parts[1].substring(0, 1)}'
        .toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final hasCustomPhoto = _hasValidFile(customImagePath);
    final dataBytes =
        hasCustomPhoto && _isDataUri(customImagePath)
        ? _decodeDataUri(customImagePath!)
        : null;

    Widget innerContent;
    if (dataBytes != null) {
      innerContent = ClipOval(
        child: Image.memory(
          dataBytes,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _buildCleanUserPlaceholder(),
        ),
      );
    } else if (hasCustomPhoto && !kIsWeb) {
      innerContent = ClipOval(
        child: Image.file(
          File(customImagePath!),
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _buildCleanUserPlaceholder(),
        ),
      );
    } else {
      innerContent = _buildCleanUserPlaceholder();
    }

    final avatarCircle = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          colors: [AppTheme.primaryDarkGreen, AppTheme.leafGreen],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: Colors.white, width: 2.4),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryDarkGreen.withValues(alpha: 0.18),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: innerContent,
    );

    if (!showEditBadge) return avatarCircle;

    final badgeSize = (size * 0.34).clamp(22.0, 30.0);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        avatarCircle,
        Positioned(
          right: -2,
          bottom: -2,
          child: Container(
            width: badgeSize,
            height: badgeSize,
            decoration: BoxDecoration(
              color: AppTheme.cornYellow,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.16),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Icon(
              Icons.camera_alt_rounded,
              color: AppTheme.primaryDarkGreen,
              size: badgeSize * 0.54,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCleanUserPlaceholder() {
    final initials = _extractInitials(userName);
    if (initials.isNotEmpty) {
      return Center(
        child: Text(
          initials,
          style: TextStyle(
            fontFamily: AppTheme.headingFont,
            fontSize: size * 0.36,
            fontWeight: FontWeight.w800,
            color: Colors.white,
            letterSpacing: 0.5,
          ),
        ),
      );
    }
    return Center(
      child: Icon(
        Icons.person_rounded,
        color: Colors.white,
        size: size * 0.52,
      ),
    );
  }
}

/// 4. Segmented Tab Switcher (Surface Ladder: Tinted Well + Elevated Active Tab)
class PillSegmentedSwitch extends StatelessWidget {
  final String leftLabel;
  final String rightLabel;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  const PillSegmentedSwitch({
    super.key,
    required this.leftLabel,
    required this.rightLabel,
    required this.selectedIndex,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFEBE9E0),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () => onChanged(0),
              child: AnimatedContainer(
                duration: AppMotion.fast,
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: selectedIndex == 0
                      ? AppTheme.primaryDarkGreen
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Text(
                  leftLabel,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: selectedIndex == 0
                        ? Colors.white
                        : AppTheme.textSecondary,
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: GestureDetector(
              onTap: () => onChanged(1),
              child: AnimatedContainer(
                duration: AppMotion.fast,
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: selectedIndex == 1
                      ? AppTheme.primaryDarkGreen
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Text(
                  rightLabel,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: selectedIndex == 1
                        ? Colors.white
                        : AppTheme.textSecondary,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 5. Spacer Bersih Bawah Halaman (Menggantikan dekorasi daun agar mematuhi prinsip Simple But Modern & tanpa dekorasi pengganggu)
class BottomCornLeavesDecoration extends StatelessWidget {
  const BottomCornLeavesDecoration({super.key});

  @override
  Widget build(BuildContext context) {
    return const SizedBox(height: 8);
  }
}
