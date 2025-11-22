import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../providers/transaction_provider.dart';
import '../models/transaction_model.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  TransactionType _selectedType = TransactionType.expense;
  String _selectedFilter = 'This Month'; // 'This Week', 'This Month', 'Custom'
  DateTime _customMonth = DateTime.now();

  @override
  void initState() {
    super.initState();
    // Set initial filter to This Month
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _applyFilter('This Month');
    });
  }

  void _applyFilter(String filter) {
    final now = DateTime.now();
    DateTime start;
    DateTime end;

    if (filter == 'This Week') {
      // Find the start of the week (Monday)
      // weekday: 1=Mon, 7=Sun
      start = now.subtract(Duration(days: now.weekday - 1));
      start = DateTime(start.year, start.month, start.day); // Midnight
      end = start.add(const Duration(days: 6, hours: 23, minutes: 59, seconds: 59));
    } else if (filter == 'This Month') {
      start = DateTime(now.year, now.month, 1);
      end = DateTime(now.year, now.month + 1, 0, 23, 59, 59); // Last day of month
    } else if (filter == 'Custom') {
      start = DateTime(_customMonth.year, _customMonth.month, 1);
      end = DateTime(_customMonth.year, _customMonth.month + 1, 0, 23, 59, 59);
    } else {
      // Default fallback
      start = DateTime(now.year, now.month, 1);
      end = DateTime(now.year, now.month + 1, 0, 23, 59, 59);
    }

    setState(() {
      _selectedFilter = filter;
    });

    Provider.of<TransactionProvider>(context, listen: false).setDateFilter(start, end);
  }

  Future<void> _selectCustomMonth(BuildContext context) async {
    final DateTime? picked = await showDialog<DateTime>(
      context: context,
      builder: (BuildContext context) {
        int year = _customMonth.year;
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left),
                    onPressed: () => setState(() => year--),
                  ),
                  Text('$year'),
                  IconButton(
                    icon: const Icon(Icons.chevron_right),
                    onPressed: () => setState(() => year++),
                  ),
                ],
              ),
              content: SizedBox(
                width: 300,
                height: 300,
                child: GridView.builder(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    childAspectRatio: 1.5,
                  ),
                  itemCount: 12,
                  itemBuilder: (context, index) {
                    final month = DateTime(year, index + 1);
                    final isSelected = year == _customMonth.year && (index + 1) == _customMonth.month;
                    return InkWell(
                      onTap: () {
                        Navigator.pop(context, month);
                      },
                      child: Container(
                        margin: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: isSelected ? Theme.of(context).primaryColor : null,
                          borderRadius: BorderRadius.circular(8),
                          border: isSelected ? null : Border.all(color: Colors.grey.shade300),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          DateFormat('MMM').format(month),
                          style: TextStyle(
                            color: isSelected ? Colors.white : Colors.black,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            );
          },
        );
      },
    );

    if (picked != null) {
      setState(() {
        _customMonth = picked;
      });
      _applyFilter('Custom');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Analytics'),
      ),
      body: Consumer<TransactionProvider>(
        builder: (context, provider, child) {
          final categoryData = provider.getCategoryBreakdown(_selectedType);
          final total = _selectedType == TransactionType.expense ? provider.totalExpense : provider.totalIncome;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                // Filter Chips
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ChoiceChip(
                        label: const Text('This Week'),
                        selected: _selectedFilter == 'This Week',
                        onSelected: (selected) {
                          if (selected) _applyFilter('This Week');
                        },
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: const Text('This Month'),
                        selected: _selectedFilter == 'This Month',
                        onSelected: (selected) {
                          if (selected) _applyFilter('This Month');
                        },
                      ),
                      const SizedBox(width: 8),
                      ActionChip(
                        label: Text(_selectedFilter == 'Custom' 
                            ? DateFormat('MMM yyyy').format(_customMonth) 
                            : 'Select Month'),
                        avatar: const Icon(Icons.calendar_month, size: 16),
                        backgroundColor: _selectedFilter == 'Custom' ? Theme.of(context).colorScheme.primaryContainer : null,
                        onPressed: () => _selectCustomMonth(context),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Toggle Type
                SegmentedButton<TransactionType>(
                  segments: const [
                    ButtonSegment(
                      value: TransactionType.expense,
                      label: Text('Expense'),
                      icon: Icon(Icons.arrow_upward),
                    ),
                    ButtonSegment(
                      value: TransactionType.income,
                      label: Text('Income'),
                      icon: Icon(Icons.arrow_downward),
                    ),
                  ],
                  selected: {_selectedType},
                  onSelectionChanged: (Set<TransactionType> newSelection) {
                    setState(() {
                      _selectedType = newSelection.first;
                    });
                  },
                ),
                const SizedBox(height: 24),
                
                // Pie Chart
                Text(
                  '${_selectedType == TransactionType.expense ? "Expense" : "Income"} Breakdown',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  'Total: ₹${total.toStringAsFixed(2)}',
                  style: TextStyle(fontSize: 16, color: Colors.grey[700]),
                ),
                const SizedBox(height: 16),
                
                if (categoryData.isEmpty)
                  const SizedBox(height: 200, child: Center(child: Text('No data available for this period')))
                else
                  SizedBox(
                    height: 250,
                    child: PieChart(
                      PieChartData(
                        sectionsSpace: 2,
                        centerSpaceRadius: 40,
                        sections: categoryData.entries.map((entry) {
                          final percentage = (entry.value / total) * 100;
                          final index = categoryData.keys.toList().indexOf(entry.key);
                          return PieChartSectionData(
                            color: Colors.primaries[index % Colors.primaries.length],
                            value: entry.value,
                            title: '${percentage.toStringAsFixed(1)}%',
                            radius: 50,
                            titleStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                
                const SizedBox(height: 24),
                
                // Legend
                if (categoryData.isNotEmpty)
                  Column(
                    children: categoryData.entries.map((entry) {
                      final index = categoryData.keys.toList().indexOf(entry.key);
                      final color = Colors.primaries[index % Colors.primaries.length];
                      return ListTile(
                        leading: CircleAvatar(backgroundColor: color, radius: 8),
                        title: Text(entry.key),
                        trailing: Text('₹${entry.value.toStringAsFixed(2)}'),
                      );
                    }).toList(),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
