import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'route_data.dart';

enum TripDirection { toRangreth, toDargah }

/// One sumo on the road.
///
/// [loop] is its place on the round trip: it grows from 0 (Dargah) to the
/// route length (Rangreth), then on to twice that length (back at Dargah).
class Sumo {
  Sumo(this.name, this.loop, {this.isMine = false});

  final String name;
  final bool isMine;
  double loop;
}

class Arrival {
  const Arrival(this.sumo, this.minutes);

  final Sumo sumo;
  final double minutes;
}

/// All live information in the app comes from here.
///
/// Right now it SIMULATES sumos and passengers. To go live later, keep the
/// same methods and fill them from a real database instead of [advance].
class LiveService extends ChangeNotifier {
  LiveService({int seed = 7}) : _random = math.Random(seed) {
    const startingSpots = [0.03, 0.17, 0.29, 0.43, 0.56, 0.68, 0.81, 0.92];
    for (var i = 0; i < startingSpots.length; i++) {
      sumos.add(Sumo('Sumo ${i + 1}', startingSpots[i] * loopLength));
    }
    for (final direction in TripDirection.values) {
      for (var i = 0; i < route.stops.length; i++) {
        if (canBoard(i, direction)) {
          _waiting[direction]![i] = _random.nextInt(6);
        }
      }
    }
  }

  /// The demo runs faster than real life so you can see things move.
  static const double demoSpeed = 10;

  /// Average city speed including stops: 20 km/h, in metres per second.
  static const double averageSpeed = 20 / 3.6;

  final SumoRoute route = srinagarRoute;
  final List<Sumo> sumos = [];
  final math.Random _random;
  final Map<TripDirection, List<int>> _waiting = {
    for (final direction in TripDirection.values)
      direction: List<int>.filled(srinagarRoute.stops.length, 0),
  };

  Timer? _timer;
  double _secondsToNextPassenger = 40;

  double get loopLength => route.length * 2;

