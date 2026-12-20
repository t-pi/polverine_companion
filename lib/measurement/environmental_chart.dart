import 'package:community_charts_flutter/community_charts_flutter.dart'
    as charts;
import 'package:material_ui/material_ui.dart';

import '../polverine/polverine_reading.dart';
import 'environmental_colors.dart';

class EnvironmentalChartWidget extends StatelessWidget {
  const EnvironmentalChartWidget(
    this.readings, {
    super.key,
    this.animate = false,
  });

  final List<PolverineReading> readings;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final particle = readings.where((reading) => reading.pm25 != null).toList();
    final environmental = readings
        .where((reading) => reading.iaq != null)
        .toList();

    return charts.TimeSeriesChart(
      <charts.Series<PolverineReading, DateTime>>[
        charts.Series<PolverineReading, DateTime>(
          id: 'PM2.5',
          colorFn: (reading, _) =>
              charts.ColorUtil.fromDartColor(pm25Color(reading.pm25!)),
          domainFn: (reading, _) => reading.timestamp,
          measureFn: (reading, _) => reading.pm25,
          data: particle,
        ),
        charts.Series<PolverineReading, DateTime>(
          id: 'IAQ',
          colorFn: (reading, _) =>
              charts.ColorUtil.fromDartColor(iaqColor(reading.iaq!)),
          domainFn: (reading, _) => reading.timestamp,
          measureFn: (reading, _) => reading.iaq,
          data: environmental,
        )..setAttribute(charts.measureAxisIdKey, 'secondary'),
      ],
      animate: animate,
      dateTimeFactory: const charts.LocalDateTimeFactory(),
      primaryMeasureAxis: charts.NumericAxisSpec(
        tickProviderSpec: charts.BasicNumericTickProviderSpec(
          desiredTickCount: 3,
        ),
      ),
      secondaryMeasureAxis: charts.NumericAxisSpec(
        tickProviderSpec: charts.BasicNumericTickProviderSpec(
          desiredTickCount: 3,
        ),
      ),
      behaviors: [charts.SeriesLegend()],
      domainAxis: charts.DateTimeAxisSpec(
        tickFormatterSpec: charts.AutoDateTimeTickFormatterSpec(
          minute: charts.TimeFormatterSpec(
            format: 'HH:mm',
            transitionFormat: 'HH:mm',
          ),
        ),
      ),
    );
  }
}
