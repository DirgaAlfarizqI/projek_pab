import '../core/constants/app_constants.dart';

/// Model lokasi wilayah dari respons API Publik BMKG.
/// Semua field nullable agar defensif terhadap perubahan format API.
class BmkgLocation {
  final String? adm1;
  final String? adm2;
  final String? adm3;
  final String? adm4;
  final String? provinsi;
  final String? kotkab;
  final String? kecamatan;
  final String? desa;
  final String? timezone;

  const BmkgLocation({
    this.adm1,
    this.adm2,
    this.adm3,
    this.adm4,
    this.provinsi,
    this.kotkab,
    this.kecamatan,
    this.desa,
    this.timezone,
  });

  String get displayShortName {
    final village = desa?.trim();
    final district = kecamatan?.trim();
    if (village != null &&
        village.isNotEmpty &&
        district != null &&
        district.isNotEmpty) {
      return '$village - $district';
    }
    if (village != null && village.isNotEmpty) return village;
    if (district != null && district.isNotEmpty) return district;
    final city = kotkab?.trim();
    if (city != null && city.isNotEmpty) return city;
    return AppConstants.bmkgDefaultLocationLabel;
  }

  factory BmkgLocation.fromMap(Map<String, dynamic>? map) {
    if (map == null) return const BmkgLocation();
    String? str(dynamic v) => v?.toString();
    return BmkgLocation(
      adm1: str(map['adm1']),
      adm2: str(map['adm2']),
      adm3: str(map['adm3']),
      adm4: str(map['adm4']),
      provinsi: str(map['provinsi']),
      kotkab: str(map['kotkab']),
      kecamatan: str(map['kecamatan']),
      desa: str(map['desa']),
      timezone: str(map['timezone']),
    );
  }

  Map<String, dynamic> toMap() => {
    'adm1': adm1,
    'adm2': adm2,
    'adm3': adm3,
    'adm4': adm4,
    'provinsi': provinsi,
    'kotkab': kotkab,
    'kecamatan': kecamatan,
    'desa': desa,
    'timezone': timezone,
  };
}

/// Model satu slot prakiraan cuaca per 3 jam dari BMKG.
/// Semua field nullable dan parsing dilakukan secara defensif.
class BmkgWeatherSlot {
  final DateTime? localDateTime;
  final String? rawLocalDateTime;
  final double? temperature; // t (°C)
  final double? humidity; // hu (%)
  final int? weatherCode; // weather
  final String? weatherDesc; // weather_desc
  final double? windSpeed; // ws (km/j)
  final String? windDirection; // wd
  final double? cloudCover; // tcc (%)
  final String? visibilityText; // vs_text
  final String? imageUrl; // image

  const BmkgWeatherSlot({
    this.localDateTime,
    this.rawLocalDateTime,
    this.temperature,
    this.humidity,
    this.weatherCode,
    this.weatherDesc,
    this.windSpeed,
    this.windDirection,
    this.cloudCover,
    this.visibilityText,
    this.imageUrl,
  });

  /// Waktu berakhirnya interval 3 jam untuk slot ini.
  DateTime? get intervalEnd => localDateTime?.add(const Duration(hours: 3));

  /// Apakah slot ini masih berlaku (belum lewat sepenuhnya terhadap [now]).
  bool isStillRelevantAt(DateTime now) {
    final end = intervalEnd;
    if (end == null) return false;
    return end.isAfter(now);
  }

  static double? _parseDouble(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toDouble();
    final cleaned = v.toString().trim().replaceAll(',', '.');
    return double.tryParse(cleaned);
  }

  static int? _parseInt(dynamic v) {
    if (v == null) return null;
    if (v is int) return v;
    if (v is num) return v.round();
    return int.tryParse(v.toString().trim());
  }

  static DateTime? _parseLocalDateTime(dynamic v) {
    if (v == null) return null;
    final raw = v.toString().trim();
    if (raw.isEmpty) return null;
    // Format BMKG: "2026-12-03 18:00:00"
    final normalized = raw.contains('T') ? raw : raw.replaceFirst(' ', 'T');
    return DateTime.tryParse(normalized);
  }

  factory BmkgWeatherSlot.fromMap(Map<String, dynamic> map) {
    final rawDt = map['local_datetime']?.toString();
    final rawImg = map['image']?.toString().trim();
    final sanitizedImg = (rawImg != null && rawImg.isNotEmpty)
        ? rawImg.replaceAll(' ', '%20')
        : null;

    return BmkgWeatherSlot(
      localDateTime: _parseLocalDateTime(rawDt),
      rawLocalDateTime: rawDt,
      temperature: _parseDouble(map['t']),
      humidity: _parseDouble(map['hu']),
      weatherCode: _parseInt(map['weather']),
      weatherDesc: map['weather_desc']?.toString().trim(),
      windSpeed: _parseDouble(map['ws']),
      windDirection: map['wd']?.toString().trim(),
      cloudCover: _parseDouble(map['tcc']),
      visibilityText: map['vs_text']?.toString().trim(),
      imageUrl: sanitizedImg,
    );
  }

