import 'package:financial_health_app/core/utils/color_utils.dart'; // Import the centralized color utility
import 'package:financial_health_app/core/utils/icon_utils.dart';
import 'package:financial_health_app/data/providers/extract_provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class ExtractScreen extends StatefulWidget {
  const ExtractScreen({super.key});

  @override
  State<ExtractScreen> createState() => _ExtractScreenState();
}

class _ExtractScreenState extends State<ExtractScreen> {
  final List<String> _months = [
    'Jan',
    'Fev',
    'Mar',
    'Abr',
    'Mai',
    'Jun',
    'Jul',
    'Ago',
    'Set',
    'Out',
    'Nov',
    'Dez'
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<ExtractProvider>(context, listen: false).fetchAndProcessTransactions();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.background,
      appBar: AppBar(
        title: Text(
          'Extrato',
          style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Theme.of(context).colorScheme.background,
        foregroundColor: Colors.white,
      ),
      body: Consumer<ExtractProvider>(
        builder: (context, provider, child) {
          if (provider.status == ExtractStatus.loading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (provider.status == ExtractStatus.error) {
            return Center(child: Text(provider.errorMessage, style: const TextStyle(color: Colors.white)));
          }

          return RefreshIndicator(
            onRefresh: provider.fetchAndProcessTransactions,
            child: ListView(
              children: [
                _buildMonthSelector(provider),
                const SizedBox(height: 24),
                _buildBarChart(provider),
                const SizedBox(height: 24),
                _buildTransactionsList(provider),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildMonthSelector(ExtractProvider provider) {
    return SizedBox(
      height: 40,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16.0),
        itemCount: _months.length,
        itemBuilder: (context, index) {
          final monthIndex = index + 1;
          final isSelected = monthIndex == provider.selectedMonth;
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4.0),
            child: ChoiceChip(
              label: Text(_months[index]),
              selected: isSelected,
              onSelected: (selected) {
                if (selected) {
                  provider.setSelectedMonth(monthIndex);
                }
              },
              selectedColor: Theme.of(context).colorScheme.primary,
              backgroundColor: Theme.of(context).colorScheme.surface,
              labelStyle: GoogleFonts.inter(
                color: isSelected ? Colors.white : Colors.white70,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
              showCheckmark: false,
            ),
          );
        },
      ),
    );
  }

  Widget _buildBarChart(ExtractProvider provider) {
    final weeklySummary = provider.weeklySummary;
    double maxY = 0;
    for (var weekData in weeklySummary.values) {
      if (weekData['income']! > maxY) maxY = weekData['income']!;
      if (weekData['expense']! > maxY) maxY = weekData['expense']!;
    }
    maxY = (maxY * 1.2).ceilToDouble();
    if (maxY == 0) maxY = 100;

    return Container(
      height: 200,
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 16.0),
      margin: const EdgeInsets.symmetric(horizontal: 16.0),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(15),
      ),
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          maxY: maxY,
          barTouchData: BarTouchData(enabled: false),
          titlesData: FlTitlesData(
            show: true,
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, meta) {
                  return Text('S${value.toInt() + 1}',
                      style: GoogleFonts.inter(
                          color: Colors.white70, fontSize: 12));
                },
                interval: 1,
              ),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, meta) {
                  return Text('R\$${value.toInt()}',
                      style: GoogleFonts.inter(
                          color: Colors.white70, fontSize: 10));
                },
                interval: (maxY / 4).roundToDouble() > 0 ? (maxY / 4).roundToDouble() : 25,
                reservedSize: 30,
              ),
            ),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: 50,
            getDrawingHorizontalLine: (value) =>
                FlLine(color: Colors.white10, strokeWidth: 1),
          ),
          borderData: FlBorderData(
            show: false,
          ),
          barGroups: List.generate(5, (index) {
            final weekData = weeklySummary[index + 1];
            final income = weekData?['income'] ?? 0.0;
            final expense = weekData?['expense'] ?? 0.0;
            return BarChartGroupData(
              x: index,
              barRods: [
                BarChartRodData(
                  toY: income,
                  color: Theme.of(context).colorScheme.primary,
                  width: 12,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(3),
                    topRight: Radius.circular(3),
                  ),
                ),
                BarChartRodData(
                  toY: expense,
                  color: Theme.of(context).colorScheme.error,
                  width: 12,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(3),
                    topRight: Radius.circular(3),
                  ),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }

  Widget _buildTransactionsList(ExtractProvider provider) {
    final groupedTransactions = provider.groupedTransactions;
    if (groupedTransactions.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(24.0),
        child: Center(
            child: Text('Nenhuma transação neste mês.',
                style: GoogleFonts.inter(color: Colors.white54))),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: groupedTransactions.entries.map((entry) {
        final String dateHeader = entry.key;
        final List transactions = entry.value;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
              child: Text(
                dateHeader,
                style: GoogleFonts.inter(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold),
              ),
            ),
            ...transactions.map((transaction) {
              final currencyFormatter = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');
              final isIncome = transaction.type == 'income';
              final amountString = (isIncome ? '+ ' : '- ') + currencyFormatter.format(transaction.amount);

              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: Theme.of(context).colorScheme.surface,
                      child: Icon(getIconData(transaction.category.icon),
                          color: hexToColor(transaction.category.color), size: 20),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            transaction.description,
                            style: GoogleFonts.inter(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w500),
                          ),
                          Text(
                            transaction.category.name,
                            style: GoogleFonts.inter(color: Colors.white54, fontSize: 14),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      amountString,
                      style: GoogleFonts.inter(
                        color: isIncome
                            ? Theme.of(context).colorScheme.primary
                            : Theme.of(context).colorScheme.error,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
            const Divider(color: Colors.white10, height: 1),
          ],
        );
      }).toList(),
    );
  }
}
