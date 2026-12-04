import 'dart:ui' as ui;

import 'package:civicdesk_core/civicdesk_core.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/civic_theme.dart';
import 'civic_icon.dart';

enum _PillBorderStyle { solid, dashed, doubleLine, dotted }

/// Triple-encoded authority badge matching CivicDesk Web's WCAG 1.4.1 &
/// forced-colors contract:
/// - `rule_bound`: solid 2px border + check icon + "Set by law"
/// - `judgment_bound`: dashed 2px border + scales icon + "Case-by-case"
/// - `in_court`: double border + alert icon + "Challenged in court"
/// - `local_varies`: dotted 2px border + map-pin icon + "Varies locally"
class AuthorityPill extends StatelessWidget {
  const AuthorityPill({required this.mode, this.compact = false, super.key})
    : isMixed = false;

  const AuthorityPill.mixed({this.compact = false, super.key})
    : mode = null,
      isMixed = true;

  final DecisionMode? mode;
  final bool isMixed;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final palette = CivicPaletteExtension.of(context);
    final Color bg;
    final Color ink;
    final Color borderColor;
    final String iconName;
    final String label;
    final _PillBorderStyle borderStyle;

    if (isMixed || mode == null) {
      bg = palette.bgSubtle;
      ink = palette.inkPrimary;
      borderColor = palette.borderDefault;
      iconName = 'scale';
      label = DecisionMode.mixedHeaderLabel;
      borderStyle = _PillBorderStyle.solid;
    } else {
      final colors = palette.decisionColors(mode!);
      bg = colors.bg;
      ink = colors.ink;
      borderColor = colors.border;
      iconName = mode!.iconName;
      label = mode!.label;
      borderStyle = switch (mode!) {
        DecisionMode.ruleBound => _PillBorderStyle.solid,
        DecisionMode.judgmentBound => _PillBorderStyle.dashed,
        DecisionMode.inCourt => _PillBorderStyle.doubleLine,
        DecisionMode.localVaries => _PillBorderStyle.dotted,
      };
    }

    final useIcon =
        palette.isHighContrast ||
        (!isMixed &&
            (mode == DecisionMode.inCourt ||
                mode == DecisionMode.judgmentBound));

    if (!palette.isHighContrast) {
      final flatInk = isMixed || mode == null
          ? palette.inkSecondary
          : switch (mode!) {
              DecisionMode.inCourt => palette.courtInk,
              DecisionMode.judgmentBound => palette.judgeInk,
              DecisionMode.ruleBound ||
              DecisionMode.localVaries => palette.inkSecondary,
            };
      final weight =
          (!isMixed &&
              (mode == DecisionMode.inCourt ||
                  mode == DecisionMode.judgmentBound))
          ? FontWeight.w700
          : FontWeight.w400;

      return Semantics(
        container: true,
        excludeSemantics: true,
        label: 'Decision type: $label',
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (useIcon) ...[
              CivicIcon(iconName, size: 15, color: flatInk),
              const SizedBox(width: 5),
            ],
            Flexible(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: weight,
                  color: flatInk,
                  height: 1.25,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Semantics(
      container: true,
      excludeSemantics: true,
      label: 'Decision type: $label',
      child: CustomPaint(
        painter: _TripleEncodedBorderPainter(
          backgroundColor: bg,
          borderColor: borderColor,
          style: borderStyle,
          radius: CivicDesignTokens.radiusSm,
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 10 : 12,
            vertical: compact ? 5 : 7,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CivicIcon(iconName, size: compact ? 15 : 17, color: ink),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: ink,
                    height: 1.25,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TripleEncodedBorderPainter extends CustomPainter {
  const _TripleEncodedBorderPainter({
    required this.backgroundColor,
    required this.borderColor,
    required this.style,
    required this.radius,
  });

  final Color backgroundColor;
  final Color borderColor;
  final _PillBorderStyle style;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(radius));

    final fillPaint = Paint()
      ..color = backgroundColor
      ..style = PaintingStyle.fill;
    canvas.drawRRect(rrect, fillPaint);

    final strokePaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    switch (style) {
      case _PillBorderStyle.solid:
        canvas.drawRRect(rrect.deflate(1.0), strokePaint);
      case _PillBorderStyle.doubleLine:
        strokePaint.strokeWidth = 1.5;
        canvas.drawRRect(rrect.deflate(0.75), strokePaint);
        canvas.drawRRect(rrect.deflate(3.75), strokePaint);
      case _PillBorderStyle.dashed:
        _drawPatternedPath(
          canvas,
          Path()..addRRect(rrect.deflate(1.0)),
          strokePaint,
          dashLength: 7.0,
          gapLength: 4.5,
        );
      case _PillBorderStyle.dotted:
        strokePaint.strokeWidth = 2.2;
        _drawPatternedPath(
          canvas,
          Path()..addRRect(rrect.deflate(1.1)),
          strokePaint,
          dashLength: 1.5,
          gapLength: 4.5,
        );
    }
  }

  void _drawPatternedPath(
    Canvas canvas,
    Path path,
    Paint paint, {
    required double dashLength,
    required double gapLength,
  }) {
    for (final ui.PathMetric metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = (distance + dashLength).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance += dashLength + gapLength;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _TripleEncodedBorderPainter oldDelegate) =>
      backgroundColor != oldDelegate.backgroundColor ||
      borderColor != oldDelegate.borderColor ||
      style != oldDelegate.style ||
      radius != oldDelegate.radius;
}