  Map<String, dynamic> toMap() => {
    'local_datetime': rawLocalDateTime ?? localDateTime?.toIso8601String(),
    't': temperature,
    'hu': humidity,
    'weather': weatherCode,
    'weather_desc': weatherDesc,
    'ws': windSpeed,
    'wd': windDirection,
    'tcc': cloudCover,
    'vs_text': visibilityText,
    'image': imageUrl,
  };
}

/// Ringkasan cuaca harian untuk satu tanggal tertentu (suhu min/maks, kondisi dominan, daftar slot 3 jam).
class BmkgDailyForecast {
  final DateTime date;
  final List<BmkgWeatherSlot> slots;
  final double? minTemp;
  final double? maxTemp;
  final double? representativeTemp;
  final int? dominantWeatherCode;
  final String dominantWeatherDesc;
  final String? representativeImageUrl;
  final double? maxWindSpeed;
  final double? avgHumidity;

  const BmkgDailyForecast({
    required this.date,
    required this.slots,
    this.minTemp,
    this.maxTemp,
    this.representativeTemp,
    this.dominantWeatherCode,
    required this.dominantWeatherDesc,
    this.representativeImageUrl,
    this.maxWindSpeed,
    this.avgHumidity,
  });

  factory BmkgDailyForecast.fromSlots(
    DateTime date,
    List<BmkgWeatherSlot> daySlots,
  ) {
    final sorted = [...daySlots]
      ..sort(
        (a, b) => (a.localDateTime ?? date).compareTo(b.localDateTime ?? date),
      );

    double? minT;
    double? maxT;
    double? maxWs;
    double sumHu = 0;
    int huCount = 0;

    // Prioritaskan kondisi cuaca paling berat (petir > hujan lebat > hujan > berawan > cerah)
    // agar petani selalu waspada terhadap hujan pada hari itu.
    BmkgWeatherSlot? dominantSlot;
    int highestSeverity = -1;

    for (final s in sorted) {
      if (s.temperature != null) {
        minT = (minT == null || s.temperature! < minT) ? s.temperature : minT;
        maxT = (maxT == null || s.temperature! > maxT) ? s.temperature : maxT;
      }
      if (s.windSpeed != null) {
        maxWs = (maxWs == null || s.windSpeed! > maxWs) ? s.windSpeed : maxWs;
      }
      if (s.humidity != null) {
        sumHu += s.humidity!;
        huCount++;
      }
      final sev = _severityScore(s.weatherCode, s.weatherDesc);
      if (sev > highestSeverity) {
        highestSeverity = sev;
        dominantSlot = s;
      }
    }

    // Slot representatif untuk suhu sel kalender (pilih slot sekitar siang atau pertama)
    final midday = sorted.where(
      (s) =>
          s.localDateTime != null &&
          s.localDateTime!.hour >= 10 &&
          s.localDateTime!.hour <= 15,
    );
    final repSlot = midday.isNotEmpty
        ? midday.first
        : (sorted.isNotEmpty ? sorted.first : null);

    return BmkgDailyForecast(
      date: DateTime(date.year, date.month, date.day),
      slots: sorted,
      minTemp: minT,
      maxTemp: maxT,
      representativeTemp: repSlot?.temperature ?? maxT ?? minT,
      dominantWeatherCode: dominantSlot?.weatherCode ?? repSlot?.weatherCode,
      dominantWeatherDesc:
          dominantSlot?.weatherDesc ??
          repSlot?.weatherDesc ??
          'Tidak diketahui',
      representativeImageUrl: dominantSlot?.imageUrl ?? repSlot?.imageUrl,
      maxWindSpeed: maxWs,
      avgHumidity: huCount > 0 ? (sumHu / huCount) : null,
    );
  }

  static int _severityScore(int? code, String? desc) {
    final d = (desc ?? '').toLowerCase();
    if (code == 95 || code == 97 || d.contains('petir')) return 6;
    if (code == 63 || d.contains('lebat')) return 5;
    if (code == 61 || d.contains('sedang')) return 4;
    if (code == 60 || code == 80 || d.contains('hujan')) return 3;
    if (code == 45 || code == 10 || code == 5 || d.contains('kabut')) return 2;
    if (code == 3 || code == 4 || d.contains('berawan')) return 1;
    return 0;
  }
}

/// Bundel data cuaca lengkap yang disimpan di cache lokal.
class BmkgWeatherBundle {
  final String adm4Code;
  final DateTime fetchedAt;
  final BmkgLocation location;
  final List<BmkgWeatherSlot> slots;

  const BmkgWeatherBundle({
    required this.adm4Code,
    required this.fetchedAt,
    required this.location,
    required this.slots,
  });

  /// Mengambil hanya slot yang belum kedaluwarsa (hari ini dan seterusnya yang interval 3 jamnya belum lewat).
  List<BmkgWeatherSlot> activeSlotsAt(DateTime now) {
    final todayStart = DateTime(now.year, now.month, now.day);
    final filtered = slots.where((s) {
      final dt = s.localDateTime;
      if (dt == null) return false;
      final slotDay = DateTime(dt.year, dt.month, dt.day);
      if (slotDay.isBefore(todayStart)) return false;
      return s.isStillRelevantAt(now);
    }).toList();
    filtered.sort(
      (a, b) => (a.localDateTime ?? now).compareTo(b.localDateTime ?? now),
    );
    return filtered;
  }

