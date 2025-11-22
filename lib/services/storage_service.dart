import 'dart:convert';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/transaction_model.dart';

class StorageService {
  static const String _boxName = 'transactions';

  Future<void> init() async {
    await Hive.initFlutter();
    if (!Hive.isAdapterRegistered(0)) {
      Hive.registerAdapter(TransactionTypeAdapter());
    }
    if (!Hive.isAdapterRegistered(1)) {
      Hive.registerAdapter(TransactionModelAdapter());
    }

    // Encryption Logic
    try {
      const secureStorage = FlutterSecureStorage(
        iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
      );
      // Check if key exists
      String? encryptionKeyString = await secureStorage.read(key: 'hive_key');
      if (encryptionKeyString == null) {
        final key = Hive.generateSecureKey();
        await secureStorage.write(
          key: 'hive_key',
          value: base64UrlEncode(key),
        );
        encryptionKeyString = base64UrlEncode(key);
      }
      
      final encryptionKey = base64Url.decode(encryptionKeyString!);
      
      try {
        await Hive.openBox<TransactionModel>(
          _boxName,
          encryptionCipher: HiveAesCipher(encryptionKey),
        );
      } catch (e) {
        print('Error opening encrypted box: $e. Attempting to recover/wipe.');
        await Hive.deleteBoxFromDisk(_boxName);
        await Hive.openBox<TransactionModel>(
          _boxName,
          encryptionCipher: HiveAesCipher(encryptionKey),
        );
      }
    } catch (e) {
      print('Critical Error initializing SecureStorage: $e. Fallback to unencrypted box.');
      // Fallback: Open unencrypted box if secure storage fails completely
      // This might happen if Keychain is inaccessible.
      // Note: This splits data into encrypted vs unencrypted depending on launch success, 
      // but prevents the app from crashing.
      if (!Hive.isBoxOpen(_boxName)) {
         await Hive.openBox<TransactionModel>(_boxName);
      }
    }
  }

  Box<TransactionModel> get _box => Hive.box<TransactionModel>(_boxName);

  List<TransactionModel> getTransactions() {
    return _box.values.toList();
  }

  Future<void> addTransaction(TransactionModel transaction) async {
    await _box.put(transaction.id, transaction);
  }

  Future<void> deleteTransaction(String id) async {
    await _box.delete(id);
  }
  
  Future<void> clearAll() async {
    await _box.clear();
  }
}
