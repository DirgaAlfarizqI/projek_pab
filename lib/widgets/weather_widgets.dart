import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/constants/app_constants.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/weather_farming_advice.dart';
import '../models/weather_models.dart';
import 'ui_kit.dart';

/// Ikon cuaca BMKG dengan disk cache (`CachedNetworkImage`) untuk URL raster
/// dan fallback otomatis ke ikon lokal Material Icons berdasarkan kode `weather`/`weather_desc`.
/// Aman saat offline maupun bila BMKG mengembalikan URL SVG.
class BmkgWeatherIcon extends StatelessWidget {
  final String? imageUrl;
  final int? weatherCode;
  final String? weatherDesc;
  final double size;

  const BmkgWeatherIcon({
    super.key,
    this.imageUrl,
    this.weatherCode,
    this.weatherDesc,
    this.size = 36,
  });

  bool get _canUseRasterNetworkImage {
    final url = imageUrl?.trim();
    if (url == null || url.isEmpty) return false;
    final lower = url.toLowerCase();
    if (!lower.startsWith('http://') && !lower.startsWith('https://')) {
      return false;
    }
    // CachedNetworkImage menggunakan codec raster; URL .svg langsung pakai fallback lokal
    if (lower.endsWith('.svg') || lower.contains('.svg?')) {
      return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final visual = getBmkgWeatherVisual(weatherCode, weatherDesc);
    final fallback = Icon(visual.icon, size: size, color: visual.color);

    if (!_canUseRasterNetworkImage) {
      return SizedBox(
        width: size,
        height: size,
        child: Center(child: fallback),
      );
    }

    return SizedBox(
      width: size,
      height: size,
      child: CachedNetworkImage(
        imageUrl: imageUrl!.trim(),
        width: size,
        height: size,
        fit: BoxFit.contain,
        placeholder: (_, _) => Center(child: fallback),
        errorWidget: (_, _, _) => Center(child: fallback),
      ),
    );
  }
}

/// Skeleton loading untuk kartu cuaca (hanya tampil bila belum ada cache sama sekali).
class WeatherLoadingSkeleton extends StatelessWidget {
  const WeatherLoadingSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      radius: AppRadius.xl,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              SkeletonShimmer(height: 16, width: 130, radius: AppRadius.xs),
              SkeletonShimmer(height: 14, width: 88, radius: AppRadius.xs),
            ],
          ),
          SizedBox(height: 14),
          Row(
            children: [
              SkeletonShimmer(height: 48, width: 48, radius: AppRadius.md),
              SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonShimmer(
                      height: 24,
                      width: 100,
                      radius: AppRadius.xs,
                    ),
                    SizedBox(height: 6),
                    SkeletonShimmer(
                      height: 14,
                      width: 150,
                      radius: AppRadius.xs,
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 12),
          SkeletonShimmer(height: 44, radius: AppRadius.md),
        ],
      ),
    );
  }
}

/// Kartu ramah saat pertama kali install dalam keadaan offline (belum pernah ada cache).
class WeatherEmptyOfflineCard extends StatelessWidget {
  final bool isRefreshing;
  final VoidCallback onRetry;

