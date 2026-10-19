import 'dart:convert';

import 'package:flutter/services.dart';

import '../domain/entities/ethiopian_location.dart';

class EthiopiaRegionOption {
  final String name;
  final List<EthiopiaCityOption> cities;

  const EthiopiaRegionOption({
    required this.name,
    required this.cities,
  });
}

class EthiopiaCityOption {
  final String name;
  final List<String> woredas;

  const EthiopiaCityOption({
    required this.name,
    required this.woredas,
  });
}

const ethiopiaRegions = [
  EthiopiaRegionOption(
    name: 'Addis Ababa',
    cities: [
      EthiopiaCityOption(name: 'Addis Ketema', woredas: ['1', '2', '3', '4', '5', '6', '7', '8', '9', '10']),
      EthiopiaCityOption(name: 'Akaky Kaliti', woredas: ['1', '2', '3', '4', '5', '6', '7', '8', '9', '10']),
      EthiopiaCityOption(name: 'Arada', woredas: ['1', '2', '3', '4', '5', '6', '7', '8', '9', '10']),
      EthiopiaCityOption(name: 'Bole', woredas: ['1', '2', '3', '4', '5', '6', '7', '8', '9', '10', '11', '12', '13', '14', '15']),
      EthiopiaCityOption(name: 'Gullele', woredas: ['1', '2', '3', '4', '5', '6', '7', '8', '9', '10']),
      EthiopiaCityOption(name: 'Kirkos', woredas: ['1', '2', '3', '4', '5', '6', '7', '8', '9', '10', '11']),
      EthiopiaCityOption(name: 'Kolfe Keranio', woredas: ['1', '2', '3', '4', '5', '6', '7', '8', '9', '10']),
      EthiopiaCityOption(name: 'Lemi Kura', woredas: ['1', '2', '3', '4', '5', '6', '7', '8', '9', '10']),
      EthiopiaCityOption(name: 'Lideta', woredas: ['1', '2', '3', '4', '5', '6', '7', '8', '9', '10']),
      EthiopiaCityOption(name: 'Nifas Silk-Lafto', woredas: ['1', '2', '3', '4', '5', '6', '7', '8', '9', '10', '11', '12']),
      EthiopiaCityOption(name: 'Yeka', woredas: ['1', '2', '3', '4', '5', '6', '7', '8', '9', '10', '11', '12', '13']),
    ],
  ),
  EthiopiaRegionOption(
    name: 'Afar',
    cities: [
      EthiopiaCityOption(name: 'Semera', woredas: ['Semera', 'Dubti', 'Logiya']),
      EthiopiaCityOption(name: 'Asayita', woredas: ['Asayita', 'Afambo']),
      EthiopiaCityOption(name: 'Awash', woredas: ['Awash Fentale', 'Gewane']),
    ],
  ),
  EthiopiaRegionOption(
    name: 'Amhara',
    cities: [
      EthiopiaCityOption(name: 'Bahir Dar', woredas: ['Bahir Dar', 'Bahir Dar Zuria']),
      EthiopiaCityOption(name: 'Gondar', woredas: ['Gondar', 'Gondar Zuria']),
      EthiopiaCityOption(name: 'Dessie', woredas: ['Dessie', 'Kombolcha']),
      EthiopiaCityOption(name: 'Debre Birhan', woredas: ['Debre Birhan', 'Basona Werana']),
      EthiopiaCityOption(name: 'Debre Markos', woredas: ['Debre Markos', 'Gozamin']),
    ],
  ),
  EthiopiaRegionOption(
    name: 'Benishangul-Gumuz',
    cities: [
      EthiopiaCityOption(name: 'Assosa', woredas: ['Assosa', 'Bambasi']),
      EthiopiaCityOption(name: 'Gilgel Beles', woredas: ['Beles', 'Dangur']),
      EthiopiaCityOption(name: 'Metekel', woredas: ['Pawe', 'Mandura']),
    ],
  ),
  EthiopiaRegionOption(
    name: 'Central Ethiopia',
    cities: [
      EthiopiaCityOption(name: 'Wolkite', woredas: ['Wolkite', 'Gubre']),
      EthiopiaCityOption(name: 'Hosaena', woredas: ['Hosaena', 'Lemo']),
      EthiopiaCityOption(name: 'Butajira', woredas: ['Butajira', 'Meskan']),
      EthiopiaCityOption(name: 'Sodo', woredas: ['Sodo', 'Sodo Zuria']),
    ],
  ),
  EthiopiaRegionOption(
    name: 'Dire Dawa',
    cities: [
      EthiopiaCityOption(
        name: 'Dire Dawa',
        woredas: ['Dire Dawa Urban', 'Dire Dawa Rural', 'Melka Jebdu'],
      ),
    ],
  ),
  EthiopiaRegionOption(
    name: 'Gambella',
    cities: [
      EthiopiaCityOption(name: 'Gambella', woredas: ['Gambella Zuria', 'Abobo']),
      EthiopiaCityOption(name: 'Itang', woredas: ['Itang Special']),
      EthiopiaCityOption(name: 'Agnuak', woredas: ['Gog', 'Jor']),
    ],
  ),
  EthiopiaRegionOption(
    name: 'Harari',
    cities: [
      EthiopiaCityOption(name: 'Harar', woredas: ['Amir Nur', 'Abadir', 'Shenkor']),
    ],
  ),
  EthiopiaRegionOption(
    name: 'Oromia',
    cities: [
      EthiopiaCityOption(name: 'Adama', woredas: ['Adama', 'Adama Zuria']),
      EthiopiaCityOption(name: 'Jimma', woredas: ['Jimma', 'Mana']),
      EthiopiaCityOption(name: 'Bishoftu', woredas: ['Bishoftu', 'Ada']),
      EthiopiaCityOption(name: 'Shashamane', woredas: ['Shashamane', 'Shala']),
      EthiopiaCityOption(name: 'Nekemte', woredas: ['Nekemte', 'Guto Gida']),
      EthiopiaCityOption(name: 'Ambo', woredas: ['Ambo', 'Ambo Zuria']),
      EthiopiaCityOption(name: 'Bale Robe', woredas: ['Robe', 'Goba']),
    ],
  ),
  EthiopiaRegionOption(
    name: 'Sidama',
    cities: [
      EthiopiaCityOption(name: 'Hawassa', woredas: ['Hawassa', 'Hawassa Zuria']),
      EthiopiaCityOption(name: 'Yirgalem', woredas: ['Yirgalem', 'Dale']),
      EthiopiaCityOption(name: 'Aleta Wondo', woredas: ['Aleta Wondo', 'Aleta Chuko']),
    ],
  ),
  EthiopiaRegionOption(
    name: 'Somali',
    cities: [
      EthiopiaCityOption(name: 'Jigjiga', woredas: ['Jigjiga', 'Jigjiga Zuria']),
      EthiopiaCityOption(name: 'Degehabur', woredas: ['Degehabur', 'Aware']),
      EthiopiaCityOption(name: 'Gode', woredas: ['Gode', 'Kelafo']),
      EthiopiaCityOption(name: 'Kebri Dehar', woredas: ['Kebri Dehar', 'Shilabo']),
    ],
  ),
  EthiopiaRegionOption(
    name: 'South Ethiopia',
    cities: [
      EthiopiaCityOption(name: 'Arba Minch', woredas: ['Arba Minch', 'Arba Minch Zuria']),
      EthiopiaCityOption(name: 'Jinka', woredas: ['Jinka', 'South Ari']),
      EthiopiaCityOption(name: 'Dilla', woredas: ['Dilla', 'Dilla Zuria']),
      EthiopiaCityOption(name: 'Sawla', woredas: ['Sawla', 'Gofa Zuria']),
    ],
  ),
  EthiopiaRegionOption(
    name: 'South West Ethiopia Peoples',
    cities: [
      EthiopiaCityOption(name: 'Bonga', woredas: ['Bonga', 'Gimbo']),
      EthiopiaCityOption(name: 'Mizan Aman', woredas: ['Mizan Aman', 'Debub Bench']),
      EthiopiaCityOption(name: 'Tepi', woredas: ['Tepi', 'Sheka']),
    ],
  ),
  EthiopiaRegionOption(
    name: 'Tigray',
    cities: [
      EthiopiaCityOption(name: 'Mekelle', woredas: ['Mekelle', 'Enderta']),
      EthiopiaCityOption(name: 'Adigrat', woredas: ['Adigrat', 'Ganta Afeshum']),
      EthiopiaCityOption(name: 'Axum', woredas: ['Axum', 'Laelay Maychew']),
      EthiopiaCityOption(name: 'Shire', woredas: ['Shire', 'Tahtay Koraro']),
    ],
  ),
];

