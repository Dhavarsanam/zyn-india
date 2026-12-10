import 'package:latlong2/latlong.dart';

/// Approximate centre points for the cities and localities used in the app.
/// Ads only ever show an area circle, never an exact address.
const _cityCoords = <String, LatLng>{
  'Chennai': LatLng(13.0827, 80.2707),
  'Coimbatore': LatLng(11.0168, 76.9558),
  'Madurai': LatLng(9.9252, 78.1198),
  'Tiruchirappalli': LatLng(10.7905, 78.7047),
  'Salem': LatLng(11.6643, 78.1460),
  'Bengaluru': LatLng(12.9716, 77.5946),
  'Hyderabad': LatLng(17.3850, 78.4867),
  'Kochi': LatLng(9.9312, 76.2673),
  'Mumbai': LatLng(19.0760, 72.8777),
  'Delhi': LatLng(28.6139, 77.2090),
};

const _areaCoords = <String, LatLng>{
  'anna nagar, chennai': LatLng(13.0850, 80.2101),
  'velachery, chennai': LatLng(12.9815, 80.2180),
  't nagar, chennai': LatLng(13.0418, 80.2341),
  'adyar, chennai': LatLng(13.0012, 80.2565),
  'tambaram, chennai': LatLng(12.9249, 80.1000),
  'omr, chennai': LatLng(12.9010, 80.2279),
  'nungambakkam, chennai': LatLng(13.0569, 80.2425),
  'porur, chennai': LatLng(13.0382, 80.1565),
  'besant nagar, chennai': LatLng(12.9990, 80.2668),
  'ambattur, chennai': LatLng(13.1143, 80.1548),
  'pallavaram, chennai': LatLng(12.9675, 80.1491),
  'kodambakkam, chennai': LatLng(13.0521, 80.2255),
  'rs puram, coimbatore': LatLng(11.0089, 76.9497),
  'gandhipuram, coimbatore': LatLng(11.0183, 76.9725),
  'saibaba colony, coimbatore': LatLng(11.0236, 76.9440),
  'kk nagar, madurai': LatLng(9.9286, 78.1440),
  'tallakulam, madurai': LatLng(9.9370, 78.1290),
  'thillai nagar, tiruchirappalli': LatLng(10.8270, 78.6830),
  'fairlands, salem': LatLng(11.6730, 78.1400),
  'kelambakkam, chennai': LatLng(12.7865, 80.2196),
  'sulur, coimbatore': LatLng(11.0247, 77.1255),
  'uthiramerur, kancheepuram': LatLng(12.6158, 79.7564),
  'thanjavur, thanjavur': LatLng(10.7870, 79.1378),
  'pollachi, coimbatore': LatLng(10.6589, 77.0085),
  'pappireddipatti, dharmapuri': LatLng(11.9149, 78.3693),
  'ambur, vellore': LatLng(12.7904, 78.7166),
  'melur, madurai': LatLng(10.0313, 78.3383),
};

/// Map point for an ad location like "Anna Nagar, Chennai" or
/// "Chennai, Tamil Nadu". Unknown localities fall back to the city centre.
({LatLng point, bool exactArea})? locate(String location) {
  final key = location.trim().toLowerCase();
  final area = _areaCoords[key];
  if (area != null) return (point: area, exactArea: true);
  for (final part in location.split(',').map((s) => s.trim())) {
    final city = _cityCoords[part];
    if (city != null) return (point: city, exactArea: false);
  }
  return null;
}

const _distance = Distance();

/// Straight-line distance in km.
double distanceKm(LatLng a, LatLng b) =>
    _distance.as(LengthUnit.Meter, a, b) / 1000;

/// Centre of a city entry like "Chennai, Tamil Nadu".
LatLng? cityPoint(String city) => locate(city)?.point;

/// The app city ("Chennai, Tamil Nadu" …) closest to [p].
String nearestCity(LatLng p, List<String> cities) {
  var best = cities.first;
  var bestKm = double.infinity;
  for (final c in cities) {
    final cp = cityPoint(c);
    if (cp == null) continue;
    final d = distanceKm(p, cp);
    if (d < bestKm) {
      bestKm = d;
      best = c;
    }
  }
  return best;
}

/// "800 m", "4.5 km", "120 km".
String formatDistance(double km) {
  if (km < 1) return '${(km * 1000 / 100).round() * 100} m';
  if (km < 10) return '${km.toStringAsFixed(1)} km';
  return '${km.round()} km';
}