  void start() {
    _timer ??= Timer.periodic(
      const Duration(milliseconds: 200),
      (_) => advance(0.2 * demoSpeed),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  // ---------------------------------------------------------------- places

  String destination(TripDirection direction) =>
      direction == TripDirection.toRangreth
      ? route.stops.last.name
      : route.stops.first.name;

  /// Nobody boards at the last stop of a trip.
  bool canBoard(int stop, TripDirection direction) =>
      direction == TripDirection.toRangreth
      ? stop < route.stops.length - 1
      : stop > 0;

  /// Stop numbers in the order a sumo reaches them.
  List<int> stopOrder(TripDirection direction) {
    final order = List<int>.generate(route.stops.length, (i) => i);
    return direction == TripDirection.toRangreth
        ? order
        : order.reversed.toList();
  }

  TripDirection directionOf(Sumo sumo) => sumo.loop < route.length
      ? TripDirection.toRangreth
      : TripDirection.toDargah;

  /// Metres from Dargah, whichever way the sumo is heading.
  double metersFromStart(Sumo sumo) =>
      sumo.loop <= route.length ? sumo.loop : loopLength - sumo.loop;

  double _loopPlace(int stop, TripDirection direction) =>
      direction == TripDirection.toRangreth
      ? route.stopMeters[stop]
      : loopLength - route.stopMeters[stop];

  double _tripEnd(TripDirection direction) =>
      direction == TripDirection.toRangreth ? route.length : loopLength;

  // ------------------------------------------------------------- arrivals

  /// Sumos on their way to a stop, soonest first.
  List<Arrival> arrivals(int stop, TripDirection direction) {
    final target = _loopPlace(stop, direction);
    final result = <Arrival>[];
    for (final sumo in sumos) {
      // A driver's own trip finishes at the last stop, it does not loop.
      if (sumo.isMine &&
          (tripDirection != direction || target < sumo.loop)) {
        continue;
      }
      final distance = (target - sumo.loop) % loopLength;
      result.add(Arrival(sumo, distance / averageSpeed / 60));
    }
    result.sort((a, b) => a.minutes.compareTo(b.minutes));
    return result;
  }

  // ----------------------------------------------------------- passengers

  int? myStop;
  TripDirection? myDirection;

  /// True once a sumo has reached the stop where I am waiting.
  bool sumoIsHere = false;

  bool isWaitingAt(int stop, TripDirection direction) =>
      myStop == stop && myDirection == direction;

  int waitingAt(int stop, TripDirection direction) =>
      _waiting[direction]![stop] + (isWaitingAt(stop, direction) ? 1 : 0);

  void startWaiting(int stop, TripDirection direction) {
    if (!canBoard(stop, direction)) return;
    myStop = stop;
    myDirection = direction;
    sumoIsHere = false;
    notifyListeners();
  }

  void stopWaiting() {
    myStop = null;
    myDirection = null;
    sumoIsHere = false;
    notifyListeners();
  }

  void keepWaiting() {
    sumoIsHere = false;
    notifyListeners();
  }

  // --------------------------------------------------------------- driver

  Sumo? mySumo;
  TripDirection? tripDirection;

  /// The direction of the trip that just reached its last stop, if any.
  TripDirection? finishedTrip;

  void startTrip(TripDirection direction) {
    if (mySumo != null) return;
    final sumo = Sumo(
      'Your sumo',
      direction == TripDirection.toRangreth ? 0 : route.length,
      isMine: true,
    );
    mySumo = sumo;
    tripDirection = direction;
    finishedTrip = null;
    sumos.add(sumo);
    _pickUp(stopOrder(direction).first, direction);
    notifyListeners();
  }

  void endTrip() {
    final sumo = mySumo;
    if (sumo == null) return;
    sumos.remove(sumo);
    mySumo = null;
    tripDirection = null;
    notifyListeners();
  }

  /// Stops the driver has not reached yet, in order. All stops if not driving.
  List<int> stopsAhead(TripDirection direction) {
    final order = stopOrder(direction);
    final sumo = mySumo;
    if (sumo == null || tripDirection != direction) return order;
    return [
      for (final stop in order)
        if (_loopPlace(stop, direction) > sumo.loop) stop,
    ];
  }

  int passengersAhead(TripDirection direction) {
    var total = 0;
    for (final stop in stopsAhead(direction)) {
      total += waitingAt(stop, direction);
    }
    return total;
  }

  double minutesForMe(int stop) {
    final sumo = mySumo;
    final direction = tripDirection;
    if (sumo == null || direction == null) return 0;
    final distance = _loopPlace(stop, direction) - sumo.loop;
    return math.max(0, distance) / averageSpeed / 60;
  }

  // ----------------------------------------------------------- simulation

  /// Moves the demo forward by a number of seconds.
  void advance(double seconds) {
    final move = averageSpeed * seconds;
    for (final sumo in List<Sumo>.of(sumos)) {
      for (final direction in TripDirection.values) {
        if (sumo.isMine && direction != tripDirection) continue;
        for (var stop = 0; stop < route.stops.length; stop++) {
          final distance =
              (_loopPlace(stop, direction) - sumo.loop) % loopLength;
          if (distance > 0 && distance <= move) _pickUp(stop, direction);
        }
      }
      if (sumo.isMine && sumo.loop + move >= _tripEnd(tripDirection!)) {
        finishedTrip = tripDirection;
        sumos.remove(sumo);
        mySumo = null;
        tripDirection = null;
      } else {
        sumo.loop = (sumo.loop + move) % loopLength;
      }
    }
    _secondsToNextPassenger -= seconds;
    while (_secondsToNextPassenger <= 0) {
      _secondsToNextPassenger += 40;
      _addPassenger();
    }
    notifyListeners();
  }

  void _addPassenger() {
    final direction = TripDirection.values[_random.nextInt(2)];
    final stop = _random.nextInt(route.stops.length);
    if (canBoard(stop, direction) && _waiting[direction]![stop] < 12) {
      _waiting[direction]![stop]++;
    }
  }

  void _pickUp(int stop, TripDirection direction) {
    if (!canBoard(stop, direction)) return;
    final waiting = _waiting[direction]!;
    waiting[stop] -= math.min(waiting[stop], 2 + _random.nextInt(5));
    if (isWaitingAt(stop, direction)) sumoIsHere = true;
  }
}
