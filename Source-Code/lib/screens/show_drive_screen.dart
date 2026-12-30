import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/device_location.dart';

class ShowDriveScreen extends StatefulWidget {
  const ShowDriveScreen({
    super.key,
    required this.estimatedFare,
    required this.distanceKm,
    required this.farePerPerson,
    required this.passengerCount,
  });

  final ValueListenable<double> estimatedFare;
  final ValueListenable<double> distanceKm;
  final ValueListenable<double> farePerPerson;
  final ValueListenable<int> passengerCount;

  @override
  State<ShowDriveScreen> createState() => _ShowDriveScreenState();
}

class _ShowDriveScreenState extends State<ShowDriveScreen> {
  bool _isSendingSos = false;
  String? _trustedContact;

  @override
  void initState() {
    super.initState();
    _loadTrustedContact();
  }

  Future<void> _loadTrustedContact() async {
    final preferences = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _trustedContact = preferences.getString('fair_auto_sos_contact');
      });
    }
  }

  Future<String?> _askForTrustedContact() async {
    final controller = TextEditingController(text: _trustedContact);
    try {
      return await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Trusted contact'),
          content: TextField(
            controller: controller,
            keyboardType: TextInputType.phone,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9+ ()-]')),
            ],
            decoration: const InputDecoration(
              labelText: 'Phone number',
              hintText: 'Include country code if needed',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, controller.text.trim()),
              child: const Text('Save contact'),
            ),
          ],
        ),
      );
    } finally {
      controller.dispose();
    }
  }

  Future<String?> _getOrSetTrustedContact() async {
    final preferences = await SharedPreferences.getInstance();
    final savedContact = preferences.getString('fair_auto_sos_contact');
    final enteredContact = savedContact ?? await _askForTrustedContact();
    if (enteredContact == null) return null;
    final phone = enteredContact.replaceAll(RegExp(r'[^0-9+]'), '');
    if (phone.replaceAll('+', '').length < 7) {
      throw Exception('Enter a valid trusted contact phone number.');
    }
    if (phone != savedContact) {
      final saved = await preferences.setString('fair_auto_sos_contact', phone);
      if (!saved) throw Exception('The trusted contact could not be saved.');
    }
    if (mounted) setState(() => _trustedContact = phone);
    return phone;
  }

  Future<void> _openSosMessage() async {
    setState(() => _isSendingSos = true);
    try {
      final phone = await _getOrSetTrustedContact();
      if (phone == null || !mounted) return;
      final position = await DeviceLocation.currentPosition();
      final mapLink =
          'https://maps.google.com/?q=${position.latitude},${position.longitude}';
      final message =
          'I need help during my auto ride. My current location: '
          '$mapLink';
      final smsUri = Uri(
        scheme: 'sms',
        path: phone,
        queryParameters: {'body': message},
      );
      final opened = await launchUrl(
        smsUri,
        mode: LaunchMode.externalApplication,
      );
      if (!opened) throw Exception('Could not open the messaging app.');
    } on Exception catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.toString().replaceFirst('Exception: ', '')),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSendingSos = false);
    }
  }

  Future<void> _changeTrustedContact() async {
    try {
      final enteredContact = await _askForTrustedContact();
      if (enteredContact == null) return;
      final phone = enteredContact.replaceAll(RegExp(r'[^0-9+]'), '');
      if (phone.replaceAll('+', '').length < 7) {
        throw Exception('Enter a valid trusted contact phone number.');
      }
      final preferences = await SharedPreferences.getInstance();
      final saved = await preferences.setString('fair_auto_sos_contact', phone);
      if (!saved) throw Exception('The trusted contact could not be saved.');
      if (mounted) setState(() => _trustedContact = phone);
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
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.local_taxi, size: 56),
                const SizedBox(height: 18),
                const Text(
                  'ESTIMATED FARE',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 8),
                ValueListenableBuilder<double>(
                  valueListenable: widget.estimatedFare,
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
                  valueListenable: widget.distanceKm,
                  builder: (context, distance, _) => Text(
                    '${distance.toStringAsFixed(2)} km',
                    style: Theme.of(context).textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(height: 8),
                ValueListenableBuilder<double>(
                  valueListenable: widget.farePerPerson,
                  builder: (context, fare, _) => ValueListenableBuilder<int>(
                    valueListenable: widget.passengerCount,
                    builder: (context, count, _) => Text(
                      '${_formatCurrency(fare)} each · $count '
                      '${count == 1 ? 'passenger' : 'passengers'}',
                      style: Theme.of(context).textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w700),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Estimate updates as the GPS trip meter records distance.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                const SizedBox(height: 28),
                SizedBox(
                  width: double.infinity,
                  height: 58,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: colors.error,
                      foregroundColor: colors.onError,
                    ),
                    onPressed: _isSendingSos ? null : _openSosMessage,
                    icon: _isSendingSos
                        ? const SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.sos),
                    label: Text(
                      _isSendingSos ? 'Preparing SOS message…' : 'SOS',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 18,
                      ),
                    ),
                  ),
                ),
                TextButton(
                  onPressed: _isSendingSos ? null : _changeTrustedContact,
                  child: Text(
                    _trustedContact == null
                        ? 'Set trusted contact'
                        : 'Trusted contact: $_trustedContact · Change',
                    textAlign: TextAlign.center,
                  ),
                ),
                Text(
                  'SOS opens a prefilled text message. Review and send it yourself.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
