import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart' hide TextDirection;

class RetroColors {
  static const Color black = Color(0xff1a1a2e);
  static const Color dark = Color(0xff16213e);
  static const Color cream = Color(0xffFFF8E7);
  static const Color paper = Color(0xffFFFDF5);
  static const Color white = Color(0xffffffff);
  static const Color yellow = Color(0xffFFD93D);
  static const Color yellowDark = Color(0xffF0C000);
  static const Color orange = Color(0xffFF8C42);
  static const Color blue = Color(0xff4A90D9);
  static const Color blueDark = Color(0xff2563EB);
  static const Color blueLight = Color(0xff93C5FD);
  static const Color red = Color(0xffE74C3C);
  static const Color redLight = Color(0xffFF6B6B);
  static const Color green = Color(0xff27AE60);
  static const Color greenLight = Color(0xff6BCB77);
  static const Color teal = Color(0xff2DD4BF);
  static const Color purple = Color(0xff8B5CF6);
  static const Color gray = Color(0xffC0C0C0);
  static const Color grayDark = Color(0xff808080);
  static const Color grayLight = Color(0xffE8E8E8);
  static const Color bgRoot = Color(0xffE8E0D0);
}

class RetroTextStyles {
  static TextStyle pixel({
    double fontSize = 16,
    Color color = RetroColors.black,
    FontWeight fontWeight = FontWeight.normal,
  }) {
    return GoogleFonts.vt323(
      fontSize: fontSize,
      color: color,
      fontWeight: fontWeight,
    );
  }

  static TextStyle mono({
    double fontSize = 14,
    Color color = RetroColors.black,
    FontWeight fontWeight = FontWeight.normal,
    double? height,
  }) {
    return GoogleFonts.spaceMono(
      fontSize: fontSize,
      color: color,
      fontWeight: fontWeight,
      height: height,
    );
  }

  static TextStyle body({
    double fontSize = 14,
    Color color = RetroColors.black,
    FontWeight fontWeight = FontWeight.normal,
  }) {
    return GoogleFonts.outfit(
      fontSize: fontSize,
      color: color,
      fontWeight: fontWeight,
    );
  }
}

class RetroCard extends StatelessWidget {
  final Widget child;
  final Color backgroundColor;
  final double borderWidth;
  final Color borderColor;
  final double shadowOffset;
  final Color shadowColor;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;

  const RetroCard({
    super.key,
    required this.child,
    this.backgroundColor = RetroColors.paper,
    this.borderWidth = 3,
    this.borderColor = RetroColors.black,
    this.shadowOffset = 4,
    this.shadowColor = RetroColors.black,
    this.padding = const EdgeInsets.all(16),
    this.margin,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    Widget card = Container(
      margin: margin,
      decoration: BoxDecoration(
        color: backgroundColor,
        border: Border.all(color: borderColor, width: borderWidth),
        boxShadow: [
          BoxShadow(
            color: shadowColor,
            offset: Offset(shadowOffset, shadowOffset),
            blurRadius: 0,
          ),
        ],
      ),
      child: Padding(
        padding: padding,
        child: child,
      ),
    );

    if (onTap != null) {
      return GestureDetector(
        onTap: onTap,
        child: card,
      );
    }
    return card;
  }
}

class RetroButton extends StatefulWidget {
  final Widget child;
  final VoidCallback? onPressed;
  final Color backgroundColor;
  final Color borderColor;
  final double borderWidth;
  final double shadowOffset;
  final Color shadowColor;
  final EdgeInsetsGeometry padding;
  final double width;
  final double? height;

  const RetroButton({
    super.key,
    required this.child,
    this.onPressed,
    this.backgroundColor = RetroColors.yellow,
    this.borderColor = RetroColors.black,
    this.borderWidth = 3,
    this.shadowOffset = 3,
    this.shadowColor = RetroColors.black,
    this.padding = const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
    this.width = double.infinity,
    this.height,
  });

