import 'dart:ui' as ui;

import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sabt/app/theme/sabt_colors.dart';
import 'package:sabt/app/theme/sabt_dimens.dart';
import 'package:sabt/app/theme/sabt_typography.dart';
import 'package:sabt/app/theme/theme_context.dart';

/// Дескриптор вкладки для [SabtBottomNav].
class SabtNavItem {
  const SabtNavItem({
    required this.icon,
    this.activeIcon,
    required this.label,
    this.badgeCount = 0,
  });

  final IconData icon;
  final IconData? activeIcon;
  final String label;
  final int badgeCount;
}

/// Плавающий Liquid Glass Split Bottom App Bar (pure Flutter SDK):
/// - **Expanding Label**: активная вкладка раскрывает подпись рядом с иконкой внутри
///   тактильной «войлочной» пилюли (`felt pill + label`), неактивная сворачивается до иконки.
/// - **Magic-Lens Optics & Spring Physics**: при переходе и перетаскивании пальцем пилюля
///   поднимается в объёмную стеклянную линзу (`PathOperation.difference`, `Matrix4` pivot scale,
///   specular rim highlight, velocity squash & stretch, `SpringSimulation`).
/// - **Detached Felt Action Pill**: отдельная тактильная пилюля «+ Запись» справа с пружинным откликом.
/// - **A11y Fallback**: при `accessibleNavigation` или `highContrast` переходит на 100% solid-поверхности.
class SabtBottomNav extends StatefulWidget {
  const SabtBottomNav({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
    this.actionIcon,
    this.actionLabel,
    this.onActionPressed,
  }) : assert(items.length >= 2, 'SabtBottomNav requires at least 2 items.');

  final List<SabtNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;
  final IconData? actionIcon;
  final String? actionLabel;
  final VoidCallback? onActionPressed;

  @override
  State<SabtBottomNav> createState() => _SabtBottomNavState();
}

