import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/dashboard_stats.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/async_view.dart';
import '../../../providers/catalog_provider.dart';
import '../../../providers/order_provider.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({this.lockedRestaurantId, super.key});

  /// When set, the charts stay on this restaurant and the cafeteria filter hides.
  final String? lockedRestaurantId;

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  String? _cafeteriaId;
  late DateTime _from = DateTime.now().subtract(const Duration(days: 6));
  late DateTime _to = DateTime.now();

  Future<void> _pickFrom() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _from,
      firstDate: DateTime.now().subtract(const Duration(days: 30)),
      lastDate: _to,
    );
    if (picked != null) setState(() => _from = picked);
  }

  Future<void> _pickTo() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _to,
      firstDate: _from,
      lastDate: DateTime.now(),
    );
    if (picked != null) setState(() => _to = picked);
  }

  @override
  Widget build(BuildContext context) {
    final start = DateTime(_from.year, _from.month, _from.day);
    final end = DateTime(_to.year, _to.month, _to.day).add(const Duration(days: 1));
    final window = (start: start, end: end);
    final locked = widget.lockedRestaurantId;
    final orders = locked == null
        ? ref.watch(recentOrdersProvider(window))
        : ref.watch(
            restaurantOrdersProvider((restaurantId: locked, start: start, end: end)),
          );
    final cafeterias = ref.watch(cafeteriasProvider).value ?? const [];
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return AsyncView(
      value: orders,
      onRetry: () => locked == null
          ? ref.invalidate(recentOrdersProvider(window))
          : ref.invalidate(
              restaurantOrdersProvider((restaurantId: locked, start: start, end: end)),
            ),
      data: (list) {
        final stats = computeDashboardStats(
          orders: list,
          now: DateTime.now(),
          rangeStart: start,
          rangeEnd: end,
          cafeteriaId: locked == null ? _cafeteriaId : null,
          restaurantId: locked,
        );
        return RefreshIndicator(
          onRefresh: () async {
            if (locked == null) {
              ref.invalidate(recentOrdersProvider(window));
              await ref.read(recentOrdersProvider(window).future);
            } else {
              final key = (restaurantId: locked, start: start, end: end);
              ref.invalidate(restaurantOrdersProvider(key));
              await ref.read(restaurantOrdersProvider(key).future);
            }
          },
          child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            if (locked == null) ...[
              DropdownButtonFormField<String?>(
                initialValue: _cafeteriaId,
                decoration: const InputDecoration(labelText: 'Cafeteria'),
                items: [
                  const DropdownMenuItem<String?>(value: null, child: Text('All cafeterias')),
                  for (final cafeteria in cafeterias)
                    DropdownMenuItem(value: cafeteria.id, child: Text(cafeteria.name)),
                ],
                onChanged: (value) => setState(() => _cafeteriaId = value),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            Row(
              children: [
                Expanded(child: _DateButton(label: 'From', value: _from, onPressed: _pickFrom)),
                const SizedBox(width: AppSpacing.sm),
                Expanded(child: _DateButton(label: 'To', value: _to, onPressed: _pickTo)),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(child: _Summary(label: 'Orders today', value: '${stats.ordersToday}')),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _Summary(label: 'Revenue today', value: formatRupees(stats.revenueToday)),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            _Summary(
              label: 'Average prep',
              value: stats.averagePrepMinutes == null
                  ? '—'
                  : '${stats.averagePrepMinutes!.toStringAsFixed(1)} min',
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('Best sellers', style: text.titleLarge),
            const SizedBox(height: AppSpacing.sm),
            _ChartFrame(
              child: stats.bestSellers.isEmpty
                  ? const _ChartEmpty(message: 'No items sold in this range.')
                  : BarChart(
                      BarChartData(
                        maxY: stats.bestSellers.first.quantity.toDouble() + 1,
                        gridData: const FlGridData(show: false),
                        borderData: FlBorderData(show: false),
                        titlesData: FlTitlesData(
                          topTitles: const AxisTitles(),
                          rightTitles: const AxisTitles(),
                          leftTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: true, reservedSize: 28),
                          ),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 36,
                              getTitlesWidget: (value, meta) {
                                final index = value.toInt();
                                if (index < 0 || index >= stats.bestSellers.length) {
                                  return const SizedBox.shrink();
                                }
                                return Text(
                                  stats.bestSellers[index].name,
                                  style: text.labelSmall,
                                  overflow: TextOverflow.ellipsis,
                                );
                              },
                            ),
                          ),
                        ),
                        barGroups: [
                          for (var i = 0; i < stats.bestSellers.length; i++)
                            BarChartGroupData(
                              x: i,
                              barRods: [
                                BarChartRodData(
                                  toY: stats.bestSellers[i].quantity.toDouble(),
                                  color: scheme.primary,
                                  width: 18,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('Peak hours', style: text.titleLarge),
            const SizedBox(height: AppSpacing.sm),
            _ChartFrame(
              child: LineChart(
                LineChartData(
                  minY: 0,
                  gridData: const FlGridData(show: false),
                  borderData: FlBorderData(show: false),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(),
                    rightTitles: const AxisTitles(),
                    leftTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: true, reservedSize: 28),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 28,
                        interval: 2,
                        getTitlesWidget: (value, meta) => Text(
                          '${value.toInt()}',
                          style: text.labelSmall,
                        ),
                      ),
                    ),
                  ),
                  lineBarsData: [
                    LineChartBarData(
                      isCurved: true,
                      color: scheme.primary,
                      barWidth: 3,
                      dotData: const FlDotData(show: false),
                      spots: [
                        for (final hour in stats.peakHours)
                          FlSpot(hour.hour.toDouble(), hour.count.toDouble()),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('Orders by day', style: text.titleLarge),
            const SizedBox(height: AppSpacing.sm),
            _ChartFrame(
              child: stats.daily.isEmpty
                  ? const _ChartEmpty(message: 'Pick a range that includes a day.')
                  : BarChart(
                      BarChartData(
                        maxY: (stats.daily.map((day) => day.count).fold<int>(0, (a, b) => a > b ? a : b) + 1)
                            .toDouble(),
                        gridData: const FlGridData(show: false),
                        borderData: FlBorderData(show: false),
                        titlesData: FlTitlesData(
                          topTitles: const AxisTitles(),
                          rightTitles: const AxisTitles(),
                          leftTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: true, reservedSize: 28),
                          ),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 32,
                              getTitlesWidget: (value, meta) {
                                final index = value.toInt();
                                if (index < 0 || index >= stats.daily.length) {
                                  return const SizedBox.shrink();
                                }
                                return Text(
                                  DateFormat.Md().format(stats.daily[index].day),
                                  style: text.labelSmall,
                                );
                              },
                            ),
                          ),
                        ),
                        barGroups: [
                          for (var i = 0; i < stats.daily.length; i++)
                            BarChartGroupData(
                              x: i,
                              barRods: [
                                BarChartRodData(
                                  toY: stats.daily[i].count.toDouble(),
                                  color: scheme.secondary,
                                  width: 14,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
            ),
          ],
          ),
        );
      },
    );
  }
}

class _DateButton extends StatelessWidget {
  const _DateButton({required this.label, required this.value, required this.onPressed});

  final String label;
  final DateTime value;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      style: const ButtonStyle(
        minimumSize: WidgetStatePropertyAll(Size(0, 48)),
      ),
      onPressed: onPressed,
      child: Text('$label ${DateFormat.MMMd().format(value)}'),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: text.labelLarge?.copyWith(color: scheme.onSurfaceVariant)),
          const SizedBox(height: AppSpacing.xs),
          Text(value, style: text.titleLarge),
        ],
      ),
    );
  }
}

class _ChartFrame extends StatelessWidget {
  const _ChartFrame({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: SizedBox(height: 220, width: double.infinity, child: child),
    );
  }
}

class _ChartEmpty extends StatelessWidget {
  const _ChartEmpty({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(child: Text(message, textAlign: TextAlign.center));
  }
}
