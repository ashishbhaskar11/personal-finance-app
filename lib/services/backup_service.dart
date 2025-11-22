import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import '../models/transaction_model.dart';
import '../services/storage_service.dart';

class BackupService {
  final StorageService _storageService = StorageService();

  Future<void> createBackup() async {
    await _storageService.init();
    final transactions = _storageService.getTransactions();
    
    // Convert to JSON
    final List<Map<String, dynamic>> jsonList = transactions.map((tx) {
      return {
        'id': tx.id,
        'amount': tx.amount,
        'category': tx.category,
        'date': tx.date.toIso8601String(),
        'notes': tx.notes,
        'type': tx.type.index, // Store enum index
      };
    }).toList();
    
    final jsonString = jsonEncode(jsonList);
    
    // Write to file
    final directory = await getApplicationDocumentsDirectory();
    final dateStr = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    final file = File('${directory.path}/finance_backup_$dateStr.json');
    await file.writeAsString(jsonString);
    
    // Share file
    await Share.shareXFiles([XFile(file.path)], text: 'My Finance Backup');
  }

  Future<bool> restoreBackup() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );

      if (result != null) {
        File file = File(result.files.single.path!);
        String jsonString = await file.readAsString();
        List<dynamic> jsonList = jsonDecode(jsonString);
        
        await _storageService.init();
        await _storageService.clearAll();
        
        for (var item in jsonList) {
          final tx = TransactionModel(
            id: item['id'],
            amount: item['amount'],
            category: item['category'],
            date: DateTime.parse(item['date']),
            notes: item['notes'],
            type: TransactionType.values[item['type']],
          );
          await _storageService.addTransaction(tx);
        }
        return true;
      }
    } catch (e) {
      print('Error restoring backup: $e');
    }
    return false;
  }
}
