import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Estados expresivos de «Chasqui», la mascota vectorial de Huellas UIO.
///
/// La interfaz pública es independiente del motor de dibujo para permitir
/// cambiar la implementación interna (p. ej. a Rive) sin modificar pantallas.
enum MascotMood {
  /// Tranquilo: respiración suave, parpadeo y leve movimiento de cola/orejas.
  idle,

  /// Celebración: reporte enviado con éxito (RF07).
  happy,

  /// Curioso: foto sin animal (RF03) o esperando código de seguimiento.
  curious,

  /// En movimiento: rescatista en ruta (RF08).
  onRoute,

  /// Rescatado: alegría con corazón verde flotante (RF08).
  rescued,

  /// Descanso: caso cerrado (RF08).
  sleeping,

  /// Privacidad: cubre sus ojos con las patitas al escribir la contraseña.
  coveringEyes,

  /// Curiosidad: baja una patita para espiar cuando se muestra la contraseña.
  peeking,

  /// Empático: error, código no encontrado o caso descartado.
  sad,
}

/// Mascota vectorial animada nativa en Flutter (`CustomPainter` + `AnimationController`).
///
/// No agrega dependencias externas, pesa pocos kilobytes y respeta
/// `MediaQuery.disableAnimationsOf(context)`.
class HuellasMascot extends StatefulWidget {
  const HuellasMascot({
    super.key,
    this.mood = MascotMood.idle,
    this.size = 112,
    this.lookOffset = 0.0,
    this.showBackdrop = true,
  });

  final MascotMood mood;
  final double size;

  /// Dirección horizontal de la mirada: `-1.0` (izquierda) a `+1.0` (derecha).
  final double lookOffset;
  final bool showBackdrop;

  @override
  State<HuellasMascot> createState() => _HuellasMascotState();
}

class _HuellasMascotState extends State<HuellasMascot>
    with TickerProviderStateMixin {
  late final AnimationController _ambient = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  );
  late final AnimationController _transition = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
  );

  late _MascotPose _fromPose;
  late _MascotPose _toPose;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _fromPose = _MascotPose.forState(widget.mood, widget.lookOffset);
    _toPose = _fromPose;
    _transition.value = 1;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disable = MediaQuery.disableAnimationsOf(context);
    if (disable != _reduceMotion || (!_ambient.isAnimating && !disable)) {
      _reduceMotion = disable;
      if (_reduceMotion) {
        _ambient
          ..stop()
          ..value = 0;
        _transition.value = 1;
      } else {
        _ambient.repeat();
      }
    }
  }

  @override
  void didUpdateWidget(covariant HuellasMascot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mood != widget.mood ||
        oldWidget.lookOffset != widget.lookOffset) {
      final t = Curves.easeOutCubic.transform(_transition.value);
      _fromPose = _MascotPose.lerp(_fromPose, _toPose, t);
      _toPose = _MascotPose.forState(widget.mood, widget.lookOffset);
      if (_reduceMotion) {
        _fromPose = _toPose;
        _transition.value = 1;
      } else {
        _transition.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _ambient.dispose();
    _transition.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: SizedBox.square(
        dimension: widget.size,
        child: AnimatedBuilder(
          animation: Listenable.merge([_ambient, _transition]),
          builder: (context, _) {
            final t = Curves.easeOutCubic.transform(_transition.value);
            final pose = _MascotPose.lerp(_fromPose, _toPose, t);
            return CustomPaint(
              painter: _MascotPainter(
                mood: widget.mood,
                pose: pose,
                ambient: _reduceMotion ? 0.0 : _ambient.value,
                showBackdrop: widget.showBackdrop,
              ),
            );
          },
        ),
      ),
    );
  }
}

class _MascotPose {
  const _MascotPose({
    required this.headTilt,
    required this.leftPawRaise,
    required this.rightPawRaise,
    required this.earDroop,
    required this.lookOffset,
  });

  final double headTilt;
  final double leftPawRaise;
  final double rightPawRaise;
  final double earDroop;
  final double lookOffset;