class _SabtBottomNavState extends State<SabtBottomNav>
    with TickerProviderStateMixin {
  static const double _barHeight = 64.0;
  static const double _innerPadding = 6.0;
  static const double _restingPillHeight = 52.0;
  static const double _liftedLensHeight = 72.0;
  static const double _expandWeight = 0.92;

  late final AnimationController _positionController;
  late final AnimationController _liftController;
  late final AnimationController _actionScaleController;

  bool _isDragging = false;
  double _dragVelocityX = 0.0;
  double _lastDragX = 0.0;
  DateTime _lastDragTime = DateTime.now();

  @override
  void initState() {
    super.initState();
    _positionController = AnimationController.unbounded(
      vsync: this,
      value: widget.currentIndex.toDouble(),
    );

    _liftController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 140),
      reverseDuration: const Duration(milliseconds: 210),
    );

    _actionScaleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 110),
      reverseDuration: const Duration(milliseconds: 170),
      lowerBound: 0.94,
      value: 1.0,
    );
  }

  @override
  void didUpdateWidget(covariant SabtBottomNav oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.currentIndex != oldWidget.currentIndex && !_isDragging) {
      _springToTab(widget.currentIndex);
    }
  }

  @override
  void dispose() {
    _positionController.dispose();
    _liftController.dispose();
    _actionScaleController.dispose();
    super.dispose();
  }

  void _springToTab(int targetIndex, {double velocity = 0.0}) {
    final reducedMotion = mounted && MediaQuery.disableAnimationsOf(context);
    if (reducedMotion) {
      _positionController.value = targetIndex.toDouble();
      _liftController.value = 0.0;
      return;
    }

    final from = _positionController.value;
    final to = targetIndex.toDouble();
    final simulation = SpringSimulation(
      const SpringDescription(mass: 1.0, stiffness: 380, damping: 26),
      from,
      to,
      velocity,
    );

    _liftController.forward();
    _positionController.animateWith(simulation).whenComplete(() {
      if (!_isDragging && mounted) {
        _liftController.reverse();
      }
    });
  }

  double _applyRubberBand(double value, double min, double max) {
    if (value < min) {
      final diff = min - value;
      return min - (1.0 - (1.0 / ((diff * 0.45) + 1.0))) * 0.35;
    }
    if (value > max) {
      final diff = value - max;
      return max + (1.0 - (1.0 / ((diff * 0.45) + 1.0))) * 0.35;
    }
    return value;
  }

  /// Вычисляет ширину каждого слота с учётом степени раскрытия Expanding Label.
  List<double> _computeSlotWidths(double capsuleWidth, double pos) {
    final innerWidth = (capsuleWidth - _innerPadding * 2).clamp(
      0.0,
      double.infinity,
    );
    final weights = List<double>.generate(widget.items.length, (i) {
      final expansion = (1.0 - (pos - i).abs()).clamp(0.0, 1.0);
      return 1.0 + _expandWeight * expansion;
    }, growable: false);
    final totalWeight = weights.fold<double>(0.0, (sum, w) => sum + w);
    return [for (final w in weights) innerWidth * (w / totalWeight)];
  }

  /// Переводит X-координату касания в индекс вкладки с учётом динамических ширин.
  int _indexAtDx(double dx, List<double> slotWidths) {
    var cursor = _innerPadding;
    for (var i = 0; i < slotWidths.length; i++) {
      cursor += slotWidths[i];
      if (dx <= cursor) return i;
    }
    return slotWidths.length - 1;
  }

  void _onPanStart(DragStartDetails details) {
    _isDragging = true;
    _lastDragX = details.localPosition.dx;
    _lastDragTime = DateTime.now();
    _dragVelocityX = 0.0;
    _positionController.stop();
    _liftController.forward();
    HapticFeedback.selectionClick();
  }

  void _onPanUpdate(DragUpdateDetails details, double capsuleWidth) {
    final now = DateTime.now();
    final dt = now.difference(_lastDragTime).inMicroseconds / 1000000.0;
    final dx = details.localPosition.dx - _lastDragX;
    if (dt > 0.001) {
      final instantaneous = dx / dt;
      _dragVelocityX = ui.lerpDouble(_dragVelocityX, instantaneous, 0.4) ?? 0.0;
    }
    _lastDragX = details.localPosition.dx;
    _lastDragTime = now;

    final innerWidth = (capsuleWidth - _innerPadding * 2).clamp(
      1.0,
      double.infinity,
    );
    final maxIndex = (widget.items.length - 1).toDouble();
    final normalized =
        ((details.localPosition.dx - _innerPadding) / innerWidth) *
        widget.items.length;
    final rawIndex = normalized - 0.5;
    _positionController.value = _applyRubberBand(rawIndex, 0.0, maxIndex);
  }

  void _onPanEnd(DragEndDetails details, double capsuleWidth) {
    _isDragging = false;
    final maxIndex = widget.items.length - 1;
    final avgTabWidth = capsuleWidth / widget.items.length;
    final velocityInTabs = details.velocity.pixelsPerSecond.dx / avgTabWidth;

    final int targetIndex;
    if (velocityInTabs.abs() > 1.2) {
      targetIndex = (_positionController.value + velocityInTabs.sign * 0.4)
          .round()
          .clamp(0, maxIndex);
    } else {
      targetIndex = _positionController.value.round().clamp(0, maxIndex);
    }

    if (targetIndex != widget.currentIndex) {
      HapticFeedback.mediumImpact();
      widget.onTap(targetIndex);
    }
    _springToTab(targetIndex, velocity: velocityInTabs);
  }

  void _selectIndex(int tappedIndex) {
    if (tappedIndex != widget.currentIndex) {
      HapticFeedback.selectionClick();
      widget.onTap(tappedIndex);
    }
    _springToTab(tappedIndex);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final solidFallback =
        MediaQuery.accessibleNavigationOf(context) ||
        MediaQuery.highContrastOf(context);
    final hasAction =
        widget.onActionPressed != null &&
        widget.actionIcon != null &&
        widget.actionLabel != null;

    return RepaintBoundary(
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            SabtSpace.screen,
            0,
            SabtSpace.screen,
            SabtSpace.m,
          ),
          child: SizedBox(
            height: _barHeight,
            child: Row(
              children: [
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final capsuleWidth = constraints.maxWidth;
                      return AnimatedBuilder(
                        animation: Listenable.merge([
                          _positionController,
                          _liftController,
                        ]),
                        builder: (context, _) {
                          final pos = _positionController.value;
                          final lift = _liftController.value;
                          final slotWidths = _computeSlotWidths(
                            capsuleWidth,
                            pos,
                          );

                          return GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTapUp: (details) => _selectIndex(
                              _indexAtDx(details.localPosition.dx, slotWidths),
                            ),
                            onPanStart: _onPanStart,
                            onPanUpdate: (details) =>
                                _onPanUpdate(details, capsuleWidth),
                            onPanEnd: (details) =>
                                _onPanEnd(details, capsuleWidth),
                            child: _buildMainCapsule(
                              c: c,
                              capsuleWidth: capsuleWidth,
                              slotWidths: slotWidths,
                              pos: pos,
                              lift: lift,
                              solidFallback: solidFallback,
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
                if (hasAction) ...[
                  const SizedBox(width: 10),
                  _buildDetachedActionPill(
                    c: c,
                    icon: widget.actionIcon!,
                    label: widget.actionLabel!,
                    onPressed: widget.onActionPressed!,
                    solidFallback: solidFallback,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMainCapsule({
    required SabtColors c,
    required double capsuleWidth,
    required List<double> slotWidths,
    required double pos,
    required double lift,
    required bool solidFallback,
  }) {
    final maxIndex = widget.items.length - 1;
    final clampedPos = pos.clamp(0.0, maxIndex.toDouble());
    final k0 = clampedPos.floor().clamp(0, maxIndex);
    final k1 = (k0 + 1).clamp(0, maxIndex);
    final frac = (clampedPos - k0).clamp(0.0, 1.0);

    // Координаты слотов для точного позиционирования felt pill / magic lens.
    final slotLefts = <double>[];
    var cursor = _innerPadding;
    for (final w in slotWidths) {
      slotLefts.add(cursor);
      cursor += w;
    }

    final center0 = slotLefts[k0] + slotWidths[k0] / 2.0;
    final center1 = slotLefts[k1] + slotWidths[k1] / 2.0;
    final overdragPx = (pos - clampedPos) * 24.0;
    final pillCenterX = ui.lerpDouble(center0, center1, frac)! + overdragPx;
    const pillCenterY = _barHeight / 2.0;

    final baseWidth = ui.lerpDouble(slotWidths[k0], slotWidths[k1], frac)!;
    final stretchX = (_dragVelocityX.abs() * 0.035).clamp(0.0, 22.0) * lift;
    final squashY = (_dragVelocityX.abs() * 0.012).clamp(0.0, 6.0) * lift;

    final dropletWidth = (baseWidth + (16.0 * lift) + stretchX).clamp(
      48.0,
      capsuleWidth,
    );
    final dropletHeight =
        ui.lerpDouble(_restingPillHeight, _liftedLensHeight, lift)! - squashY;
    final dropletRadius = dropletHeight / 2.0;

    final dropletRect = Rect.fromCenter(
      center: Offset(pillCenterX, pillCenterY),
      width: dropletWidth,
      height: dropletHeight,
    );
    final dropletRRect = RRect.fromRectAndRadius(
      dropletRect,
      Radius.circular(dropletRadius),
    );

    final capsuleRadius = BorderRadius.circular(_barHeight / 2.0);
    final showMagicLens = lift >= 0.02 && !solidFallback;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        // 1. Liquid Glass frosted surface (или solid A11y fallback)
        Positioned.fill(
          child: Container(
            decoration: BoxDecoration(
              borderRadius: capsuleRadius,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.07),
                  blurRadius: 22.0,
                  offset: const Offset(0, 8),
                ),
                BoxShadow(
                  color: c.primary.withValues(alpha: 0.06),
                  blurRadius: 14.0,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: capsuleRadius,
              child: solidFallback
                  ? Container(
                      decoration: BoxDecoration(
                        color: c.bg,
                        borderRadius: capsuleRadius,
                        border: Border.all(color: c.border, width: 1.2),
                      ),
                    )
                  : BackdropFilter(
                      filter: ui.ImageFilter.blur(sigmaX: 22.0, sigmaY: 22.0),
                      child: Container(
                        decoration: BoxDecoration(
                          color: const Color(0xD9FFFFFF),
                          borderRadius: capsuleRadius,
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.78),
                            width: 1.2,
                          ),
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Colors.white.withValues(alpha: 0.90),
                              const Color(0xCCF4F2FA),
                            ],
                          ),
                        ),
                      ),
                    ),
            ),
          ),
        ),

        // 2. Resting Felt Pill — мягкая тактильная пилюля под активной вкладкой
        if (lift < 0.98)
          Positioned.fromRect(
            rect: dropletRect,
            child: Opacity(
              opacity: (1.0 - lift).clamp(0.0, 1.0),
              child: _FeltPillSurface(
                colors: c,
                radius: dropletRadius,
                solidFallback: solidFallback,
              ),
            ),
          ),

        // 3. Внешний слой вкладок (вырезается PathOperation.difference при полёте линзы)
        Positioned.fill(
          child: showMagicLens
              ? ClipPath(
                  clipper: _HoleCutoutClipper(dropletRRect),
                  child: _buildTabsRow(
                    c: c,
                    slotWidths: slotWidths,
                    pos: pos,
                    isMagnified: false,
                  ),
                )
              : _buildTabsRow(
                  c: c,
                  slotWidths: slotWidths,
                  pos: pos,
                  isMagnified: false,
                ),
        ),

        // 4. Объёмная Liquid Glass Magic-Lens капля в движении
        if (showMagicLens)
          Positioned.fromRect(
            rect: dropletRect,
            child: _buildDropletLens(
              c: c,
              dropletRRect: dropletRRect,
              dropletWidth: dropletWidth,
              dropletHeight: dropletHeight,
              lift: lift,
              capsuleWidth: capsuleWidth,
              slotWidths: slotWidths,
              pos: pos,
              centerX: pillCenterX,
              centerY: pillCenterY,
            ),
          ),

        // 5. Невидимый слой Semantics для TalkBack / VoiceOver и точных тапов
        Positioned.fill(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: _innerPadding),
            child: Row(
              children: [
                for (var i = 0; i < widget.items.length; i++)
                  SizedBox(
                    width: slotWidths[i],
                    height: _barHeight,
                    child: Semantics(
                      button: true,
                      selected: i == widget.currentIndex,
                      label: widget.items[i].label,
                      value: widget.items[i].badgeCount > 0
                          ? '${widget.items[i].badgeCount}'
                          : null,
                      onTap: () => _selectIndex(i),
                      excludeSemantics: true,
                      child: const SizedBox.expand(),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDropletLens({
    required SabtColors c,
    required RRect dropletRRect,
    required double dropletWidth,
    required double dropletHeight,
    required double lift,
    required double capsuleWidth,
    required List<double> slotWidths,
    required double pos,
    required double centerX,
    required double centerY,
  }) {
    final radius = dropletHeight / 2.0;
    final scale = ui.lerpDouble(1.0, 1.18, lift)!;
    final alignX = (centerX / capsuleWidth).clamp(0.0, 1.0);
    final alignY = (centerY / _barHeight).clamp(0.0, 1.0);

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(
            color: c.primary.withValues(alpha: 0.20 * lift),
            blurRadius: 18.0 * lift,
            spreadRadius: -2.0,
            offset: Offset(0, 6.0 * lift),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.09 * lift),
            blurRadius: 12.0 * lift,
            offset: Offset(0, 4.0 * lift),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Stack(
          fit: StackFit.expand,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.white.withValues(alpha: 0.72 * lift),
                    c.primaryTint.withValues(alpha: 0.50 * lift),
                  ],
                ),
              ),
            ),

            // Увеличенный слой вкладок под линзой (Magic-Lens pivot scale)
            Positioned(
              left: -dropletRRect.left,
              top: -dropletRRect.top,
              width: capsuleWidth,
              height: _barHeight,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (lift > 0.15) ...[
                    Transform.translate(
                      offset: Offset(-1.2 * lift, 0),
                      child: Opacity(
                        opacity: 0.16 * lift,
                        child: Transform(
                          alignment: FractionalOffset(alignX, alignY),
                          transform: Matrix4.diagonal3Values(scale, scale, 1.0),
                          child: _buildTabsRow(
                            c: c,
                            slotWidths: slotWidths,
                            pos: pos,
                            isMagnified: true,
                            customColor: const Color(0xFF00D2FF),
                          ),
                        ),
                      ),
                    ),
                    Transform.translate(
                      offset: Offset(1.2 * lift, 0),
                      child: Opacity(
                        opacity: 0.14 * lift,
                        child: Transform(
                          alignment: FractionalOffset(alignX, alignY),
                          transform: Matrix4.diagonal3Values(scale, scale, 1.0),
                          child: _buildTabsRow(
                            c: c,
                            slotWidths: slotWidths,
                            pos: pos,
                            isMagnified: true,
                            customColor: const Color(0xFFFF3B8B),
                          ),
                        ),
                      ),
                    ),
                  ],
                  Transform(
                    alignment: FractionalOffset(alignX, alignY),
                    transform: Matrix4.diagonal3Values(scale, scale, 1.0),
                    child: _buildTabsRow(
                      c: c,
                      slotWidths: slotWidths,
                      pos: pos,
                      isMagnified: true,
                    ),
                  ),
                ],
              ),
            ),

            // Specular rim bevel highlight
            DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(radius),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.85 * lift),
                  width: 1.2,
                ),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.white.withValues(alpha: 0.50 * lift),
                    Colors.transparent,
                    Colors.white.withValues(alpha: 0.18 * lift),
                  ],
                  stops: const [0.0, 0.45, 1.0],
                ),
              ),
            ),

            // Верхний световой блик линзы
            Positioned(
              top: 3.0,
              left: dropletWidth * 0.2,
              right: dropletWidth * 0.2,
              height: 2.0,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(1.0),
                  gradient: LinearGradient(
                    colors: [
                      Colors.white.withValues(alpha: 0.0),
                      Colors.white.withValues(alpha: 0.85 * lift),
                      Colors.white.withValues(alpha: 0.0),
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

  Widget _buildTabsRow({
    required SabtColors c,
    required List<double> slotWidths,
    required double pos,
    required bool isMagnified,
    Color? customColor,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: _innerPadding),
      child: Row(
        children: [
          for (var i = 0; i < widget.items.length; i++)
            _buildTabSlot(
              c: c,
              item: widget.items[i],
              width: slotWidths[i],
              expansion: (1.0 - (pos - i).abs()).clamp(0.0, 1.0),
              isSelected: i == widget.currentIndex,
              isMagnified: isMagnified,
              customColor: customColor,
            ),
        ],
      ),
    );
  }

  Widget _buildTabSlot({
    required SabtColors c,
    required SabtNavItem item,
    required double width,
    required double expansion,
    required bool isSelected,
    required bool isMagnified,
    Color? customColor,
  }) {
    final Color fg;
    if (customColor != null) {
      fg = customColor;
    } else if (isMagnified) {
      fg = c.primary;
    } else {
      fg = Color.lerp(c.textTertiary, c.primary, expansion) ?? c.textTertiary;
    }

    final iconData = (isSelected || expansion > 0.55) && item.activeIcon != null
        ? item.activeIcon!
        : item.icon;

    final labelOpacity = ((expansion - 0.18) / 0.82).clamp(0.0, 1.0);

    return SizedBox(
      width: width,
      height: _barHeight,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            _TabIconWithBadge(
              icon: iconData,
              color: fg,
              badgeCount: item.badgeCount,
              badgeBg: customColor ?? c.primary,
              badgeFg: c.onPrimary,
            ),
            if (expansion > 0.04)
              Flexible(
                child: ClipRect(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    widthFactor: expansion,
                    child: Opacity(
                      opacity: labelOpacity,
                      child: Padding(
                        // Счётчик выступает за иконку: отодвигаем подпись.
                        padding: EdgeInsets.only(
                          left: item.badgeCount > 0 ? 13 : 7,
                        ),
                        child: Text(
                          item.label,
                          maxLines: 1,
                          softWrap: false,
                          overflow: TextOverflow.fade,
                          style: SabtText.footnoteStrong.copyWith(color: fg),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// Отдельная правая тактильная пилюля-действие («+ Запись» — felt pill + label).
  Widget _buildDetachedActionPill({
    required SabtColors c,
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
    required bool solidFallback,
  }) {
    final radius = BorderRadius.circular(_barHeight / 2.0);

    return Semantics(
      button: true,
      label: label,
      onTap: onPressed,
      excludeSemantics: true,
      child: GestureDetector(
        onTapDown: (_) => _actionScaleController.reverse(),
        onTapUp: (_) {
          _actionScaleController.forward();
          HapticFeedback.lightImpact();
          onPressed();
        },
        onTapCancel: () => _actionScaleController.forward(),
        child: ScaleTransition(
          scale: _actionScaleController,
          child: Container(
            height: _barHeight,
            decoration: BoxDecoration(
              borderRadius: radius,
              boxShadow: [
                BoxShadow(
                  color: c.primary.withValues(alpha: 0.28),
                  blurRadius: 20.0,
                  offset: const Offset(0, 8),
                ),
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 10.0,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: radius,
              child: solidFallback
                  ? _buildActionPillInner(
                      c: c,
                      radius: radius,
                      icon: icon,
                      label: label,
                      solid: true,
                    )
                  : BackdropFilter(
                      filter: ui.ImageFilter.blur(sigmaX: 16.0, sigmaY: 16.0),
                      child: _buildActionPillInner(
                        c: c,
                        radius: radius,
                        icon: icon,
                        label: label,
                        solid: false,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActionPillInner({
    required SabtColors c,
    required BorderRadius radius,
    required IconData icon,
    required String label,
    required bool solid,
  }) {
    return Container(
      height: _barHeight,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      decoration: BoxDecoration(
        color: solid ? c.primary : c.primary.withValues(alpha: 0.94),
        borderRadius: radius,
        border: Border.all(
          color: solid ? c.primary : Colors.white.withValues(alpha: 0.34),
          width: 1.2,
        ),
        gradient: solid
            ? null
            : LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color.lerp(c.primary, Colors.white, 0.14)!, c.primary],
              ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 19, color: c.onPrimary),
          const SizedBox(width: 6),
          Text(
            label,
            maxLines: 1,
            softWrap: false,
            style: SabtText.calloutStrong.copyWith(color: c.onPrimary),
          ),
        ],
      ),
    );
  }
}

/// Мягкая тактильная «войлочная» пилюля (`felt pill`) под активной вкладкой в покое.
class _FeltPillSurface extends StatelessWidget {
  const _FeltPillSurface({
    required this.colors,
    required this.radius,
    required this.solidFallback,
  });

  final SabtColors colors;
  final double radius;
  final bool solidFallback;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.primaryTint,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: solidFallback
              ? colors.primary
              : colors.primaryTintStrong.withValues(alpha: 0.85),
        ),
        gradient: solidFallback
            ? null
            : LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color.lerp(colors.primaryTint, Colors.white, 0.38)!,
                  colors.primaryTint,
                ],
              ),
        boxShadow: solidFallback
            ? null
            : [
                BoxShadow(
                  color: colors.primary.withValues(alpha: 0.08),
                  blurRadius: 8.0,
                  offset: const Offset(0, 2),
                ),
              ],
      ),
    );
  }
}

class _TabIconWithBadge extends StatelessWidget {
  const _TabIconWithBadge({
    required this.icon,
    required this.color,
    required this.badgeCount,
    required this.badgeBg,
    required this.badgeFg,
  });

  final IconData icon;
  final Color color;
  final int badgeCount;
  final Color badgeBg;
  final Color badgeFg;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Icon(icon, size: 21, color: color),
        if (badgeCount > 0)
          Positioned(
            top: -5,
            right: -10,
            child: Container(
              constraints: const BoxConstraints(minWidth: 16),
              height: 16,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: badgeBg,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                badgeCount > 99 ? '99+' : '$badgeCount',
                style: SabtText.navBadge.copyWith(color: badgeFg, height: 1),
                textScaler: TextScaler.noScaling,
              ),
            ),
          ),
      ],
    );
  }
}

/// Вырезает область движущейся линзы из внешнего слоя вкладок через `PathOperation.difference`.
class _HoleCutoutClipper extends CustomClipper<Path> {
  const _HoleCutoutClipper(this.holeRRect);

  final RRect holeRRect;

  @override
  Path getClip(Size size) {
    final full = Path()..addRect(Rect.fromLTWH(0, 0, size.width, size.height));
    final hole = Path()..addRRect(holeRRect);
    return Path.combine(PathOperation.difference, full, hole);
  }

  @override
  bool shouldReclip(covariant _HoleCutoutClipper oldClipper) =>
      oldClipper.holeRRect != holeRRect;
}
