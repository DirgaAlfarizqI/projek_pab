import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Tingkat kehati-hatian saran kegiatan di lahan jagung.
enum WeatherAdviceLevel { good, caution, warning }

/// Model hasil saran singkat kegiatan budidaya jagung berdasarkan cuaca BMKG.
class WeatherFarmingAdvice {
  final String title;
  final String message;
  final WeatherAdviceLevel level;
  final IconData icon;

  const WeatherFarmingAdvice({
    required this.title,
    required this.message,
    required this.level,
    required this.icon,
  });
}

/// Informasi visual ikon fallback lokal (Material Icons) untuk setiap kode cuaca BMKG.
class WeatherVisualInfo {
  final IconData icon;
  final Color color;

  const WeatherVisualInfo({required this.icon, required this.color});
}

/// Fungsi terpisah untuk menghasilkan saran singkat kegiatan di lahan jagung
/// berdasarkan kode cuaca BMKG (`weather`), deskripsi (`weather_desc`), angin, suhu, dan kelembapan.
/// Mudah diubah atau ditambah sesuai kebutuhan agronomi setempat.
WeatherFarmingAdvice getCornFarmingWeatherAdvice({
  int? weatherCode,
  String? weatherDesc,
  double? windSpeedKmh,
  double? temperatureC,
  double? humidityPct,
}) {
  final desc = (weatherDesc ?? '').toLowerCase();

  // 1. Hujan lebat / hujan petir (Kode BMKG: 63, 95, 97)
  if (weatherCode == 95 ||
      weatherCode == 97 ||
      weatherCode == 63 ||
      desc.contains('petir') ||
      desc.contains('lebat')) {
    return const WeatherFarmingAdvice(
      title: 'Tunda penyemprotan & pemupukan',
      message:
          'Berpotensi hujan lebat/petir. Tunda penyemprotan pestisida dan pemupukan, serta cek saluran drainase lahan jagung.',
      level: WeatherAdviceLevel.warning,
      icon: Icons.thunderstorm_outlined,
    );
  }

  // 2. Hujan ringan / sedang / lokal (Kode BMKG: 60, 61, 80)
  if (weatherCode == 60 ||
      weatherCode == 61 ||
      weatherCode == 80 ||
      desc.contains('hujan')) {
    return const WeatherFarmingAdvice(
      title: 'Hindari penyemprotan pestisida',
      message:
          'Berpotensi hujan. Tunda penyemprotan agar larutan tidak tercuci air hujan dan kurangi jadwal penyiraman.',
      level: WeatherAdviceLevel.caution,
      icon: Icons.umbrella_outlined,
    );
  }

  // 3. Angin kencang (>= 20 km/j)
  if (windSpeedKmh != null && windSpeedKmh >= 20) {
    return const WeatherFarmingAdvice(
      title: 'Waspada angin cukup kencang',
      message:
          'Hindari penyemprotan saat angin kencang agar kabut semprot tidak terbawa angin, dan periksa batang jagung muda.',
      level: WeatherAdviceLevel.caution,
      icon: Icons.air_rounded,
    );
  }

  // 4. Kabut / udara kabur / asap (Kode BMKG: 5, 10, 45)
  if (weatherCode == 5 ||
      weatherCode == 10 ||
      weatherCode == 45 ||
      desc.contains('kabut') ||
      desc.contains('asap') ||
      desc.contains('kabur')) {
    return const WeatherFarmingAdvice(
      title: 'Pantau kelembapan & penyakit daun',
      message:
          'Udara berkabut atau lembap. Periksa gejala jamur atau bulai pada daun jagung pada pagi hari.',
      level: WeatherAdviceLevel.caution,
      icon: Icons.foggy,
    );
  }

  // 5. Suhu panas terik (>= 34 °C)
  if (temperatureC != null && temperatureC >= 34) {
    return const WeatherFarmingAdvice(
      title: 'Siram pagi atau sore hari',
      message:
          'Suhu cukup terik. Jadwalkan penyiraman serta penyemprotan pada pagi atau sore agar tanaman tidak stres panas.',
      level: WeatherAdviceLevel.caution,
      icon: Icons.wb_sunny_outlined,
    );
  }

  // 6. Kelembapan sangat tinggi tanpa hujan (>= 90%)
  if (humidityPct != null && humidityPct >= 90) {
    return const WeatherFarmingAdvice(
      title: 'Kelembapan udara tinggi',
      message:
          'Cocok untuk penyiangan dan pemantauan hama/jamur. Lakukan pemupukan saat permukaan daun mulai kering.',
      level: WeatherAdviceLevel.good,
      icon: Icons.water_drop_outlined,
    );
  }

  // 7. Cerah / cerah berawan / berawan (Kode BMKG: 0, 1, 2, 3, 4)
  return const WeatherFarmingAdvice(
    title: 'Cuaca mendukung aktivitas lahan',
    message:
        'Kondisi aman untuk pemupukan, penyiangan gulma, dan penyemprotan pestisida pada pagi atau sore hari.',
    level: WeatherAdviceLevel.good,
    icon: Icons.eco_outlined,
  );
}

/// Fallback ikon cuaca lokal (Material Icons) berdasarkan kode `weather` atau `weather_desc` BMKG.
/// Selalu tersedia meski offline atau URL ikon BMKG tidak dapat dimuat.
WeatherVisualInfo getBmkgWeatherVisual(int? weatherCode, String? weatherDesc) {
  final desc = (weatherDesc ?? '').toLowerCase();

  if (weatherCode == 95 || weatherCode == 97 || desc.contains('petir')) {
    return const WeatherVisualInfo(
      icon: Icons.thunderstorm_rounded,
      color: AppTheme.dangerRed,
    );
  }
  if (weatherCode == 63 || desc.contains('lebat')) {
    return const WeatherVisualInfo(
      icon: Icons.cloudy_snowing,
      color: AppTheme.infoBlue,
    );
  }
  if (weatherCode == 60 ||
      weatherCode == 61 ||
      weatherCode == 80 ||
      desc.contains('hujan')) {
    return const WeatherVisualInfo(
      icon: Icons.water_drop_rounded,
      color: AppTheme.infoBlue,
    );
  }
  if (weatherCode == 45 ||
      weatherCode == 10 ||
      weatherCode == 5 ||
      desc.contains('kabut') ||
      desc.contains('asap') ||
      desc.contains('kabur')) {
    return const WeatherVisualInfo(
      icon: Icons.foggy,
      color: AppTheme.textSecondary,
    );
  }
  if (weatherCode == 3 || weatherCode == 4 || desc.contains('berawan tebal')) {
    return const WeatherVisualInfo(
      icon: Icons.cloud_rounded,
      color: AppTheme.textSecondary,
    );
  }
  if (weatherCode == 1 ||
      weatherCode == 2 ||
      desc.contains('cerah berawan') ||
      desc.contains('berawan')) {
    return const WeatherVisualInfo(
      icon: Icons.wb_cloudy_rounded,
      color: AppTheme.cornGold,
    );
  }
  if (weatherCode == 0 || desc.contains('cerah')) {
    return const WeatherVisualInfo(
      icon: Icons.wb_sunny_rounded,
      color: AppTheme.cornGold,
    );
  }
  return const WeatherVisualInfo(
    icon: Icons.wb_cloudy_outlined,
    color: AppTheme.primaryGreen,
  );
}
