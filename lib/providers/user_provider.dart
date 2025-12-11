import 'package:flutter/foundation.dart';
import '../models/user.dart';
import '../services/database_service.dart';

class UserProvider extends ChangeNotifier {
  final DatabaseService _databaseService = DatabaseService();
  
  List<User> _users = [];
  List<User> get users => _users;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  Future<void> initializeDatabase() async {
    await _databaseService.initializeDatabase();
    await loadUsers();
  }

  Future<void> loadUsers() async {
    _isLoading = true;
    notifyListeners();
    
    try {
      _users = await _databaseService.getAllUsers();
    } catch (e) {
      debugPrint('Error loading users: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addUser(User user) async {
    try {
      await _databaseService.insertUser(user);
      await loadUsers(); // Refresh the list
    } catch (e) {
      debugPrint('Error adding user: $e');
      rethrow;
    }
  }

  Future<void> updateUser(User user) async {
    try {
      await _databaseService.updateUser(user);
      await loadUsers(); // Refresh the list
    } catch (e) {
      debugPrint('Error updating user: $e');
      rethrow;
    }
  }

  Future<void> deleteUser(int id) async {
    try {
      await _databaseService.deleteUser(id);
      await loadUsers(); // Refresh the list
    } catch (e) {
      debugPrint('Error deleting user: $e');
      rethrow;
    }
  }
}