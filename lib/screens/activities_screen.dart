import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../core/utils/weather_farming_advice.dart';
import '../models/app_models.dart';
import '../services/app_data_service.dart';
import '../services/bmkg_weather_service.dart';
import '../widgets/app_form_dialogs.dart';
import '../widgets/tanijagung_widgets.dart';
import '../widgets/ui_kit.dart';
import '../widgets/weather_widgets.dart';
import 'expenses_screen.dart';
import 'seed_fertilizer_screen.dart';

/// HALAMAN 10: AKTIVITAS, KALENDER, & PRAKIRAAN CUACA BMKG (OFFLINE-FIRST)
/// - Kartu "Cuaca Hari Ini" + daftar horizontal prakiraan per 3 jam
/// - Kalender bulanan dengan ikon cuaca & suhu pada sel hari ini, besok, dan lusa
/// - Ringkasan cuaca & saran kegiatan lahan saat tanggal dipilih (3 hari ke depan)
/// - Daftar kegiatan harian + tombol "+ Tambah Aktivitas"
/// - Pull-to-refresh yang aman saat offline (menampilkan snackbar "Tidak ada koneksi internet")
class ActivitiesScreen extends StatefulWidget {
  const ActivitiesScreen({super.key});

  @override
  State<ActivitiesScreen> createState() => _ActivitiesScreenState();
}

class _ActivitiesScreenState extends State<ActivitiesScreen> {
  final BmkgWeatherService _weatherService = BmkgWeatherService();

  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay = DateTime.now();
  String? _selectedCycleFilter;
  bool _showTimelineView = false;

  @override
  void initState() {
    super.initState();
    // Stale-while-revalidate: muat cache instan lalu perbarui di latar belakang bila perlu
    _weatherService.initialize();
  }

  List<ActivityModel> _getEventsForDay(
    DateTime day,
    List<ActivityModel> source,
  ) {
    return source.where((a) => isSameDay(a.date, day)).toList();
  }

