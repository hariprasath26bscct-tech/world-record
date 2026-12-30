import 'package:material_ui/material_ui.dart';

import '../models/fare_check.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.onCalculate,
    required this.onTariffSettings,
    required this.onHistory,
    required this.onHelp,
    this.latestCheck,
  });

  final VoidCallback onCalculate;
  final VoidCallback onTariffSettings;
  final VoidCallback onHistory;
  final VoidCallback onHelp;
  final FareCheck? latestCheck;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: colors.primary,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(Icons.electric_rickshaw, color: colors.onPrimary),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'fair auto',
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  Text(
                    'Know your fare. Ride with confidence.',
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: colors.onSurfaceVariant),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 28),
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: const Color(0xFF191919),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'A fairer ride starts here',
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(
                              color: const Color(0xFFFFD43B),
                              fontWeight: FontWeight.w800,
                              height: 1.15,
                              fontSize: 27,
                            ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Quickly compare a quote with your local meter rates.',
                        style: TextStyle(
                          color: Colors.white,
                          height: 1.4,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(
                  Icons.electric_rickshaw,
                  size: 48,
                  color: Color(0xFFFFD43B),
                ),
              ],
            ),
          ),
          const SizedBox(height: 25),
          Text(
            'What do you need?',
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w800, fontSize: 23),
          ),
          const SizedBox(height: 13),
          Row(
            children: [
              Expanded(
                child: _ActionCard(
                  icon: Icons.calculate_outlined,
                  title: 'Calculate fare',
                  subtitle: 'Check a ride quote',
                  onTap: onCalculate,
                  emphasized: true,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _ActionCard(
                  icon: Icons.tune,
                  title: 'Tariff setting',
                  subtitle: 'Set your local rates',
                  onTap: onTariffSettings,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _ActionCard(
                  icon: Icons.history,
                  title: 'History',
                  subtitle: 'See recent checks',
                  onTap: onHistory,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _ActionCard(
                  icon: Icons.help_outline,
                  title: 'Help',
                  subtitle: 'Tips for your ride',
                  onTap: onHelp,
                ),
              ),
            ],
          ),
          if (latestCheck != null) ...[
            const SizedBox(height: 24),
            Text(
              'Recent check',
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Card(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: colors.secondaryContainer,
                  child: Icon(
                    Icons.receipt_long,
                    color: colors.onSecondaryContainer,
                  ),
                ),
                title: Text(
                  latestCheck!.verdict,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  '${latestCheck!.distanceKm.toStringAsFixed(1)} km trip',
                ),
                trailing: Text(
                  '₹${latestCheck!.quotedFare.toStringAsFixed(0)}',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
          const SizedBox(height: 18),
          Text(
            'Estimates are for guidance only. Actual fares and surcharges vary by location.',
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: colors.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.emphasized = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      color: emphasized ? colors.primaryContainer : colors.surface,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 142,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(
                  icon,
                  color: emphasized
                      ? colors.onSecondaryContainer
                      : colors.primary,
                  size: 27,
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: emphasized ? colors.onPrimaryContainer : null,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 13,
                        color: emphasized
                            ? colors.onPrimaryContainer
                            : colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
