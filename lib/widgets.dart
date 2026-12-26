import 'package:material_ui/material_ui.dart';

import 'live_service.dart';

class AppColors {
  static const ink = Color(0xFF12302E);
  static const lake = Color(0xFF0F6460);
  static const mist = Color(0xFFDCE9E6);
  static const paper = Color(0xFFF5F8F6);
  static const marigold = Color(0xFFF0AE45);
  static const chinar = Color(0xFFBF4128);
  static const muted = Color(0xFF55706D);
}

/// "Now", "4 min" or "1 hr 5 min".
String minutesText(double minutes) {
  if (minutes < 1) return 'Now';
  final whole = minutes.round();
  if (whole < 60) return '$whole min';
  final rest = whole % 60;
  return rest == 0 ? '${whole ~/ 60} hr' : '${whole ~/ 60} hr $rest min';
}

String peopleText(int count) => count == 1 ? '1 person' : '$count people';

/// Keeps pages comfortable to read on a wide computer screen.
class PageList extends StatelessWidget {
  const PageList({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ),
      ),
    );
  }
}

/// The dark card at the top of the passenger and driver screens.
class HeroCard extends StatelessWidget {
  const HeroCard({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.ink,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}

class HeroText extends StatelessWidget {
  const HeroText(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(color: AppColors.mist, fontSize: 16, height: 1.4),
    );
  }
}

class HeroNumber extends StatelessWidget {
  const HeroNumber(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 60,
          height: 1.15,
          fontWeight: FontWeight.w800,
          letterSpacing: -1.5,
        ),
      ),
    );
  }
}

class MainButton extends StatelessWidget {
  const MainButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: onPressed,
      icon: Icon(icon),
      label: Text(label),
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.marigold,
        foregroundColor: AppColors.ink,
        minimumSize: const Size.fromHeight(56),
        textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }
}

class SecondButton extends StatelessWidget {
  const SecondButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        foregroundColor: Colors.white,
        side: const BorderSide(color: Color(0xFF5C7F7B)),
        minimumSize: const Size.fromHeight(52),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }
}

/// Two big buttons to choose which way you are going.
class DirectionPicker extends StatelessWidget {
  const DirectionPicker({
    super.key,
    required this.service,
    required this.value,
    required this.onChanged,
  });

  final LiveService service;
  final TripDirection value;
  final ValueChanged<TripDirection>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: AppColors.mist,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          for (final direction in TripDirection.values)
            Expanded(child: _option(direction)),
        ],
      ),
    );
  }

  Widget _option(TripDirection direction) {
    final selected = direction == value;
    final change = onChanged;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? Colors.white : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: change == null ? null : () => change(direction),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
            child: Text(
              'To ${service.destination(direction)}',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                color: selected ? AppColors.ink : AppColors.muted,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The whole route as a line of stops, with sumos moving down it.
class RouteStrip extends StatelessWidget {
  const RouteStrip({
    super.key,
    required this.service,
    required this.direction,
    this.selectedStop,
    this.onStopTap,
    this.trailing,
  });

  final LiveService service;
  final TripDirection direction;
  final int? selectedStop;
  final ValueChanged<int>? onStopTap;
  final Widget? Function(int stop)? trailing;

  static const double rowHeight = 58;

  @override
  Widget build(BuildContext context) {
    final order = service.stopOrder(direction);
    return SizedBox(
      height: rowHeight * order.length,
      child: Stack(
        children: [
          Positioned(
            left: 23,
            top: rowHeight / 2,
            bottom: rowHeight / 2,
            width: 6,
            child: const DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.lake,
                borderRadius: BorderRadius.all(Radius.circular(3)),
              ),
            ),
          ),
          Column(children: [for (final stop in order) _row(stop)]),
          for (final sumo in service.sumos)
            if (service.directionOf(sumo) == direction)
              Positioned(
                left: 7,
                top: _sumoTop(sumo, order),
                child: IgnorePointer(child: SumoBadge(isMine: sumo.isMine)),
              ),
        ],
      ),
    );
  }

  Widget _row(int stop) {
    final selected = stop == selectedStop;
    final canChoose = onStopTap != null && service.canBoard(stop, direction);
    return SizedBox(
      height: rowHeight,
      child: Semantics(
        selected: selected,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: canChoose ? () => onStopTap!(stop) : null,
            child: Padding(
              padding: const EdgeInsets.only(left: 14, right: 12),
              child: Row(
                children: [
                  SizedBox(
                    width: 24,
                    child: Center(
                      child: Container(
                        width: selected ? 24 : 16,
                        height: selected ? 24 : 16,
                        decoration: BoxDecoration(
                          color: selected ? AppColors.chinar : Colors.white,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: selected ? Colors.white : AppColors.lake,
                            width: 4,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 22),
                  Expanded(
                    child: Text(
                      service.route.stops[stop].name,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 17,
                        color: AppColors.ink,
                        fontWeight:
                            selected || service.route.stops[stop].isMain
                            ? FontWeight.w700
                            : FontWeight.w400,
                      ),
                    ),
                  ),
                  ?trailing?.call(stop),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  double _sumoTop(Sumo sumo, List<int> order) {
    final here = service.metersFromStart(sumo);
    var row = 0.0;
    for (var i = 0; i < order.length - 1; i++) {
      final a = service.route.stopMeters[order[i]];
      final b = service.route.stopMeters[order[i + 1]];
      final part = (here - a) / (b - a);
      if (part >= 0) row = i + part.clamp(0.0, 1.0).toDouble();
    }
    return (row + 0.5) * rowHeight - SumoBadge.size / 2;
  }
}

class SumoBadge extends StatelessWidget {
  const SumoBadge({super.key, this.isMine = false, this.color});

  static const double size = 38;

  final bool isMine;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final background = isMine ? AppColors.chinar : color ?? AppColors.marigold;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: const [
          BoxShadow(
            color: Color(0x40000000),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Icon(
        Icons.airport_shuttle,
        size: 20,
        color: background == AppColors.marigold ? AppColors.ink : Colors.white,
      ),
    );
  }
}

class DemoNote extends StatelessWidget {
  const DemoNote({super.key});

  @override
  Widget build(BuildContext context) {
    return Text(
      'Demo: sumos and passenger numbers are simulated and move '
      '${LiveService.demoSpeed.round()} times faster than real life.',
      textAlign: TextAlign.center,
      style: const TextStyle(
        color: AppColors.muted,
        fontSize: 13,
        height: 1.4,
      ),
    );
  }
}
