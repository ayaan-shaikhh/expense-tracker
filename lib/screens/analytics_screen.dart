// lib/screens/analytics_screen.dart
//
// Category totals are keyed by category id now; CategoryProvider resolves
// id -> ExpenseCategory (name/icon/color) for display.

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../providers/category_provider.dart';
import '../providers/expense_provider.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  int _touchedIndex = -1;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final now = DateTime.now();
    final categoryProvider = context.watch<CategoryProvider>();

    return Scaffold(
      body: SafeArea(
        child: Consumer<ExpenseProvider>(
          builder: (context, provider, _) {
            if (!provider.isLoaded || !categoryProvider.isLoaded) {
              return const Center(child: CircularProgressIndicator());
            }

            final catTotals = provider.categoryTotalsForMonth(now.year, now.month);
            final monthlyTotals = provider.monthlyTotals(count: 6);
            final total = provider.totalForMonth(now.year, now.month);

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Analytics', style: theme.textTheme.displayMedium),
                      Text(
                        DateFormat('MMMM yyyy').format(now),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurface.withOpacity(0.5),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                TabBar(
                  controller: _tabController,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  tabs: const [
                    Tab(text: 'By Category'),
                    Tab(text: 'Monthly Trend'),
                  ],
                ),

                const SizedBox(height: 8),

                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _CategoryView(
                        catTotals: catTotals,
                        total: total,
                        touchedIndex: _touchedIndex,
                        onTouch: (i) => setState(() => _touchedIndex = i),
                      ),
                      _MonthlyTrendView(monthlyTotals: monthlyTotals),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

// ── Category Pie Chart ────────────────────────────────────────────────────────

class _CategoryView extends StatelessWidget {
  final Map<String, double> catTotals;
  final double total;
  final int touchedIndex;
  final ValueChanged<int> onTouch;

  const _CategoryView({
    required this.catTotals,
    required this.total,
    required this.touchedIndex,
    required this.onTouch,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final categoryProvider = context.watch<CategoryProvider>();
    final entries = catTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    if (entries.isEmpty) {
      return const Center(child: Text('No expenses this month'));
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          SizedBox(
            height: 220,
            child: PieChart(
              PieChartData(
                pieTouchData: PieTouchData(
                  touchCallback: (event, response) {
                    if (response?.touchedSection != null) {
                      onTouch(response!.touchedSection!.touchedSectionIndex);
                    } else {
                      onTouch(-1);
                    }
                  },
                ),
                sections: entries.asMap().entries.map((entry) {
                  final i = entry.key;
                  final cat = categoryProvider.fallback(entry.value.key);
                  final amount = entry.value.value;
                  final isTouched = i == touchedIndex;
                  final pct = total > 0 ? amount / total : 0;

                  return PieChartSectionData(
                    color: cat.color,
                    value: amount,
                    title: isTouched ? '${(pct * 100).toStringAsFixed(1)}%' : '',
                    radius: isTouched ? 80 : 65,
                    titleStyle: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white,
                    ),
                    badgeWidget: isTouched
                      ? Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: cat.color,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(cat.icon, color: Colors.white, size: 16),
                        )
                      : null,
                    badgePositionPercentageOffset: 1.2,
                  );
                }).toList(),
                centerSpaceRadius: 50,
                sectionsSpace: 2,
              ),
            ),
          ),

          const SizedBox(height: 8),
          Text(
            '₹${NumberFormat('#,##,###').format(total)} total',
            style: theme.textTheme.titleMedium,
          ),

          const SizedBox(height: 24),

          ...entries.map((entry) {
            final cat = categoryProvider.fallback(entry.key);
            final amount = entry.value;
            final pct = total > 0 ? amount / total : 0;

            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  Container(
                    width: 36, height: 36,
                    decoration: BoxDecoration(
                      color: cat.color.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(cat.icon, color: cat.color, size: 18),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(cat.name, style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w500)),
                            const Spacer(),
                            Text(
                              '₹${NumberFormat('#,##,###').format(amount)}',
                              style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(2),
                          child: LinearProgressIndicator(
                            value: pct.toDouble(),
                            backgroundColor: cat.color.withOpacity(0.12),
                            valueColor: AlwaysStoppedAnimation(cat.color),
                            minHeight: 4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

// ── Monthly Bar Chart ─────────────────────────────────────────────────────────

class _MonthlyTrendView extends StatelessWidget {
  final List<MonthlyTotal> monthlyTotals;

  const _MonthlyTrendView({required this.monthlyTotals});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final maxY = monthlyTotals.isEmpty
      ? 1000.0
      : monthlyTotals.map((m) => m.total).reduce((a, b) => a > b ? a : b) * 1.2;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('6-Month Spending', style: theme.textTheme.titleLarge),
          const SizedBox(height: 4),
          Text(
            'Tap a bar to see exact amount',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface.withOpacity(0.4),
            ),
          ),
          const SizedBox(height: 24),

          SizedBox(
            height: 260,
            child: BarChart(
              BarChartData(
                maxY: maxY == 0 ? 1000 : maxY,
                minY: 0,
                barTouchData: BarTouchData(
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      final m = monthlyTotals[groupIndex];
                      return BarTooltipItem(
                        '${DateFormat('MMM').format(DateTime(m.year, m.month))}\n₹${NumberFormat('#,##,###').format(m.total)}',
                        const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                      );
                    },
                  ),
                ),
                titlesData: FlTitlesData(
                  show: true,
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        final i = value.toInt();
                        if (i < 0 || i >= monthlyTotals.length) return const SizedBox();
                        final m = monthlyTotals[i];
                        return Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            DateFormat('MMM').format(DateTime(m.year, m.month)),
                            style: theme.textTheme.labelSmall,
                          ),
                        );
                      },
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 60,
                      interval: maxY / 5,
                      getTitlesWidget: (value, meta) {
                        if (value == 0) return const SizedBox();
                        return SideTitleWidget(
                          axisSide: meta.axisSide,
                          child: Text(
                            '₹${NumberFormat.compact().format(value)}',
                            style: theme.textTheme.labelSmall,
                          ),
                        );
                      },
                    ),
                  ),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (value) => FlLine(
                    color: theme.colorScheme.onSurface.withOpacity(0.08),
                    strokeWidth: 1,
                  ),
                ),
                borderData: FlBorderData(show: false),
                barGroups: monthlyTotals.asMap().entries.map((entry) {
                  final i = entry.key;
                  final m = entry.value;
                  final isCurrentMonth = m.month == DateTime.now().month && m.year == DateTime.now().year;
                  return BarChartGroupData(
                    x: i,
                    barRods: [
                      BarChartRodData(
                        toY: m.total,
                        width: 28,
                        color: isCurrentMonth
                          ? theme.colorScheme.primary
                          : theme.colorScheme.primary.withOpacity(0.35),
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          ),

          const SizedBox(height: 24),

          _MoMSummary(monthlyTotals: monthlyTotals),
        ],
      ),
    );
  }
}

class _MoMSummary extends StatelessWidget {
  final List<MonthlyTotal> monthlyTotals;
  const _MoMSummary({required this.monthlyTotals});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (monthlyTotals.length < 2) return const SizedBox();

    final current = monthlyTotals.last.total;
    final previous = monthlyTotals[monthlyTotals.length - 2].total;
    final diff = previous > 0 ? ((current - previous) / previous * 100) : 0.0;
    final isUp = diff > 0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: (isUp ? theme.colorScheme.error : Colors.green).withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            isUp ? Icons.trending_up : Icons.trending_down,
            color: isUp ? theme.colorScheme.error : Colors.green,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              isUp
                ? 'Spending up ${diff.abs().toStringAsFixed(1)}% from last month'
                : diff == 0
                  ? 'Same as last month'
                  : 'Spending down ${diff.abs().toStringAsFixed(1)}% from last month',
              style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}
