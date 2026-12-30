import 'package:material_ui/material_ui.dart';

import '../models/fare_check.dart';

class CalculatorScreen extends StatefulWidget {
  const CalculatorScreen({super.key, required this.onCheckSaved});

  final ValueChanged<FareCheck> onCheckSaved;

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _distanceController = TextEditingController();
  final _quotedFareController = TextEditingController();
  final _baseFareController = TextEditingController(text: '30');
  final _includedKmController = TextEditingController(text: '1.5');
  final _perKmController = TextEditingController(text: '18');
  bool _isNightRide = false;
  FareCheck? _result;

  @override
  void dispose() {
    _distanceController.dispose();
    _quotedFareController.dispose();
    _baseFareController.dispose();
    _includedKmController.dispose();
    _perKmController.dispose();
    super.dispose();
  }

  double? _readNumber(TextEditingController controller) =>
      double.tryParse(controller.text.trim());

  String? _validatePositive(String? value, {bool allowZero = false}) {
    final number = double.tryParse(value?.trim() ?? '');
    if (number == null ||
        !number.isFinite ||
        (allowZero ? number < 0 : number <= 0)) {
      return allowZero
          ? 'Enter zero or a positive number'
          : 'Enter a number greater than zero';
    }
    return null;
  }

  void _checkFare() {
    if (!_formKey.currentState!.validate()) return;

    final distance = _readNumber(_distanceController)!;
    final quotedFare = _readNumber(_quotedFareController)!;
    final baseFare = _readNumber(_baseFareController)!;
    final includedKm = _readNumber(_includedKmController)!;
    final perKm = _readNumber(_perKmController)!;
    final fare =
        baseFare +
        (distance > includedKm ? (distance - includedKm) * perKm : 0);
    final result = FareCheck(
      distanceKm: distance,
      quotedFare: quotedFare,
      estimatedFare: fare * (_isNightRide ? 1.2 : 1),
      isNightRide: _isNightRide,
      checkedAt: DateTime.now(),
    );

    setState(() => _result = result);
    widget.onCheckSaved(result);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        children: [
          Text(
            'Check a fare',
            style: Theme.of(context).textTheme.headlineMedium
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 5),
          Text(
            'A quick estimate for your ride.',
            style: Theme.of(context).textTheme.bodyLarge
                ?.copyWith(color: colors.onSurfaceVariant),
          ),
          const SizedBox(height: 22),
          Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _SectionHeading(icon: Icons.route, title: 'Your trip'),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _numberField(
                        controller: _distanceController,
                        label: 'Distance',
                        suffix: 'km',
                        icon: Icons.near_me_outlined,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _numberField(
                        controller: _quotedFareController,
                        label: 'Quoted fare',
                        suffix: '₹',
                        icon: Icons.currency_rupee,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                _SectionHeading(icon: Icons.speed, title: 'Meter rates'),
                const SizedBox(height: 5),
                Text(
                  'Sample rates — change these to your local meter.',
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: colors.onSurfaceVariant),
                ),
                const SizedBox(height: 12),
                _numberField(
                  controller: _baseFareController,
                  label: 'Base fare',
                  suffix: '₹',
                  icon: Icons.flag_outlined,
                  allowZero: true,
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _numberField(
                        controller: _includedKmController,
                        label: 'Included distance',
                        suffix: 'km',
                        icon: Icons.straighten,
                        allowZero: true,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _numberField(
                        controller: _perKmController,
                        label: 'Each extra km',
                        suffix: '₹',
                        icon: Icons.add_road,
                        allowZero: true,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Card(
                  child: SwitchListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 15),
                    secondary: Icon(
                      Icons.nightlight_outlined,
                      color: colors.primary,
                    ),
                    title: const Text(
                      'Night ride',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: const Text('Adds a 20% estimate surcharge'),
                    value: _isNightRide,
                    onChanged: (value) => setState(() => _isNightRide = value),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 54,
            child: FilledButton.icon(
              onPressed: _checkFare,
              icon: const Icon(Icons.price_check_outlined),
              label: const Text(
                'See my fare estimate',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
          if (_result != null) ...[
            const SizedBox(height: 20),
            _ResultCard(result: _result!),
          ],
          const SizedBox(height: 16),
          Text(
            'This is an estimate, not an official fare quote. Check your local rules and agreed surcharges.',
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: colors.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  Widget _numberField({
    required TextEditingController controller,
    required String label,
    required String suffix,
    required IconData icon,
    bool allowZero = false,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
        labelText: label,
        suffixText: suffix,
        prefixIcon: Icon(icon, size: 20),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
        filled: true,
      ),
      validator: (value) => _validatePositive(value, allowZero: allowZero),
      onChanged: (_) {
        if (_result != null) setState(() => _result = null);
      },
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      children: [
        Icon(icon, color: colors.primary, size: 21),
        const SizedBox(width: 8),
        Text(
          title,
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
      ],
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({required this.result});

  final FareCheck result;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final highFare = result.quotedFare > result.fairMaximum;
    final background = highFare
        ? colors.errorContainer
        : colors.secondaryContainer;
    final foreground = highFare
        ? colors.onErrorContainer
        : colors.onSecondaryContainer;

    return Card(
      color: background,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  highFare ? Icons.info_outline : Icons.check_circle_outline,
                  color: foreground,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    result.verdict,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: foreground,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Estimated fare',
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: foreground),
            ),
            Text(
              '₹${result.estimatedFare.toStringAsFixed(0)}',
              style: Theme.of(context).textTheme.headlineMedium
                  ?.copyWith(color: foreground, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 3),
            Text(
              'Typical range: ₹${result.fairMinimum.toStringAsFixed(0)} – ₹${result.fairMaximum.toStringAsFixed(0)}',
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: foreground),
            ),
            const SizedBox(height: 12),
            Text(
              highFare
                  ? 'The quote is above this estimate. You can discuss the fare before starting your ride.'
                  : 'Compare this estimate with the fare agreed with your driver.',
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: foreground),
            ),
          ],
        ),
      ),
    );
  }
}
