import 'dart:async';

import 'package:material_ui/material_ui.dart';

class AlpinePulse extends StatefulWidget {
  const AlpinePulse({
    required this.child,
    required this.color,
    this.active = true,
    this.maxScale = 1.55,
    this.duration = const Duration(milliseconds: 1600),
    super.key,
  });

  final Widget child;
  final Color color;
  final bool active;
  final double maxScale;
  final Duration duration;

  @override
  State<AlpinePulse> createState() => _AlpinePulseState();
}

class _AlpinePulseState extends State<AlpinePulse>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Timer? _pulseTimer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _updateAnimation();
  }

  @override
  void didUpdateWidget(covariant AlpinePulse oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active != widget.active) {
      _updateAnimation();
    }
  }

  void _updateAnimation() {
    _pulseTimer?.cancel();
    _pulseTimer = null;
    _controller
      ..stop()
      ..value = 0;
    if (!widget.active || MediaQuery.disableAnimationsOf(context)) {
      return;
    }
    _controller.forward(from: 0);
    _pulseTimer = Timer.periodic(
      widget.duration + const Duration(milliseconds: 700),
      (_) => _controller.forward(from: 0),
    );
  }

  @override
  void dispose() {
    _pulseTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final progress = _controller.value;
        return Stack(
          alignment: Alignment.center,
          children: [
            if (widget.active)
              Positioned.fill(
                child: Transform.scale(
                  scale: 1 + ((widget.maxScale - 1) * progress),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: widget.color.withValues(
                        alpha: 0.2 * (1 - progress),
                      ),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
            child!,
          ],
        );
      },
      child: widget.child,
    );
  }
}