  @override
  State<RetroButton> createState() => _RetroButtonState();
}

class _RetroButtonState extends State<RetroButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final bool isEnabled = widget.onPressed != null;

    return GestureDetector(
      onTapDown: isEnabled ? (_) => setState(() => _isPressed = true) : null,
      onTapUp: isEnabled ? (_) => setState(() => _isPressed = false) : null,
      onTapCancel: isEnabled ? () => setState(() => _isPressed = false) : null,
      onTap: widget.onPressed,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 50),
        width: widget.width,
        height: widget.height,
        transform: _isPressed
            ? Matrix4.translationValues(widget.shadowOffset, widget.shadowOffset, 0)
            : Matrix4.identity(),
        decoration: BoxDecoration(
          color: isEnabled
              ? widget.backgroundColor
              : RetroColors.gray,
          border: Border.all(color: widget.borderColor, width: widget.borderWidth),
          boxShadow: _isPressed
              ? []
              : [
                  BoxShadow(
                    color: widget.shadowColor,
                    offset: Offset(widget.shadowOffset, widget.shadowOffset),
                    blurRadius: 0,
                  ),
                ],
        ),
        child: Container(
          padding: widget.padding,
          alignment: Alignment.center,
          child: widget.child,
        ),
      ),
    );
  }
}

class RetroTextField extends StatelessWidget {
  final TextEditingController? controller;
  final String? labelText;
  final String? hintText;
  final bool obscureText;
  final TextInputType keyboardType;
  final String? Function(String?)? validator;
  final Widget? suffixIcon;
  final IconData? prefixIcon;
  final int? maxLines;
  final List<TextInputFormatter>? inputFormatters;

  const RetroTextField({
    super.key,
    this.controller,
    this.labelText,
    this.hintText,
    this.obscureText = false,
    this.keyboardType = TextInputType.text,
    this.validator,
    this.suffixIcon,
    this.prefixIcon,
    this.maxLines = 1,
    this.inputFormatters,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (labelText != null) ...[
          Text(
            labelText!,
            style: RetroTextStyles.mono(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: RetroColors.black,
            ),
          ),
          const SizedBox(height: 6),
        ],
        Container(
          decoration: BoxDecoration(
            color: RetroColors.white,
            border: Border.all(color: RetroColors.black, width: 3),
            boxShadow: const [
              BoxShadow(
                color: Color(0x1a000000),
                offset: Offset(2, 2),
                blurRadius: 0,
              ),
            ],
          ),
          child: TextFormField(
            controller: controller,
            obscureText: obscureText,
            keyboardType: keyboardType,
            validator: validator,
            maxLines: maxLines,
            inputFormatters: inputFormatters,
            style: RetroTextStyles.body(fontSize: 15, color: RetroColors.black),
            decoration: InputDecoration(
              hintText: hintText,
              hintStyle: RetroTextStyles.body(fontSize: 14, color: RetroColors.grayDark),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              suffixIcon: suffixIcon,
              prefixIcon: prefixIcon != null
                  ? Icon(prefixIcon, color: RetroColors.black, size: 20)
                  : null,
            ),
          ),
        ),
      ],
    );
  }
}

class RetroAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final List<Widget>? actions;
  final Widget? leading;

  const RetroAppBar({
    super.key,
    required this.title,
    this.actions,
    this.leading,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        border: Border(
          bottom: BorderSide(color: RetroColors.black, width: 3),
        ),
      ),
      child: AppBar(
        title: Text(
          title.toUpperCase(),
          style: RetroTextStyles.pixel(
            fontSize: 28,
            color: RetroColors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: false,
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: RetroColors.white),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [RetroColors.blue, RetroColors.blueLight],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
          ),
        ),
        actions: actions?.map((a) {
          return Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: a,
          );
        }).toList(),
        leading: leading,
      ),
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + 3);
}

class RetroDialog extends StatelessWidget {
  final String title;
  final Widget content;
  final List<Widget> actions;