  factory _MascotPose.forState(MascotMood mood, double lookOffset) {
    final look = lookOffset.clamp(-1.0, 1.0);
    return switch (mood) {
      MascotMood.idle => _MascotPose(
        headTilt: 0.0,
        leftPawRaise: 0.0,
        rightPawRaise: 0.0,
        earDroop: 0.0,
        lookOffset: look,
      ),
      MascotMood.happy || MascotMood.rescued => const _MascotPose(
        headTilt: -0.05,
        leftPawRaise: 0.0,
        rightPawRaise: 0.0,
        earDroop: -0.18,
        lookOffset: 0.0,
      ),
      MascotMood.curious => const _MascotPose(
        headTilt: 0.19,
        leftPawRaise: 0.0,
        rightPawRaise: 0.0,
        earDroop: -0.12,
        lookOffset: 0.25,
      ),
      MascotMood.onRoute => const _MascotPose(
        headTilt: -0.07,
        leftPawRaise: 0.0,
        rightPawRaise: 0.0,
        earDroop: -0.22,
        lookOffset: 0.45,
      ),
      MascotMood.sleeping => const _MascotPose(
        headTilt: 0.08,
        leftPawRaise: 0.0,
        rightPawRaise: 0.0,
        earDroop: 0.35,
        lookOffset: 0.0,
      ),
      MascotMood.coveringEyes => const _MascotPose(
        headTilt: 0.02,
        leftPawRaise: 1.0,
        rightPawRaise: 1.0,
        earDroop: 0.15,
        lookOffset: 0.0,
      ),
      MascotMood.peeking => const _MascotPose(
        headTilt: -0.06,
        leftPawRaise: 0.96,
        rightPawRaise: 0.42,
        earDroop: 0.02,
        lookOffset: 0.2,
      ),
      MascotMood.sad => const _MascotPose(
        headTilt: -0.09,
        leftPawRaise: 0.0,
        rightPawRaise: 0.0,
        earDroop: 0.55,
        lookOffset: 0.0,
      ),
    };
  }

  static _MascotPose lerp(_MascotPose a, _MascotPose b, double t) =>
      _MascotPose(
        headTilt: lerpDouble(a.headTilt, b.headTilt, t)!,
        leftPawRaise: lerpDouble(a.leftPawRaise, b.leftPawRaise, t)!,
        rightPawRaise: lerpDouble(a.rightPawRaise, b.rightPawRaise, t)!,
        earDroop: lerpDouble(a.earDroop, b.earDroop, t)!,
        lookOffset: lerpDouble(a.lookOffset, b.lookOffset, t)!,
      );
}

class _MascotPainter extends CustomPainter {
  const _MascotPainter({
    required this.mood,
    required this.pose,
    required this.ambient,
    required this.showBackdrop,
  });

  final MascotMood mood;
  final _MascotPose pose;
  final double ambient;
  final bool showBackdrop;

  static const _furMain = Color(0xFFD99B66);
  static const _furDark = Color(0xFF9E5D30);
  static const _furLight = Color(0xFFE8B584);
  static const _cream = Color(0xFFFFF6EA);
  static const _tagGold = Color(0xFFF4B856);
  static const _tongue = Color(0xFFE87A7A);
  static const _cheek = Color(0xFFF29A86);

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(size.width, size.height) / 120.0;
    canvas.save();
    canvas.scale(scale, scale);

    final phase = ambient * math.pi * 2;
    final breath = math.sin(phase);
    final bobY = switch (mood) {
      MascotMood.happy ||
      MascotMood.rescued => -math.sin(phase * 2).abs() * 3.8,
      MascotMood.onRoute => -math.sin(phase * 3).abs() * 4.2,
      MascotMood.sleeping => breath * 0.9,
      _ => breath * 1.4,
    };

    // Parpadeo breve natural cerca del final del ciclo.
    final blink =
        (mood == MascotMood.sleeping ||
            mood == MascotMood.happy ||
            mood == MascotMood.rescued)
        ? 0.0
        : (ambient > 0.86 && ambient < 0.94
              ? math.sin(((ambient - 0.86) / 0.08) * math.pi)
              : 0.0);