  /// Apakah seluruh slot dalam cache sudah lewat (tidak punya prakiraan untuk hari ini dan seterusnya).
  bool isCompletelyExpiredAt(DateTime now) {
    return activeSlotsAt(now).isEmpty;
  }

  /// Apakah usia cache masih segar (< 3 jam).
  bool isFreshAt(
    DateTime now, {
    Duration ttl = const Duration(hours: AppConstants.bmkgCacheTtlHours),
  }) {
    final age = now.difference(fetchedAt);
    return !age.isNegative && age < ttl;
  }

  /// Mengelompokkan slot aktif berdasarkan tanggal (YYYY-MM-DD).
  Map<DateTime, BmkgDailyForecast> buildDailyForecastsAt(DateTime now) {
    final active = activeSlotsAt(now);
    final grouped = <DateTime, List<BmkgWeatherSlot>>{};
    for (final slot in active) {
      final dt = slot.localDateTime;
      if (dt == null) continue;
      final dayKey = DateTime(dt.year, dt.month, dt.day);
      grouped.putIfAbsent(dayKey, () => <BmkgWeatherSlot>[]).add(slot);
    }

    final result = <DateTime, BmkgDailyForecast>{};
    for (final entry in grouped.entries) {
      result[entry.key] = BmkgDailyForecast.fromSlots(entry.key, entry.value);
    }
    return result;
  }

  /// Parsing defensif dari respons JSON mentah API publik BMKG.
  factory BmkgWeatherBundle.fromApiJson(
    Map<String, dynamic> json, {
    required String adm4Code,
    required DateTime fetchedAt,
  }) {
    Map<String, dynamic>? lokasiMap;
    if (json['lokasi'] is Map) {
      lokasiMap = Map<String, dynamic>.from(json['lokasi'] as Map);
    }

    final parsedSlots = <BmkgWeatherSlot>[];
    final dataNode = json['data'];
    if (dataNode is List && dataNode.isNotEmpty) {
      final firstItem = dataNode.first;
      if (firstItem is Map) {
        final firstMap = Map<String, dynamic>.from(firstItem);
        // Fallback lokasi dari data[0].lokasi bila root lokasi kosong
        if (lokasiMap == null && firstMap['lokasi'] is Map) {
          lokasiMap = Map<String, dynamic>.from(firstMap['lokasi'] as Map);
        }

        final cuacaNode = firstMap['cuaca'];
        if (cuacaNode is List) {
          for (final dayEntry in cuacaNode) {
            if (dayEntry is List) {
              for (final slotEntry in dayEntry) {
                if (slotEntry is Map) {
                  parsedSlots.add(
                    BmkgWeatherSlot.fromMap(
                      Map<String, dynamic>.from(slotEntry),
                    ),
                  );
                }
              }
            } else if (dayEntry is Map) {
              // Defensif apabila BMKG sewaktu-waktu mengembalikan list datar
              parsedSlots.add(
                BmkgWeatherSlot.fromMap(Map<String, dynamic>.from(dayEntry)),
              );
            }
          }
        }
      }
    }

    parsedSlots.sort(
      (a, b) => (a.localDateTime ?? DateTime(1970)).compareTo(
        b.localDateTime ?? DateTime(1970),
      ),
    );

    return BmkgWeatherBundle(
      adm4Code: adm4Code,
      fetchedAt: fetchedAt,
      location: BmkgLocation.fromMap(lokasiMap),
      slots: parsedSlots,
    );
  }

  Map<String, dynamic> toCacheMap() => {
    'adm4Code': adm4Code,
    'fetchedAt': fetchedAt.toIso8601String(),
    'location': location.toMap(),
    'slots': slots.map((s) => s.toMap()).toList(),
  };

  factory BmkgWeatherBundle.fromCacheMap(Map<String, dynamic> map) {
    final adm4 =
        map['adm4Code']?.toString().trim() ?? AppConstants.bmkgAdm4Code;
    final fetchedAt =
        DateTime.tryParse(map['fetchedAt']?.toString() ?? '') ??
        DateTime.fromMillisecondsSinceEpoch(0);
    final location = map['location'] is Map
        ? BmkgLocation.fromMap(Map<String, dynamic>.from(map['location'] as Map))
        : const BmkgLocation();

    final slots = <BmkgWeatherSlot>[];
    final rawSlots = map['slots'];
    if (rawSlots is List) {
      for (final item in rawSlots) {
        if (item is Map) {
          slots.add(BmkgWeatherSlot.fromMap(Map<String, dynamic>.from(item)));
        }
      }
    }

    return BmkgWeatherBundle(
      adm4Code: adm4,
      fetchedAt: fetchedAt,
      location: location,
      slots: slots,
    );
  }
}
