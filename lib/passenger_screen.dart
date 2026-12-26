import 'package:material_ui/material_ui.dart';

import 'live_service.dart';
import 'map_screen.dart';
import 'widgets.dart';

class PassengerScreen extends StatefulWidget {
  const PassengerScreen({super.key, required this.service});

  final LiveService service;

  @override
  State<PassengerScreen> createState() => _PassengerScreenState();
}

class _PassengerScreenState extends State<PassengerScreen> {
  late TripDirection _direction;
  late int _stop;

  LiveService get _service => widget.service;

  @override
  void initState() {
    super.initState();
    _direction = _service.myDirection ?? TripDirection.toRangreth;
    final exchange = _service.route.stops.indexWhere(
      (stop) => stop.name == 'Exchange',
    );
    _stop = _service.myStop ?? (exchange < 0 ? 1 : exchange);
  }

  void _changeDirection(TripDirection direction) {
    setState(() {
      _direction = direction;
      if (!_service.canBoard(_stop, direction)) {
        _stop = _service.stopOrder(direction).first;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Find a sumo')),
      body: ListenableBuilder(
        listenable: _service,
        builder: (context, child) => PageList(
          children: [
            DirectionPicker(
              service: _service,
              value: _direction,
              onChanged: _changeDirection,
            ),
            const SizedBox(height: 16),
            HeroCard(children: _heroContent()),
            const SizedBox(height: 28),
            const Text(
              'Tap the stop where you are',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 8),
            RouteStrip(
              service: _service,
              direction: _direction,
              selectedStop: _stop,
              onStopTap: (stop) => setState(() => _stop = stop),
              trailing: (stop) => _service.canBoard(stop, _direction)
                  ? Text(
                      minutesText(
                        _service.arrivals(stop, _direction).first.minutes,
                      ),
                      style: const TextStyle(
                        fontSize: 15,
                        color: AppColors.muted,
                      ),
                    )
                  : const Text(
                      'Last stop',
                      style: TextStyle(fontSize: 15, color: AppColors.muted),
                    ),
            ),
            const SizedBox(height: 20),
            const DemoNote(),
          ],
        ),
      ),
    );
  }

  List<Widget> _heroContent() {
    final name = _service.route.stops[_stop].name;
    final waitingHere = _service.isWaitingAt(_stop, _direction);

    if (waitingHere && _service.sumoIsHere) {
      return [
        HeroText('At $name'),
        const HeroNumber('Sumo is here'),
        const SizedBox(height: 18),
        MainButton(
          label: 'I got on',
          icon: Icons.check,
          onPressed: _service.stopWaiting,
        ),
        const SizedBox(height: 10),
        SecondButton(
          label: "It was full, I'm still waiting",
          icon: Icons.refresh,
          onPressed: _service.keepWaiting,
        ),
      ];
    }

    final arrivals = _service.arrivals(_stop, _direction);
    final later = arrivals
        .skip(1)
        .take(2)
        .map((arrival) => minutesText(arrival.minutes))
        .join(' and ');
    final waiting = _service.waitingAt(_stop, _direction);
    return [
      HeroText('Next sumo at $name'),
      HeroNumber(minutesText(arrivals.first.minutes)),
      HeroText('Then $later'),
      const SizedBox(height: 4),
      HeroText(
        waiting == 0
            ? 'Nobody is waiting here yet'
            : waitingHere
            ? 'Drivers can see you. ${peopleText(waiting)} waiting here'
            : '${peopleText(waiting)} waiting here',
      ),
      const SizedBox(height: 18),
      if (waitingHere)
        MainButton(
          label: 'Stop waiting',
          icon: Icons.close,
          onPressed: _service.stopWaiting,
        )
      else
        MainButton(
          label: "I'm waiting here",
          icon: Icons.hail,
          onPressed: () => _service.startWaiting(_stop, _direction),
        ),
      const SizedBox(height: 10),
      SecondButton(
        label: 'See route map',
        icon: Icons.map_outlined,
        onPressed: () => openRouteMap(
          context,
          service: _service,
          stop: _stop,
          direction: _direction,
        ),
      ),
    ];
  }
}
