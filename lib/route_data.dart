import 'dart:math' as math;

import 'package:latlong2/latlong.dart' show LatLng;

/// One place where sumos stop. Change names or positions in [srinagarRoute].
class Stop {
  const Stop(this.name, this.lat, this.lng, {this.isMain = false});

  final String name;
  final double lat;
  final double lng;

  /// Main stops always show their name on the map.
  final bool isMain;
}

/// A road path plus the stops along it. Distances are metres from the start.
class SumoRoute {
  SumoRoute._(this.stops, this.path, this._metersAtPoint, this.stopMeters);

  factory SumoRoute({required List<Stop> stops, required String encodedPath}) {
    final path = decodePath(encodedPath);
    final meters = <double>[0];
    for (var i = 1; i < path.length; i++) {
      meters.add(meters.last + metersBetween(path[i - 1], path[i]));
    }
    final stopMeters = [
      for (final stop in stops) _metersNearest(stop, path, meters),
    ];
    return SumoRoute._(stops, path, meters, stopMeters);
  }

  final List<Stop> stops;
  final List<LatLng> path;
  final List<double> _metersAtPoint;

  /// How far along the road each stop is, in the same order as [stops].
  final List<double> stopMeters;

  double get length => _metersAtPoint.last;

  /// The map position a given distance along the road.
  LatLng pointAt(double meters) {
    if (meters <= 0) return path.first;
    if (meters >= length) return path.last;
    var low = 0;
    var high = path.length - 1;
    while (high - low > 1) {
      final middle = (low + high) ~/ 2;
      if (_metersAtPoint[middle] <= meters) {
        low = middle;
      } else {
        high = middle;
      }
    }
    final span = _metersAtPoint[high] - _metersAtPoint[low];
    final t = span == 0 ? 0.0 : (meters - _metersAtPoint[low]) / span;
    final a = path[low];
    final b = path[high];
    return LatLng(
      a.latitude + (b.latitude - a.latitude) * t,
      a.longitude + (b.longitude - a.longitude) * t,
    );
  }

  static double _metersNearest(
    Stop stop,
    List<LatLng> path,
    List<double> meters,
  ) {
    final shrink = math.cos(stop.lat * math.pi / 180);
    var best = double.infinity;
    var result = 0.0;
    for (var i = 1; i < path.length; i++) {
      final ax = (path[i - 1].longitude - stop.lng) * shrink;
      final ay = path[i - 1].latitude - stop.lat;
      final dx = (path[i].longitude - path[i - 1].longitude) * shrink;
      final dy = path[i].latitude - path[i - 1].latitude;
      final size = dx * dx + dy * dy;
      final t = size == 0
          ? 0.0
          : (-(ax * dx + ay * dy) / size).clamp(0.0, 1.0).toDouble();
      final x = ax + dx * t;
      final y = ay + dy * t;
      final distance = x * x + y * y;
      if (distance < best) {
        best = distance;
        result = meters[i - 1] + (meters[i] - meters[i - 1]) * t;
      }
    }
    return result;
  }
}

/// Straight-line distance between two points on Earth, in metres.
double metersBetween(LatLng a, LatLng b) {
  const rad = math.pi / 180;
  final sinLat = math.sin((b.latitude - a.latitude) * rad / 2);
  final sinLng = math.sin((b.longitude - a.longitude) * rad / 2);
  final h =
      sinLat * sinLat +
      math.cos(a.latitude * rad) *
          math.cos(b.latitude * rad) *
          sinLng *
          sinLng;
  return 2 * 6371000 * math.asin(math.sqrt(h));
}

/// Unpacks the compressed road line used by OpenStreetMap routing tools.
List<LatLng> decodePath(String encoded) {
  final points = <LatLng>[];
  var index = 0;
  var lat = 0;
  var lng = 0;

  int nextNumber() {
    var value = 0;
    var shift = 0;
    var chunk = 0;
    do {
      chunk = encoded.codeUnitAt(index) - 63;
      index++;
      value |= (chunk & 31) << shift;
      shift += 5;
    } while (chunk >= 32);
    return value.isOdd ? -(value ~/ 2) - 1 : value ~/ 2;
  }

  while (index < encoded.length) {
    lat += nextNumber();
    lng += nextNumber();
    points.add(LatLng(lat / 1e5, lng / 1e5));
  }
  return points;
}

/// Dargah (Hazratbal) to Exchange to Rangreth, about 18 km.
/// Road line: OpenStreetMap contributors.
final SumoRoute srinagarRoute = SumoRoute(
  stops: const [
    Stop('Dargah', 34.1274, 74.8418, isMain: true),
    Stop('NIT Srinagar', 34.1238, 74.8365),
    Stop('Saida Kadal', 34.1046, 74.8314),
    Stop('Rainawari', 34.0985, 74.8228),
    Stop('Khanyar', 34.0925, 74.8173),
    Stop('Munawarabad', 34.0800, 74.8200),
    Stop('Exchange', 34.0737, 74.8104, isMain: true),
    Stop('Jehangir Chowk', 34.0715, 74.8045),
    Stop('Rambagh', 34.0535, 74.8047),
    Stop('Barzulla', 34.0447, 74.8023),
    Stop('Sanat Nagar', 34.0290, 74.7982),
    Stop('Rawalpora', 34.0190, 74.7984),
    Stop('Rangreth', 33.9969, 74.7900, isMain: true),
  ],
  encodedPath:
      r'gohoEcpxgMrCxQbHdGnGxDdPzEb_@{BvMqCvE_CpBItARzMhK|WvQlAnAbAfMe@nFVnF'
      r'h@pDdE`RnBvDlA~@`ANjC_@hEGdM}CXJp@h@pA`CxDxB~YjLNZm@jBWdCiAtBvF`DnE~'
      r'HpHaGbF_GpN{HxGiAdH^|OiCTlEhBrIjBzRN`ExDNr@bCjNbFnA~A|BbBp@aDXr@`FMj'
      r'BzL\h[^b@fChA`DPrTe@nH|@tExAnF`AnGZlN{@l\cKjKOtAf@vG~HdD`C`GIfJj@rH?'
      r'rNcE|DHvM~CrJzDvVxFzTtH|KxEbOHfDO~Ca@dDoAzAUnFd@nXeDrRa@jGmC|@GlE`A`'
      r'Af@lOpLzQzJdExEfCfBrNdGlFdDxP|G',
);
