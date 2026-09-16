import 'package:flutter/foundation.dart';

import '../models/asset.dart';
import '../models/asset_category.dart';
import '../models/expense_entry.dart';
import '../models/expense_filters.dart';
import '../models/spending_summary.dart';
import '../services/expense_service.dart';
import '../services/storage_service.dart';
import '../storage/storage_exception.dart';

/// Loads spend line items and applies month / year / asset / category filters.
class SpendingProvider extends ChangeNotifier {
  SpendingProvider({
    required this._expenseService,
    required this._storage,
  });

  final ExpenseService _expenseService;
  final StorageService _storage;

  bool _isLoading = false;
  bool _hasLoaded = false;
  String? _errorMessage;

  List<ExpenseEntry> _allEntries = const [];
  List<Asset> _assets = const [];
  List<String> _categories = const [];
  ExpenseFilters _filters = const ExpenseFilters();
  SpendingSummary _summary = const SpendingSummary.empty();
  SpendingSummary _filteredSummary = const SpendingSummary.empty();

  bool get isLoading => _isLoading;
  bool get hasLoaded => _hasLoaded;
  String? get errorMessage => _errorMessage;
  bool get hasError => _errorMessage != null;

  ExpenseFilters get filters => _filters;
  SpendingSummary get summary => _summary;
  SpendingSummary get filteredSummary => _filteredSummary;
  List<Asset> get assets => _assets;
  List<String> get categories => _categories;

  /// Available years present in expense data (descending).
  List<int> get availableYears {
    final years = _allEntries.map((e) => e.date.year).toSet().toList()
      ..sort((a, b) => b.compareTo(a));
    return years;
  }

  /// Recent expenses after filters, newest first.
  List<ExpenseEntry> get entries =>
      ExpenseService.applyFilters(_allEntries, _filters);

  bool get isEmpty => _hasLoaded && _allEntries.isEmpty;

  Future<void> load({bool showLoading = true}) async {
    if (showLoading) {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();
    }

    try {
      final results = await Future.wait([
        _expenseService.loadEntries(),
        _storage.getAllAssets(),
      ]);
      final loaded = results[0] as List<ExpenseEntry>;
      final assets = results[1] as List<Asset>;

      assets.sort((a, b) => a.displayTitle.compareTo(b.displayTitle));
      final categorySet = <String>{
        for (final asset in assets) AssetCategory.normalize(asset.category),
      }..addAll(AssetCategory.labels);

      _allEntries = loaded;
      _assets = assets;
      _categories = categorySet.toList()..sort();
      _summary = ExpenseService.summarize(loaded);
      _recomputeFiltered();
      _hasLoaded = true;
      _errorMessage = null;
    } on StorageException catch (error) {
      _errorMessage = error.message;
    } catch (_) {
      _errorMessage = 'Could not load spending.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void setFilters(ExpenseFilters filters) {
    if (filters == _filters) return;
    _filters = filters;
    _recomputeFiltered();
    notifyListeners();
  }

  void clearFilters() {
    if (_filters.isEmpty) return;
    _filters = const ExpenseFilters();
    _recomputeFiltered();
    notifyListeners();
  }

  void _recomputeFiltered() {
    final filtered = ExpenseService.applyFilters(_allEntries, _filters);
    _filteredSummary = ExpenseService.summarize(filtered);
  }
}
