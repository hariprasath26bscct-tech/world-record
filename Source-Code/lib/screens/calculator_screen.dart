import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/fare_check.dart';
import '../models/fare_tariff.dart';

class CalculatorScreen extends StatefulWidget {
  const CalculatorScreen({
    super.key,
    required this.tariff,
    required this.onTariffSettings,
    required this.onCheckSaved,
  });

  final FareTariff tariff;
  final VoidCallback onTariffSettings;
  final ValueChanged<FareCheck> onCheckSaved;

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

String _formatCurrency(double amount) {
  final decimalPlaces = amount == amount.roundToDouble() ? 0 : 2;
  return '₹${amount.toStringAsFixed(decimalPlaces)}';
}

String _formatSignedCurrency(double amount) {
  if (amount == 0) return _formatCurrency(amount);
  final sign = amount > 0 ? '+' : '-';
  return '$sign${_formatCurrency(amount.abs())}';
}

class _CalculatorScreenState extends State<CalculatorScreen>
    with WidgetsBindingObserver {
  final _formKey = GlobalKey<FormState>();
  final _distanceController = TextEditingController();
  final _quotedFareController = TextEditingController();
  final _waitingMinutesController = TextEditingController(text: '0');
  final Stopwatch _waitingStopwatch = Stopwatch();
  bool _isNightRide = false;
  bool _hasManualNightOverride = false;
  bool _hasWaitingTimerStarted = false;
  bool _isWaitingTimerRunning = false;
  Timer? _nightChargeTimer;
  Timer? _waitingTimer;
  double _waitingBaseMinutes = 0;
  FareCheck? _result;

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _nightChargeTimer?.cancel();
    _waitingTimer?.cancel();
    _distanceController.dispose();
    _quotedFareController.dispose();
    _waitingMinutesController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _isNightRide = _automaticNightChargeValue();
    _nightChargeTimer = Timer.periodic(
      const Duration(minutes: 1),
      (_) => _refreshAutomaticNightCharge(),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshAutomaticNightCharge();
      if (_isWaitingTimerRunning && mounted) {
        setState(_syncWaitingMinutesField);
      }
    }
  }

  @override
  void didUpdateWidget(covariant CalculatorScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final scheduleChanged =
        oldWidget.tariff.nightChargeEnabled !=
            widget.tariff.nightChargeEnabled ||
        oldWidget.tariff.nightStartMinuteOfDay !=
            widget.tariff.nightStartMinuteOfDay ||
        oldWidget.tariff.nightEndMinuteOfDay !=
            widget.tariff.nightEndMinuteOfDay;
    if (!widget.tariff.nightChargeEnabled) {
      _hasManualNightOverride = false;
      _isNightRide = false;
    } else if (scheduleChanged && !_hasManualNightOverride) {
      _isNightRide = _automaticNightChargeValue();
    }
  }

  bool _automaticNightChargeValue() =>
      widget.tariff.nightChargeEnabled &&
      widget.tariff.isNightChargeTime(DateTime.now());

  void _refreshAutomaticNightCharge() {
    if (!mounted || _hasManualNightOverride) return;
    final automaticValue = _automaticNightChargeValue();
    if (automaticValue != _isNightRide) {
      setState(() => _isNightRide = automaticValue);
    }
  }

  double get _waitingMinutes {
    if (!_hasWaitingTimerStarted) {
      return _readNumber(_waitingMinutesController)!;
    }
    return _waitingBaseMinutes + _waitingStopwatch.elapsed.inSeconds / 60.0;
  }

  String _formatTimer(Duration elapsed) {
    final hours = elapsed.inHours.toString().padLeft(2, '0');
    final minutes = elapsed.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = elapsed.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$hours:$minutes:$seconds';
  }

