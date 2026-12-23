import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/body_plan.dart';
import '../../domain/hunter.dart';

/// Gráficos do ponto de partida e das projeções.
class PlanCharts extends StatelessWidget {
  const PlanCharts({super.key, required this.hunter});

  final Hunter hunter;

  /// "5 semanas" ou "4 meses".
  static String duration(int weeks) {
    if (weeks < 9) return weeks == 1 ? '1 semana' : '$weeks semanas';
    return '${(weeks / 4.345).round()} meses';
  }

  @override
  Widget build(BuildContext context) {
    final plan = BodyPlan(hunter);
    final weight = plan.weightCurve;
    final reps = plan.repsCurve;
    return Column(
      children: [
        ChartCard(
          title: 'Repetições por treino',
          detail: 'Treinando ${hunter.daysPerWeek} dias por semana, em 90 dias',
          child: TrendChart(
            values: reps,
            color: AppColors.fire,
            unit: 'reps',
            end: '90 dias',
          ),
        ),
        const SizedBox(height: 12),
        if (weight != null) ...[
          ChartCard(
            title: 'Caminho até ${hunter.targetWeightKg} kg',
            detail: 'Em ritmo seguro, cerca de ${duration(weight.length - 1)}',
            child: TrendChart(
              values: weight,
              color: AppColors.ice,
              unit: 'kg',
              end: duration(weight.length - 1),
            ),
          ),
          const SizedBox(height: 12),
        ],
        ChartCard(
          title: 'Índice de massa corporal',
          detail: 'Não separa músculo de gordura: use só como referência',
          child: BmiGauge(bmi: plan.bmi),
        ),
        const SizedBox(height: 14),
        Text(
          'São estimativas. O resultado muda com sono, comida e constância.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontSize: 14),
        ),
      ],
    );
  }
}

class ChartCard extends StatelessWidget {
  const ChartCard({
    super.key,
    required this.title,
    required this.detail,
    required this.child,
  });

  final String title;
  final String detail;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: text.labelLarge?.copyWith(fontSize: 17)),
          const SizedBox(height: 2),
          Text(detail, style: text.bodyLarge?.copyWith(fontSize: 14)),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

/// Linha de uma medida só. Tocar ou arrastar mostra o valor da semana.
class TrendChart extends StatefulWidget {
  const TrendChart({
    super.key,
    required this.values,
    required this.color,
    required this.unit,
    required this.end,
  });

  final List<double> values;
  final Color color;
  final String unit;

  /// Nome do fim do eixo.
  final String end;

  @override
  State<TrendChart> createState() => _TrendChartState();
}

class _TrendChartState extends State<TrendChart> {
  int? _touched;