List<EthiopianLocation> buildEthiopiaLocationOptions() {
  return [
    for (final region in ethiopiaRegions)
      for (final city in region.cities)
        for (final woreda in city.woredas)
          EthiopianLocation(
            country: 'Ethiopia',
            region: region.name,
            city: region.name == 'Addis Ababa' ? 'Addis Ababa' : city.name,
            subcity: city.name,
            woreda: woreda,
          ),
  ];
}

final ethiopiaLocationOptions = buildEthiopiaLocationOptions();

Future<List<EthiopiaRegionOption>> loadEthiopiaRegionsFromAsset() async {
  final rawJson = await rootBundle.loadString(
    'assets/data/ethiopia_admin_hierarchy.json',
  );
  final decoded = jsonDecode(rawJson) as Map<String, Object?>;
  final regions = decoded['data'] as List<Object?>;

  return regions
      .map((item) => _regionFromJson(item as Map<String, Object?>))
      .where((region) => region.name != 'Contested')
      .toList(growable: false);
}

EthiopiaRegionOption _regionFromJson(Map<String, Object?> json) {
  final zones = json['zone'] as List<Object?>? ?? const [];
  final regionName = _englishName(json);

  if (regionName == 'Addis Ababa') {
    final subcities = <EthiopiaCityOption>[];
    for (final zone in zones.cast<Map<String, Object?>>()) {
      final woredas = zone['woreda'] as List<Object?>? ?? const [];
      for (final item in woredas.cast<Map<String, Object?>>()) {
        final subcity = _addisSubcityName(_englishName(item));
        if (subcity.isEmpty) continue;
        subcities.add(EthiopiaCityOption(name: subcity, woredas: [subcity]));
      }
    }

    if (subcities.isNotEmpty) {
      return EthiopiaRegionOption(
        name: regionName,
        cities: subcities,
      );
    }
  }

  return EthiopiaRegionOption(
    name: regionName,
    cities: zones
        .map((item) => _cityFromJson(item as Map<String, Object?>))
        .where((city) => city.woredas.isNotEmpty)
        .toList(growable: false),
  );
}

EthiopiaCityOption _cityFromJson(Map<String, Object?> json) {
  final woredas = json['woreda'] as List<Object?>? ?? const [];
  return EthiopiaCityOption(
    name: _englishName(json),
    woredas: woredas
        .map((item) => _englishName(item as Map<String, Object?>))
        .where((name) => name.isNotEmpty)
        .toList(growable: false),
  );
}

String _englishName(Map<String, Object?> json) {
  final name = json['name'] as Map<String, Object?>? ?? const {};
  return (name['en'] as String? ?? name['local'] as String? ?? '').trim();
}

String _addisSubcityName(String value) {
  return value
      .replaceAll(RegExp(r'\s+Sub\s+City$', caseSensitive: false), '')
      .replaceAll('Akaki Kality', 'Akaky Kaliti')
      .replaceAll('Kolfe Keraniyo', 'Kolfe Keranio')
      .replaceAll('Gulele', 'Gullele')
      .replaceAll('Nifas Silk Lafto', 'Nifas Silk-Lafto')
      .trim();
}
