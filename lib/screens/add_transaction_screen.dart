import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../models/transaction_model.dart';
import '../providers/transaction_provider.dart';

class AddTransactionScreen extends StatefulWidget {
  final TransactionModel? transactionToEdit;

  const AddTransactionScreen({super.key, this.transactionToEdit});

  @override
  State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _amountController;
  late TextEditingController _categoryController;
  late TextEditingController _notesController;
  
  late TransactionType _type;
  late DateTime _selectedDate;
  
  // Predefined categories for suggestion
  final List<String> _expenseCategories = ['Food', 'Transport', 'Shopping', 'Bills', 'Entertainment', 'Health', 'Other'];
  final List<String> _incomeCategories = ['Salary', 'Freelance', 'Business', 'Gift', 'Investment', 'Other'];

  @override
  void initState() {
    super.initState();
    final tx = widget.transactionToEdit;
    _amountController = TextEditingController(text: tx?.amount.toString() ?? '');
    _categoryController = TextEditingController(text: tx?.category ?? '');
    _notesController = TextEditingController(text: tx?.notes ?? '');
    _type = tx?.type ?? TransactionType.expense;
    _selectedDate = tx?.date ?? DateTime.now();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _categoryController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  void _saveTransaction() {
    if (_formKey.currentState!.validate()) {
      String categoryInput = _categoryController.text.trim();
      String finalCategory = categoryInput;
      String finalNotes = _notesController.text;

      // Check if category is in the predefined list
      final validCategories = _type == TransactionType.expense ? _expenseCategories : _incomeCategories;
      
      if (!validCategories.contains(categoryInput)) {
        finalCategory = 'Other';
        if (categoryInput.isNotEmpty) {
          // Avoid duplicating the note if editing and it's already there
          if (!finalNotes.contains('Category: $categoryInput')) {
             finalNotes = finalNotes.isEmpty ? 'Category: $categoryInput' : '$finalNotes | Category: $categoryInput';
          }
        }
      }

      final transaction = TransactionModel(
        id: widget.transactionToEdit?.id ?? const Uuid().v4(),
        amount: double.parse(_amountController.text),
        category: finalCategory.isEmpty ? 'Other' : finalCategory,
        date: _selectedDate,
        notes: finalNotes,
        type: _type,
      );

      Provider.of<TransactionProvider>(context, listen: false).addTransaction(transaction);
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.transactionToEdit == null ? 'Add Transaction' : 'Edit Transaction'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Type Toggle
              Center(
                child: SegmentedButton<TransactionType>(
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
                  selected: {_type},
                  onSelectionChanged: (Set<TransactionType> newSelection) {
                    setState(() {
                      _type = newSelection.first;
                      // Clear category when switching type as suggestions change
                      _categoryController.clear();
                    });
                  },
                  style: ButtonStyle(
                    backgroundColor: MaterialStateProperty.resolveWith<Color>(
                      (Set<MaterialState> states) {
                        if (states.contains(MaterialState.selected)) {
                          return _type == TransactionType.expense ? Colors.redAccent.withOpacity(0.2) : Colors.greenAccent.withOpacity(0.2);
                        }
                        return Colors.transparent;
                      },
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              
              // Amount
              TextFormField(
                controller: _amountController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                textInputAction: TextInputAction.next,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Amount',
                  prefixText: '₹ ',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter an amount';
                  }
                  if (double.tryParse(value) == null) {
                    return 'Please enter a valid number';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              
              // Category
              TextFormField(
                controller: _categoryController,
                decoration: const InputDecoration(
                  labelText: 'Category',
                  border: OutlineInputBorder(),
                  suffixIcon: Icon(Icons.category),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter a category';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 8),
              // Quick Category Chips
              Wrap(
                spacing: 8.0,
                children: (_type == TransactionType.expense ? _expenseCategories : _incomeCategories).map((category) {
                  return ChoiceChip(
                    label: Text(category),
                    selected: _categoryController.text == category,
                    onSelected: (bool selected) {
                      setState(() {
                        if (selected) {
                          _categoryController.text = category;
                        } else {
                          _categoryController.clear();
                        }
                      });
                    },
                  );
                }).toList(),
              ),
              
              const SizedBox(height: 16),
              
              // Date
              InkWell(
                onTap: () => _selectDate(context),
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Date',
                    border: OutlineInputBorder(),
                    suffixIcon: Icon(Icons.calendar_today),
                  ),
                  child: Text(
                    DateFormat('MMM d, yyyy').format(_selectedDate),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              
              // Notes
              TextFormField(
                controller: _notesController,
                decoration: const InputDecoration(
                  labelText: 'Notes (Optional)',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.note),
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 32),
              
              // Save Button
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _saveTransaction,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.indigo,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: Text(
                    widget.transactionToEdit == null ? 'Save Transaction' : 'Update Transaction',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
