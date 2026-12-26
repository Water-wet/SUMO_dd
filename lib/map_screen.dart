import 'package:flutter_map/flutter_map.dart';
import 'package:material_ui/material_ui.dart';

import 'live_service.dart';
import 'widgets.dart';

/// Slides the route map up over the current screen.
void openRouteMap(
  BuildContext context, {
  required LiveService service,
  int? stop,
  TripDirection? direction,
  bool forDriver = false,
}) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (context) => MapScreen(
        service: service,
        stop: stop,
        direction: direction,
        forDriver: forDriver,
      ),
    ),
  );
}

class MapScreen extends StatefulWidget {
  const MapScreen({
    super.key,
    required this.service,
    this.stop,
    this.direction,
    this.forDriver = false,
  });

  final LiveService service;
  final int? stop;

  /// Only show sumos and passengers going this way. Null shows both ways.
  final TripDirection? direction;
  final bool forDriver;

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final MapController _map = MapController();
  late int _stop;

  LiveService get _service => widget.service;

  late final CameraFit _wholeRoute = CameraFit.bounds(
    bounds: LatLngBounds.fromPoints(_service.route.path),
    padding: const EdgeInsets.fromLTRB(48, 32, 48, 32),
  );

  @override
  void initState() {
    super.initState();
    final exchange = _service.route.stops.indexWhere(
      (stop) => stop.name == 'Exchange',
    );
    _stop = widget.stop ?? (exchange < 0 ? 0 : exchange);
  }

  @override
  void dispose() {
    _map.dispose();
    super.dispose();
  }

  void _zoom(double change) {
    final camera = _map.camera;
    _map.move(camera.center, (camera.zoom + change).clamp(10.0, 18.0));
  }

  List<TripDirection> get _directions {
    final only = widget.direction;
    return only == null ? TripDirection.values : [only];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Route map')),
      body: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                FlutterMap(
                  mapController: _map,
                  options: MapOptions(
                    initialCameraFit: _wholeRoute,
                    minZoom: 10,
                    maxZoom: 18,
                    backgroundColor: AppColors.mist,
                    interactionOptions: const InteractionOptions(
                      flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                    ),
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.example.sumo_live',
                    ),
                    PolylineLayer(
                      polylines: [
                        Polyline(
                          points: _service.route.path,
                          strokeWidth: 6,
                          color: AppColors.lake,
                          borderStrokeWidth: 3,
                          borderColor: Colors.white,
                        ),
                      ],
                    ),
                    ListenableBuilder(
                      listenable: _service,
                      builder: (context, child) => MarkerLayer(
                        markers: [
                          for (var i = 0; i < _service.route.stops.length; i++)
                            ..._stopMarkers(i),
                          for (final sumo in _service.sumos)
                            if (_directions.contains(
                              _service.directionOf(sumo),
                            ))
                              _sumoMarker(sumo),
                        ],
                      ),
                    ),
                  ],
                ),
                Positioned(
                  right: 12,
                  bottom: 4,
                  child: Column(
                    children: [
                      _MapButton(
                        icon: Icons.add,
                        label: 'Zoom in',
                        onPressed: () => _zoom(1),
                      ),
                      _MapButton(
                        icon: Icons.remove,
                        label: 'Zoom out',
                        onPressed: () => _zoom(-1),
                      ),
                      _MapButton(
                        icon: Icons.route,
                        label: 'Show whole route',
                        onPressed: () => _map.fitCamera(_wholeRoute),
                      ),
                    ],
                  ),
                ),
                const Positioned(
                  left: 0,
                  bottom: 0,
                  child: ColoredBox(
                    color: Color(0xCCFFFFFF),
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                      child: Text(
                        '© OpenStreetMap contributors',
                        style: TextStyle(fontSize: 12, color: AppColors.ink),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          ListenableBuilder(
            listenable: _service,
            builder: (context, child) => _stopPanel(),
          ),
        ],
      ),
    );
  }

  int _waitingTotal(int stop) {
    var total = 0;
    for (final direction in _directions) {
      total += _service.waitingAt(stop, direction);
    }
    return total;
  }

  List<Marker> _stopMarkers(int index) {
    final stop = _service.route.stops[index];
    final point = _service.route.pointAt(_service.route.stopMeters[index]);
    final selected = index == _stop;
    final count = widget.forDriver ? _waitingTotal(index) : 0;
    return [
      if (stop.isMain || selected)
        Marker(
          point: point,
          width: 160,
          height: 30,
          alignment: Alignment.centerRight,
          child: IgnorePointer(
            child: Padding(
              padding: const EdgeInsets.only(left: 22),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: selected ? AppColors.chinar : AppColors.ink,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    stop.name,
                    maxLines: 1,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      height: 1.2,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      Marker(
        point: point,
        width: 40,
        height: 40,
        child: Tooltip(
          message: stop.name,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() => _stop = index),
            child: Center(
              child: Container(
                width: count > 0 ? 28 : 18,
                height: count > 0 ? 28 : 18,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected ? AppColors.chinar : AppColors.ink,
                    width: selected ? 5 : 3,
                  ),
                ),
                child: count > 0
                    ? Text(
                        '$count',
                        style: const TextStyle(
                          color: AppColors.ink,
                          fontSize: 12,
                          height: 1,
                          fontWeight: FontWeight.w800,
                        ),
                      )
                    : null,
              ),
            ),
          ),
        ),
      ),
    ];
  }

  Marker _sumoMarker(Sumo sumo) {
    final toRangreth = _service.directionOf(sumo) == TripDirection.toRangreth;
    return Marker(
      point: _service.route.pointAt(_service.metersFromStart(sumo)),
      width: SumoBadge.size,
      height: SumoBadge.size,
      child: IgnorePointer(
        child: SumoBadge(
          isMine: sumo.isMine,
          color: toRangreth ? AppColors.marigold : AppColors.lake,
        ),
      ),
    );
  }

  Widget _stopPanel() {
    return Material(
      color: AppColors.paper,
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    _service.route.stops[_stop].name,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 8),
                  for (final direction in _directions) _arrivalRow(direction),
                  Text(
                    widget.forDriver
                        ? 'Numbers on the map show people waiting. '
                              'Tap a stop for details.'
                        : 'Tap any stop on the map to see its times.',
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _arrivalRow(TripDirection direction) {
    final canBoard = _service.canBoard(_stop, direction);
    final waiting = _service.waitingAt(_stop, direction);
    final String text;
    if (!canBoard) {
      text = 'Last stop';
    } else if (widget.forDriver) {
      text = waiting == 0 ? 'Nobody waiting' : '${peopleText(waiting)} waiting';
    } else {
      final next = _service.arrivals(_stop, direction).first;
      text = minutesText(next.minutes);
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          SumoBadge(
            color: direction == TripDirection.toRangreth
                ? AppColors.marigold
                : AppColors.lake,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'To ${_service.destination(direction)}',
              style: const TextStyle(fontSize: 17, color: AppColors.ink),
            ),
          ),
          Text(
            text,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _MapButton extends StatelessWidget {
  const _MapButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: IconButton.filled(
        tooltip: label,
        onPressed: onPressed,
        icon: Icon(icon),
        style: IconButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: AppColors.ink,
          minimumSize: const Size(48, 48),
          elevation: 3,
        ),
      ),
    );
  }
}