  Future<void> _handleRefresh() async {
    final weatherResult = await _weatherService.refresh(force: true);
    if (!mounted) return;
    if (weatherResult == WeatherRefreshResult.offlineOrFailed) {
      final messenger = ScaffoldMessenger.of(context);
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        const SnackBar(content: Text('Tidak ada koneksi internet')),
      );
    }
  }

  Widget _buildWeatherTopSection() {
    if (_weatherService.isInitialLoading) {
      return const WeatherLoadingSkeleton();
    }

    if (!_weatherService.hasCache) {
      return WeatherEmptyOfflineCard(
        isRefreshing: _weatherService.isRefreshing,
        onRetry: _handleRefresh,
      );
    }

    if (_weatherService.isCacheExpired) {
      return WeatherExpiredCacheCard(
        fetchedAt: _weatherService.bundle!.fetchedAt,
        isRefreshing: _weatherService.isRefreshing,
        onRetry: _handleRefresh,
      );
    }

    final currentSlot = _weatherService.currentSlot;
    final bundle = _weatherService.bundle;
    if (bundle == null || currentSlot == null) {
      return WeatherEmptyOfflineCard(
        isRefreshing: _weatherService.isRefreshing,
        onRetry: _handleRefresh,
      );
    }

    final targetDay = _selectedDay ?? DateTime.now();
    final selectedDayForecast = _weatherService.getForecastForDate(targetDay);
    final todayForecast = _weatherService.getForecastForDate(DateTime.now());

    // Tampilkan daftar per 3 jam untuk hari yang dipilih jika masih dalam rentang 3 hari,
    // jika tidak tampilkan per 3 jam untuk hari ini.
    final hourlyForecast = selectedDayForecast ?? todayForecast;
    final hourlyTitle = selectedDayForecast != null
        ? (isSameDay(targetDay, DateTime.now())
              ? 'Prakiraan Per 3 Jam (Hari Ini)'
              : 'Prakiraan Per 3 Jam (${DateFormat('EEE, d MMM', 'id_ID').format(targetDay)})')
        : 'Prakiraan Per 3 Jam (Hari Ini)';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TodayWeatherCard(
          bundle: bundle,
          currentSlot: currentSlot,
          isOfflineMode: _weatherService.isOfflineMode,
          isRefreshing: _weatherService.isRefreshing,
          onRefreshTap: _handleRefresh,
        ),
        if (hourlyForecast != null && hourlyForecast.slots.isNotEmpty) ...[
          const SizedBox(height: 12),
          HourlyForecastStrip(title: hourlyTitle, slots: hourlyForecast.slots),
        ],
      ],
    );
  }

  Widget _buildCalendarDayCell(
    BuildContext context,
    DateTime day, {
    required bool isSelected,
    required bool isToday,
    required bool isOutside,
  }) {
    final colors = context.appColors;
    final forecast = _weatherService.hasValidData
        ? _weatherService.getForecastForDate(day)
        : null;
    final showWeather = forecast != null && !isOutside;

    Color bgColor = Colors.transparent;
    Color dayTextColor = isOutside
        ? colors.textSecondary.withValues(alpha: 0.45)
        : colors.textPrimary;

    if (isSelected) {
      bgColor = AppTheme.primaryDarkGreen;
      dayTextColor = Colors.white;
    } else if (isToday) {
      bgColor = AppTheme.cornYellowLight;
      dayTextColor = AppTheme.textPrimary;
    }

    final visual = showWeather
        ? getBmkgWeatherVisual(
            forecast.dominantWeatherCode,
            forecast.dominantWeatherDesc,
          )
        : null;

    return Container(
      margin: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: isToday && !isSelected
            ? Border.all(color: AppTheme.cornYellow, width: 1)
            : null,
      ),
      alignment: Alignment.center,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${day.day}',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: (isSelected || isToday)
                      ? FontWeight.w700
                      : FontWeight.w500,
                  color: dayTextColor,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              if (showWeather && visual != null) ...[
                const SizedBox(height: 1),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      visual.icon,
                      size: 11,
                      color: isSelected ? AppTheme.cornYellow : visual.color,
                    ),
                    if (forecast.representativeTemp != null) ...[
                      const SizedBox(width: 1),
                      Text(
                        '${forecast.representativeTemp!.round()}°',
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w600,
                          color: isSelected
                              ? Colors.white.withValues(alpha: 0.92)
                              : colors.textSecondary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return ListenableBuilder(
      listenable: Listenable.merge([AppDataService(), _weatherService]),
      builder: (context, _) {
        final service = AppDataService();
        final cycles = service.cycles;
        final allActivities = _selectedCycleFilter == null
            ? service.activities
            : service.getActivitiesForCycle(_selectedCycleFilter!);

        final selectedDateEvents = _selectedDay != null
            ? _getEventsForDay(_selectedDay!, allActivities)
            : <ActivityModel>[];

        final displayEvents = selectedDateEvents.isNotEmpty
            ? selectedDateEvents
            : allActivities;

        final selectedDayForecast =
            (_selectedDay != null && _weatherService.hasValidData)
            ? _weatherService.getForecastForDate(_selectedDay!)
            : null;
        final isSelectedOutsideForecastRange =
            _selectedDay != null &&
            !_weatherService.isWithinForecastRange(_selectedDay!);

        return Scaffold(
          backgroundColor: colors.background,
          appBar: AppBar(
            title: const Text('Aktivitas'),
            actions: [
              IconButton(
                tooltip: 'Input Benih & Pupuk',
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const SeedFertilizerScreen(),
                    ),
                  );
                },
                icon: const Icon(Icons.grain_rounded),
              ),
              IconButton(
                tooltip: 'Daftar Pengeluaran',
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ExpensesScreen()),
                  );
                },
                icon: const Icon(Icons.receipt_long_outlined),
              ),
            ],
          ),
          body: RefreshIndicator(
            color: AppTheme.darkGreen,
            backgroundColor: colors.surface,
            onRefresh: _handleRefresh,
            child: ResponsiveCenter(
              maxWidth: 760,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(20),
                children: [
                  // 1. Cuaca Hari Ini + Prakiraan Per 3 Jam (BMKG Offline-First)
                  _buildWeatherTopSection(),
                  const SizedBox(height: 16),

                  // 2. Filter Musim Tanam + Toggle Kalender / Timeline
                  Row(
                    children: [
                      Expanded(
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 2,
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String?>(
                                value: _selectedCycleFilter,
                                isExpanded: true,
                                hint: const Text(
                                  'Semua Musim Tanam',
                                  style: TextStyle(fontSize: 13),
                                ),
                                items: [
                                  const DropdownMenuItem<String?>(
                                    value: null,
                                    child: Text(
                                      'Semua Musim Tanam',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  ...cycles.map(
                                    (c) => DropdownMenuItem<String?>(
                                      value: c.id,
                                      child: Text(
                                        c.name,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ),
                                ],
                                onChanged: (v) =>
                                    setState(() => _selectedCycleFilter = v),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      IconButton.filledTonal(
                        tooltip: _showTimelineView
                            ? 'Tampilkan Kalender'
                            : 'Tampilkan Timeline',
                        onPressed: () => setState(
                          () => _showTimelineView = !_showTimelineView,
                        ),
                        icon: Icon(
                          _showTimelineView
                              ? Icons.calendar_month_rounded
                              : Icons.timeline_rounded,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // 3. KALENDER BULANAN (dengan ikon cuaca & suhu pada hari ini, besok, lusa)
                  if (!_showTimelineView) ...[
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(8, 6, 8, 12),
                        child: TableCalendar<ActivityModel>(
                          locale: 'id_ID',
                          firstDay: DateTime(2020),
                          lastDay: DateTime(2036),
                          focusedDay: _focusedDay,
                          rowHeight: 58,
                          daysOfWeekHeight: 22,
                          selectedDayPredicate: (day) =>
                              isSameDay(_selectedDay, day),
                          eventLoader: (day) =>
                              _getEventsForDay(day, allActivities),
                          onDaySelected: (selected, focused) {
                            setState(() {
                              _selectedDay = selected;
                              _focusedDay = focused;
                            });
                          },
                          headerStyle: HeaderStyle(
                            formatButtonVisible: false,
                            titleCentered: true,
                            titleTextStyle: TextStyle(
                              fontFamily: AppTheme.headingFont,
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: colors.textPrimary,
                            ),
                          ),
                          daysOfWeekStyle: DaysOfWeekStyle(
                            weekdayStyle: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: colors.textSecondary,
                            ),
                            weekendStyle: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: colors.textSecondary,
                            ),
                          ),
                          calendarStyle: CalendarStyle(
                            markersMaxCount: 3,
                            markerSize: 5,
                            markersAlignment: Alignment.bottomCenter,
                            markerDecoration: const BoxDecoration(
                              color: AppTheme.primaryDarkGreen,
                              shape: BoxShape.circle,
                            ),
                          ),
                          calendarBuilders: CalendarBuilders<ActivityModel>(
                            defaultBuilder: (ctx, day, _) =>
                                _buildCalendarDayCell(
                                  ctx,
                                  day,
                                  isSelected: false,
                                  isToday: false,
                                  isOutside: false,
                                ),
                            todayBuilder: (ctx, day, _) =>
                                _buildCalendarDayCell(
                                  ctx,
                                  day,
                                  isSelected: false,
                                  isToday: true,
                                  isOutside: false,
                                ),
                            selectedBuilder: (ctx, day, _) =>
                                _buildCalendarDayCell(
                                  ctx,
                                  day,
                                  isSelected: true,
                                  isToday: isSameDay(day, DateTime.now()),
                                  isOutside: false,
                                ),
                            outsideBuilder: (ctx, day, _) =>
                                _buildCalendarDayCell(
                                  ctx,
                                  day,
                                  isSelected: false,
                                  isToday: false,
                                  isOutside: true,
                                ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // 4. Ringkasan Cuaca Tanggal Terpilih (jika masuk rentang 3 hari)
                  //    atau keterangan jika tanggal di luar rentang 3 hari.
                  if (selectedDayForecast != null) ...[
                    SelectedDayWeatherSummaryCard(
                      forecast: selectedDayForecast,
                    ),
                    const SizedBox(height: 14),
                  ] else if (isSelectedOutsideForecastRange) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: colors.surfaceMuted,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        border: Border.all(color: colors.border),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.info_outline_rounded,
                            size: 16,
                            color: colors.textSecondary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Prakiraan cuaca tersedia 3 hari ke depan',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: colors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],

                  // 5. Bagian "Kegiatan Hari Ini" / Daftar Kegiatan Berdasarkan Tanggal
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          selectedDateEvents.isNotEmpty
                              ? 'Kegiatan ${AppFormatters.date(_selectedDay!)}'
                              : 'Kegiatan Hari Ini & Terjadwal',
                          style: TextStyle(
                            fontFamily: AppTheme.headingFont,
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                            color: colors.textPrimary,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (selectedDateEvents.isNotEmpty)
                        TextButton(
                          onPressed: () => setState(() => _selectedDay = null),
                          child: const Text('Lihat Semua'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  if (displayEvents.isEmpty)
                    const SoftCard(
                      radius: AppRadius.xl,
                      child: CornEmptyState(
                        illustrationSize: 96,
                        title: 'Belum Ada Kegiatan Tercatat',
                        message:
                            'Tekan tombol "+ Tambah Aktivitas" untuk mencatat jadwal penanaman, pemupukan, penyemprotan, perawatan, atau panen.',
                      ),
                    )
                  else
                    ...List.generate(displayEvents.length, (idx) {
                      final act = displayEvents[idx];
                      final plot = service.getPlotById(act.plotId);
                      final cycle = service.getCycleById(act.cycleId);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: StaggeredEntrance(
                          index: idx,
                          child: SwipeToDeleteWrapper(
                            dismissKey: ValueKey('act_${act.id}'),
                            onDelete: () => service.deleteActivity(act.id),
                            child: SoftCard(
                              radius: AppRadius.lg,
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: ListTile(
                                onTap: () => service.toggleActivityCompleted(
                                  act.id,
                                  !act.isCompleted,
                                ),
                                leading: Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    color: act.isCompleted
                                        ? AppTheme.primaryDarkGreen
                                        : AppTheme.lightLeafGreen,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    act.isCompleted
                                        ? Icons.check_rounded
                                        : Icons.eco_rounded,
                                    color: act.isCompleted
                                        ? Colors.white
                                        : AppTheme.primaryDarkGreen,
                                    size: 20,
                                  ),
                                ),
                                title: Text(
                                  act.name,
                                  style: TextStyle(
                                    fontFamily: AppTheme.headingFont,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    decoration: act.isCompleted
                                        ? TextDecoration.lineThrough
                                        : null,
                                  ),
                                ),
                                subtitle: Text(
                                  '${AppFormatters.date(act.date)}, ${act.activityType} (${plot?.name ?? "-"}, ${cycle?.name ?? "-"})',
                                  style: const TextStyle(fontSize: 12.5),
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      tooltip: 'Edit Aktivitas',
                                      icon: const Icon(
                                        Icons.edit_outlined,
                                        size: 20,
                                        color: AppTheme.textSecondary,
                                      ),
                                      onPressed: () =>
                                          AppFormDialogs.showActivityForm(
                                            context,
                                            existingActivity: act,
                                          ),
                                    ),
                                    IconButton(
                                      tooltip: 'Hapus Aktivitas',
                                      icon: const Icon(
                                        Icons.delete_outline,
                                        size: 20,
                                        color: AppTheme.dangerRed,
                                      ),
                                      onPressed: () =>
                                          service.deleteActivity(act.id),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }),

                  const SizedBox(height: 16),

                  // 6. Tombol Hijau Penuh "+ Tambah Aktivitas"
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () => AppFormDialogs.showActivityForm(
                        context,
                        preselectedCycleId: _selectedCycleFilter,
                        preselectedDate: _selectedDay ?? DateTime.now(),
                      ),
                      icon: const Icon(Icons.add_rounded, size: 22),
                      label: const Text('Tambah Aktivitas'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const BottomCornLeavesDecoration(),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