  void _touch(Offset position, double width) {
    final last = widget.values.length - 1;
    final area = width - 2 * _TrendPainter.side;
    final week = ((position.dx - _TrendPainter.side) / area * last).round();
    setState(() => _touched = week.clamp(0, last));
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final axis = text.bodyLarge?.copyWith(fontSize: 13);
    final values = widget.values;
    final touched = _touched?.clamp(0, values.length - 1);
    return Semantics(
      label:
          'De ${values.first.round()} para ${values.last.round()} '
          '${widget.unit} em ${widget.end}',
      child: ExcludeSemantics(
        child: Column(
          children: [
            LayoutBuilder(
              builder: (context, constraints) => GestureDetector(
                onTapDown: (tap) =>
                    _touch(tap.localPosition, constraints.maxWidth),
                onHorizontalDragUpdate: (drag) =>
                    _touch(drag.localPosition, constraints.maxWidth),
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 1100),
                  curve: Curves.easeInOutCubic,
                  builder: (_, progress, _) => CustomPaint(
                    size: const Size(double.infinity, 150),
                    painter: _TrendPainter(
                      values: values,
                      color: widget.color,
                      unit: widget.unit,
                      progress: progress,
                      touched: touched,
                      style: text.labelLarge!.copyWith(fontSize: 15),
                      scaler: MediaQuery.textScalerOf(
                        context,
                      ).clamp(maxScaleFactor: 1.3),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Hoje', style: axis),
                if (touched != null &&
                    touched > 0 &&
                    touched < values.length - 1)
                  Text('Semana $touched', style: axis),
                Text(widget.end, style: axis),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TrendPainter extends CustomPainter {
  const _TrendPainter({
    required this.values,
    required this.color,
    required this.unit,
    required this.progress,
    required this.touched,
    required this.style,
    required this.scaler,
  });

  /// Espaço para os pontos das pontas.
  static const side = 8.0;

  final List<double> values;
  final Color color;
  final String unit;
  final double progress;
  final int? touched;
  final TextStyle style;
  final TextScaler scaler;

  @override
  void paint(Canvas canvas, Size size) {
    final low = values.reduce(min);
    final high = values.reduce(max);
    final area = Rect.fromLTRB(side, 34, size.width - side, size.height - 12);
    Offset at(int i) => Offset(
      area.left + area.width * i / max(1, values.length - 1),
      area.bottom -
          area.height * (high == low ? 0.5 : (values[i] - low) / (high - low)),
    );

    final grid = Paint()
      ..color = AppColors.line
      ..strokeWidth = 1;
    for (final y in [area.top, area.center.dy, area.bottom]) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }

    final line = Path()..moveTo(at(0).dx, at(0).dy);
    for (var i = 1; i < values.length; i++) {
      line.lineTo(at(i).dx, at(i).dy);
    }
    final fill = Path.from(line)
      ..lineTo(area.right, size.height)
      ..lineTo(area.left, size.height)
      ..close();
    canvas
      ..save()
      ..clipRect(
        Rect.fromLTRB(0, 0, area.left + area.width * progress, size.height),
      )
      ..drawPath(
        fill,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [color.withValues(alpha: 0.32), color.withValues(alpha: 0)],
          ).createShader(Offset.zero & size),
      )
      ..drawPath(
        line,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeJoin = StrokeJoin.round
          ..color = color,
      )
      ..restore();

    void mark(int i) {
      // No começo de uma subida, a linha passaria por cima do número.
      final lift = i == 0 && values.last > values.first ? 20 : 10;
      canvas
        ..drawCircle(at(i), 7, Paint()..color = AppColors.surface)
        ..drawCircle(at(i), 5, Paint()..color = color);
      final label = TextPainter(
        text: TextSpan(text: '${values[i].round()} $unit', style: style),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
      )..layout();
      final double x = (at(i).dx - label.width / 2).clamp(
        0.0,
        max(0.0, size.width - label.width),
      );
      label
        ..paint(canvas, Offset(x, at(i).dy - label.height - lift))
        ..dispose();
    }

    final selected = touched;
    if (selected != null && progress == 1) {
      canvas.drawLine(
        Offset(at(selected).dx, area.top),
        Offset(at(selected).dx, size.height),
        grid..color = AppColors.muted,
      );
      mark(selected);
    } else {
      mark(0);
      if (progress == 1) mark(values.length - 1);
    }
  }

  @override
  bool shouldRepaint(_TrendPainter old) =>
      old.progress != progress ||
      old.touched != touched ||
      old.values != values ||
      old.scaler != scaler;
}

/// Régua de IMC, com a faixa de referência acesa.
class BmiGauge extends StatelessWidget {
  const BmiGauge({super.key, required this.bmi});

  final double bmi;

  static const _low = 15.0;
  static const _high = 40.0;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final small = text.bodyLarge?.copyWith(fontSize: 13);
    double at(double value) =>
        ((value - _low) / (_high - _low)).clamp(0.02, 0.98) * 2 - 1;
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            children: [
              Text(
                bmi.toStringAsFixed(1).replaceAll('.', ','),
                style: text.displayLarge?.copyWith(fontStyle: FontStyle.normal),
              ),
              Text(switch (bmi) {
                < BodyPlan.minBmi => 'Abaixo da faixa de referência',
                < BodyPlan.maxBmi => 'Na faixa de referência',
                _ => 'Acima da faixa de referência',
              }, style: text.labelLarge?.copyWith(fontSize: 15)),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 26,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Row(
                  children: [
                    for (final (from, to) in [
                      (_low, BodyPlan.minBmi),
                      (BodyPlan.minBmi, BodyPlan.maxBmi),
                      (BodyPlan.maxBmi, _high),
                    ])
                      Expanded(
                        flex: ((to - from) * 10).round(),
                        child: Container(
                          height: 10,
                          margin: const EdgeInsets.symmetric(horizontal: 1),
                          decoration: BoxDecoration(
                            color: from == BodyPlan.minBmi
                                ? AppColors.ice
                                : AppColors.line,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                  ],
                ),
                Align(
                  alignment: Alignment(at(bmi), 0),
                  child: Container(
                    width: 8,
                    height: 26,
                    decoration: BoxDecoration(
                      color: AppColors.text,
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: AppColors.surface, width: 2),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          SizedBox(
            width: double.infinity,
            child: Stack(
              children: [
                for (final (value, label) in [
                  (BodyPlan.minBmi, '18,5'),
                  (BodyPlan.maxBmi, '25'),
                ])
                  Align(
                    alignment: Alignment(at(value), 0),
                    child: Text(label, style: small),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
