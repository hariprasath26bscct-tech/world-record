import 'package:material_ui/material_ui.dart';

class ShowDriveScreen extends StatelessWidget {
  const ShowDriveScreen({
    super.key,
    required this.estimatedFare,
    required this.distanceKm,
  });

  final ValueListenable<double> estimatedFare;
  final ValueListenable<double> distanceKm;

  String _formatCurrency(double amount) {
    final decimals = amount == amount.roundToDouble() ? 0 : 2;
    return '₹${amount.toStringAsFixed(decimals)}';
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Live trip fare')),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.local_taxi, size: 56),
                const SizedBox(height: 18),
                const Text(
                  'ESTIMATED FARE',
                  style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1),
                ),
                const SizedBox(height: 8),
                ValueListenableBuilder<double>(
                  valueListenable: estimatedFare,
                  builder: (context, fare, _) => FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      _formatCurrency(fare),
                      style: Theme.of(context).textTheme.displayLarge?.copyWith(
                        fontSize: 88,
                        fontWeight: FontWeight.w900,
                        color: colors.primary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                ValueListenableBuilder<double>(
                  valueListenable: distanceKm,
                  builder: (context, distance, _) => Text(
                    '${distance.toStringAsFixed(2)} km',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Estimate updates as the GPS trip meter records distance.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
