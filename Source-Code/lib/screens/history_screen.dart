import 'package:material_ui/material_ui.dart';

import '../models/fare_check.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key, required this.checks});

  final List<FareCheck> checks;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SafeArea(
      child: checks.isEmpty
          ? ListView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
              children: [
                Text(
                  'Your checks',
                  style: Theme.of(context).textTheme.headlineMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                Text(
                  'Fare checks you make will show up here.',
                  style: Theme.of(context).textTheme.bodyLarge
                      ?.copyWith(color: colors.onSurfaceVariant),
                ),
                const SizedBox(height: 32),
                Icon(
                  Icons.receipt_long_outlined,
                  size: 64,
                  color: colors.primary,
                ),
                const SizedBox(height: 12),
                Center(
                  child: Text(
                    'No checks yet',
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
              children: [
                Text(
                  'Your checks',
                  style: Theme.of(context).textTheme.headlineMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Text(
                  '${checks.length} ${checks.length == 1 ? 'fare check' : 'fare checks'}',
                  style: Theme.of(context).textTheme.bodyLarge
                      ?.copyWith(color: colors.onSurfaceVariant),
                ),
                const SizedBox(height: 18),
                for (final check in checks) ...[
                  Card(
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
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
                        '${check.distanceKm.toStringAsFixed(1)} km'
                        '${check.waitingMinutes > 0 ? ' · ${check.waitingMinutes.toStringAsFixed(0)} min wait' : ''}'
                        ' · ₹${check.estimatedFare.toStringAsFixed(0)} estimated\n'
                        '${check.passengerCount > 1 ? '₹${check.estimatedFarePerPerson.toStringAsFixed(0)} each · ${check.passengerCount} passengers\n' : ''}'
                        '${_formatDate(check.checkedAt)}',
                      ),
                      isThreeLine: check.passengerCount > 1,
                      trailing: Text(
                        '₹${check.quotedFare.toStringAsFixed(0)}',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ],
            ),
    );
  }

  String _formatDate(DateTime date) {
    final local = date.toLocal();
    final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
    final minute = local.minute.toString().padLeft(2, '0');
    final period = local.hour < 12 ? 'AM' : 'PM';
    return '${local.day}/${local.month}/${local.year} · $hour:$minute $period';
  }
}
