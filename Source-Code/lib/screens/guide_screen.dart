import 'package:material_ui/material_ui.dart';

class GuideScreen extends StatelessWidget {
  const GuideScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        children: [
          Text(
            'Know your fare',
            style: Theme.of(context).textTheme.headlineMedium
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            'A few tips for a more confident ride.',
            style: Theme.of(context).textTheme.bodyLarge
                ?.copyWith(color: colors.onSurfaceVariant),
          ),
          const SizedBox(height: 22),
          _TipCard(
            icon: Icons.calculate_outlined,
            title: 'How the fare is estimated',
            description:
                'Base = minimum fare\n'
                'Distance = max(0, trip km − included km) × rate per km\n'
                'Waiting = waiting minutes × waiting rate\n'
                'Night = night-charge percentage × (base + distance + waiting), '
                'when night charge is enabled\n'
                'Estimated total = base + distance + waiting + night',
          ),
          const SizedBox(height: 10),
          _TipCard(
            icon: Icons.speed,
            title: 'Check the meter',
            description: 'Ask whether the meter is in use and confirm it starts from the correct base fare.',
          ),
          const SizedBox(height: 10),
          _TipCard(
            icon: Icons.route,
            title: 'Know the distance',
            description: 'Use a map estimate for your route. Traffic, diversions, and route choice can affect the final trip.',
          ),
          const SizedBox(height: 10),
          _TipCard(
            icon: Icons.nightlight_outlined,
            title: 'Ask about extras',
            description: 'Night, waiting, luggage, or out-of-city surcharges vary. Agree on any extra charges before you travel.',
          ),
          const SizedBox(height: 10),
          _TipCard(
            icon: Icons.tune,
            title: 'Set your city’s rates',
            description: 'The calculator starts with sample rates only. Update the base fare, included distance, and per-kilometre charge for your area.',
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: colors.tertiaryContainer,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline, color: colors.onTertiaryContainer),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Every result is only an estimate, not a guaranteed or '
                    'official fare. The actual amount can differ because of '
                    'route choice, traffic, local rules, meter rates, or agreed '
                    'extra charges. Check your local tariff and agree on the '
                    'fare with the driver.',
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: colors.onTertiaryContainer),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TipCard extends StatelessWidget {
  const _TipCard({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              backgroundColor: colors.secondaryContainer,
              child: Icon(icon, color: colors.onSecondaryContainer, size: 20),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    description,
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: colors.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
