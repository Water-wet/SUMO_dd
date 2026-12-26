import 'package:flutter_application_1/live_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('stops are in order along the road', () {
    final meters = LiveService().route.stopMeters;
    for (var i = 1; i < meters.length; i++) {
      expect(meters[i], greaterThan(meters[i - 1]));
    }
  });

  test('a waiting passenger is told when a sumo arrives', () {
    final service = LiveService();
    service.startWaiting(6, TripDirection.toRangreth);
    final minutes = service.arrivals(6, TripDirection.toRangreth).first.minutes;
    service.advance(minutes * 60 + 1);
    expect(service.sumoIsHere, isTrue);
  });

  test('a driver trip ends at the last stop', () {
    final service = LiveService();
    service.startTrip(TripDirection.toRangreth);
    for (var i = 0; i < 60; i++) {
      service.advance(60);
    }
    expect(service.mySumo, isNull);
    expect(service.finishedTrip, TripDirection.toRangreth);
  });
}
