import 'package:material_ui/material_ui.dart';

import '../models/fare_check.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({
    super.key,
    required this.checks,
    required this.onDeleteCheck,
  });

  final List<FareCheck> checks;
  final Future<void> Function(FareCheck) onDeleteCheck;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _searchController = TextEditingController();
  static const _monthLabels = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _formatCurrency(double amount) {
    final decimalPlaces = amount == amount.roundToDouble() ? 0 : 2;
    return '₹${amount.toStringAsFixed(decimalPlaces)}';
  }

  String _formatDate(DateTime date) {
    final local = date.toLocal();
    final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
    final minute = local.minute.toString().padLeft(2, '0');
    final period = local.hour < 12 ? 'AM' : 'PM';
    return '${local.day}/${local.month}/${local.year} · $hour:$minute $period';
  }

  bool _matchesSearch(FareCheck check, String query) {
    if (query.isEmpty) return true;
    final searchableText = [
      check.verdict,
      check.distanceKm.toString(),
      _formatCurrency(check.estimatedFare),
      _formatCurrency(check.quotedFare),
      _formatDate(check.checkedAt),
      check.passengerCount.toString(),
    ].join(' ').toLowerCase();
    return searchableText.contains(query);
  }

  List<_MonthlySpend> _monthlySpending() {
    final now = DateTime.now();
    return List.generate(6, (index) {
      final month = DateTime(now.year, now.month - 5 + index);
      final total = widget.checks
          .where((check) {
            final localDate = check.checkedAt.toLocal();
            return localDate.year == month.year &&
                localDate.month == month.month;
          })
          .fold<double>(0, (sum, check) => sum + check.quotedFare);
      return _MonthlySpend(
        label: _monthLabels[month.month - 1],
        total: total,
      );
    });
  }

  Future<void> _confirmDelete(FareCheck check) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete trip?'),
        content: const Text('This trip will be removed from saved history.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await widget.onDeleteCheck(check);
    } on Exception catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.toString().replaceFirst('Exception: ', '')),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final query = _searchController.text.trim().toLowerCase();
    final filteredChecks = widget.checks
        .where((check) => _matchesSearch(check, query))
        .toList();
    final monthlySpending = _monthlySpending();
    final maximumMonthlySpend = monthlySpending.fold<double>(
      0,
      (maximum, month) => month.total > maximum ? month.total : maximum,
    );

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        children: [
          Text(
            'Your trips',
            style: Theme.of(
              context,
            ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          if (widget.checks.isNotEmpty) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Monthly auto spending',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'Amount paid · last 6 months',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 10),
                    for (final month in monthlySpending)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 36,
                              child: Text(
                                month.label,
                                style: Theme.of(context).textTheme.labelMedium,
                              ),
                            ),
                            Expanded(
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: FractionallySizedBox(
                                  widthFactor: maximumMonthlySpend == 0
                                      ? 0
                                      : month.total / maximumMonthlySpend,
                                  child: Container(
                                    height: 12,
                                    decoration: BoxDecoration(
                                      color: colors.primary,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            SizedBox(
                              width: 68,
                              child: Text(
                                _formatCurrency(month.total),
                                textAlign: TextAlign.end,
                                style: Theme.of(context).textTheme.labelMedium
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
          TextField(
            controller: _searchController,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: 'Search trip history',
              hintText: 'Date, distance, fare, or status',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _searchController.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear search',
                      onPressed: () {
                        _searchController.clear();
                        setState(() {});
                      },
                      icon: const Icon(Icons.clear),
                    ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (widget.checks.isEmpty) ...[
            Text(
              'Fare checks you save will appear here.',
              style: Theme.of(
                context,
              ).textTheme.bodyLarge?.copyWith(color: colors.onSurfaceVariant),
            ),
            const SizedBox(height: 28),
            Icon(
              Icons.receipt_long_outlined,
              size: 64,
              color: colors.primary,
            ),
            const SizedBox(height: 12),
            Center(
              child: Text(
                'No trips yet',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
          ] else if (filteredChecks.isEmpty) ...[
            Text(
              'No trips match your search.',
              style: Theme.of(
                context,
              ).textTheme.bodyLarge?.copyWith(color: colors.onSurfaceVariant),
            ),
          ] else ...[
            Text(
              '${filteredChecks.length} '
              '${filteredChecks.length == 1 ? 'trip' : 'trips'}',
              style: Theme.of(
                context,
              ).textTheme.bodyLarge?.copyWith(color: colors.onSurfaceVariant),
            ),
            const SizedBox(height: 12),
            for (final check in filteredChecks) ...[
              Card(
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  leading: CircleAvatar(
                    backgroundColor: colors.secondaryContainer,
                    child: Icon(
                      Icons.electric_rickshaw,
                      color: colors.onSecondaryContainer,
                    ),
                  ),
                  title: Text(
                    check.verdict,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    '${check.distanceKm.toStringAsFixed(2)} km · '
                    '${_formatCurrency(check.estimatedFare)} estimated · '
                    '${_formatCurrency(check.quotedFare)} paid\n'
                    '${check.passengerCount > 1 ? '${check.passengerCount} passengers · ' : ''}'
                    '${_formatDate(check.checkedAt)}',
                  ),
                  isThreeLine: true,
                  trailing: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _formatCurrency(check.quotedFare),
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      IconButton(
                        tooltip: 'Delete trip record',
                        visualDensity: VisualDensity.compact,
                        onPressed: () => _confirmDelete(check),
                        icon: const Icon(Icons.delete_outline),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ],
        ],
      ),
    );
  }
}

class _MonthlySpend {
  const _MonthlySpend({required this.label, required this.total});

  final String label;
  final double total;
}