  const RetroDialog({
    super.key,
    required this.title,
    required this.content,
    required this.actions,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Container(
        decoration: BoxDecoration(
          color: RetroColors.cream,
          border: Border.all(color: RetroColors.black, width: 3),
          boxShadow: const [
            BoxShadow(
              color: RetroColors.black,
              offset: Offset(6, 6),
              blurRadius: 0,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Title bar
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [RetroColors.blue, RetroColors.blueLight],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
                border: Border(
                  bottom: BorderSide(color: RetroColors.black, width: 3),
                ),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      title.toUpperCase(),
                      style: RetroTextStyles.pixel(
                        fontSize: 22,
                        color: RetroColors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      decoration: BoxDecoration(
                        color: RetroColors.gray,
                        border: Border.all(color: RetroColors.black, width: 2),
                      ),
                      padding: const EdgeInsets.all(2),
                      child: const Icon(
                        Icons.close,
                        size: 14,
                        color: RetroColors.black,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Content
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: content,
            ),
            // Actions
            Padding(
              padding: const EdgeInsets.only(left: 16, right: 16, bottom: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: actions.map((action) {
                  return Padding(
                    padding: const EdgeInsets.only(left: 8.0),
                    child: action,
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

double parseDouble(dynamic value, [double defaultValue = 0.0]) {
  if (value == null) return defaultValue;
  if (value is num) return value.toDouble();
  if (value is String) {
    return double.tryParse(value) ?? defaultValue;
  }
  return defaultValue;
}

int parseInt(dynamic value, [int defaultValue = 0]) {
  if (value == null) return defaultValue;
  if (value is num) return value.toInt();
  if (value is String) {
    return double.tryParse(value)?.toInt() ?? int.tryParse(value) ?? defaultValue;
  }
  return defaultValue;
}

Widget getCategoryIcon(String categoryName, {double size = 24}) {
  final name = categoryName.toLowerCase();
  if (name.contains('tabung') || name.contains('saving')) {
    return Image.asset(
      'assets/images/piggy.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
    );
  }

  String filename = 'others.png';
  if (name.contains('makan') || name.contains('food') || name.contains('minum')) {
    filename = 'food.png';
  } else if (name.contains('trans')) {
    filename = 'transport.png';
  } else if (name.contains('hibur') || name.contains('game')) {
    filename = 'entertainment.png';
  } else if (name.contains('didik') || name.contains('sekolah') || name.contains('kuliah')) {
    filename = 'education.png';
  } else if (name.contains('sehat') || name.contains('obat')) {
    filename = 'health.png';
  } else if (name.contains('belanja') || name.contains('shop')) {
    filename = 'shopping.png';
  } else if (name.contains('tagihan') || name.contains('pulsa') || name.contains('listrik')) {
    filename = 'bills.png';
  }

  return Image.asset(
    'assets/images/categories/$filename',
    width: size,
    height: size,
    fit: BoxFit.contain,
    errorBuilder: (context, error, stackTrace) => Image.asset(
      'assets/images/categories/others.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
    ),
  );
}

// ──────────────────────────────────────────────────────────
// NEW RETRO GRAPHICS & WIDGETS
// ──────────────────────────────────────────────────────────

class RetroBackground extends StatelessWidget {
  final Widget child;

  const RetroBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: Container(
            color: RetroColors.bgRoot,
          ),
        ),
        Positioned.fill(
          child: CustomPaint(
            painter: const _GridBackgroundPainter(),
          ),
        ),
        Positioned.fill(child: child),
      ],
    );
  }
}

class _GridBackgroundPainter extends CustomPainter {
  const _GridBackgroundPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xffc8b89a)
      ..style = PaintingStyle.fill;

    const double interval = 24.0;
    for (double x = 0; x < size.width; x += interval) {
      for (double y = 0; y < size.height; y += interval) {
        canvas.drawCircle(Offset(x, y), 1.0, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class RetroMascot extends StatelessWidget {
  final double width;
  final double height;

  const RetroMascot({
    super.key,
    this.width = 100,
    this.height = 100,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: CustomPaint(
        painter: _MascotPainter(),
      ),
    );
  }
}

class _MascotPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final scaleX = size.width / 200.0;
    final scaleY = size.height / 200.0;

    final paintFill = Paint()..style = PaintingStyle.fill;
    final paintStroke = Paint()
      ..style = PaintingStyle.stroke
      ..color = const Color(0xff1a1a2e)
      ..strokeWidth = 3.5 * scaleX;

    void drawRect(double x, double y, double w, double h, Color fill, [bool stroke = true]) {
      final rect = Rect.fromLTWH(x * scaleX, y * scaleY, w * scaleX, h * scaleY);
      paintFill.color = fill;
      canvas.drawRect(rect, paintFill);
      if (stroke) {
        canvas.drawRect(rect, paintStroke);
      }
    }

    void drawCircle(double cx, double cy, double r, Color fill, [bool stroke = true]) {
      final center = Offset(cx * scaleX, cy * scaleY);
      paintFill.color = fill;
      canvas.drawCircle(center, r * scaleX, paintFill);
      if (stroke) {
        canvas.drawCircle(center, r * scaleX, paintStroke);
      }
    }

    void drawLine(double x1, double y1, double x2, double y2, Color strokeColor, double strokeW) {
      final p1 = Offset(x1 * scaleX, y1 * scaleY);
      final p2 = Offset(x2 * scaleX, y2 * scaleY);
      final linePaint = Paint()
        ..color = strokeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeW * scaleX;
      canvas.drawLine(p1, p2, linePaint);
    }

    // 1. Head Antenna line
    drawLine(100, 55, 100, 35, const Color(0xff1a1a2e), 4.0);
    // Head Antenna circle
    drawCircle(100, 30, 8, const Color(0xffE74C3C));

    // 2. Arms
    drawRect(35, 80, 20, 14, const Color(0xffFFD93D));
    drawRect(145, 80, 20, 14, const Color(0xffFFD93D));

    // 3. Feet
    drawRect(65, 155, 24, 14, const Color(0xff4A90D9));
    drawRect(111, 155, 24, 14, const Color(0xff4A90D9));

    // 4. Body — Retro Robot
    drawRect(55, 55, 90, 100, const Color(0xffFFD93D), true);

    // 5. Screen Face
    drawRect(68, 68, 64, 44, const Color(0xff1a1a2e), true);

    // 6. Pixel Eyes
    drawRect(78, 80, 10, 10, const Color(0xff27AE60), false);
    drawRect(112, 80, 10, 10, const Color(0xff27AE60), false);

    // 7. Pixel Mouth — Smile
    drawRect(84, 98, 6, 6, const Color(0xff27AE60), false);
    drawRect(90, 104, 20, 6, const Color(0xff27AE60), false);
    drawRect(110, 98, 6, 6, const Color(0xff27AE60), false);

    // 8. Body Detail — Coin Slot
    drawRect(85, 124, 30, 12, const Color(0xffFFFFFF), true);
    drawRect(97, 127, 6, 6, const Color(0xff1a1a2e), false);

    // 9. Bolts/Buttons
    drawCircle(75, 140, 5, const Color(0xffE74C3C), true);
    drawCircle(125, 140, 5, const Color(0xff4A90D9), true);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class RetroWindow extends StatelessWidget {
  final String title;
  final Widget child;
  final Color backgroundColor;
  final double borderWidth;
  final Color borderColor;
  final double shadowOffset;
  final Color shadowColor;
  final List<Color> titlebarGradient;
  final bool useDoubleShadow;
  final Widget? icon;

  const RetroWindow({
    super.key,
    required this.title,
    required this.child,
    this.backgroundColor = RetroColors.cream,
    this.borderWidth = 3,
    this.borderColor = RetroColors.black,
    this.shadowOffset = 4,
    this.shadowColor = RetroColors.black,
    this.titlebarGradient = const [RetroColors.blue, RetroColors.blueLight],
    this.useDoubleShadow = false,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final shadows = useDoubleShadow
        ? [
            BoxShadow(
              color: RetroColors.purple,
              offset: Offset(shadowOffset, shadowOffset),
              blurRadius: 0,
            ),
            BoxShadow(
              color: shadowColor,
              offset: Offset(shadowOffset * 2, shadowOffset * 2),
              blurRadius: 0,
            ),
          ]
        : [
            BoxShadow(
              color: shadowColor,
              offset: Offset(shadowOffset, shadowOffset),
              blurRadius: 0,
            ),
          ];

    return Container(
      decoration: BoxDecoration(
        color: backgroundColor,
        border: Border.all(color: borderColor, width: borderWidth),
        boxShadow: shadows,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Title Bar
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: titlebarGradient,
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
              border: Border(
                bottom: BorderSide(color: borderColor, width: borderWidth),
              ),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      if (icon != null) ...[
                        icon!,
                        const SizedBox(width: 6),
                      ],
                      Expanded(
                        child: Text(
                          title.toUpperCase(),
                          style: RetroTextStyles.pixel(
                            fontSize: 16,
                            color: RetroColors.white,
                            fontWeight: FontWeight.bold,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                // Window Buttons
                Row(
                  children: [
                    _buildWindowBtn('_'),
                    const SizedBox(width: 4),
                    _buildWindowBtn('□'),
                    const SizedBox(width: 4),
                    _buildWindowBtn('×'),
                  ],
                ),
              ],
            ),
          ),
          child,
        ],
      ),
    );
  }

  Widget _buildWindowBtn(String char) {
    return Container(
      width: 18,
      height: 18,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: RetroColors.gray,
        border: Border.all(color: RetroColors.black, width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: RetroColors.white,
            offset: Offset(0.5, 0.5),
            blurRadius: 0,
          ),
        ],
      ),
      child: Text(
        char,
        style: RetroTextStyles.mono(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: RetroColors.black,
        ),
      ),
    );
  }
}

class RetroStarField extends StatefulWidget {
  const RetroStarField({super.key});

  @override
  State<RetroStarField> createState() => _RetroStarFieldState();
}

class _RetroStarFieldState extends State<RetroStarField> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  final List<_StarParticle> _stars = [];
  final math.Random _random = math.Random();

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat();

    // Initialize stars
    for (int i = 0; i < 15; i++) {
      _stars.add(_StarParticle(
        x: _random.nextDouble(),
        y: _random.nextDouble(),
        speed: 0.05 + _random.nextDouble() * 0.1,
        scale: 0.6 + _random.nextDouble() * 0.6,
        opacity: 0.15 + _random.nextDouble() * 0.35,
        isBold: _random.nextBool(),
      ));
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        // Update stars position
        for (var star in _stars) {
          star.y -= star.speed * 0.01;
          if (star.y < -0.1) {
            star.y = 1.1;
            star.x = _random.nextDouble();
          }
        }
        return CustomPaint(
          painter: _StarFieldPainter(_stars),
        );
      },
    );
  }
}

class _StarParticle {
  double x;
  double y;
  double speed;
  double scale;
  double opacity;
  bool isBold;

  _StarParticle({
    required this.x,
    required this.y,
    required this.speed,
    required this.scale,
    required this.opacity,
    required this.isBold,
  });
}

class _StarFieldPainter extends CustomPainter {
  final List<_StarParticle> stars;

  _StarFieldPainter(this.stars);

  @override
  void paint(Canvas canvas, Size size) {
    final textPainter = TextPainter(
      textDirection: TextDirection.ltr,
    );

    for (var star in stars) {
      final pos = Offset(star.x * size.width, star.y * size.height);
      final char = star.isBold ? '★' : '✦';
      
      textPainter.text = TextSpan(
        text: char,
        style: GoogleFonts.vt323(
          fontSize: 24 * star.scale,
          color: RetroColors.yellow.withAlpha((star.opacity * 255).toInt()),
        ),
      );
      
      textPainter.layout();
      textPainter.paint(
        canvas,
        Offset(pos.dx - textPainter.width / 2, pos.dy - textPainter.height / 2),
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

// ──────────────────────────────────────────────────────────
// STRIPED PROGRESS BAR & DASHED DIVIDER
// ──────────────────────────────────────────────────────────

class RetroProgressBar extends StatelessWidget {
  final double progress; // 0.0 to 1.0
  final Color activeColor;
  final Color activeColorLight;
  final Color backgroundColor;
  final double height;

  const RetroProgressBar({
    super.key,
    required this.progress,
    this.activeColor = RetroColors.blue,
    this.activeColorLight = RetroColors.blueLight,
    this.backgroundColor = RetroColors.grayLight,
    this.height = 18.0,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        color: backgroundColor,
        border: Border.all(color: RetroColors.black, width: 2.5),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth * progress.clamp(0.0, 1.0);
          if (width <= 0) return const SizedBox.shrink();
          return Container(
            width: width,
            height: height,
            decoration: progress > 0
                ? const BoxDecoration(
                    border: Border(
                      right: BorderSide(color: RetroColors.black, width: 2.5),
                    ),
                  )
                : null,
            child: ClipRect(
              child: CustomPaint(
                size: Size(width, height),
                painter: _StripedProgressPainter(
                  color: activeColor,
                  colorLight: activeColorLight,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _StripedProgressPainter extends CustomPainter {
  final Color color;
  final Color colorLight;

  _StripedProgressPainter({required this.color, required this.colorLight});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;
    
    // First fill with light color
    paint.color = colorLight;
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), paint);

    // Draw dark stripes
    paint.color = color;
    final path = Path();
    const double stripeWidth = 6.0;
    const double spacing = 12.0;

    for (double x = -size.height; x < size.width; x += spacing) {
      path.reset();
      path.moveTo(x, 0);
      path.lineTo(x + stripeWidth, 0);
      path.lineTo(x + stripeWidth - size.height, size.height);
      path.lineTo(x - size.height, size.height);
      path.close();
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _StripedProgressPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.colorLight != colorLight;
  }
}

class DashedDivider extends StatelessWidget {
  final Color color;
  final double height;
  final double thickness;
  final double dashWidth;
  final double dashSpace;

  const DashedDivider({
    super.key,
    this.color = RetroColors.grayDark,
    this.height = 1.0,
    this.thickness = 2.0,
    this.dashWidth = 6.0,
    this.dashSpace = 4.0,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(double.infinity, height),
      painter: _DashedLinePainter(
        color: color,
        thickness: thickness,
        dashWidth: dashWidth,
        dashSpace: dashSpace,
      ),
    );
  }
}

class _DashedLinePainter extends CustomPainter {
  final Color color;
  final double thickness;
  final double dashWidth;
  final double dashSpace;

  _DashedLinePainter({
    required this.color,
    required this.thickness,
    required this.dashWidth,
    required this.dashSpace,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = thickness
      ..style = PaintingStyle.stroke;

    double startX = 0;
    while (startX < size.width) {
      canvas.drawLine(Offset(startX, 0), Offset(startX + dashWidth, 0), paint);
      startX += dashWidth + dashSpace;
    }
  }

  @override
  bool shouldRepaint(covariant _DashedLinePainter oldDelegate) => false;
}

class ThousandsFormatter extends TextInputFormatter {
  final NumberFormat _formatter = NumberFormat.decimalPattern('id');

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    if (newValue.text.isEmpty) {
      return newValue.copyWith(text: '');
    }

    final String cleanText = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (cleanText.isEmpty) {
      return newValue.copyWith(
        text: '',
        selection: const TextSelection.collapsed(offset: 0),
      );
    }

    final double? parsedVal = double.tryParse(cleanText);
    if (parsedVal == null) {
      return oldValue;
    }

    final String formattedText = _formatter.format(parsedVal.toInt());

    return TextEditingValue(
      text: formattedText,
      selection: TextSelection.collapsed(offset: formattedText.length),
    );
  }
}
