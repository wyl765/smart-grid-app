import 'package:material_ui/material_ui.dart';

abstract final class AdventureColors {
  static const cream = Color(0xFFFFF8E8);
  static const ink = Color(0xFF24344A);
  static const coral = Color(0xFFFF7B6B);
  static const coralDark = Color(0xFFE75F55);
  static const teal = Color(0xFF48B8A0);
  static const sky = Color(0xFF72B9E8);
  static const sunshine = Color(0xFFFFCE5C);
  static const violet = Color(0xFF9C87D5);
  static const mint = Color(0xFFC9EDDC);
  static const peach = Color(0xFFFFD7C6);
  static const lavender = Color(0xFFE1D9F7);
  static const blueMist = Color(0xFFD8ECF8);
  static const paper = Color(0xFFFFFDF7);
  static const line = Color(0xFF41516A);

  static const cageFills = <Color>[
    Color(0xFFFFE6D8),
    Color(0xFFDDF2E8),
    Color(0xFFE5E0F7),
    Color(0xFFDDEFFC),
    Color(0xFFFFF0C9),
    Color(0xFFF9E0EA),
  ];
}

abstract final class AppTheme {
  static ThemeData get light {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: AdventureColors.coral,
          brightness: Brightness.light,
          surface: AdventureColors.paper,
        ).copyWith(
          primary: AdventureColors.coral,
          secondary: AdventureColors.teal,
          tertiary: AdventureColors.sunshine,
          onPrimary: Colors.white,
          onSurface: AdventureColors.ink,
          outline: const Color(0xFFD5CDBE),
        );

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AdventureColors.cream,
      fontFamilyFallback: const [
        'PingFang SC',
        'Microsoft YaHei',
        'Noto Sans CJK SC',
      ],
    );

    return base.copyWith(
      textTheme: base.textTheme.copyWith(
        displaySmall: const TextStyle(
          color: AdventureColors.ink,
          fontSize: 36,
          fontWeight: FontWeight.w900,
          height: 1.08,
          letterSpacing: -1,
        ),
        headlineMedium: const TextStyle(
          color: AdventureColors.ink,
          fontSize: 26,
          fontWeight: FontWeight.w900,
          height: 1.12,
        ),
        titleLarge: const TextStyle(
          color: AdventureColors.ink,
          fontSize: 20,
          fontWeight: FontWeight.w800,
        ),
        titleMedium: const TextStyle(
          color: AdventureColors.ink,
          fontWeight: FontWeight.w800,
        ),
        bodyLarge: const TextStyle(
          color: AdventureColors.ink,
          fontSize: 16,
          height: 1.45,
          fontWeight: FontWeight.w600,
        ),
        bodyMedium: const TextStyle(
          color: AdventureColors.ink,
          fontSize: 14,
          height: 1.4,
          fontWeight: FontWeight.w500,
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: AdventureColors.ink,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: AdventureColors.ink,
          fontSize: 20,
          fontWeight: FontWeight.w900,
        ),
      ),
      cardTheme: CardThemeData(
        color: AdventureColors.paper,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(26),
          side: const BorderSide(color: Color(0xFFFFF0D8), width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 54),
          backgroundColor: AdventureColors.coral,
          foregroundColor: Colors.white,
          textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(56, 50),
          foregroundColor: AdventureColors.ink,
          side: const BorderSide(color: Color(0xFFE9DEC9), width: 1.5),
          textStyle: const TextStyle(fontWeight: FontWeight.w800),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? Colors.white
              : const Color(0xFF9AA3AF),
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AdventureColors.teal
              : const Color(0xFFE1E3E7),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AdventureColors.paper,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AdventureColors.paper,
        modalBackgroundColor: AdventureColors.paper,
        showDragHandle: true,
      ),
    );
  }
}

class AdventureBackground extends StatelessWidget {
  const AdventureBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AdventureColors.cream,
        gradient: RadialGradient(
          center: Alignment.topRight,
          radius: 1.2,
          colors: [Color(0xFFFFE8D9), AdventureColors.cream],
        ),
      ),
      child: CustomPaint(painter: _DoodlePainter(), child: child),
    );
  }
}

class _DoodlePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AdventureColors.sunshine.withValues(alpha: 0.18)
      ..style = PaintingStyle.fill;
    for (var index = 0; index < 8; index++) {
      final x = (index * 97.0 + 26) % size.width;
      final y = (index * 151.0 + 74) % size.height;
      canvas.drawCircle(Offset(x, y), index.isEven ? 8 : 4, paint);
    }
    final line = Paint()
      ..color = AdventureColors.teal.withValues(alpha: 0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final path = Path()
      ..moveTo(0, size.height * 0.72)
      ..quadraticBezierTo(
        size.width * 0.32,
        size.height * 0.66,
        size.width * 0.55,
        size.height * 0.75,
      )
      ..quadraticBezierTo(
        size.width * 0.76,
        size.height * 0.84,
        size.width,
        size.height * 0.74,
      );
    canvas.drawPath(path, line);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class PressableScale extends StatefulWidget {
  const PressableScale({super.key, required this.child, required this.onTap});

  final Widget child;
  final VoidCallback onTap;

  @override
  State<PressableScale> createState() => _PressableScaleState();
}

class _PressableScaleState extends State<PressableScale> {
  var _pressed = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapCancel: () => setState(() => _pressed = false),
        onTapUp: (_) {
          setState(() => _pressed = false);
          widget.onTap();
        },
        child: AnimatedScale(
          scale: _pressed ? 0.97 : 1,
          curve: Curves.easeOutBack,
          duration: const Duration(milliseconds: 140),
          child: widget.child,
        ),
      ),
    );
  }
}