    // 1. Fondo circular suave
    if (showBackdrop) {
      _drawBackdrop(canvas);
    }

    // Recorta el cuerpo inferior dentro del círculo del badge cuando hay fondo.
    if (showBackdrop) {
      canvas.save();
      canvas.clipPath(
        Path()
          ..addOval(Rect.fromCircle(center: const Offset(60, 60), radius: 55)),
      );
    }

    // 2. Cola animada detrás del torso
    _drawTail(canvas, phase);

    // 3. Torso + pecho crema + pañoleta verde Huellas UIO + chapita dorada
    _drawBodyAndBandana(canvas, bobY * 0.35);

    if (showBackdrop) {
      canvas.restore();
    }

    // 4. Cabeza expresiva (orejas, rostro, hocico, ojos)
    canvas.save();
    canvas.translate(60, 56 + bobY);
    final ambientTilt = mood == MascotMood.onRoute
        ? math.sin(phase * 3) * 0.05
        : math.sin(phase) * 0.025;
    canvas.rotate(pose.headTilt + ambientTilt);
    _drawHead(canvas, phase, blink);
    canvas.restore();

    // 5. Patitas delanteras (descansando o cubriendo los ojos)
    _drawPaws(canvas, bobY);

    // 6. Micro-detalles de estado (corazón, ?, líneas de velocidad, zZ)
    _drawMoodProps(canvas, phase);

