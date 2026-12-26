import 'package:material_ui/material_ui.dart';

import 'live_service.dart';
import 'map_screen.dart';
import 'widgets.dart';

class DriverScreen extends StatefulWidget {
  const DriverScreen({super.key, required this.service});

  final LiveService service;

  @override
  State<DriverScreen> createState() => _DriverScreenState();
}

class _DriverScreenState extends State<DriverScreen> {
  TripDirection _chosen = TripDirection.toRangreth;

  LiveService get _service => widget.service;

  void _openMap(TripDirection direction) {
    openRouteMap(
      context,
      service: _service,
      stop: _service.stopsAhead(direction).firstOrNull,
      direction: direction,
      forDriver: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("I'm driving")),
      body: ListenableBuilder(
        listenable: _service,
        builder: (context, child) {
          final driving = _service.mySumo != null;
          final direction = _service.tripDirection ?? _chosen;
          final ahead = _service.stopsAhead(direction);
          return PageList(
            children: [
              DirectionPicker(
                service: _service,
                value: direction,
                onChanged: driving
                    ? null
                    : (value) => setState(() => _chosen = value),
              ),
              const SizedBox(height: 16),
              HeroCard(
                children: driving
                    ? _drivingContent(direction, ahead)
                    : _readyContent(direction),
              ),
              const SizedBox(height: 28),
              const Text(
                'Who is waiting',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 8),
              RouteStrip(
                service: _service,
                direction: direction,
                trailing: (stop) => _WaitingBadge(
                  count: _service.waitingAt(stop, direction),
                  passed: !ahead.contains(stop),
                ),
              ),
              const SizedBox(height: 20),
              const DemoNote(),
            ],
          );
        },
      ),
    );
  }

  List<Widget> _readyContent(TripDirection direction) {
    final finished = _service.finishedTrip;
    return [
      if (finished != null) ...[
        HeroText(
          'Trip finished. You reached ${_service.destination(finished)}.',
        ),
        const SizedBox(height: 8),
      ],
      HeroText('Waiting for a sumo to ${_service.destination(direction)}'),
      HeroNumber(peopleText(_service.passengersAhead(direction))),
      const SizedBox(height: 18),
      MainButton(
        label: 'Start trip',
        icon: Icons.play_arrow,
        onPressed: () => _service.startTrip(direction),
      ),
      const SizedBox(height: 10),
      SecondButton(
        label: 'See route map',
        icon: Icons.map_outlined,
        onPressed: () => _openMap(direction),
      ),
    ];
  }

  List<Widget> _drivingContent(TripDirection direction, List<int> ahead) {
    final next = ahead.firstOrNull;
    return [
      if (next != null) ...[
        HeroText('Next stop in ${minutesText(_service.minutesForMe(next))}'),
        HeroNumber(_service.route.stops[next].name),
        HeroText(
          _service.canBoard(next, direction)
              ? '${peopleText(_service.waitingAt(next, direction))} '
                    'waiting there. '
                    '${_service.passengersAhead(direction)} in total ahead.'
              : 'This is your last stop',
        ),
      ],
      const SizedBox(height: 18),
      MainButton(
        label: 'See route map',
        icon: Icons.map_outlined,
        onPressed: () => _openMap(direction),
      ),
      const SizedBox(height: 10),
      SecondButton(
        label: 'End trip',
        icon: Icons.stop,
        onPressed: _service.endTrip,
      ),
    ];
  }
}

class _WaitingBadge extends StatelessWidget {
  const _WaitingBadge({required this.count, required this.passed});

  final int count;
  final bool passed;

  @override
  Widget build(BuildContext context) {
    if (passed) {
      return const Text(
        'Passed',
        style: TextStyle(fontSize: 15, color: AppColors.muted),
      );
    }
    if (count == 0) {
      return const Text(
        'Nobody',
        style: TextStyle(fontSize: 15, color: AppColors.muted),
      );
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.mist,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        peopleText(count),
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
        ),
      ),
    );
  }
}
