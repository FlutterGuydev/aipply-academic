import 'dart:math' as math;

import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:material_ui/material_ui.dart';

/// Kandidat grafiklari: KS videolari (reja va haqiqiy) va kunlik test
/// ballari (70% chegarasi bilan). Ranglar: haqiqiy — chartPrimary,
/// reja/chegara — chartAccent.

/// Kun oxiridagi jami ko'rilgan KS video qismlari (1..bugun).
List<int> ksCumulative(StageAgenda a) {
  final out = <int>[];
  var sum = 0;
  for (final d in a.plan) {
    if (d.day > a.dayIndex) break;
    sum += d.items.where((i) => i.kind == AgendaKind.video && i.isDone).length;
    out.add(sum);
  }
  return out;
}

class _Legend extends StatelessWidget {
  const _Legend({
    required this.color,
    required this.label,
    this.dashed = false,
  });
  final Color color;
  final String label;
  final bool dashed;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      SizedBox(
        width: 18,
        height: 10,
        child: CustomPaint(painter: _LegendPainter(color, dashed)),
      ),
      const SizedBox(width: 6),
      Text(
        label,
        style: context.style(AmsText.caption, color: context.ams.textSecondary),
      ),
    ],
  );
}

class _LegendPainter extends CustomPainter {
  _LegendPainter(this.color, this.dashed);
  final Color color;
  final bool dashed;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    final y = size.height / 2;
    if (!dashed) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), p);
      return;
    }
    for (var x = 0.0; x < size.width; x += 6) {
      canvas.drawLine(Offset(x, y), Offset(math.min(x + 3, size.width), y), p);
    }
  }

  @override
  bool shouldRepaint(_LegendPainter old) =>
      old.color != color || old.dashed != dashed;
}

void _dashed(Canvas c, Offset a, Offset b, Paint p) {
  final len = (b - a).distance;
  final dir = (b - a) / len;
  for (var t = 0.0; t < len; t += 7) {
    c.drawLine(a + dir * t, a + dir * math.min(t + 4, len), p);
  }
}

/// KS video darsliklari: 14 kunlik reja (kuniga 1 qism) va haqiqiy holat.
class KsVideoChart extends StatefulWidget {
  const KsVideoChart({super.key, required this.agenda});
  final StageAgenda agenda;

  @override
  State<KsVideoChart> createState() => _KsVideoChartState();
}

