import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/constants/ui_constants.dart';
import '../../core/utils/currency_utils.dart';
import '../../models/expense_entry.dart';
import '../../models/spending_summary.dart';
import '../../providers/spending_provider.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/empty_state_widget.dart';
import '../../widgets/common/error_view.dart';
import '../../widgets/common/loading_view.dart';
import '../../widgets/common/section_header.dart';
import '../../widgets/spending/expense_list_tile.dart';
import '../maintenance/maintenance_detail_screen.dart';
import '../repairs/repair_detail_screen.dart';

/// Home spending overview derived from maintenance and repair records.
class SpendingScreen extends StatefulWidget {
  const SpendingScreen({super.key});

  @override
  State<SpendingScreen> createState() => _SpendingScreenState();
}

class _SpendingScreenState extends State<SpendingScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<SpendingProvider>().load();
    });
  }

  Future<void> _openEntry(ExpenseEntry entry) async {
    final provider = context.read<SpendingProvider>();
    if (entry.type == ExpenseType.maintenance) {
      await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => MaintenanceDetailScreen(recordId: entry.id),
        ),
      );
    } else {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => RepairDetailScreen(repairId: entry.id),
        ),
      );
    }
    if (!mounted) return;
    await provider.load(showLoading: false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Spending'),
        actions: [
          Consumer<SpendingProvider>(
            builder: (context, spending, _) {
              if (spending.filters.isEmpty) return const SizedBox.shrink();
              return TextButton(
                onPressed: spending.clearFilters,
                child: const Text('Clear'),
              );
            },
          ),
        ],
      ),
      body: Consumer<SpendingProvider>(
        builder: (context, spending, _) {
          if (spending.isLoading && !spending.hasLoaded) {
            return const LoadingView(message: 'Loading spending…');
          }

          if (spending.hasError && !spending.hasLoaded) {
            return ErrorView(
              message: spending.errorMessage ?? 'Something went wrong.',
              onRetry: () => spending.load(),
            );
          }

          if (spending.isEmpty) {
            return RefreshIndicator(
              onRefresh: () => spending.load(showLoading: false),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(UiConstants.screenPadding),
                children: [
                  SizedBox(
                    height: MediaQuery.sizeOf(context).height * 0.5,
                    child: const EmptyStateWidget(
                      icon: Icons.payments_outlined,
                      title: 'No expenses yet',
                      subtitle:
                          'Costs logged on maintenance and repair records will show up here.',
                      compact: true,
                    ),
                  ),
                ],
              ),
            );
          }

          final entries = spending.entries;
          final summary = spending.summary;

          return RefreshIndicator(
            onRefresh: () => spending.load(showLoading: false),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                UiConstants.screenPadding,
                UiConstants.screenPadding,
                UiConstants.screenPadding,
                UiConstants.pageBottomPadding,
              ),
              children: [
                _MonthYearTotals(summary: summary),
                const SizedBox(height: UiConstants.sectionGap),
                _BreakdownCard(summary: summary),
                const SizedBox(height: UiConstants.sectionGap),
                const SectionHeader(
                  title: 'Filters',
                  subtitle: 'Month, year, asset, or category',
                ),
                const SizedBox(height: UiConstants.itemGap),
                _FilterBar(spending: spending),
                if (!spending.filters.isEmpty) ...[
                  const SizedBox(height: UiConstants.itemGap),
                  Text(
                    'Filtered total: ${CurrencyUtils.format(spending.filteredSummary.total)}'
                    ' · ${entries.length} item${entries.length == 1 ? '' : 's'}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                ],
                const SizedBox(height: UiConstants.sectionGap),
                SectionHeader(
                  title: 'Recent expenses',
                  subtitle: entries.isEmpty
                      ? 'No matches for these filters'
                      : '${entries.length} item${entries.length == 1 ? '' : 's'} · newest first',
                ),
                const SizedBox(height: UiConstants.itemGap),
                if (entries.isEmpty)
                  const EmptyStateWidget(
                    icon: Icons.filter_alt_outlined,
                    title: 'No matching expenses',
                    subtitle: 'Try clearing or changing filters.',
                    compact: true,
                  )
                else
                  ...entries.map(
                    (entry) => Padding(
                      padding: const EdgeInsets.only(
                        bottom: UiConstants.itemGap,
                      ),
                      child: ExpenseListTile(
                        entry: entry,
                        onTap: () => _openEntry(entry),
                      ),
                    ),
                  ),
                if (spending.hasError) ...[
                  const SizedBox(height: 12),
                  Material(
                    color: Theme.of(context)
                        .colorScheme
                        .errorContainer
                        .withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.error_outline,
                            size: 20,
                            color: Theme.of(context)
                                .colorScheme
                                .onErrorContainer,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              spending.errorMessage!,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onErrorContainer,
                                  ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _MonthYearTotals extends StatelessWidget {
  const _MonthYearTotals({required this.summary});

  final SpendingSummary summary;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _TotalCard(
            label: 'Total this month',
            amount: summary.currentMonth,
            icon: Icons.calendar_view_month_outlined,
          ),
        ),
        const SizedBox(width: UiConstants.itemGap),
        Expanded(
          child: _TotalCard(
            label: 'Total this year',
            amount: summary.currentYear,
            icon: Icons.calendar_today_outlined,
          ),
        ),
      ],
    );
  }
}

class _TotalCard extends StatelessWidget {
  const _TotalCard({
    required this.label,
    required this.amount,
    required this.icon,
  });

  final String label;
  final double amount;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: colors.primary),
          const SizedBox(height: 10),
          Text(
            CurrencyUtils.format(amount),
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _BreakdownCard extends StatelessWidget {
  const _BreakdownCard({required this.summary});

  final SpendingSummary summary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'All-time breakdown',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          _BreakdownRow(
            label: 'Maintenance',
            amount: summary.totalMaintenance,
          ),
          const SizedBox(height: 8),
          _BreakdownRow(
            label: 'Repairs',
            amount: summary.totalRepair,
          ),
          const Divider(height: 20),
          _BreakdownRow(
            label: 'Total spending',
            amount: summary.total,
            emphasize: true,
          ),
        ],
      ),
    );
  }
}

