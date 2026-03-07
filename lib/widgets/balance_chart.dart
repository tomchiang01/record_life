import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers.dart';
import 'package:intl/intl.dart';

class BalanceChart extends ConsumerWidget {
  final int days;
  const BalanceChart({super.key, this.days = 30});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final seriesAsync = ref.watch(dailySeriesProvider(days));
    return seriesAsync.when(
      data: (series) {
        if (series.isEmpty) return const Center(child: Text('No data'));

        // map to spots
        final points = <FlSpot>[];
        for (var i = 0; i < series.length; i++) {
          final b = series[i]['balance'] as double;
          points.add(FlSpot(i.toDouble(), b));
        }

        final minY = points.map((p) => p.y).reduce((a, b) => a < b ? a : b);
        final maxY = points.map((p) => p.y).reduce((a, b) => a > b ? a : b);

        return LineChart(
          LineChartData(
            minY: minY,
            maxY: maxY,
            gridData: FlGridData(show: true),
            lineBarsData: [
              LineChartBarData(spots: points, isCurved: true, barWidth: 3, color: Theme.of(context).colorScheme.primary),
            ],
            titlesData: FlTitlesData(
              bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 32, interval: (series.length / 4).ceilToDouble(), getTitlesWidget: (v, meta) {
                final idx = v.toInt();
                if (idx < 0 || idx >= series.length) return const SizedBox.shrink();
                final d = series[idx]['date'] as DateTime;
                return SideTitleWidget(meta: meta, child: Text(DateFormat.Md().format(d)));
              })),
              leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 40)),
            ),
          ),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, st) => Center(child: Text('Error: $e')),
    );
  }
}