class _KsVideoChartState extends State<KsVideoChart> {
  int? _hover;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final a = widget.agenda;
    final total = StageCatalog.ksParts;
    final actual = ksCumulative(a);
    final done = actual.isEmpty ? 0 : actual.last;
    final behind = math.max(0, math.min(a.dayIndex, total) - done);
    final h = _hover;
    return AmsCard(
      key: const ValueKey('chart-ks'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'KS video darsliklari',
                  style: context.display(AmsText.h3),
                ),
              ),
              Text(
                '$done/$total',
                style: context.style(AmsText.h3, color: c.brandText),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            behind == 0
                ? 'Reja bo\'yicha ketyapsiz'
                : 'Rejadan $behind qism orqada',
            style: context.style(
              AmsText.bodySmall,
              color: behind == 0 ? c.successText : c.warningText,
            ),
          ),
          const SizedBox(height: AmsSpace.s12),
          Wrap(
            spacing: AmsSpace.s16,
            children: [
              _Legend(color: c.chartPrimary, label: 'Ko\'rilgan'),
              _Legend(color: c.chartAccent, label: 'Reja', dashed: true),
            ],
          ),
          const SizedBox(height: AmsSpace.s8),
          SizedBox(
            height: 150,
            child: LayoutBuilder(
              builder: (context, box) {
                void pick(Offset p) {
                  const left = 28.0;
                  final w = box.maxWidth - left - 4;
                  final i = ((p.dx - left) / w * (total - 1)).round();
                  setState(() => _hover = i.clamp(0, total - 1));
                }

                return MouseRegion(
                  onHover: (e) => pick(e.localPosition),
                  onExit: (_) => setState(() => _hover = null),
                  child: GestureDetector(
                    onTapDown: (e) => pick(e.localPosition),
                    onHorizontalDragUpdate: (e) => pick(e.localPosition),
                    child: CustomPaint(
                      size: Size(box.maxWidth, 150),
                      painter: _LinePainter(
                        actual: actual,
                        total: total,
                        today: a.dayIndex,
                        hover: h,
                        line: c.chartPrimary,
                        plan: c.chartAccent,
                        grid: c.borderDefault,
                        label: c.textSecondary,
                        surface: c.bgSurface,
                        font: Theme.of(context).textTheme.bodySmall?.fontFamily,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: AmsSpace.s8),
          Text(
            h == null
                ? 'Grafikka bosing: kun bo\'yicha ko\'rsatkich'
                : '${h + 1}-kun · reja ${h + 1}/$total'
                      '${h < actual.length ? ' · ko\'rilgan ${actual[h]}/$total' : ''}',
            key: const ValueKey('chart-ks-readout'),
            style: context.style(
              AmsText.caption,
              color: h == null ? c.textSecondary : c.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _LinePainter extends CustomPainter {
  _LinePainter({
    required this.actual,
    required this.total,
    required this.today,
    required this.hover,
    required this.line,
    required this.plan,
    required this.grid,
    required this.label,
    required this.surface,
    required this.font,
  });

  final List<int> actual;
  final int total;
  final int today;
  final int? hover;
  final Color line;
  final Color plan;
  final Color grid;
  final Color label;
  final Color surface;
  final String? font;

  static const _left = 28.0;
  static const _bottom = 18.0;

  void _text(Canvas c, String s, Offset at, {bool center = false}) {
    final tp = TextPainter(
      text: TextSpan(
        text: s,
        style: TextStyle(fontSize: 10, color: label, fontFamily: font),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(c, center ? at - Offset(tp.width / 2, 0) : at);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width - _left - 4;
    final h = size.height - _bottom - 6;
    Offset pt(int i, num v) =>
        Offset(_left + w * i / (total - 1), 6 + h - h * v / total);

    final g = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (final v in [0, 7, 14]) {
      final y = pt(0, v).dy;
      canvas.drawLine(Offset(_left, y), Offset(size.width - 4, y), g);
      _text(canvas, '$v', Offset(0, y - 6));
    }
    for (final d in [1, 7, 14]) {
      _text(
        canvas,
        '$d-kun',
        Offset(pt(d - 1, 0).dx, size.height - 12),
        center: true,
      );
    }

    // Bugun chizig'i.
    if (today >= 1 && today <= total) {
      final x = pt(today - 1, 0).dx;
      _dashed(canvas, Offset(x, 6), Offset(x, 6 + h), g);
    }

    final pp = Paint()
      ..color = plan
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    _dashed(canvas, pt(0, 1), pt(total - 1, total), pp);

    if (actual.isNotEmpty) {
      final path = Path()..moveTo(pt(0, actual[0]).dx, pt(0, actual[0]).dy);
      for (var i = 1; i < actual.length; i++) {
        path.lineTo(pt(i, actual[i]).dx, pt(i, actual[i]).dy);
      }
      final area = Path.from(path)
        ..lineTo(pt(actual.length - 1, 0).dx, 6 + h)
        ..lineTo(pt(0, 0).dx, 6 + h)
        ..close();
      canvas.drawPath(
        area,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [line.withValues(alpha: 0.28), line.withValues(alpha: 0)],
          ).createShader(Rect.fromLTWH(0, 6, size.width, h)),
      );
      canvas.drawPath(
        path,
        Paint()
          ..color = line
          ..strokeWidth = 2
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round,
      );
      final end = pt(actual.length - 1, actual.last);
      canvas.drawCircle(end, 6, Paint()..color = surface);
      canvas.drawCircle(end, 4, Paint()..color = line);
    }

    if (hover case final i?) {
      final x = pt(i, 0).dx;
      canvas.drawLine(
        Offset(x, 6),
        Offset(x, 6 + h),
        Paint()
          ..color = label
          ..strokeWidth = 1,
      );
      canvas.drawCircle(pt(i, i + 1), 4, Paint()..color = plan);
      if (i < actual.length) {
        canvas.drawCircle(pt(i, actual[i]), 6, Paint()..color = surface);
        canvas.drawCircle(pt(i, actual[i]), 4, Paint()..color = line);
      }
    }
  }

  @override
  bool shouldRepaint(_LinePainter old) =>
      old.actual != actual ||
      old.hover != hover ||
      old.today != today ||
      old.line != line;
}

/// Kunlik test ballari: har kun eng yaxshi natija, 70% o'tish chegarasi.
class TestScoreChart extends StatelessWidget {
  const TestScoreChart({super.key, required this.agenda});
  final StageAgenda agenda;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final scores = agenda.dayScores;
    final days = agenda.plan.length;
    final avg = scores.isEmpty
        ? null
        : (scores.values.reduce((a, b) => a + b) / scores.length).round();
    const chartH = 140.0;
    const pass = StageCatalog.passScore;
    return AmsCard(
      key: const ValueKey('chart-tests'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Kunlik test natijalari',
                  style: context.display(AmsText.h3),
                ),
              ),
              Text(
                avg == null ? '—' : 'o\'rtacha $avg%',
                style: context.style(
                  AmsText.bodySmallMedium,
                  color: c.brandText,
                ),
              ),
            ],
          ),
          const SizedBox(height: AmsSpace.s4),
          Wrap(
            spacing: AmsSpace.s16,
            children: [
              _Legend(color: c.chartPrimary, label: 'Ball'),
              _Legend(
                color: c.chartAccent,
                label: 'O\'tish chegarasi $pass%',
                dashed: true,
              ),
            ],
          ),
          const SizedBox(height: AmsSpace.s12),
          SizedBox(
            height: chartH + 30,
            child: Stack(
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  top: 14 + chartH * (1 - pass / 100),
                  child: SizedBox(
                    height: 2,
                    child: CustomPaint(
                      painter: _LegendPainter(c.chartAccent, true),
                    ),
                  ),
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (var d = 1; d <= days; d++)
                      Expanded(
                        child: _ScoreBar(
                          day: d,
                          score: scores[d],
                          today: d == agenda.dayIndex,
                          future: d > agenda.dayIndex,
                          maxHeight: chartH,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AmsSpace.s4),
          Text(
            '${scores.length} ta test topshirilgan · '
            '${scores.values.where((s) => s >= pass).length} tasi o\'tgan',
            style: context.style(AmsText.caption, color: c.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _ScoreBar extends StatelessWidget {
  const _ScoreBar({
    required this.day,
    required this.score,
    required this.today,
    required this.future,
    required this.maxHeight,
  });

  final int day;
  final int? score;
  final bool today;
  final bool future;
  final double maxHeight;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final s = score;
    final tip = s == null
        ? (future ? '$day-kun: hali oldinda' : '$day-kun: topshirilmagan')
        : '$day-kun: $s%${s >= StageCatalog.passScore ? ' · o\'tdi' : ' · o\'tmadi'}';
    return Tooltip(
      message: tip,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 1.5),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            SizedBox(
              height: 14,
              child: s == null
                  ? null
                  : FittedBox(
                      child: Text(
                        '$s',
                        style: context.style(
                          AmsText.caption,
                          color: c.textSecondary,
                        ),
                      ),
                    ),
            ),
            Container(
              height: s == null ? 4 : math.max(4, maxHeight * s / 100),
              decoration: BoxDecoration(
                color: s == null
                    ? c.borderDefault
                    : s >= StageCatalog.passScore
                    ? c.chartPrimary
                    : c.chartPrimary.withValues(alpha: 0.45),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 4),
            SizedBox(
              height: 12,
              child: FittedBox(
                child: Text(
                  '$day',
                  style: context.style(
                    AmsText.caption,
                    color: today ? c.accentDefault : c.textSecondary,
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
