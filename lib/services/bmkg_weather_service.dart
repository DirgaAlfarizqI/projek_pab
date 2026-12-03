import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants/app_constants.dart';
import '../models/weather_models.dart';

/// Hasil pembaruan manual (pull-to-refresh / tombol Coba lagi).
enum WeatherRefreshResult { updated, cachedFresh, offlineOrFailed }

/// Service prakiraan cuaca BMKG dengan arsitektur Offline-First (Stale-While-Revalidate).
///
/// Alur:
/// 1. Saat dibuka, LANGSUNG memuat cache dari `SharedPreferences` tanpa menunggu jaringan.
/// 2. Jika cache belum ada atau berumur >= 3 jam, lakukan fetch background (timeout 12 detik).
/// 3. Jika offline/gagal, tidak pernah melempar exception; cache lama tetap tampil dengan
///    status offline, atau label kedaluwarsa bila seluruh slot cache sudah lewat.
/// 4. Memantau `connectivity_plus` sebagai petunjuk saja; ketika koneksi kembali pulih,
///    otomatis refresh 1 kali tanpa spam request.
class BmkgWeatherService extends ChangeNotifier {
  static final BmkgWeatherService _instance = BmkgWeatherService._internal();
  factory BmkgWeatherService() => _instance;

  BmkgWeatherService._internal();

  /// Konstruktor terpisah untuk unit test (injeksi client HTTP, jam, & koneksi).
  @visibleForTesting
  BmkgWeatherService.testable({
    http.Client? httpClient,
    DateTime Function()? nowProvider,
    Stream<List<ConnectivityResult>>? connectivityStream,
  }) : _customClient = httpClient,
       _clock = nowProvider,
       _injectedConnectivityStream = connectivityStream;

  static const String _cacheKey = 'bmkg_weather_cache_v1';

  http.Client? _customClient;
  DateTime Function()? _clock;
  Stream<List<ConnectivityResult>>? _injectedConnectivityStream;

  BmkgWeatherBundle? _bundle;
  bool _initialized = false;
  bool _isInitialLoading = false;
  bool _isRefreshing = false;
  bool _isOfflineMode = false;
  bool _wasDisconnectedHint = false;
  DateTime? _lastAutoRefreshAttempt;

  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;

  DateTime get _now => _clock?.call() ?? DateTime.now();

  BmkgWeatherBundle? get bundle => _bundle;
  bool get isInitialized => _initialized;

  /// Loading skeleton hanya tampil bila belum ada cache sama sekali.
  bool get isInitialLoading => _isInitialLoading && _bundle == null;

  /// Indikator refresh kecil (tidak menutupi konten saat cache sudah ada).
  bool get isRefreshing => _isRefreshing;

  /// True bila request terakhir gagal / perangkat offline.
  bool get isOfflineMode => _isOfflineMode;

  /// Apakah pernah memiliki cache tersimpan.
  bool get hasCache => _bundle != null;

  /// Slot aktif (sudah disaring, slot waktu yang lewat dibuang).
  List<BmkgWeatherSlot> get activeSlots => _bundle?.activeSlotsAt(_now) ?? [];

  /// Apakah cache ada tetapi semua slotnya sudah lewat (kedaluwarsa).
  bool get isCacheExpired =>
      _bundle != null && _bundle!.isCompletelyExpiredAt(_now);

  /// Apakah ada data cuaca valid yang layak ditampilkan sekarang.
  bool get hasValidData => _bundle != null && !isCacheExpired;

  /// Ringkasan harian (hari ini, besok, lusa) yang masih berlaku.
  Map<DateTime, BmkgDailyForecast> get dailyForecasts =>
      _bundle?.buildDailyForecastsAt(_now) ?? {};

  /// Slot cuaca terdekat untuk hari ini (kartu "Cuaca Hari Ini").
  BmkgWeatherSlot? get currentSlot {
    final slots = activeSlots;
    if (slots.isEmpty) return null;
    final now = _now;
    final today = DateTime(now.year, now.month, now.day);
    final todaySlots = slots.where((s) {
      final dt = s.localDateTime;
      return dt != null &&
          dt.year == today.year &&
          dt.month == today.month &&
          dt.day == today.day;
    }).toList();
    return todaySlots.isNotEmpty ? todaySlots.first : slots.first;
  }

  /// Ambil ringkasan cuaca harian untuk tanggal tertentu (null jika di luar rentang).
  BmkgDailyForecast? getForecastForDate(DateTime day) {
    final key = DateTime(day.year, day.month, day.day);
    return dailyForecasts[key];
  }

  /// Cek apakah tanggal berada dalam rentang 3 hari ke depan (hari ini, besok, lusa).
  bool isWithinForecastRange(DateTime day) {
    final now = _now;
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(day.year, day.month, day.day);
    final diff = target.difference(today).inDays;
    return diff >= 0 && diff <= 2;
  }

  /// Inisialisasi layanan: muat cache lokal terlebih dahulu (instan), lalu jalankan
  /// stale-while-revalidate di latar belakang tanpa memblokir UI.
  Future<void> initialize() async {
    if (_initialized) {
      // Tetap cek apakah cache sudah melewati 3 jam saat user kembali membuka tab Aktivitas
      if (_shouldAutoFetch()) {
        unawaited(_fetchFromBmkg(force: false));
      }
      return;
    }

    _initialized = true;
    await _loadCacheFromDisk();
    _startConnectivityListener();

    if (_bundle == null) {
      _isInitialLoading = true;
      notifyListeners();
    }

    if (_shouldAutoFetch()) {
      await _fetchFromBmkg(force: false);
    } else {
      _isInitialLoading = false;
      notifyListeners();
    }
  }

