import 'package:flutter/material.dart';
import 'dart:math' as math;

class LineSpinFadeLoader extends StatefulWidget {
  final Color color;
  final double size;
  final double lineWidth;

  const LineSpinFadeLoader({
    Key? key,
    required this.color,
    this.size = 24,
    this.lineWidth = 2.5,
  }) : super(key: key);

  @override
  State<LineSpinFadeLoader> createState() => _LineSpinFadeLoaderState();
}

class _LineSpinFadeLoaderState extends State<LineSpinFadeLoader>
    with TickerProviderStateMixin {
  static const _kLineSize = 8;
  static const _durationInMills = 1000;
  static const _delayInMills = [0, 120, 240, 360, 480, 600, 720, 840];

  final List<AnimationController> _animationControllers = [];
  final List<Animation<double>> _opacityAnimations = [];

  @override
  void initState() {
    super.initState();
    for (int i = 0; i < _kLineSize; i++) {
      _animationControllers.add(
        AnimationController(
          value: _delayInMills[i] / _durationInMills,
          vsync: this,
          duration: const Duration(milliseconds: _durationInMills),
        ),
      );

      _opacityAnimations.add(
        TweenSequence([
          TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.3), weight: 1),
          TweenSequenceItem(tween: Tween(begin: 0.3, end: 1.0), weight: 1),
        ]).animate(CurvedAnimation(
          parent: _animationControllers[i],
          curve: Curves.linear,
        )),
      );

      _animationControllers[i].repeat();
    }
  }

  @override
  void dispose() {
    for (final controller in _animationControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final circleSize = constraints.maxWidth / 3;
          final widgets = List<Widget>.filled(_kLineSize, Container());
          final center = Offset(
            constraints.maxWidth / 2,
            constraints.maxHeight / 2,
          );

          for (int i = 0; i < widgets.length; i++) {
            final angle = math.pi * i / 4;
            widgets[i] = Positioned.fromRect(
              rect: Rect.fromLTWH(
                center.dx +
                    circleSize * (math.sin(angle)) -
                    widget.lineWidth / 2, // Adjusted for line width
                center.dy + circleSize * (math.cos(angle)) - circleSize / 2,
                widget.lineWidth, // Use lineWidth for rectangle width
                circleSize,
              ),
              child: FadeTransition(
                opacity: _opacityAnimations[i],
                child: Transform.rotate(
                  angle: -angle,
                  child: Container(
                    decoration: BoxDecoration(
                      color: widget.color,
                      borderRadius: BorderRadius.circular(widget.lineWidth / 2),
                    ),
                  ),
                ),
              ),
            );
          }

          return Stack(
            alignment: Alignment.center,
            fit: StackFit.expand,
            children: widgets,
          );
        },
      ),
    );
  }
}