    canvas.restore();
  }

  void _drawBackdrop(Canvas canvas) {
    final (Color bg, Color border) = switch (mood) {
      MascotMood.happy ||
      MascotMood.rescued ||
      MascotMood.onRoute => (AppColors.leafSoft, AppColors.leafLine),
      MascotMood.curious => (AppColors.warm, AppColors.warmLine),
      MascotMood.sad => (AppColors.brickSoft, AppColors.brickLine),
      _ => (AppColors.forestSoft, AppColors.line),
    };

    const center = Offset(60, 60);
    canvas.drawCircle(center, 55, Paint()..color = bg);
    canvas.drawCircle(
      const Offset(46, 42),
      26,
      Paint()..color = Colors.white.withValues(alpha: 0.35),
    );
    canvas.drawCircle(
      center,
      54.5,
      Paint()
        ..color = border
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
  }

  void _drawTail(Canvas canvas, double phase) {
    final speed = switch (mood) {
      MascotMood.happy || MascotMood.rescued => 4.0,
      MascotMood.onRoute => 3.0,
      MascotMood.sleeping => 0.0,
      MascotMood.sad => 0.5,
      _ => 1.5,
    };
    final amp = switch (mood) {
      MascotMood.happy || MascotMood.rescued => 0.38,
      MascotMood.onRoute => 0.25,
      MascotMood.sleeping => 0.0,
      MascotMood.sad => 0.06,
      _ => 0.14,
    };
    final wag = math.sin(phase * speed) * amp;

    canvas.save();
    canvas.translate(84, 92);
    canvas.rotate(-0.45 + wag);
    final tailPath = Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(15, -6, 17, -20)
      ..quadraticBezierTo(11, -18, 6, -7)
      ..close();
    canvas.drawPath(tailPath, Paint()..color = _furDark);
    canvas.restore();
  }

  void _drawBodyAndBandana(Canvas canvas, double dy) {
    canvas.save();
    canvas.translate(0, dy);

    // Torso redondeado
    final bodyRect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(34, 76, 52, 42),
      const Radius.circular(AppTheme.cardRadius),
    );
    canvas.drawRRect(bodyRect, Paint()..color = _furMain);

    // Pecho crema suave
    canvas.drawOval(
      const Rect.fromLTWH(46, 84, 28, 28),
      Paint()..color = _cream,
    );

    // Pañoleta verde de marca (#17885A)
    final bandana = Path()
      ..moveTo(39, 80)
      ..quadraticBezierTo(60, 88, 81, 80)
      ..lineTo(66, 98)
      ..quadraticBezierTo(60, 102, 54, 98)
      ..close();
    canvas.drawPath(bandana, Paint()..color = AppColors.leaf);

    // Pliegue sutil superior de la pañoleta
    canvas.drawPath(
      Path()
        ..moveTo(41, 80)
        ..quadraticBezierTo(60, 86, 79, 80),
      Paint()
        ..color = const Color(0xFF106A46)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round,
    );

    // Chapita dorada redonda (pin/collar)
    canvas.drawCircle(const Offset(60, 96.5), 4.2, Paint()..color = _tagGold);
    canvas.drawCircle(
      const Offset(58.8, 95.3),
      1.1,
      Paint()..color = Colors.white.withValues(alpha: 0.7),
    );

    canvas.restore();
  }

  void _drawHead(Canvas canvas, double phase, double blink) {
    final earSwing = math.sin(phase) * 0.05;

    // Oreja izquierda (caída mestiza)
    canvas.save();
    canvas.translate(-22, -11);
    canvas.rotate(0.22 + pose.earDroop * 0.45 + earSwing);
    final leftEar = Path()
      ..moveTo(0, -2)
      ..cubicTo(-16, -4, -18, 18, -9, 24)
      ..cubicTo(-2, 27, 4, 15, 4, 4)
      ..close();
    canvas.drawPath(leftEar, Paint()..color = _furDark);
    canvas.restore();

    // Oreja derecha (un poco más despierta en curioso/feliz)
    canvas.save();
    canvas.translate(22, -11);
    final curiousPerk = mood == MascotMood.curious ? -0.35 : 0.0;
    canvas.rotate(-0.18 - pose.earDroop * 0.45 + curiousPerk - earSwing);
    final rightEar = Path()
      ..moveTo(0, -2)
      ..cubicTo(16, -4, 18, 17, 10, 23)
      ..cubicTo(2, 26, -4, 14, -4, 4)
      ..close();
    canvas.drawPath(rightEar, Paint()..color = _furDark);
    canvas.restore();

    // Cabeza redondeada
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: 56, height: 50),
      Paint()..color = _furMain,
    );

    // Mancha suave sobre el ojo izquierdo (toque mestizo criollo)
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(-12, -4), width: 20, height: 18),
      Paint()..color = _furLight.withValues(alpha: 0.55),
    );

    // Hocico crema redondeado
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, 10), width: 31, height: 22),
      Paint()..color = _cream,
    );

    // Mejillas rosadas en estados alegres
    if (mood == MascotMood.happy || mood == MascotMood.rescued) {
      final cheekPaint = Paint()..color = _cheek.withValues(alpha: 0.45);
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(-17, 7), width: 9, height: 5.5),
        cheekPaint,
      );
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(17, 7), width: 9, height: 5.5),
        cheekPaint,
      );
    }

    // Ojos
    _drawEyes(canvas, blink);

    // Nariz grafito con brillo
    final noseRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: const Offset(0, 4.5), width: 11.5, height: 8.2),
      const Radius.circular(4.2),
    );
    canvas.drawRRect(noseRect, Paint()..color = AppColors.ink);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(-2.1, 2.8), width: 3.2, height: 1.8),
      Paint()..color = Colors.white.withValues(alpha: 0.55),
    );

    // Boca según estado
    _drawMouth(canvas);
  }

  void _drawEyes(Canvas canvas, double blink) {
    final dx = pose.lookOffset * 2.6;
    const leftCenter = Offset(-11.5, -4.5);
    const rightCenter = Offset(11.5, -4.5);

    if (mood == MascotMood.happy || mood == MascotMood.rescued) {
      final arcPaint = Paint()
        ..color = AppColors.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round;
      for (final c in [leftCenter, rightCenter]) {
        final path = Path()
          ..moveTo(c.dx - 4.2, c.dy + 1.2)
          ..quadraticBezierTo(c.dx, c.dy - 4.2, c.dx + 4.2, c.dy + 1.2);
        canvas.drawPath(path, arcPaint);
      }
      return;
    }

    if (mood == MascotMood.sleeping) {
      final sleepPaint = Paint()
        ..color = AppColors.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round;
      for (final c in [leftCenter, rightCenter]) {
        final path = Path()
          ..moveTo(c.dx - 4.2, c.dy - 0.5)
          ..quadraticBezierTo(c.dx, c.dy + 3.4, c.dx + 4.2, c.dy - 0.5);
        canvas.drawPath(path, sleepPaint);
      }
      return;
    }

    final eyeScaleY = (1.0 - blink * 0.88).clamp(0.12, 1.0);
    for (final c in [leftCenter, rightCenter]) {
      final pos = Offset(c.dx + dx, c.dy);
      canvas.drawOval(
        Rect.fromCenter(center: pos, width: 7.4, height: 8.2 * eyeScaleY),
        Paint()..color = AppColors.ink,
      );
      if (eyeScaleY > 0.45) {
        canvas.drawCircle(
          Offset(pos.dx - 1.4, pos.dy - 1.8),
          1.6,
          Paint()..color = Colors.white,
        );
      }
    }

    // Cejas expresivas suaves en estado empático
    if (mood == MascotMood.sad) {
      final browPaint = Paint()
        ..color = _furDark
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        const Offset(-16, -10.5),
        const Offset(-8, -13),
        browPaint,
      );
      canvas.drawLine(const Offset(16, -10.5), const Offset(8, -13), browPaint);
    }
  }

  void _drawMouth(Canvas canvas) {
    final stroke = Paint()
      ..color = AppColors.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    if (mood == MascotMood.happy || mood == MascotMood.rescued) {
      // Sonrisa abierta + lengüita rosada
      final open = Path()
        ..moveTo(-6, 11)
        ..quadraticBezierTo(0, 18.5, 6, 11)
        ..close();
      canvas.drawPath(open, Paint()..color = AppColors.ink);
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(0, 15.6), width: 6.4, height: 5.5),
        Paint()..color = _tongue,
      );
      return;
    }

    if (mood == MascotMood.curious) {
      canvas.drawCircle(const Offset(0, 13.2), 2.5, stroke);
      return;
    }

    if (mood == MascotMood.sad) {
      final sadPath = Path()
        ..moveTo(-5, 14.2)
        ..quadraticBezierTo(0, 11.2, 5, 14.2);
      canvas.drawPath(sadPath, stroke);
      return;
    }

    // Sonrisa cálida clásica (w)
    final smile = Path()
      ..moveTo(-6.2, 11.2)
      ..quadraticBezierTo(-3, 14.8, 0, 11.8)
      ..quadraticBezierTo(3, 14.8, 6.2, 11.2);
    canvas.drawPath(smile, stroke);
  }

  void _drawPaws(Canvas canvas, double bobY) {
    void drawSinglePaw({required bool isLeft, required double raise}) {
      final baseX = isLeft ? 43.0 : 77.0;
      const baseY = 104.0;
      final targetX = isLeft ? 48.0 : 72.0;
      final targetY = 53.0 + bobY;

      final x = lerpDouble(baseX, targetX, raise)!;
      final y = lerpDouble(baseY, targetY, raise)!;
      final angle = lerpDouble(0.0, isLeft ? 0.25 : -0.25, raise)!;

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(angle);

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: 17, height: 15),
          const Radius.circular(8),
        ),
        Paint()..color = _furLight,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: 17, height: 15),
          const Radius.circular(8),
        ),
        Paint()
          ..color = _furDark.withValues(alpha: 0.45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );

      final toePaint = Paint()
        ..color = _furDark.withValues(alpha: 0.55)
        ..strokeWidth = 1.3
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        const Offset(-3.2, -3.5),
        const Offset(-3.2, 0.5),
        toePaint,
      );
      canvas.drawLine(
        const Offset(3.2, -3.5),
        const Offset(3.2, 0.5),
        toePaint,
      );

      canvas.restore();
    }

    drawSinglePaw(isLeft: true, raise: pose.leftPawRaise);
    drawSinglePaw(isLeft: false, raise: pose.rightPawRaise);
  }

  void _drawMoodProps(Canvas canvas, double phase) {
    if (mood == MascotMood.happy || mood == MascotMood.rescued) {
      final floatY = math.sin(phase * 2) * 3.0;
      _drawHeart(
        canvas,
        Offset(96, 26 + floatY),
        mood == MascotMood.rescued ? 9.5 : 8.0,
        AppColors.leaf,
      );
      if (mood == MascotMood.rescued) {
        _drawSparkle(canvas, Offset(24, 28 - floatY * 0.7), 5.5, _tagGold);
      }
      return;
    }

    if (mood == MascotMood.curious) {
      final floatY = math.sin(phase) * 2.2;
      final c = Offset(96, 25 + floatY);
      canvas.drawCircle(c, 10, Paint()..color = AppColors.terracotta);
      final q = TextPainter(
        text: const TextSpan(
          text: '?',
          style: TextStyle(
            color: Colors.white,
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      q.paint(canvas, Offset(c.dx - q.width / 2, c.dy - q.height / 2));
      return;
    }

    if (mood == MascotMood.onRoute) {
      final shift = (ambient * 12) % 12;
      final dashPaint = Paint()
        ..color = AppColors.leaf.withValues(alpha: 0.65)
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        Offset(12 - shift * 0.3, 46),
        Offset(22 - shift * 0.3, 46),
        dashPaint,
      );
      canvas.drawLine(
        Offset(9 - shift * 0.3, 55),
        Offset(20 - shift * 0.3, 55),
        dashPaint,
      );
      return;
    }

    if (mood == MascotMood.sleeping) {
      final rise = (ambient * 10) % 10;
      final alpha = (1.0 - rise / 10).clamp(0.25, 0.9);
      final z = TextPainter(
        text: TextSpan(
          text: 'z',
          style: TextStyle(
            color: AppColors.muted.withValues(alpha: alpha),
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      z.paint(canvas, Offset(92, 28 - rise));
    }
  }

  void _drawHeart(Canvas canvas, Offset center, double size, Color color) {
    final s = size / 10;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    final path = Path()
      ..moveTo(0, 3.2 * s)
      ..cubicTo(-5.5 * s, -1.2 * s, -6.2 * s, -6.2 * s, -2.6 * s, -6.2 * s)
      ..cubicTo(-0.8 * s, -6.2 * s, 0, -4.6 * s, 0, -3.5 * s)
      ..cubicTo(0, -4.6 * s, 0.8 * s, -6.2 * s, 2.6 * s, -6.2 * s)
      ..cubicTo(6.2 * s, -6.2 * s, 5.5 * s, -1.2 * s, 0, 3.2 * s)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
    canvas.restore();
  }

  void _drawSparkle(Canvas canvas, Offset center, double r, Color color) {
    final path = Path()
      ..moveTo(center.dx, center.dy - r)
      ..quadraticBezierTo(center.dx, center.dy, center.dx + r, center.dy)
      ..quadraticBezierTo(center.dx, center.dy, center.dx, center.dy + r)
      ..quadraticBezierTo(center.dx, center.dy, center.dx - r, center.dy)
      ..quadraticBezierTo(center.dx, center.dy, center.dx, center.dy - r)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _MascotPainter oldDelegate) =>
      oldDelegate.mood != mood ||
      oldDelegate.ambient != ambient ||
      oldDelegate.showBackdrop != showBackdrop ||
      oldDelegate.pose.headTilt != pose.headTilt ||
      oldDelegate.pose.leftPawRaise != pose.leftPawRaise ||
      oldDelegate.pose.rightPawRaise != pose.rightPawRaise ||
      oldDelegate.pose.earDroop != pose.earDroop ||
      oldDelegate.pose.lookOffset != pose.lookOffset;
}
