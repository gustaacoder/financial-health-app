import 'package:financial_health_app/core/utils/color_utils.dart';
import 'package:financial_health_app/core/utils/icon_utils.dart';
import 'package:financial_health_app/data/models/transaction_model.dart';
import 'package:financial_health_app/data/providers/auth_provider.dart'; // Import AuthProvider
import 'package:financial_health_app/data/providers/dashboard_provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int touchedIndex = -1;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<DashboardProvider>(context, listen: false).fetchDashboardData();
    });
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final String? userName = authProvider.userName;

    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      body: SafeArea(
        child: Consumer<DashboardProvider>(
          builder: (context, provider, child) {
            if (provider.status == DashboardStatus.loading && provider.transactions.isEmpty) {
              return const Center(child: CircularProgressIndicator());
            }
            if (provider.status == DashboardStatus.error) {
              return Center(child: Text(provider.errorMessage, style: const TextStyle(color: Colors.white)));
            }
            return RefreshIndicator(
              onRefresh: provider.fetchDashboardData,
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
                children: [
                  _buildHeader(userName),
                  const SizedBox(height: 32),
                  _buildBalanceCard(provider.totalBalance),
                  const SizedBox(height: 32),
                  _buildChartSection(provider),
                  const SizedBox(height: 32),
                  _buildRecentActivities(provider.transactions),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeader(String? userName) {
    final String firstName = userName?.split(' ').first ?? 'Usuário';

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Olá,', style: GoogleFonts.inter(color: Colors.white.withOpacity(0.7), fontSize: 18)),
            Text(
              firstName,
              style: GoogleFonts.inter(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        const CircleAvatar(
          radius: 25,
          backgroundColor: Color(0xFF1E293B),
          child: Icon(Icons.person, color: Colors.white70),
        ),
      ],
    );
  }

  Widget _buildBalanceCard(double totalBalance) {
    final currencyFormatter = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          colors: [Color(0xFF10B981), Color(0xFF06B6D4)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [BoxShadow(color: const Color(0xFF06B6D4).withOpacity(0.3), blurRadius: 15, offset: const Offset(0, 5))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Saldo Total', style: GoogleFonts.inter(color: Colors.white.withOpacity(0.9), fontSize: 16)),
          const SizedBox(height: 8),
          Text(currencyFormatter.format(totalBalance), style: GoogleFonts.inter(color: Colors.white, fontSize: 36, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  Widget _buildChartSection(DashboardProvider provider) {
    final details = provider.categoryDetails;
    if (details.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: const Color(0xFF1E293B), borderRadius: BorderRadius.circular(20)),
      child: Column(
        children: [
          Text('Gastos por Categoria', style: GoogleFonts.inter(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 24),
          SizedBox(
            height: 200,
            child: PieChart(
              PieChartData(
                pieTouchData: PieTouchData(touchCallback: (FlTouchEvent event, pieTouchResponse) {
                  setState(() {
                    if (!event.isInterestedForInteractions || pieTouchResponse == null || pieTouchResponse.touchedSection == null) {
                      touchedIndex = -1;
                      return;
                    }
                    touchedIndex = pieTouchResponse.touchedSection!.touchedSectionIndex;
                  });
                }),
                borderData: FlBorderData(show: false),
                sectionsSpace: 4,
                centerSpaceRadius: 60,
                sections: showingSections(details),
              ),
            ),
          ),
          const SizedBox(height: 24),
          _buildLegend(details),
        ],
      ),
    );
  }

  List<PieChartSectionData> showingSections(Map<String, Map<String, dynamic>> categoryDetails) {
    final totalExpense = categoryDetails.values.fold<double>(0.0, (sum, item) => sum + item['amount']);
    if (totalExpense == 0) return [];
    
    int i = 0;
    return categoryDetails.entries.map((entry) {
      final isTouched = i == touchedIndex;
      final fontSize = isTouched ? 20.0 : 14.0;
      final radius = isTouched ? 50.0 : 40.0;
      final value = entry.value['amount'];
      final percentage = (value / totalExpense) * 100;

      final sectionData = PieChartSectionData(
        color: hexToColor(entry.value['color']),
        value: value,
        title: '${percentage.toStringAsFixed(0)}%',
        radius: radius,
        titleStyle: GoogleFonts.inter(fontSize: fontSize, fontWeight: FontWeight.bold, color: Colors.white),
      );
      i++;
      return sectionData;
    }).toList();
  }

  Widget _buildLegend(Map<String, Map<String, dynamic>> categoryDetails) {
    return Wrap(
      spacing: 24,
      runSpacing: 12,
      alignment: WrapAlignment.center,
      children: categoryDetails.entries.map((entry) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(getIconData(entry.value['icon']), color: hexToColor(entry.value['color']), size: 20),
            const SizedBox(width: 8),
            Text(entry.key, style: GoogleFonts.inter(color: Colors.white70, fontSize: 14)),
          ],
        );
      }).toList(),
    );
  }

  Widget _buildRecentActivities(List<TransactionModel> transactions) {
     final currencyFormatter = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Atividades Recentes', style: GoogleFonts.inter(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        if (transactions.isEmpty)
           Padding(
             padding: const EdgeInsets.symmetric(vertical: 20.0),
             child: Center(child: Text("Nenhuma atividade recente.", style: GoogleFonts.inter(color: Colors.white54))),
           )
        else
          ...transactions.take(5).map((transaction) {
            final isIncome = transaction.type == 'income';
            final amountString = (isIncome ? '+ ' : '- ') + currencyFormatter.format(transaction.amount);
            return _buildActivityItem(
              icon: getIconData(transaction.category.icon),
              color: hexToColor(transaction.category.color),
              title: transaction.description,
              subtitle: DateFormat('dd/MM/yyyy').format(transaction.date),
              amount: amountString,
              isIncome: isIncome,
            );
        })
      ],
    );
  }

  Widget _buildActivityItem({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required String amount,
    bool isIncome = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Row(
        children: [
          CircleAvatar(backgroundColor: const Color(0xFF1E293B), child: Icon(icon, color: color, size: 20)),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: GoogleFonts.inter(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w500)),
                Text(subtitle, style: GoogleFonts.inter(color: Colors.white54, fontSize: 14)),
              ],
            ),
          ),
          Text(amount, style: GoogleFonts.inter(color: isIncome ? const Color(0xFF10B981) : Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}
