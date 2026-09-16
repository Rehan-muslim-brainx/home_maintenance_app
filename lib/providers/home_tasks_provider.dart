import 'package:flutter/foundation.dart';

import '../models/home_task.dart';
import '../models/home_task_status.dart';
import '../models/task_frequency.dart';
import '../services/reminder_scheduler.dart';
import '../services/storage_service.dart';
import '../storage/storage_exception.dart';

/// Loads and mutates recurring home tasks (separate from asset maintenance).
class HomeTasksProvider extends ChangeNotifier {
  HomeTasksProvider(
    this._storage, {
    this.reminderScheduler,
  });

  final StorageService _storage;
  final ReminderScheduler? reminderScheduler;

  bool _isLoading = false;
  bool _hasLoaded = false;
  bool _isSaving = false;
  String? _errorMessage;
  bool _showInactive = false;

  List<HomeTask> _tasks = const [];

  bool get isLoading => _isLoading;
  bool get hasLoaded => _hasLoaded;
  bool get isSaving => _isSaving;
  String? get errorMessage => _errorMessage;
  bool get hasError => _errorMessage != null;
  bool get showInactive => _showInactive;

  List<HomeTask> get tasks {
    if (_showInactive) return _tasks;
    return _tasks.where((t) => t.isActive).toList(growable: false);
  }

  List<HomeTask> get allTasks => _tasks;

  int get overdueCount => _tasks
      .where((t) => t.isActive && t.status == HomeTaskStatus.overdue)
      .length;

  int get dueSoonCount => _tasks
      .where(
        (t) =>
            t.isActive &&
            (t.status == HomeTaskStatus.dueSoon ||
                t.status == HomeTaskStatus.dueToday),
      )
      .length;

  bool get isEmpty => _hasLoaded && tasks.isEmpty;

  void setShowInactive(bool value) {
    if (_showInactive == value) return;
    _showInactive = value;
    notifyListeners();
  }

  Future<void> load({bool showLoading = true}) async {
    if (showLoading) {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();
    }

    try {
      _tasks = await _storage.getAllHomeTasks();
      _hasLoaded = true;
      _errorMessage = null;
    } on StorageException catch (error) {
      _errorMessage = error.message;
      _hasLoaded = true;
    } catch (_) {
      _errorMessage = 'Could not load home tasks.';
      _hasLoaded = true;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<HomeTask?> addTask({
    required String title,
    required String category,
    String? description,
    String? assetId,
    required TaskFrequency frequency,
    int? customIntervalDays,
    required DateTime nextDueDate,
    DateTime? lastCompletedDate,
    String? notes,
    bool isActive = true,
  }) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final task = await _storage.addHomeTask(
        title: title,
        category: category,
        description: description,
        assetId: assetId,
        frequency: frequency,
        customIntervalDays: customIntervalDays,
        nextDueDate: nextDueDate,
        lastCompletedDate: lastCompletedDate,
        notes: notes,
        isActive: isActive,
      );
      await load(showLoading: false);
      await _resyncReminders();
      return task;
    } on StorageException catch (error) {
      _errorMessage = error.message;
      return null;
    } catch (_) {
      _errorMessage = 'Could not save task.';
      return null;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<HomeTask?> updateTask(HomeTask task) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final updated = await _storage.updateHomeTask(task);
      await load(showLoading: false);
      await _resyncReminders();
      return updated;
    } on StorageException catch (error) {
      _errorMessage = error.message;
      return null;
    } catch (_) {
      _errorMessage = 'Could not update task.';
      return null;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<HomeTask?> completeTask(String id, {DateTime? completedOn}) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final updated = await _storage.completeHomeTask(
        id,
        completedOn: completedOn,
      );
      await load(showLoading: false);
      await _resyncReminders();
      return updated;
    } on StorageException catch (error) {
      _errorMessage = error.message;
      return null;
    } catch (_) {
      _errorMessage = 'Could not complete task.';
      return null;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> setActive(String id, bool isActive) async {
    try {
      await _storage.setHomeTaskActive(id, isActive);
      await load(showLoading: false);
      await _resyncReminders();
      return true;
    } on StorageException catch (error) {
      _errorMessage = error.message;
      notifyListeners();
      return false;
    } catch (_) {
      _errorMessage = 'Could not update task status.';
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteTask(String id) async {
    try {
      await _storage.deleteHomeTask(id);
      await load(showLoading: false);
      await _resyncReminders();
      return true;
    } on StorageException catch (error) {
      _errorMessage = error.message;
      notifyListeners();
      return false;
    } catch (_) {
      _errorMessage = 'Could not delete task.';
      notifyListeners();
      return false;
    }
  }

  Future<HomeTask?> getById(String id) => _storage.getHomeTaskById(id);

  Future<void> _resyncReminders() async {
    try {
      await reminderScheduler?.resyncAll();
    } catch (error) {
      debugPrint('Reminder resync failed: $error');
    }
  }
}