class _BreakdownRow extends StatelessWidget {
  const _BreakdownRow({
    required this.label,
    required this.amount,
    this.emphasize = false,
  });

  final String label;
  final double amount;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = emphasize
        ? theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)
        : theme.textTheme.bodyMedium;

    return Row(
      children: [
        Expanded(child: Text(label, style: style)),
        Text(CurrencyUtils.format(amount), style: style),
      ],
    );
  }
}

class _FilterBar extends StatelessWidget {
  const _FilterBar({required this.spending});

  final SpendingProvider spending;

  static final _monthFormat = DateFormat.MMM();

  @override
  Widget build(BuildContext context) {
    final filters = spending.filters;
    final years = spending.availableYears;

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<int?>(
                // ignore: deprecated_member_use
                value: filters.month,
                decoration: const InputDecoration(
                  labelText: 'Month',
                  isDense: true,
                ),
                items: [
                  const DropdownMenuItem<int?>(
                    value: null,
                    child: Text('All'),
                  ),
                  for (var m = 1; m <= 12; m++)
                    DropdownMenuItem<int?>(
                      value: m,
                      child: Text(_monthFormat.format(DateTime(2020, m))),
                    ),
                ],
                onChanged: (month) {
                  spending.setFilters(
                    filters.copyWith(
                      month: month,
                      clearMonth: month == null,
                    ),
                  );
                },
              ),
            ),
            const SizedBox(width: UiConstants.itemGap),
            Expanded(
              child: DropdownButtonFormField<int?>(
                // ignore: deprecated_member_use
                value: filters.year,
                decoration: const InputDecoration(
                  labelText: 'Year',
                  isDense: true,
                ),
                items: [
                  const DropdownMenuItem<int?>(
                    value: null,
                    child: Text('All'),
                  ),
                  ...years.map(
                    (year) => DropdownMenuItem<int?>(
                      value: year,
                      child: Text('$year'),
                    ),
                  ),
                ],
                onChanged: (year) {
                  spending.setFilters(
                    filters.copyWith(
                      year: year,
                      clearYear: year == null,
                    ),
                  );
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: UiConstants.itemGap),
        DropdownButtonFormField<String?>(
          // ignore: deprecated_member_use
          value: filters.assetId,
          decoration: const InputDecoration(
            labelText: 'Asset',
            isDense: true,
          ),
          items: [
            const DropdownMenuItem<String?>(
              value: null,
              child: Text('All assets'),
            ),
            ...spending.assets.map(
              (asset) => DropdownMenuItem<String?>(
                value: asset.id,
                child: Text(
                  asset.displayTitle,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
          onChanged: (assetId) {
            spending.setFilters(
              filters.copyWith(
                assetId: assetId,
                clearAssetId: assetId == null,
              ),
            );
          },
        ),
        const SizedBox(height: UiConstants.itemGap),
        DropdownButtonFormField<String?>(
          // ignore: deprecated_member_use
          value: filters.category,
          decoration: const InputDecoration(
            labelText: 'Category',
            isDense: true,
          ),
          items: [
            const DropdownMenuItem<String?>(
              value: null,
              child: Text('All categories'),
            ),
            ...spending.categories.map(
              (category) => DropdownMenuItem<String?>(
                value: category,
                child: Text(category),
              ),
            ),
          ],
          onChanged: (category) {
            spending.setFilters(
              filters.copyWith(
                category: category,
                clearCategory: category == null,
              ),
            );
          },
        ),
      ],
    );
  }
}
