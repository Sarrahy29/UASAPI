import 'package:flutter/foundation.dart';
import '../models/user.dart';
import '../services/database_helper.dart';

class DatabaseService extends ChangeNotifier {
  final DatabaseHelper _databaseHelper = DatabaseHelper();

  // User operations
  Future<int> insertUser(User user) async {
    final result = await _databaseHelper.insertUser(user);
    notifyListeners();
    return result;
  }

  Future<List<User>> getAllUsers() async {
    return await _databaseHelper.getAllUsers();
  }

  Future<User?> getUserById(int id) async {
    return await _databaseHelper.getUserById(id);
  }

  Future<int> updateUser(User user) async {
    final result = await _databaseHelper.updateUser(user);
    notifyListeners();
    return result;
  }

  Future<int> deleteUser(int id) async {
    final result = await _databaseHelper.deleteUser(id);
    notifyListeners();
    return result;
  }

  // Add other database operations here as needed
  // For example, if you add more tables like Posts, Settings, etc.
  
  Future<void> initializeDatabase() async {
    // Database is initialized automatically when needed
    await _databaseHelper.database;
  }
}