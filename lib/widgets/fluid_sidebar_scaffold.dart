import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Inherited controller allowing any descendant to smoothly open or close the sidebar.
class FluidSidebarScope extends InheritedWidget {
  final VoidCallback open;
  final VoidCallback close;
  final VoidCallback toggle;
  final bool isOpen;

  const FluidSidebarScope({
    super.key,
    required this.open,
    required this.close,
    required this.toggle,
    required this.isOpen,
    required super.child,
  });

  static FluidSidebarScope? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<FluidSidebarScope>();
  }

  @override
  bool updateShouldNotify(FluidSidebarScope oldWidget) {
    return oldWidget.isOpen != isOpen;
  }
}

/// GPU-accelerated full-screen swipe-to-open push sidebar.
/// Swiping right anywhere reveals the sidebar while smoothly translating and dimming content.
class FluidSidebarScaffold extends StatefulWidget {
  final Widget sidebar;
  final Widget body;
  final double sidebarFraction;

  const FluidSidebarScaffold({
    super.key,
    required this.sidebar,
    required this.body,
    this.sidebarFraction = 0.82,
  });

  @override
  State<FluidSidebarScaffold> createState() => _FluidSidebarScaffoldState();
}

class _FluidSidebarScaffoldState extends State<FluidSidebarScaffold>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  double _dragStartValue = 0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _open() {
    FocusScope.of(context).unfocus();
    _controller.animateTo(1.0, curve: Curves.easeOutCubic);
  }

  void _close() {
    _controller.animateTo(0.0, curve: Curves.easeOutCubic);
  }

  void _toggle() {
    if (_controller.value > 0.5) {
      _close();
    } else {
      _open();
    }
  }

  void _handleDragStart(DragStartDetails details, double sidebarWidth) {
    _dragStartValue = _controller.value;
    if (_dragStartValue == 0.0) {
      FocusScope.of(context).unfocus();
    }
  }

  void _handleDragUpdate(DragUpdateDetails details, double sidebarWidth) {
    final delta = (details.primaryDelta ?? 0) / sidebarWidth;
    _controller.value = (_controller.value + delta).clamp(0.0, 1.0);
  }

  void _handleDragEnd(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0;
    if (velocity > 380) {
      HapticFeedback.selectionClick();
      _open();
    } else if (velocity < -380) {
      _close();
    } else if (_controller.value >= 0.35) {
      HapticFeedback.selectionClick();
      _open();
    } else {
      _close();
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final sidebarWidth = (screenWidth * widget.sidebarFraction).clamp(260.0, 340.0);
    final theme = Theme.of(context);

    return FluidSidebarScope(
      open: _open,
      close: _close,
      toggle: _toggle,
      isOpen: _controller.value > 0.5,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onHorizontalDragStart: (d) => _handleDragStart(d, sidebarWidth),
        onHorizontalDragUpdate: (d) => _handleDragUpdate(d, sidebarWidth),
        onHorizontalDragEnd: _handleDragEnd,
        child: ColoredBox(
          color: theme.drawerTheme.backgroundColor ?? theme.colorScheme.surfaceContainerLow,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final progress = _controller.value;
              final mainOffset = sidebarWidth * progress;
              final sidebarOffset = -sidebarWidth * 0.28 * (1 - progress);

              return Stack(
                children: [
                  // Sidebar panel (with subtle parallax slide)
                  if (progress > 0.0)
                    Positioned(
                      left: 0,
                      top: 0,
                      bottom: 0,
                      width: sidebarWidth,
                      child: Transform.translate(
                        offset: Offset(sidebarOffset, 0),
                        child: RepaintBoundary(child: widget.sidebar),
                      ),
                    ),

                  // Main content pushed smoothly to the right
                  Transform.translate(
                    offset: Offset(mainOffset, 0),
                    child: RepaintBoundary(
                      child: Stack(
                        children: [
                          IgnorePointer(
                            ignoring: progress > 0.05,
                            child: widget.body,
                          ),
                          if (progress > 0.0)
                            Positioned.fill(
                              child: ClipRect(
                                child: GestureDetector(
                                  onTap: _close,
                                  child: BackdropFilter(
                                    filter: ImageFilter.blur(
                                      sigmaX: 7.0 * progress,
                                      sigmaY: 7.0 * progress,
                                    ),
                                    child: ColoredBox(
                                      color: Colors.black.withValues(alpha: 0.25 * progress),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
