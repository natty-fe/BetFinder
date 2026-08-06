class EthiopianLocation {
  final String country;
  final String region;
  final String city;
  final String subcity;
  final String woreda;
  final double? latitude;
  final double? longitude;

  const EthiopianLocation({
    required this.country,
    required this.region,
    required this.city,
    required this.subcity,
    required this.woreda,
    this.latitude,
    this.longitude,
  });

  String get shortLabel => '$city, $subcity';

  String get fullLabel => '$country / $region / $city / $subcity / $woreda';

  EthiopianLocation copyWith({
    String? country,
    String? region,
    String? city,
    String? subcity,
    String? woreda,
    double? latitude,
    double? longitude,
  }) {
    return EthiopianLocation(
      country: country ?? this.country,
      region: region ?? this.region,
      city: city ?? this.city,
      subcity: subcity ?? this.subcity,
      woreda: woreda ?? this.woreda,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is EthiopianLocation &&
        other.country == country &&
        other.region == region &&
        other.city == city &&
        other.subcity == subcity &&
        other.woreda == woreda;
  }

  @override
  int get hashCode => Object.hash(country, region, city, subcity, woreda);
}
