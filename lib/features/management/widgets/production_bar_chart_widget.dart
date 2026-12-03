import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

class ProductionBarChartWidget extends StatelessWidget {
  const ProductionBarChartWidget({
    super.key,
    required this.values,
    required this.labels,
    this.isAr = true,
  });

  final List<double> values;
  final List<String> labels;
  final bool isAr;

  @override
  Widget build(BuildContext context) => Container(
        height: 230,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              isAr ? 'الإنتاج اليومي (كجم)' : 'Daily Production (kg)',
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: CustomPaint(
                painter: _ProductionBarPainter(values: values, labels: labels),
                child: const SizedBox.expand(),
              ),
            ),
          ],
        ),
      );
}

class _ProductionBarPainter extends CustomPainter {
  const _ProductionBarPainter({required this.values, required this.labels});

  final List<double> values;
  final List<String> labels;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty ||
        labels.isEmpty ||
        size.width <= 0 ||
        size.height <= 0) {
      return;
    }

    final count = values.length < labels.length ? values.length : labels.length;
    final maxValue = values
        .take(count)
        .fold<double>(0, (max, value) => value > max ? value : max);
    if (maxValue <= 0) return;

    const bottomSpace = 24.0;
    final plotHeight =
        (size.height - bottomSpace).clamp(1.0, size.height).toDouble();
    final slotWidth = size.width / count;
    final barWidth = (slotWidth * .52).clamp(4.0, 40.0).toDouble();

    // Baseline rule.
    final baseline = Paint()
      ..color = AppColors.border
      ..strokeWidth = 1;
    canvas.drawLine(
        Offset(0, plotHeight), Offset(size.width, plotHeight), baseline);

    // Bar gradient paint.
    final barPaint = Paint()
      ..shader = const LinearGradient(
        colors: [AppColors.primary, AppColors.primaryDark],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Rect.fromLTWH(0, 0, size.width, plotHeight));

    for (var i = 0; i < count; i++) {
      final value = values[i] < 0 ? 0.0 : values[i];
      final barHeight = value / maxValue * (plotHeight - 8);
      final x = i * slotWidth + (slotWidth - barWidth) / 2;
      final y = plotHeight - barHeight;

      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTWH(x, y, barWidth, barHeight),
          topLeft: const Radius.circular(5),
          topRight: const Radius.circular(5),
        ),
        barPaint,
      );

      final painter = TextPainter(
        text: TextSpan(
          text: labels[i],
          style: const TextStyle(color: AppColors.muted, fontSize: 10),
        ),
        textDirection: TextDirection.rtl,
        maxLines: 1,
        ellipsis: '…',
      )..layout(maxWidth: slotWidth);

      painter.paint(
        canvas,
        Offset(
          i * slotWidth + (slotWidth - painter.width) / 2,
          plotHeight + 5,
        ),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ProductionBarPainter oldDelegate) =>
      oldDelegate.values != values || oldDelegate.labels != labels;
}
