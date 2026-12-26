import 'package:material_ui/material_ui.dart';

import 'driver_screen.dart';
import 'live_service.dart';
import 'map_screen.dart';
import 'passenger_screen.dart';
import 'widgets.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.service});

  final LiveService service;

  void _open(BuildContext context, Widget screen) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (context) => screen));
  }

  @override
  Widget build(BuildContext context) {
    final stops = service.route.stops;
    final mainStops = [
      for (final stop in stops)
        if (stop.isMain) stop.name,
    ];
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(
              height: 300,
              width: double.infinity,
              child: CustomPaint(
                painter: _ValleyPainter(),
                child: SafeArea(
                  bottom: false,
                  child: Center(
                    child: SizedBox(
                      width: 560,
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(24, 20, 24, 0),
                        child: Align(
                          alignment: Alignment.topLeft,
                          child: _Title(),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _Choice(
                        icon: Icons.hail,
                        title: 'I need a ride',
                        subtitle: 'See when the next sumo reaches your stop',
                        color: AppColors.marigold,
                        textColor: AppColors.ink,
                        onTap: () => _open(
                          context,
                          PassengerScreen(service: service),
                        ),
                      ),
                      const SizedBox(height: 14),
                      _Choice(
                        icon: Icons.airport_shuttle,
                        title: "I'm driving",
                        subtitle: 'See where passengers are waiting',
                        color: AppColors.lake,
                        textColor: Colors.white,
                        onTap: () =>
                            _open(context, DriverScreen(service: service)),
                      ),
                      const SizedBox(height: 14),
                      _Choice(
                        icon: Icons.map_outlined,
                        title: 'Route map',
                        subtitle: mainStops.join(' to '),
                        color: AppColors.mist,
                        textColor: AppColors.ink,
                        onTap: () => openRouteMap(context, service: service),
                      ),
                      const SizedBox(height: 24),
                      const DemoNote(),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Title extends StatelessWidget {
  const _Title();

  @override
  Widget build(BuildContext context) {
    return const Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Sumo Live',
          style: TextStyle(
            fontSize: 42,
            height: 1.1,
            letterSpacing: -1,
            fontWeight: FontWeight.w800,
            color: AppColors.ink,
          ),
        ),
        SizedBox(height: 4),
        Text(
          'Know when your sumo is coming.',
          style: TextStyle(fontSize: 17, color: AppColors.ink),
        ),
      ],
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.textColor,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final Color textColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Icon(icon, size: 36, color: textColor),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w700,
                        color: textColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(fontSize: 15, color: textColor),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: textColor),
            ],
          ),
        ),
      ),
    );
  }
}

/// Mountains above a lake, drawn in code so no image files are needed.
class _ValleyPainter extends CustomPainter {
  const _ValleyPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFC5DDDA), Color(0xFFF3F1E4)],
        ).createShader(Offset.zero & size),
    );
    canvas.drawCircle(
      Offset(w * 0.8, h * 0.36),
      24,
      Paint()..color = AppColors.marigold,
    );
    _ridge(canvas, size, const Color(0xFFA3C4C0), const [
      0.62, 0.50, 0.57, 0.42, 0.53, 0.47, 0.60, //
    ]);
    _ridge(canvas, size, const Color(0xFF5F938E), const [
      0.68, 0.63, 0.55, 0.65, 0.58, 0.67, 0.56, //
    ]);
    _ridge(canvas, size, const Color(0xFF2C6A66), const [
      0.70, 0.74, 0.68, 0.75, 0.71, 0.66, 0.73, //
    ]);
    canvas.drawRect(
      Rect.fromLTRB(0, h * 0.78, w, h),
      Paint()..color = AppColors.lake,
    );
    final ripple = Paint()
      ..color = const Color(0x40FFFFFF)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    const ripples = [
      [0.08, 0.84, 0.16],
      [0.40, 0.87, 0.10],
      [0.70, 0.83, 0.18],
      [0.22, 0.93, 0.12],
      [0.58, 0.95, 0.20],
    ];
    for (final r in ripples) {
      canvas.drawLine(
        Offset(w * r[0], h * r[1]),
        Offset(w * (r[0] + r[2]), h * r[1]),
        ripple,
      );
    }
  }

  void _ridge(Canvas canvas, Size size, Color color, List<double> heights) {
    final path = Path()..moveTo(0, size.height * 0.8);
    for (var i = 0; i < heights.length; i++) {
      path.lineTo(
        size.width * i / (heights.length - 1),
        size.height * heights[i],
      );
    }
    path
      ..lineTo(size.width, size.height * 0.8)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_ValleyPainter oldDelegate) => false;
}
