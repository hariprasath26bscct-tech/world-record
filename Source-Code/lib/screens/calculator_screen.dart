import 'dart:async';

import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';
import 'package:speech_to_text/speech_to_text.dart' as speech;
import 'package:url_launcher/url_launcher.dart';

import '../models/fare_check.dart';
import '../models/fare_tariff.dart';
import '../services/device_location.dart';
import 'route_picker_screen.dart';
import 'show_drive_screen.dart';

class CalculatorScreen extends StatefulWidget {
  const CalculatorScreen({
    super.key,
    required this.tariff,
    required this.onTariffSettings,
    required this.onCheckSaved,
  });

  final FareTariff tariff;
  final VoidCallback onTariffSettings;
  final Future<void> Function(FareCheck) onCheckSaved;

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
  final speech.SpeechToText _speech = speech.SpeechToText();
  final ValueNotifier<double> _liveDistanceKm = ValueNotifier(0);
  final ValueNotifier<double> _liveEstimatedFare = ValueNotifier(0);
  final ValueNotifier<double> _liveFarePerPerson = ValueNotifier(0);
  final ValueNotifier<int> _livePassengerCount = ValueNotifier(1);
  Duration _waitingElapsed = Duration.zero;
  Position? _lastGpsPosition;
  StreamSubscription<Position>? _gpsSubscription;
  TextEditingController? _voiceTarget;
  bool _isNightRide = false;
  bool _hasManualNightOverride = false;
  bool _hasWaitingTimerStarted = false;
  bool _isWaitingTimerRunning = false;
  bool _isGpsTripActive = false;
  bool _isStartingGpsTrip = false;
  bool _isSavingCheck = false;
  bool _isSpeechAvailable = false;
  bool _isSpeechInitializing = false;
  bool _isListening = false;
  String _speechLanguage = 'en';
  String? _voiceError;
  String? _gpsError;
  Timer? _nightChargeTimer;
  Timer? _waitingTimer;
  double _waitingBaseMinutes = 0;
  int _passengerCount = 1;
  FareCheck? _result;

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _nightChargeTimer?.cancel();
    _waitingTimer?.cancel();
    unawaited(_gpsSubscription?.cancel());
    if (_speech.isListening) unawaited(_speech.cancel());
    _distanceController.dispose();
    _quotedFareController.dispose();
    _waitingMinutesController.dispose();
    _liveDistanceKm.dispose();
    _liveEstimatedFare.dispose();
    _liveFarePerPerson.dispose();
    _livePassengerCount.dispose();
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
    _updateLiveEstimate();
  }

  bool _automaticNightChargeValue() =>
      widget.tariff.nightChargeEnabled &&
      widget.tariff.isNightChargeTime(DateTime.now());

  void _refreshAutomaticNightCharge() {
    if (!mounted || _hasManualNightOverride) return;
    final automaticValue = _automaticNightChargeValue();
    if (automaticValue != _isNightRide) {
      setState(() => _isNightRide = automaticValue);
      _updateLiveEstimate();
    }
  }

  double get _waitingMinutes {
    if (!_hasWaitingTimerStarted) {
      return _readNumber(_waitingMinutesController)!;
    }
    return _waitingBaseMinutes + _waitingElapsed.inSeconds / 60.0;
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
      _waitingElapsed = Duration.zero;
      _hasWaitingTimerStarted = true;
    }
    FocusScope.of(context).unfocus();
    _waitingTimer?.cancel();
    _waitingTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        _waitingElapsed += const Duration(seconds: 1);
        _syncWaitingMinutesField();
        _result = null;
      });
      _updateLiveEstimate();
      _updateLiveEstimate();
    });
    setState(() {
      _isWaitingTimerRunning = true;
      _result = null;
    });
    _updateLiveEstimate();
  }

  void _pauseWaitingTimer() {
    _waitingTimer?.cancel();
    setState(() {
      _isWaitingTimerRunning = false;
      _syncWaitingMinutesField();
      _result = null;
    });
  }

  void _resetWaitingTimer() {
    _waitingTimer?.cancel();
    setState(() {
      _hasWaitingTimerStarted = false;
      _isWaitingTimerRunning = false;
      _waitingBaseMinutes = 0;
      _waitingElapsed = Duration.zero;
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
    unawaited(_gpsSubscription?.cancel());
    _gpsSubscription = null;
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
      _waitingElapsed = Duration.zero;
      _isGpsTripActive = false;
      _lastGpsPosition = null;
      _gpsError = null;
      _passengerCount = 1;
    });
    _liveDistanceKm.value = 0;
    _liveEstimatedFare.value = 0;
    _liveFarePerPerson.value = 0;
    _livePassengerCount.value = 1;
  }

  double _estimatedFareFor(double distanceKm, double waitingMinutes) {
    final tariff = widget.tariff;
    final distanceFare = distanceKm > tariff.includedKm
        ? (distanceKm - tariff.includedKm) * tariff.perKm
        : 0.0;
    final subtotal =
        tariff.minimumFare +
        distanceFare +
        waitingMinutes * tariff.waitingChargePerMinute;
    final nightChargeApplies = _isNightRide && tariff.nightChargeEnabled;
    return nightChargeApplies
        ? subtotal * (1 + tariff.nightSurchargePercent / 100)
        : subtotal;
  }

  void _updateLiveEstimate() {
    final distanceKm = _liveDistanceKm.value;
    final waitingMinutes = _hasWaitingTimerStarted
        ? _waitingMinutes
        : double.tryParse(_waitingMinutesController.text.trim()) ?? 0;
    _liveEstimatedFare.value = _estimatedFareFor(distanceKm, waitingMinutes);
    _liveFarePerPerson.value = _liveEstimatedFare.value / _passengerCount;
  }

  Future<void> _openRoutePicker() async {
    final distance = await Navigator.of(context).push<double>(
      MaterialPageRoute<double>(builder: (_) => const RoutePickerScreen()),
    );
    if (!mounted || distance == null) return;
    setState(() {
      _distanceController.text = distance.toStringAsFixed(3);
      _result = null;
    });
  }

  Future<void> _startGpsTrip() async {
    setState(() {
      _isStartingGpsTrip = true;
      _gpsError = null;
    });
    try {
      final start = await DeviceLocation.currentPosition();
      if (!mounted) return;
      await _gpsSubscription?.cancel();
      _lastGpsPosition = start;
      _liveDistanceKm.value = 0;
      _distanceController.text = '0.000';
      _updateLiveEstimate();
      setState(() {
        _isGpsTripActive = true;
        _result = null;
      });
      _gpsSubscription =
          Geolocator.getPositionStream(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.high,
              distanceFilter: 5,
            ),
          ).listen(
            _recordGpsPosition,
            onError: (Object error) {
              if (!mounted) return;
              setState(() {
                _gpsError = 'GPS tracking stopped. Check location services.';
                _isGpsTripActive = false;
              });
            },
          );
    } on Exception catch (error) {
      if (mounted) {
        setState(
          () => _gpsError = error.toString().replaceFirst('Exception: ', ''),
        );
      }
    } finally {
      if (mounted) setState(() => _isStartingGpsTrip = false);
    }
  }

  void _recordGpsPosition(Position position) {
    if (!mounted || !_isGpsTripActive || position.accuracy > 50) return;
    final previous = _lastGpsPosition;
    _lastGpsPosition = position;
    if (previous == null) return;
    final movedMeters = Geolocator.distanceBetween(
      previous.latitude,
      previous.longitude,
      position.latitude,
      position.longitude,
    );
    if (movedMeters < 3) return;
    _liveDistanceKm.value += movedMeters / 1000;
    final distance = _liveDistanceKm.value;
    _distanceController.value = TextEditingValue(
      text: distance.toStringAsFixed(3),
      selection: TextSelection.collapsed(
        offset: distance.toStringAsFixed(3).length,
      ),
    );
    _updateLiveEstimate();
    setState(() => _result = null);
  }

  Future<void> _stopGpsTrip() async {
    await _gpsSubscription?.cancel();
    _gpsSubscription = null;
    if (!mounted) return;
    setState(() => _isGpsTripActive = false);
  }

  Future<void> _showDriveScreen() {
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ShowDriveScreen(
          estimatedFare: _liveEstimatedFare,
          distanceKm: _liveDistanceKm,
          farePerPerson: _liveFarePerPerson,
          passengerCount: _livePassengerCount,
        ),
      ),
    );
  }

  Future<void> _shareEstimateOnWhatsApp() async {
    final result = _result;
    if (result == null) return;

    final message = [
      'Fair Auto fare estimate',
      'Distance: ${result.distanceKm.toStringAsFixed(2)} km',
      'Estimated total: ${_formatCurrency(result.estimatedFare)}',
      'Driver’s price: ${_formatCurrency(result.quotedFare)}',
      'Verdict: ${result.verdict}',
      'Fare breakdown:',
      'Base: ${_formatCurrency(result.baseFare)}',
      'Distance: ${_formatCurrency(result.distanceFare)}',
      'Night: ${_formatCurrency(result.nightCharge)}',
      'Waiting: ${_formatCurrency(result.waitingCharge)}',
      if (result.passengerCount > 1)
        'Per person (${result.passengerCount} passengers): '
            '${_formatCurrency(result.estimatedFarePerPerson)}',
      'Checked: ${result.checkedAt.toLocal()}',
    ].join('\n');
    final whatsappUri = Uri.https('wa.me', '/', {'text': message});
    try {
      final opened = await launchUrl(
        whatsappUri,
        mode: LaunchMode.externalApplication,
      );
      if (!opened) {
        throw Exception('Could not open WhatsApp to share the fare.');
      }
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

  Future<void> _startVoiceInput(TextEditingController controller) async {
    setState(() {
      _voiceError = null;
      _isSpeechInitializing = true;
    });
    try {
      if (_speech.isListening) await _speech.stop();
      if (!_isSpeechAvailable) {
        _isSpeechAvailable = await _speech.initialize(
          onStatus: (status) {
            if (!mounted) return;
            setState(() => _isListening = status == 'listening');
          },
          onError: (error) {
            if (!mounted) return;
            setState(() {
              _isListening = false;
              _voiceError = 'Voice input error: ${error.errorMsg}';
            });
          },
        );
      }
      if (!_isSpeechAvailable) {
        throw Exception('Speech recognition is not available on this device.');
      }
      final locales = await _speech.locales();
      final languagePrefix = _speechLanguage == 'ta' ? 'ta' : 'en';
      final matchingLocales = locales
          .where(
            (locale) =>
                locale.localeId.toLowerCase().startsWith(languagePrefix),
          )
          .toList();
      if (matchingLocales.isEmpty) {
        throw Exception(
          '${_speechLanguage == 'ta' ? 'Tamil' : 'English'} speech recognition '
          'is not installed on this device.',
        );
      }
      matchingLocales.sort((a, b) {
        final aIndia = a.localeId.toLowerCase().contains('_in');
        final bIndia = b.localeId.toLowerCase().contains('_in');
        return aIndia == bIndia ? 0 : (aIndia ? -1 : 1);
      });
      _voiceTarget = controller;
      await _speech.listen(
        listenOptions: speech.SpeechListenOptions(
          partialResults: true,
          listenFor: const Duration(seconds: 20),
          pauseFor: const Duration(seconds: 3),
          localeId: matchingLocales.first.localeId,
        ),
        onResult: (result) {
          final number = _parseSpokenNumber(result.recognizedWords);
          if (!mounted) return;
          if (number == null) {
            setState(
              () => _voiceError = 'Could not recognize a number. Try again.',
            );
            return;
          }
          final text = number.toString();
          setState(() {
            _voiceTarget!.value = TextEditingValue(
              text: text,
              selection: TextSelection.collapsed(offset: text.length),
            );
            _result = null;
            _voiceError = null;
          });
        },
      );
      if (mounted) setState(() => _isListening = true);
    } on Exception catch (error) {
      if (mounted) {
        setState(
          () => _voiceError = error.toString().replaceFirst('Exception: ', ''),
        );
      }
    } finally {
      if (mounted) setState(() => _isSpeechInitializing = false);
    }
  }

  double? _parseSpokenNumber(String words) {
    final normalizedDigits = words.replaceAllMapped(
      RegExp('[\u0BE6-\u0BEF]'),
      (match) =>
          String.fromCharCode(match.group(0)!.codeUnitAt(0) - 0x0be6 + 0x30),
    );
    final numericMatch = RegExp(r'-?\d+(?:[.,]\d+)?')
        .firstMatch(normalizedDigits);
    if (numericMatch != null) {
      return double.tryParse(numericMatch.group(0)!.replaceAll(',', '.'));
    }

    const wordValues = <String, int>{
      'zero': 0,
      'ஶூனியம்': 0,
      'பூஜ்ஜியம்': 0,
      'one': 1,
      'ஒன்று': 1,
      'two': 2,
      'இரண்டு': 2,
      'three': 3,
      'மூன்று': 3,
      'four': 4,
      'நான்கு': 4,
      'five': 5,
      'ஐந்து': 5,
      'six': 6,
      'ஆறு': 6,
      'seven': 7,
      'ஏழு': 7,
      'eight': 8,
      'எட்டு': 8,
      'nine': 9,
      'ஒன்பது': 9,
      'ten': 10,
      'ஐம்பது': 50,
      'நூறு': 100,
      'hundred': 100,
    };
    final tokens = normalizedDigits.toLowerCase().split(
      RegExp('[^a-z\\u0B80-\\u0BFF]+'),
    );
    final decimalIndex = tokens.indexWhere(
      (token) => token == 'point' || token == 'dot' || token == 'புள்ளி',
    );
    final wholeTokens = decimalIndex < 0
        ? tokens
        : tokens.take(decimalIndex).toList();
    final fractionTokens = decimalIndex < 0
        ? <String>[]
        : tokens.skip(decimalIndex + 1).toList();
    var whole = 0;
    for (final token in wholeTokens) {
      final value = wordValues[token];
      if (value == null) continue;
      whole = value == 100 ? (whole == 0 ? 100 : whole * 100) : whole + value;
    }
    var fraction = '';
    for (final token in fractionTokens) {
      final value = wordValues[token];
      if (value != null && value < 10) fraction += value.toString();
    }
    if (!wholeTokens.any(wordValues.containsKey) && fraction.isEmpty) {
      return null;
    }
    return double.tryParse('$whole${fraction.isEmpty ? '' : '.$fraction'}');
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

  Future<void> _checkFare() async {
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
      passengerCount: _passengerCount,
    );

    setState(() {
      _result = result;
      _isSavingCheck = true;
    });
    try {
      await widget.onCheckSaved(result);
    } on Exception catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.toString().replaceFirst('Exception: ', '')),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSavingCheck = false);
    }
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
                    const Expanded(child: Text('Voice input language')),
                    DropdownButton<String>(
                      value: _speechLanguage,
                      items: const [
                        DropdownMenuItem(value: 'en', child: Text('English')),
                        DropdownMenuItem(value: 'ta', child: Text('தமிழ்')),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setState(() {
                            _speechLanguage = value;
                            _voiceError = null;
                          });
                        }
                      },
                    ),
                  ],
                ),
                if (_voiceError != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      _voiceError!,
                      style: TextStyle(color: colors.error),
                    ),
                  ),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _isGpsTripActive ? null : _openRoutePicker,
                    icon: const Icon(Icons.map_outlined),
                    label: const Text('Choose pickup & drop on map'),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 4, bottom: 8),
                  child: Text(
                    'Map routing needs internet. Manual distance, fare checks, '
                    'and saved history work offline.',
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: colors.onSurfaceVariant),
                  ),
                ),
                const Text(
                  'Split between passengers',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                SegmentedButton<int>(
                  segments: const [
                    ButtonSegment(value: 1, label: Text('1')),
                    ButtonSegment(value: 2, label: Text('2')),
                    ButtonSegment(value: 3, label: Text('3')),
                  ],
                  selected: {_passengerCount},
                  onSelectionChanged: (selection) {
                    setState(() {
                      _passengerCount = selection.first;
                      _livePassengerCount.value = _passengerCount;
                      _updateLiveEstimate();
                    });
                  },
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: _numberField(
                        controller: _distanceController,
                        label: 'Distance (km)',
                        hint: 'e.g. 2.5',
                        suffix: '',
                        icon: Icons.near_me_outlined,
                        voiceController: _distanceController,
                        readOnly: _isGpsTripActive,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _numberField(
                        controller: _quotedFareController,
                        label: 'Driver’s price (₹)',
                        suffix: '',
                        icon: Icons.currency_rupee,
                        voiceController: _quotedFareController,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.gps_fixed, color: colors.primary),
                            const SizedBox(width: 8),
                            const Expanded(
                              child: Text(
                                'Live GPS trip meter',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ),
                            if (_isStartingGpsTrip)
                              const SizedBox.square(
                                dimension: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            else
                              FilledButton.tonalIcon(
                                onPressed: _isGpsTripActive
                                    ? _stopGpsTrip
                                    : _startGpsTrip,
                                icon: Icon(
                                  _isGpsTripActive
                                      ? Icons.stop
                                      : Icons.play_arrow,
                                ),
                                label: Text(
                                  _isGpsTripActive ? 'Stop trip' : 'Start trip',
                                ),
                              ),
                          ],
                        ),
                        if (_gpsError != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            _gpsError!,
                            style: TextStyle(color: colors.error),
                          ),
                        ],
                        if (_isGpsTripActive) ...[
                          const SizedBox(height: 10),
                          ValueListenableBuilder<double>(
                            valueListenable: _liveDistanceKm,
                            builder: (context, distance, _) => Text(
                              '${distance.toStringAsFixed(2)} km traveled',
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                          ValueListenableBuilder<double>(
                            valueListenable: _liveEstimatedFare,
                            builder: (context, fare, _) => Text(
                              'Estimated fare: ${_formatCurrency(fare)}',
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                          ),
                          ValueListenableBuilder<double>(
                            valueListenable: _liveFarePerPerson,
                            builder: (context, fare, _) => Text(
                              'Each passenger: ${_formatCurrency(fare)}',
                              style: Theme.of(context).textTheme.bodyLarge
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton.icon(
                              onPressed: _showDriveScreen,
                              icon: const Icon(Icons.open_in_full),
                              label: const Text('Show drive fare'),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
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
                                _formatTimer(_waitingElapsed),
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
                            _updateLiveEstimate();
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
              onPressed: _isSavingCheck ? null : _checkFare,
              icon: _isSavingCheck
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.price_check_outlined),
              label: Text(
                _isSavingCheck ? 'Saving trip…' : 'See my fare estimate',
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
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: OutlinedButton.icon(
                onPressed: _shareEstimateOnWhatsApp,
                icon: const Icon(Icons.share_outlined),
                label: const Text('Share fare estimate on WhatsApp'),
              ),
            ),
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
    TextEditingController? voiceController,
  }) {
    return TextFormField(
      controller: controller,
      readOnly: readOnly,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        suffixText: suffix,
        suffixIcon: voiceController == null
            ? null
            : IconButton(
                tooltip: _isListening && _voiceTarget == voiceController
                    ? 'Stop voice input'
                    : 'Enter $label by voice',
                onPressed: _isSpeechInitializing
                    ? null
                    : () => _isListening && _voiceTarget == voiceController
                          ? _speech.stop()
                          : _startVoiceInput(voiceController),
                icon: Icon(
                  _isListening && _voiceTarget == voiceController
                      ? Icons.mic
                      : Icons.mic_none,
                ),
              ),
        prefixIcon: Icon(icon, size: 20),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
        filled: true,
      ),
      validator: (value) => _validateNumber(value, allowZero: allowZero),
      onChanged: (_) {
        if (_result != null) setState(() => _result = null);
        _updateLiveEstimate();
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
            if (result.passengerCount > 1)
              _BreakdownRow(
                label:
                    'Driver’s price per person (${result.passengerCount} passengers)',
                amount: _formatCurrency(result.quotedFarePerPerson),
                foreground: foreground,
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
            if (result.passengerCount > 1) ...[
              const SizedBox(height: 4),
              Text(
                '${_formatCurrency(result.estimatedFarePerPerson)} per person '
                '(${result.passengerCount} passengers)',
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(color: foreground, fontWeight: FontWeight.w800),
              ),
            ],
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