  bool _shouldAutoFetch() {
    if (_bundle == null) return true;
    if (_bundle!.adm4Code != AppConstants.bmkgAdm4Code) return true;
    if (_bundle!.isCompletelyExpiredAt(_now)) return true;
    return !_bundle!.isFreshAt(_now);
  }

  /// Muat cache dari SharedPreferences dengan aman (tidak pernah throw).
  Future<void> _loadCacheFromDisk() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_cacheKey);
      if (raw == null || raw.trim().isEmpty) return;

      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        final parsed = BmkgWeatherBundle.fromCacheMap(decoded);
        if (parsed.adm4Code == AppConstants.bmkgAdm4Code &&
            parsed.slots.isNotEmpty) {
          _bundle = parsed;
          notifyListeners();
        }
      }
    } catch (_) {
      // Abaikan cache rusak; akan diperbarui saat online.
    }
  }

  Future<void> _saveCacheToDisk(BmkgWeatherBundle bundle) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_cacheKey, jsonEncode(bundle.toCacheMap()));
    } catch (_) {
      // Gagal menulis cache tidak boleh menyebabkan crash.
    }
  }

  /// Memantau perubahan konektivitas (`connectivity_plus`) hanya sebagai petunjuk.
  /// Saat koneksi kembali pulih, lakukan 1x auto-refresh (dengan debounce agar tidak spam).
  void _startConnectivityListener() {
    if (_connectivitySub != null) return;
    try {
      final stream =
          _injectedConnectivityStream ?? Connectivity().onConnectivityChanged;
      _connectivitySub = stream.listen(
        (results) {
          final hasConnectionHint = results.any(
            (r) => r != ConnectivityResult.none,
          );
          if (!hasConnectionHint) {
            _wasDisconnectedHint = true;
            return;
          }

          final needsRefresh =
              _wasDisconnectedHint || _isOfflineMode || _shouldAutoFetch();
          _wasDisconnectedHint = false;

          if (!needsRefresh || _isRefreshing) return;

          final now = _now;
          if (_lastAutoRefreshAttempt != null &&
              now.difference(_lastAutoRefreshAttempt!) <
                  const Duration(seconds: 15)) {
            return;
          }
          _lastAutoRefreshAttempt = now;
          unawaited(_fetchFromBmkg(force: true));
        },
        onError: (_) {
          // Abaikan error platform channel pada platform yang tidak mendukung.
        },
      );
    } catch (_) {
      // Aman pada environment test / desktop yang tidak menyediakan plugin connectivity.
    }
  }

  /// Dipanggil saat pull-to-refresh atau ketuk tombol "Coba lagi".
  Future<WeatherRefreshResult> refresh({bool force = true}) async {
    if (!force && !_shouldAutoFetch()) {
      return WeatherRefreshResult.cachedFresh;
    }
    return _fetchFromBmkg(force: force);
  }

  Future<WeatherRefreshResult> _fetchFromBmkg({required bool force}) async {
    if (_isRefreshing) {
      return _isOfflineMode
          ? WeatherRefreshResult.offlineOrFailed
          : WeatherRefreshResult.cachedFresh;
    }

    if (!force && !_shouldAutoFetch()) {
      _isInitialLoading = false;
      notifyListeners();
      return WeatherRefreshResult.cachedFresh;
    }

    _isRefreshing = true;
    notifyListeners();

    final client = _customClient ?? http.Client();
    final shouldCloseClient = _customClient == null;

    try {
      final uri = Uri.parse(
        '${AppConstants.bmkgApiBaseUrl}?adm4=${AppConstants.bmkgAdm4Code}',
      );
      final response = await client
          .get(
            uri,
            headers: const {
              'Accept': 'application/json',
              'User-Agent': 'TaniJagung-Flutter/1.0',
            },
          )
          .timeout(
            const Duration(seconds: AppConstants.bmkgRequestTimeoutSeconds),
          );

      if (response.statusCode != 200) {
        _isOfflineMode = true;
        return WeatherRefreshResult.offlineOrFailed;
      }

      final bodyStr = utf8.decode(response.bodyBytes);
      final decoded = jsonDecode(bodyStr);
      if (decoded is! Map<String, dynamic>) {
        _isOfflineMode = true;
        return WeatherRefreshResult.offlineOrFailed;
      }

      final freshBundle = BmkgWeatherBundle.fromApiJson(
        decoded,
        adm4Code: AppConstants.bmkgAdm4Code,
        fetchedAt: _now,
      );

      if (freshBundle.slots.isEmpty) {
        _isOfflineMode = true;
        return WeatherRefreshResult.offlineOrFailed;
      }

      _bundle = freshBundle;
      _isOfflineMode = false;
      await _saveCacheToDisk(freshBundle);
      return WeatherRefreshResult.updated;
    } on SocketException {
      _isOfflineMode = true;
      return WeatherRefreshResult.offlineOrFailed;
    } on TimeoutException {
      _isOfflineMode = true;
      return WeatherRefreshResult.offlineOrFailed;
    } on FormatException {
      _isOfflineMode = true;
      return WeatherRefreshResult.offlineOrFailed;
    } on http.ClientException {
      _isOfflineMode = true;
      return WeatherRefreshResult.offlineOrFailed;
    } catch (_) {
      _isOfflineMode = true;
      return WeatherRefreshResult.offlineOrFailed;
    } finally {
      if (shouldCloseClient) {
        client.close();
      }
      _isInitialLoading = false;
      _isRefreshing = false;
      notifyListeners();
    }
  }

  /// Hanya untuk pengujian: reset state singleton/instance.
  @visibleForTesting
  Future<void> disposeService() async {
    await _connectivitySub?.cancel();
    _connectivitySub = null;
  }
}