  const WeatherEmptyOfflineCard({
    super.key,
    required this.isRefreshing,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return SoftCard(
      radius: AppRadius.xl,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: colors.accentTint,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: const Icon(
                  Icons.cloud_off_outlined,
                  size: 20,
                  color: AppTheme.darkGreen,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Prakiraan Cuaca Belum Tersedia',
                      style: TextStyle(
                        fontFamily: AppTheme.headingFont,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Sambungkan internet sekali untuk memuat prakiraan cuaca',
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.4,
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  AppConstants.bmkgAttributionText,
                  style: TextStyle(fontSize: 11.5, color: colors.textSecondary),
                ),
              ),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 38),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                ),
                onPressed: isRefreshing ? null : onRetry,
                icon: isRefreshing
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh_rounded, size: 16),
                label: const Text('Coba lagi'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Kartu peringatan saat cache sudah terlalu lama (semua slot prakiraan telah lewat).
/// Tidak menampilkan data lama seolah-olah masih berlaku.
class WeatherExpiredCacheCard extends StatelessWidget {
  final DateTime fetchedAt;
  final bool isRefreshing;
  final VoidCallback onRetry;

  const WeatherExpiredCacheCard({
    super.key,
    required this.fetchedAt,
    required this.isRefreshing,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final lastUpdatedText = DateFormat(
      'd MMM yyyy, HH:mm',
      'id_ID',
    ).format(fetchedAt);

    return SoftCard(
      radius: AppRadius.xl,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: colors.warningTint,
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.history_toggle_off_rounded,
                  size: 18,
                  color: colors.warning,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Data sudah lama, sambungkan internet untuk memperbarui',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: colors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Terakhir diperbarui $lastUpdatedText WIB',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  AppConstants.bmkgAttributionText,
                  style: TextStyle(fontSize: 11.5, color: colors.textSecondary),
                ),
              ),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 38),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                ),
                onPressed: isRefreshing ? null : onRetry,
                icon: isRefreshing
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh_rounded, size: 16),
                label: const Text('Coba lagi'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Kartu utama "Cuaca Hari Ini" di bagian atas halaman Aktivitas.
class TodayWeatherCard extends StatelessWidget {
  final BmkgWeatherBundle bundle;
  final BmkgWeatherSlot currentSlot;
  final bool isOfflineMode;
  final bool isRefreshing;
  final VoidCallback onRefreshTap;

  const TodayWeatherCard({
    super.key,
    required this.bundle,
    required this.currentSlot,
    required this.isOfflineMode,
    required this.isRefreshing,
    required this.onRefreshTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final updatedTime = DateFormat('HH:mm', 'id_ID').format(bundle.fetchedAt);
    final updatedDateTime = DateFormat(
      'd MMM, HH:mm',
      'id_ID',
    ).format(bundle.fetchedAt);

    final tempText = currentSlot.temperature != null
        ? '${currentSlot.temperature!.round()}°C'
        : '--°C';
    final descText = (currentSlot.weatherDesc?.isNotEmpty == true)
        ? currentSlot.weatherDesc!
        : 'Kondisi cuaca';
    final humidityText = currentSlot.humidity != null
        ? '${currentSlot.humidity!.round()}%'
        : '-';
    final windText = currentSlot.windSpeed != null
        ? '${currentSlot.windSpeed!.toStringAsFixed(1)} km/j${currentSlot.windDirection?.isNotEmpty == true ? ' (${currentSlot.windDirection})' : ''}'
        : '-';

    final advice = getCornFarmingWeatherAdvice(
      weatherCode: currentSlot.weatherCode,
      weatherDesc: currentSlot.weatherDesc,
      windSpeedKmh: currentSlot.windSpeed,
      temperatureC: currentSlot.temperature,
      humidityPct: currentSlot.humidity,
    );

    return SoftCard(
      radius: AppRadius.xl,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Cuaca Hari Ini + Lokasi + Status Online/Offline + Indikator Refresh Kecil
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Cuaca Hari Ini',
                      style: TextStyle(
                        fontFamily: AppTheme.headingFont,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      bundle.location.displayShortName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: colors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isRefreshing) ...[
                    const SizedBox(
                      width: 13,
                      height: 13,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    const SizedBox(width: 6),
                  ],
                  InkWell(
                    borderRadius: BorderRadius.circular(AppRadius.xs),
                    onTap: isRefreshing ? null : onRefreshTap,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: isOfflineMode
                            ? colors.warningTint
                            : colors.accentTint,
                        borderRadius: BorderRadius.circular(AppRadius.xs),
                      ),
                      child: Text(
                        isOfflineMode
                            ? 'Mode offline'
                            : 'Diperbarui $updatedTime WIB',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: isOfflineMode
                              ? colors.warning
                              : AppTheme.darkGreen,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),

          // Banner kecil non-intrusif bila dalam mode offline
          if (isOfflineMode) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: colors.warningTint,
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Text(
                'Mode offline - data cuaca per $updatedDateTime WIB',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: colors.textPrimary,
                ),
              ),
            ),
          ],

          const SizedBox(height: 14),

          // Informasi Utama: Ikon, Suhu, Deskripsi, Kelembapan, Angin
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: colors.surfaceMuted,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(color: colors.border),
                ),
                child: Center(
                  child: BmkgWeatherIcon(
                    imageUrl: currentSlot.imageUrl,
                    weatherCode: currentSlot.weatherCode,
                    weatherDesc: currentSlot.weatherDesc,
                    size: 34,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          tempText,
                          style: TextStyle(
                            fontFamily: AppTheme.headingFont,
                            fontSize: 28,
                            fontWeight: FontWeight.w700,
                            color: colors.textPrimary,
                            height: 1.05,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            descText,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: colors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 12,
                      runSpacing: 4,
                      children: [
                        _MiniMetric(
                          icon: Icons.water_drop_outlined,
                          label: 'Kelembapan $humidityText',
                        ),
                        _MiniMetric(
                          icon: Icons.air_rounded,
                          label: 'Angin $windText',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Saran singkat budidaya jagung berdasarkan kode cuaca
          _FarmingAdviceBox(advice: advice),

          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                AppConstants.bmkgAttributionText,
                style: TextStyle(fontSize: 11, color: colors.textSecondary),
              ),
              if (currentSlot.localDateTime != null)
                Text(
                  'Slot ${DateFormat('HH:mm', 'id_ID').format(currentSlot.localDateTime!)} WIB',
                  style: TextStyle(
                    fontSize: 11,
                    color: colors.textSecondary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Daftar horizontal prakiraan per 3 jam untuk tanggal yang dipilih.
class HourlyForecastStrip extends StatelessWidget {
  final String title;
  final List<BmkgWeatherSlot> slots;

  const HourlyForecastStrip({
    super.key,
    required this.title,
    required this.slots,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    if (slots.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontFamily: AppTheme.headingFont,
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: colors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 112,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: slots.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, idx) {
              final slot = slots[idx];
              final timeStr = slot.localDateTime != null
                  ? '${DateFormat('HH:mm', 'id_ID').format(slot.localDateTime!)} WIB'
                  : '--:--';
              final tempStr = slot.temperature != null
                  ? '${slot.temperature!.round()}°C'
                  : '--°';
              final descStr = (slot.weatherDesc?.isNotEmpty == true)
                  ? slot.weatherDesc!
                  : '-';

              return SizedBox(
                width: 92,
                child: SoftCard(
                  radius: AppRadius.md,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 10,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        timeStr,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: colors.textSecondary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      BmkgWeatherIcon(
                        imageUrl: slot.imageUrl,
                        weatherCode: slot.weatherCode,
                        weatherDesc: slot.weatherDesc,
                        size: 26,
                      ),
                      Text(
                        tempStr,
                        style: TextStyle(
                          fontFamily: AppTheme.headingFont,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: colors.textPrimary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      Text(
                        descStr,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 10.5,
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Ringkasan cuaca untuk tanggal yang sedang dipilih di kalender (bila dalam rentang 3 hari).
class SelectedDayWeatherSummaryCard extends StatelessWidget {
  final BmkgDailyForecast forecast;

  const SelectedDayWeatherSummaryCard({super.key, required this.forecast});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final dateLabel = DateFormat('EEEE, d MMM', 'id_ID').format(forecast.date);
    final minMaxText = (forecast.minTemp != null && forecast.maxTemp != null)
        ? '${forecast.minTemp!.round()}° - ${forecast.maxTemp!.round()}°C'
        : (forecast.representativeTemp != null
              ? '${forecast.representativeTemp!.round()}°C'
              : '--°C');

    final advice = getCornFarmingWeatherAdvice(
      weatherCode: forecast.dominantWeatherCode,
      weatherDesc: forecast.dominantWeatherDesc,
      windSpeedKmh: forecast.maxWindSpeed,
      temperatureC: forecast.maxTemp,
      humidityPct: forecast.avgHumidity,
    );

    return SoftCard(
      radius: AppRadius.lg,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              BmkgWeatherIcon(
                imageUrl: forecast.representativeImageUrl,
                weatherCode: forecast.dominantWeatherCode,
                weatherDesc: forecast.dominantWeatherDesc,
                size: 32,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Ringkasan Cuaca $dateLabel',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: AppTheme.headingFont,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${forecast.dominantWeatherDesc} ($minMaxText)',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: colors.textSecondary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _FarmingAdviceBox(advice: advice),
        ],
      ),
    );
  }
}

class _MiniMetric extends StatelessWidget {
  final IconData icon;
  final String label;

  const _MiniMetric({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: colors.textSecondary),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: colors.textSecondary,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _FarmingAdviceBox extends StatelessWidget {
  final WeatherFarmingAdvice advice;

  const _FarmingAdviceBox({required this.advice});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final Color bgColor;
    final Color accentColor;
    switch (advice.level) {
      case WeatherAdviceLevel.warning:
        bgColor = colors.dangerTint;
        accentColor = colors.danger;
      case WeatherAdviceLevel.caution:
        bgColor = colors.warningTint;
        accentColor = colors.warning;
      case WeatherAdviceLevel.good:
        bgColor = colors.accentTint;
        accentColor = AppTheme.darkGreen;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(advice.icon, size: 17, color: accentColor),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  advice.title,
                  style: TextStyle(
                    fontFamily: AppTheme.headingFont,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  advice.message,
                  style: TextStyle(
                    fontSize: 11.5,
                    height: 1.35,
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
