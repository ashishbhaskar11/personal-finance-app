import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/transaction_provider.dart';
import '../models/transaction_model.dart';

class TransactionListScreen extends StatefulWidget {
  const TransactionListScreen({super.key});

  @override
  State<TransactionListScreen> createState() => _TransactionListScreenState();
}

class _TransactionListScreenState extends State<TransactionListScreen> {
  String _selectedFilter = 'All'; // All, 7 Days, 30 Days, This Month

  void _applyFilter(String filter) {
    setState(() {
      _selectedFilter = filter;
    });

    final provider = Provider.of<TransactionProvider>(context, listen: false);
    final now = DateTime.now();
    
    if (filter == 'All') {
      provider.setDateFilter(null, null);
    } else if (filter == '7 Days') {
      provider.setDateFilter(now.subtract(const Duration(days: 7)), now);
    } else if (filter == '30 Days') {
      provider.setDateFilter(now.subtract(const Duration(days: 30)), now);
    } else if (filter == 'This Month') {
      final startOfMonth = DateTime(now.year, now.month, 1);
      final endOfMonth = DateTime(now.year, now.month + 1, 0);
      provider.setDateFilter(startOfMonth, endOfMonth);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Transactions'),
      ),
      body: Column(
        children: [
          // Filter Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.all(16),
            child: Row(
              children: ['All', '7 Days', '30 Days', 'This Month'].map((filter) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: ChoiceChip(
                    label: Text(filter),
                    selected: _selectedFilter == filter,
                    onSelected: (selected) {
                      if (selected) {
                        _applyFilter(filter);
                      }
                    },
                  ),
                );
              }).toList(),
            ),
          ),
          
          // List
          Expanded(
            child: Consumer<TransactionProvider>(
              builder: (context, provider, child) {
                final transactions = provider.filteredTransactions;
                if (transactions.isEmpty) {
                  return const Center(child: Text('No transactions found'));
                }
                return ListView.builder(
                  itemCount: transactions.length,
                  itemBuilder: (context, index) {
                    final tx = transactions[index];
                    return Dismissible(
                      key: Key(tx.id),
                      background: Container(
                        color: Colors.red,
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 20),
                        child: const Icon(Icons.delete, color: Colors.white),
                      ),
                      direction: DismissDirection.endToStart,
                      onDismissed: (direction) {
                        provider.deleteTransaction(tx.id);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Transaction deleted')),
                        );
                      },
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: tx.type == TransactionType.income
                              ? Colors.green.withOpacity(0.1)
                              : Colors.red.withOpacity(0.1),
                          child: Icon(
                            tx.type == TransactionType.income
                                ? Icons.arrow_downward
                                : Icons.arrow_upward,
                            color: tx.type == TransactionType.income ? Colors.green : Colors.red,
                          ),
                        ),
                        title: Text(tx.category, style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(DateFormat('MMM d, yyyy').format(tx.date)),
                            if (tx.notes.isNotEmpty)
                              Text(tx.notes, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                          ],
                        ),
                        trailing: Text(
                          '${tx.type == TransactionType.income ? '+' : '-'} ${NumberFormat.currency(locale: 'en_IN', symbol: '₹').format(tx.amount)}',
                          style: TextStyle(
                            color: tx.type == TransactionType.income ? Colors.green : Colors.red,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
