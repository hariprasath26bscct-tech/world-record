import 'package:material_ui/material_ui.dart';

import '../models/fare_tariff.dart';

class TariffScreen extends StatefulWidget {
  const TariffScreen({
    super.key,
    required this.tariff,
    required this.onTariffChanged,
  });

  final FareTariff tariff;
  final Future<void> Function(FareTariff) onTariffChanged;

  @override
  State<TariffScreen> createState() => _TariffScreenState();
}

class _TariffScreenState extends State<TariffScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _minimumFareController;
  late final TextEditingController _includedKmController;
  late final TextEditingController _perKmController;
  late final TextEditingController _nightSurchargeController;
  late final TextEditingController _waitingChargeController;

  @override
  void initState() {
    super.initState();
    _minimumFareController = TextEditingController(
      text: _format(widget.tariff.minimumFare),
    );
    _includedKmController = TextEditingController(
      text: _format(widget.tariff.includedKm),
    );
    _perKmController = TextEditingController(
      text: _format(widget.tariff.perKm),
    );
    _nightSurchargeController = TextEditingController(
      text: _format(widget.tariff.nightSurchargePercent),
    );
    _waitingChargeController = TextEditingController(
      text: _format(widget.tariff.waitingChargePerMinute),
    );
  }

  @override
  void dispose() {
    _minimumFareController.dispose();
    _includedKmController.dispose();
    _perKmController.dispose();
    _nightSurchargeController.dispose();
    _waitingChargeController.dispose();
    super.dispose();
  }

  String _format(double value) =>
      value == value.roundToDouble() ? value.toStringAsFixed(0) : '$value';

  String? _validateAmount(String? value) {
    final number = double.tryParse(value?.trim() ?? '');
    if (number == null || !number.isFinite || number < 0) {
      return 'Enter zero or a positive number';
    }
    return null;
  }

  Future<void> _saveTariff() async {
    if (!_formKey.currentState!.validate()) return;
    try {
      await widget.onTariffChanged(
        FareTariff(
          minimumFare: double.parse(_minimumFareController.text.trim()),
          includedKm: double.parse(_includedKmController.text.trim()),
          perKm: double.parse(_perKmController.text.trim()),
          nightSurchargePercent: double.parse(
            _nightSurchargeController.text.trim(),
          ),
          waitingChargePerMinute: double.parse(
            _waitingChargeController.text.trim(),
          ),
        ),
      );
    } on Exception catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save tariff settings: $error')),
      );
      return;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Tariff settings saved')));
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        children: [
          Text(
            'Tariff setting',
            style: Theme.of(context).textTheme.headlineMedium
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            'Set the meter rates used for your fare estimates.',
            style: Theme.of(context).textTheme.bodyLarge
                ?.copyWith(color: colors.onSurfaceVariant),
          ),
          const SizedBox(height: 22),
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
                    'Rates vary by city. Enter your local meter values; the sample defaults are not official rates.',
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: colors.onTertiaryContainer),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Form(
            key: _formKey,
            child: Column(
              children: [
                _TariffField(
                  controller: _minimumFareController,
                  label: 'Minimum fare',
                  helper: 'Minimum charge for a trip',
                  suffix: '₹',
                  icon: Icons.flag_outlined,
                  validator: _validateAmount,
                ),
                const SizedBox(height: 13),
                _TariffField(
                  controller: _includedKmController,
                  label: 'Included distance',
                  helper: 'Distance covered by the base fare',
                  suffix: 'km',
                  icon: Icons.straighten,
                  validator: _validateAmount,
                ),
                const SizedBox(height: 13),
                _TariffField(
                  controller: _perKmController,
                  label: 'Each extra kilometre',
                  helper:
                      'Charge for each kilometre after the included distance',
                  suffix: '₹ / km',
                  icon: Icons.add_road,
                  validator: _validateAmount,
                ),
                const SizedBox(height: 13),
                _TariffField(
                  controller: _nightSurchargeController,
                  label: 'Night charge',
                  helper: 'Percentage added to the estimate at night',
                  suffix: '%',
                  icon: Icons.nightlight_outlined,
                  validator: (value) {
                    final error = _validateAmount(value);
                    if (error != null) return error;
                    if (double.parse(value!.trim()) > 100) {
                      return 'Enter a value no greater than 100%';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 13),
                _TariffField(
                  controller: _waitingChargeController,
                  label: 'Waiting charge',
                  helper: 'Charge for each minute of waiting',
                  suffix: '₹ / min',
                  icon: Icons.hourglass_bottom,
                  validator: _validateAmount,
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          SizedBox(
            height: 54,
            child: FilledButton.icon(
              onPressed: _saveTariff,
              icon: const Icon(Icons.save_outlined),
              label: const Text(
                'Save tariff settings',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TariffField extends StatelessWidget {
  const _TariffField({
    required this.controller,
    required this.label,
    required this.helper,
    required this.suffix,
    required this.icon,
    required this.validator,
  });

  final TextEditingController controller;
  final String label;
  final String helper;
  final String suffix;
  final IconData icon;
  final FormFieldValidator<String> validator;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
        labelText: label,
        helperText: helper,
        suffixText: suffix,
        prefixIcon: Icon(icon),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
        filled: true,
      ),
      validator: validator,
    );
  }
}