  void _startWaitingTimer() {
    if (!_hasWaitingTimerStarted) {
      _waitingBaseMinutes = _readNumber(_waitingMinutesController)!;
      _waitingStopwatch.reset();
      _hasWaitingTimerStarted = true;
    }
    FocusScope.of(context).unfocus();
    _waitingStopwatch.start();
    _waitingTimer?.cancel();
    _waitingTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        _syncWaitingMinutesField();
        _result = null;
      });
    });
    setState(() {
      _isWaitingTimerRunning = true;
      _result = null;
    });
  }

  void _pauseWaitingTimer() {
    _waitingStopwatch.stop();
    _waitingTimer?.cancel();
    setState(() {
      _isWaitingTimerRunning = false;
      _syncWaitingMinutesField();
      _result = null;
    });
  }

  void _resetWaitingTimer() {
    _waitingTimer?.cancel();
    _waitingStopwatch
      ..stop()
      ..reset();
    setState(() {
      _hasWaitingTimerStarted = false;
      _isWaitingTimerRunning = false;
      _waitingBaseMinutes = 0;
      _waitingMinutesController.text = '0';
      _result = null;
    });
  }

  void _syncWaitingMinutesField() {
    final minutes = _waitingMinutes;
    final text = minutes.toStringAsFixed(3);
    _waitingMinutesController.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  void _resetTripDetails() {
    FocusScope.of(context).unfocus();
    _formKey.currentState?.reset();
    _waitingTimer?.cancel();
    _waitingStopwatch
      ..stop()
      ..reset();
    _distanceController.clear();
    _quotedFareController.clear();
    _waitingMinutesController.text = '0';
    setState(() {
      _result = null;
      _hasManualNightOverride = false;
      _isNightRide = _automaticNightChargeValue();
      _hasWaitingTimerStarted = false;
      _isWaitingTimerRunning = false;
      _waitingBaseMinutes = 0;
    });
  }

  double? _readNumber(TextEditingController controller) =>
      double.tryParse(controller.text.trim());

  String? _validateNumber(String? value, {bool allowZero = false}) {
    final normalized = value?.trim() ?? '';
    if (normalized.isEmpty) return 'This field is required';
    final number = double.tryParse(normalized);
    if (number == null || !number.isFinite) return 'Enter a valid number';
    if (number < 0) return 'Negative values are not allowed';
    if (!allowZero && number == 0) return 'Value must be greater than zero';
    return null;
  }

  void _checkFare() {
    if (!_formKey.currentState!.validate()) return;

    final distance = _readNumber(_distanceController)!;
    final quotedFare = _readNumber(_quotedFareController)!;
    final waitingMinutes = _waitingMinutes;
    final tariff = widget.tariff;
    final baseFare = tariff.minimumFare;
    final distanceFare = distance > tariff.includedKm
        ? (distance - tariff.includedKm) * tariff.perKm
        : 0.0;
    final waitingCharge = waitingMinutes * tariff.waitingChargePerMinute;
    final nightChargeApplies = _isNightRide && tariff.nightChargeEnabled;
    final beforeNightCharge = baseFare + distanceFare + waitingCharge;
    final nightCharge = nightChargeApplies
        ? beforeNightCharge * tariff.nightSurchargePercent / 100
        : 0.0;
    final estimatedFare = beforeNightCharge + nightCharge;
    final result = FareCheck(
      distanceKm: distance,
      quotedFare: quotedFare,
      baseFare: baseFare,
      distanceFare: distanceFare,
      nightCharge: nightCharge,
      waitingCharge: waitingCharge,
      estimatedFare: estimatedFare,
      waitingMinutes: waitingMinutes,
      isNightRide: nightChargeApplies,
      checkedAt: DateTime.now(),
    );

    setState(() => _result = result);
    widget.onCheckSaved(result);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final tariff = widget.tariff;
    final nightStart = TimeOfDay(
      hour: tariff.nightStartMinuteOfDay ~/ 60,
      minute: tariff.nightStartMinuteOfDay % 60,
    ).format(context);
    final nightEnd = TimeOfDay(
      hour: tariff.nightEndMinuteOfDay ~/ 60,
      minute: tariff.nightEndMinuteOfDay % 60,
    ).format(context);
    return SafeArea(
      child: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        children: [
          Text(
            'Is this fare fair?',
            style: Theme.of(context).textTheme.headlineMedium
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 5),
          Text(
            'Enter the driver’s price and trip details to check.',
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
                        label: 'Distance (km)',
                        hint: 'e.g. 2.5',
                        suffix: 'km',
                        icon: Icons.near_me_outlined,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _numberField(
                        controller: _quotedFareController,
                        label: 'Driver’s price',
                        suffix: '₹',
                        icon: Icons.currency_rupee,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _numberField(
                  controller: _waitingMinutesController,
                  label: 'Waiting time',
                  hint: 'Optional; enter 0 if none',
                  suffix: 'min',
                  icon: Icons.hourglass_bottom,
                  allowZero: true,
                  readOnly: _hasWaitingTimerStarted,
                ),
                const SizedBox(height: 8),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Icon(Icons.timer_outlined, color: colors.primary),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Waiting timer',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                              Text(
                                _formatTimer(_waitingStopwatch.elapsed),
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w800),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Reset waiting timer',
                          onPressed: _resetWaitingTimer,
                          icon: const Icon(Icons.restart_alt),
                        ),
                        FilledButton.tonalIcon(
                          onPressed: _isWaitingTimerRunning
                              ? _pauseWaitingTimer
                              : _startWaitingTimer,
                          icon: Icon(
                            _isWaitingTimerRunning
                                ? Icons.pause
                                : Icons.play_arrow,
                          ),
                          label: Text(
                            _isWaitingTimerRunning
                                ? 'Pause'
                                : _hasWaitingTimerStarted
                                ? 'Resume'
                                : 'Start',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                Card(
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 15),
                    leading: Icon(Icons.speed, color: colors.primary),
                    title: const Text(
                      'Your tariff',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      '₹${tariff.minimumFare.toStringAsFixed(0)} minimum · '
                      '${tariff.includedKm.toStringAsFixed(1)} km included · '
                      '₹${tariff.perKm.toStringAsFixed(0)}/km · '
                      '₹${tariff.waitingChargePerMinute.toStringAsFixed(2)}/min wait',
                    ),
                    trailing: IconButton(
                      tooltip: 'Edit tariff setting',
                      onPressed: widget.onTariffSettings,
                      icon: const Icon(Icons.edit_outlined),
                    ),
                  ),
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
                      'Night charge',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      tariff.nightChargeEnabled
                          ? 'Turns on automatically from $nightStart to '
                                '$nightEnd. Tap to change for this ride.'
                          : 'Disabled in tariff settings',
                    ),
                    value: tariff.nightChargeEnabled && _isNightRide,
                    onChanged: tariff.nightChargeEnabled
                        ? (value) => setState(() {
                            _isNightRide = value;
                            _hasManualNightOverride = true;
                          })
                        : null,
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
          const SizedBox(height: 8),
          SizedBox(
            height: 50,
            child: OutlinedButton.icon(
              onPressed: _resetTripDetails,
              icon: const Icon(Icons.restart_alt),
              label: const Text('Reset trip details'),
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
    String? hint,
    required String suffix,
    required IconData icon,
    bool allowZero = false,
    bool readOnly = false,
  }) {
    return TextFormField(
      controller: controller,
      readOnly: readOnly,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        suffixText: suffix,
        prefixIcon: Icon(icon, size: 20),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
        filled: true,
      ),
      validator: (value) => _validateNumber(value, allowZero: allowZero),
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
    final overcharged = result.verdict == 'Overcharged';
    final slightlyHigh = result.verdict == 'Slightly high';
    final background = overcharged
        ? colors.errorContainer
        : slightlyHigh
        ? colors.tertiaryContainer
        : colors.secondaryContainer;
    final foreground = overcharged
        ? colors.onErrorContainer
        : slightlyHigh
        ? colors.onTertiaryContainer
        : colors.onSecondaryContainer;
    final differencePercent = result.priceDifferencePercent;
    final differenceDirection = result.priceDifference > 0
        ? 'above estimate'
        : result.priceDifference < 0
        ? 'below estimate'
        : 'matches estimate';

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
                  overcharged || slightlyHigh
                      ? Icons.info_outline
                      : Icons.check_circle_outline,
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
            const SizedBox(height: 8),
            Text(
              'Driver’s price: ${_formatCurrency(result.quotedFare)}',
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: foreground, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              'Difference from estimate',
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: foreground, fontWeight: FontWeight.w700),
            ),
            Text(
              differencePercent == null
                  ? '${_formatSignedCurrency(result.priceDifference)} '
                        '(percentage unavailable; estimate is zero)'
                  : '${_formatSignedCurrency(result.priceDifference)} '
                        '(${result.priceDifference > 0 ? '+' : ''}'
                        '${differencePercent.toStringAsFixed(1)}%) '
                        '$differenceDirection',
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: foreground),
            ),
            const SizedBox(height: 8),
            Text(
              'Fare breakdown',
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(color: foreground, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            _BreakdownRow(
              label: 'Base fare',
              amount: _formatCurrency(result.baseFare),
              foreground: foreground,
            ),
            _BreakdownRow(
              label: 'Distance charge',
              amount: _formatCurrency(result.distanceFare),
              foreground: foreground,
            ),
            _BreakdownRow(
              label: 'Night charge',
              amount: _formatCurrency(result.nightCharge),
              foreground: foreground,
            ),
            _BreakdownRow(
              label: 'Waiting charge',
              amount: _formatCurrency(result.waitingCharge),
              foreground: foreground,
            ),
            const Divider(height: 20),
            Text(
              'Total fare',
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: foreground, fontWeight: FontWeight.w700),
            ),
            Text(
              _formatCurrency(result.estimatedFare),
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
              overcharged
                  ? 'The driver’s price is well above this estimate. Consider discussing it before your ride.'
                  : slightlyHigh
                  ? 'The driver’s price is a little above the estimated range.'
                  : 'The driver’s price is within the estimated range.',
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: foreground),
            ),
          ],
        ),
      ),
    );
  }
}

class _BreakdownRow extends StatelessWidget {
  const _BreakdownRow({
    required this.label,
    required this.amount,
    required this.foreground,
  });

  final String label;
  final String amount;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: foreground),
            ),
          ),
          Text(
            amount,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: foreground, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
