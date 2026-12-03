import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tanijagung/core/constants/app_constants.dart';
import 'package:tanijagung/core/utils/weather_farming_advice.dart';
import 'package:tanijagung/models/weather_models.dart';
import 'package:tanijagung/services/bmkg_weather_service.dart';

Map<String, dynamic> _sampleBmkgResponse(DateTime baseDay) {
  String fmt(DateTime dt) =>
      '${dt.year.toString().padLeft(4, '0')}-'
      '${dt.month.toString().padLeft(2, '0')}-'
      '${dt.day.toString().padLeft(2, '0')} '
      '${dt.hour.toString().padLeft(2, '0')}:00:00';

  final d0 = DateTime(baseDay.year, baseDay.month, baseDay.day);
  final d1 = d0.add(const Duration(days: 1));
  final d2 = d0.add(const Duration(days: 2));

  return {
    'lokasi': {
      'adm4': AppConstants.bmkgAdm4Code,
      'desa': 'Gedung Johor',
      'kecamatan': 'Medan Johor',
      'kotkab': 'Kota Medan',
      'provinsi': 'Sumatera Utara',
      'timezone': '+0700',
    },
    'data': [
      {
        'cuaca': [
          [
            {
              'local_datetime': fmt(d0.add(const Duration(hours: 6))),
              't': 26,
              'hu': 84,
              'weather': 1,
              'weather_desc': 'Cerah Berawan',
              'ws': 8.5,
              'wd': 'SW',
              'tcc': 40,
              'vs_text': '> 10 km',
              'image':
                  'https://api-apps.bmkg.go.id/storage/ico/cerah-berawan.svg',
            },
            {
              'local_datetime': fmt(d0.add(const Duration(hours: 15))),
              't': 31,
              'hu': 74,
              'weather': 63,
              'weather_desc': 'Hujan Lebat',
              'ws': 15.0,
              'wd': 'W',
              'tcc': 95,
              'vs_text': '5 km',
              'image': null,
            },
          ],
          [
            {
              'local_datetime': fmt(d1.add(const Duration(hours: 12))),
              't': 30,
              'hu': 78,
              'weather': 60,
              'weather_desc': 'Hujan Ringan',
              'ws': 10.2,
              'wd': 'NW',
            },
          ],
          [
            {
              'local_datetime': fmt(d2.add(const Duration(hours: 12))),
              't': '29.5', // uji parsing defensif string->double
              'hu': null, // uji field nullable
              'weather': 0,
              'weather_desc': 'Cerah',
            },
          ],
        ],
      },
    ],
  };
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('1. Online pertama kali: data BMKG ter-parse defensif & tersimpan di cache', () async {
    SharedPreferences.setMockInitialValues({});
    final now = DateTime(2026, 12, 3, 13, 0);
    int callCount = 0;

    final mockClient = MockClient((req) async {
      callCount++;
      expect(req.url.queryParameters['adm4'], AppConstants.bmkgAdm4Code);
      return http.Response(
        jsonEncode(_sampleBmkgResponse(now)),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });

    final service = BmkgWeatherService.testable(
      httpClient: mockClient,
      nowProvider: () => now,
      connectivityStream: const Stream.empty(),
    );

    await service.initialize();
    expect(callCount, 1);
    expect(service.hasValidData, isTrue);
    expect(service.isOfflineMode, isFalse);
    expect(service.bundle?.location.displayShortName, 'Gedung Johor - Medan Johor');
    // Slot pukul 06:00 (berakhir 09:00) harus otomatis tersaring karena sekarang 13:00
    expect(service.activeSlots.length, 3);
    expect(service.currentSlot?.weatherCode, 63);
    expect(service.dailyForecasts.length, 3);

    // Refresh non-force dalam < 3 jam tidak boleh memanggil API lagi
    final res = await service.refresh(force: false);
    expect(res, WeatherRefreshResult.cachedFresh);
    expect(callCount, 1);

    await service.disposeService();
  });

  test('2. Offline dengan cache tersimpan: data cache tetap tampil dengan mode offline', () async {
    final fetchedAt = DateTime(2026, 12, 3, 10, 0);
    final nowOffline = DateTime(2026, 12, 3, 14, 0); // > 3 jam, mencoba fetch lalu gagal offline

    final cachedBundle = BmkgWeatherBundle.fromApiJson(
      _sampleBmkgResponse(fetchedAt),
      adm4Code: AppConstants.bmkgAdm4Code,
      fetchedAt: fetchedAt,
    );
    SharedPreferences.setMockInitialValues({
      'bmkg_weather_cache_v1': jsonEncode(cachedBundle.toCacheMap()),
    });

    final offlineClient = MockClient((_) async {
      throw const SocketException('No internet');
    });

    final service = BmkgWeatherService.testable(
      httpClient: offlineClient,
      nowProvider: () => nowOffline,
      connectivityStream: const Stream.empty(),
    );

    await service.initialize();
    expect(service.hasCache, isTrue);
    expect(service.hasValidData, isTrue);
    expect(service.isCacheExpired, isFalse);
    expect(service.isOfflineMode, isTrue);
    expect(service.currentSlot?.weatherDesc, 'Hujan Lebat');

    await service.disposeService();
  });

  test('3. Install baru saat offline: tidak crash dan hasCache == false', () async {
    SharedPreferences.setMockInitialValues({});
    final now = DateTime(2026, 12, 3, 13, 0);

    final offlineClient = MockClient((_) async {
      throw TimeoutException('Request timeout');
    });

    final service = BmkgWeatherService.testable(
      httpClient: offlineClient,
      nowProvider: () => now,
      connectivityStream: const Stream.empty(),
    );

    await service.initialize();
    expect(service.hasCache, isFalse);
    expect(service.hasValidData, isFalse);
    expect(service.isOfflineMode, isTrue);
    expect(service.isInitialLoading, isFalse);

    await service.disposeService();
  });

  test('4. Koneksi kembali pulih: otomatis refresh 1 kali tanpa spam', () async {
    SharedPreferences.setMockInitialValues({});
    final now = DateTime(2026, 12, 3, 13, 0);
    bool isOnline = false;
    int fetchCount = 0;

    final connCtrl = StreamController<List<ConnectivityResult>>.broadcast();
    final client = MockClient((_) async {
      fetchCount++;
      if (!isOnline) {
        throw const SocketException('Offline');
      }
      return http.Response(jsonEncode(_sampleBmkgResponse(now)), 200);
    });

    final service = BmkgWeatherService.testable(
      httpClient: client,
      nowProvider: () => now,
      connectivityStream: connCtrl.stream,
    );

    await service.initialize();
    expect(fetchCount, 1);
    expect(service.isOfflineMode, isTrue);

    // Simulasikan terputus lalu kembali online
    connCtrl.add([ConnectivityResult.none]);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    isOnline = true;
    connCtrl.add([ConnectivityResult.wifi]);
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(fetchCount, 2);
    expect(service.isOfflineMode, isFalse);
    expect(service.hasValidData, isTrue);

    // Event wifi berulang langsung setelahnya tidak boleh spam request
    connCtrl.add([ConnectivityResult.wifi]);
    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(fetchCount, 2);

    await service.disposeService();
    await connCtrl.close();
  });

  test('5. Cache kedaluwarsa saat offline: isCacheExpired == true & tidak menampilkan data lama', () async {
    final oldDate = DateTime(2026, 11, 20, 8, 0);
    final now = DateTime(2026, 12, 3, 13, 0);

    final staleBundle = BmkgWeatherBundle.fromApiJson(
      _sampleBmkgResponse(oldDate),
      adm4Code: AppConstants.bmkgAdm4Code,
      fetchedAt: oldDate,
    );
    SharedPreferences.setMockInitialValues({
      'bmkg_weather_cache_v1': jsonEncode(staleBundle.toCacheMap()),
    });

    final offlineClient = MockClient((_) async {
      throw const SocketException('Offline');
    });

    final service = BmkgWeatherService.testable(
      httpClient: offlineClient,
      nowProvider: () => now,
      connectivityStream: const Stream.empty(),
    );

    await service.initialize();
    expect(service.hasCache, isTrue);
    expect(service.isCacheExpired, isTrue);
    expect(service.hasValidData, isFalse);
    expect(service.activeSlots, isEmpty);

    await service.disposeService();
  });

  test('6. Saran budidaya jagung berdasarkan kode cuaca BMKG', () {
    final heavyRain = getCornFarmingWeatherAdvice(
      weatherCode: 63,
      weatherDesc: 'Hujan Lebat',
    );
    expect(heavyRain.level, WeatherAdviceLevel.warning);
    expect(heavyRain.title.toLowerCase(), contains('tunda'));

    final sunny = getCornFarmingWeatherAdvice(
      weatherCode: 0,
      weatherDesc: 'Cerah',
      temperatureC: 30,
    );
    expect(sunny.level, WeatherAdviceLevel.good);
  });
}
