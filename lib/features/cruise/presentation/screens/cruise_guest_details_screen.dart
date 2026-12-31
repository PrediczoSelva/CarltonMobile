import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../domain/entities/cruise_addon.dart';
import '../../domain/entities/cruise_booking_session.dart';
import '../../domain/entities/cruise_guest_details.dart';

class CruiseGuestDetailsScreen extends StatefulWidget {
  const CruiseGuestDetailsScreen({super.key});

  @override
  State<CruiseGuestDetailsScreen> createState() =>
      _CruiseGuestDetailsScreenState();
}

class _CruiseGuestDetailsScreenState extends State<CruiseGuestDetailsScreen> {
  final _formKey = GlobalKey<FormState>();
  late final CruiseBookingSession _session;
  late final TextEditingController _firstName;
  late final TextEditingController _lastName;
  late final TextEditingController _email;
  late final TextEditingController _phone;
  late final TextEditingController _address;
  late final TextEditingController _city;
  late final TextEditingController _postalCode;
  late final TextEditingController _emergencyContactName;
  late final TextEditingController _emergencyContactPhone;
  late final TextEditingController _specialRequests;
  late final List<TextEditingController> _additionalFirstNames;
  late final List<TextEditingController> _additionalLastNames;
  late final List<TextEditingController> _additionalPassportNumbers;
  late final List<TextEditingController> _additionalNationalities;
  late final List<String> _additionalTitles;
  late String _leadTitle;
  bool _canContinue = false;

  @override
  void initState() {
    super.initState();
    _session = getIt<CruiseBookingSession>();
    final guest = _session.guestDetails;
    _leadTitle = guest.leadTitle;
    _firstName = TextEditingController(text: guest.leadFirstName);
    _lastName = TextEditingController(text: guest.leadLastName);
    _email = TextEditingController(text: guest.email);
    _phone = TextEditingController(text: guest.phone);
    _address = TextEditingController(text: guest.address);
    _city = TextEditingController(text: guest.city);
    _postalCode = TextEditingController(text: guest.postalCode);
    _emergencyContactName =
        TextEditingController(text: guest.emergencyContactName);
    _emergencyContactPhone =
        TextEditingController(text: guest.emergencyContactPhone);
    _specialRequests = TextEditingController(text: guest.specialRequests);
    _additionalTitles =
        guest.additionalGuests.map((passenger) => passenger.title).toList();
    _additionalFirstNames = guest.additionalGuests
        .map((passenger) => TextEditingController(text: passenger.firstName))
        .toList();
    _additionalLastNames = guest.additionalGuests
        .map((passenger) => TextEditingController(text: passenger.lastName))
        .toList();
    _additionalPassportNumbers = guest.additionalGuests
        .map((passenger) =>
            TextEditingController(text: passenger.passportNumber))
        .toList();
    _additionalNationalities = guest.additionalGuests
        .map((passenger) => TextEditingController(text: passenger.nationality))
        .toList();
    _canContinue = _hasValidRequiredFields();
  }

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _email.dispose();
    _phone.dispose();
    _address.dispose();
    _city.dispose();
    _postalCode.dispose();
    _emergencyContactName.dispose();
    _emergencyContactPhone.dispose();
    _specialRequests.dispose();
    for (final controller in [
      ..._additionalFirstNames,
      ..._additionalLastNames,
      ..._additionalPassportNumbers,
      ..._additionalNationalities,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _continue() {
    if (!_canContinue || !_formKey.currentState!.validate()) return;
    final current = _session.guestDetails;
    _session.guestDetails = current.copyWith(
      leadTitle: _leadTitle,
      leadFirstName: _firstName.text.trim(),
      leadLastName: _lastName.text.trim(),
      email: _email.text.trim(),
      phone: _phone.text.trim(),
      address: _address.text.trim(),
      city: _city.text.trim(),
      postalCode: _postalCode.text.trim(),
      emergencyContactName: _emergencyContactName.text.trim(),
      emergencyContactPhone: _emergencyContactPhone.text.trim(),
      specialRequests: _specialRequests.text.trim(),
      additionalGuests: List.generate(
        _additionalFirstNames.length,
        (index) {
          final existing = current.additionalGuests[index];
          return CruiseGuestPassenger(
            title: _additionalTitles[index],
            firstName: _additionalFirstNames[index].text.trim(),
            lastName: _additionalLastNames[index].text.trim(),
            dateOfBirth: existing.dateOfBirth,
            gender: existing.gender,
            nationality: _additionalNationalities[index].text.trim(),
            passportNumber: _additionalPassportNumbers[index].text.trim(),
            passportExpiry: existing.passportExpiry,
          );
        },
      ),
    );
    context.push('/cruises/booking/payment');
  }

  bool _hasValidRequiredFields() {
    final email = _email.text.trim();
    return _firstName.text.trim().isNotEmpty &&
        _lastName.text.trim().isNotEmpty &&
        _phone.text.trim().isNotEmpty &&
        RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email);
  }

  void _updateContinueState() {
    final canContinue = _hasValidRequiredFields();
    if (canContinue != _canContinue) {
      setState(() => _canContinue = canContinue);
    }
  }

  void _toggleAddon(CruiseAddon addon, bool selected) {
    setState(() {
      if (selected) {
        _session.selectedAddons = [..._session.selectedAddons, addon];
      } else {
        _session.selectedAddons = _session.selectedAddons
            .where((selectedAddon) => selectedAddon.id != addon.id)
            .toList();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Guest details')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                'Lead Guest (Primary Traveler & Booking Contact)',
                style: AppTextStyles.h4,
              ),
              const SizedBox(height: 12),
              _titleField(
                value: _leadTitle,
                titles: const ['Mr', 'Mrs', 'Ms', 'Miss', 'Dr'],
                onChanged: (value) => setState(() => _leadTitle = value),
              ),
              _field(_firstName, 'First name *'),
              _field(_lastName, 'Last name *'),
              _field(
                _email,
                'Email address *',
                keyboardType: TextInputType.emailAddress,
                validator: (value) {
                  final email = value?.trim() ?? '';
                  if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
                    return 'Enter a valid email address.';
                  }
                  return null;
                },
              ),
              _field(
                _phone,
                'Phone number *',
                keyboardType: TextInputType.phone,
              ),
              _field(_address, 'Street address', requiredField: false),
              _field(_city, 'City', requiredField: false),
              _field(_postalCode, 'Postcode / ZIP', requiredField: false),
              if (_additionalFirstNames.isNotEmpty) ...[
                const SizedBox(height: 12),
                for (var index = 0;
                    index < _additionalFirstNames.length;
                    index++) ...[
                  Text('Guest ${index + 2} Details', style: AppTextStyles.h4),
                  const SizedBox(height: 8),
                  _titleField(
                    value: _additionalTitles[index],
                    titles: const ['Mr', 'Mrs', 'Ms', 'Miss', 'Mstr'],
                    labels: const {
                      'Mstr': 'Master / Child',
                    },
                    onChanged: (value) =>
                        setState(() => _additionalTitles[index] = value),
                  ),
                  _field(
                    _additionalFirstNames[index],
                    'First name',
                    requiredField: false,
                  ),
                  _field(
                    _additionalLastNames[index],
                    'Last name',
                    requiredField: false,
                  ),
                  _field(
                    _additionalPassportNumbers[index],
                    'Passport number',
                    requiredField: false,
                  ),
                  _field(
                    _additionalNationalities[index],
                    'Nationality',
                    requiredField: false,
                  ),
                  const SizedBox(height: 12),
                ],
              ],
              const SizedBox(height: 8),
              Text(
                'Recommended Cruise Packages & Extras',
                style: AppTextStyles.h4,
              ),
              const SizedBox(height: 4),
              Text(
                'Pre-book drinks, Wi-Fi, dining, and protection at up to 40% discount versus onboard pricing.',
                style: AppTextStyles.bodySmall,
              ),
              const SizedBox(height: 8),
              for (final addon in cruiseAddonCatalog) _addonTile(addon),
              Card(
                child: ListTile(
                  title: const Text('Estimated total'),
                  trailing: Text(
                    '£${_session.totalPrice.toStringAsFixed(2)}',
                    style: AppTextStyles.price,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Emergency Contact & Special Requests',
                style: AppTextStyles.h4,
              ),
              const SizedBox(height: 8),
              _field(
                _emergencyContactName,
                'Emergency contact name',
                requiredField: false,
              ),
              _field(
                _emergencyContactPhone,
                'Emergency contact phone',
                keyboardType: TextInputType.phone,
                requiredField: false,
              ),
              TextFormField(
                controller: _specialRequests,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Special dietary / medical / celebration requests',
                  hintText: 'Optional',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 24),
              PrimaryButton(
                label: 'Continue to payment',
                onPressed: _canContinue ? _continue : null,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _addonTile(CruiseAddon addon) {
    final isSelected =
        _session.selectedAddons.any((selected) => selected.id == addon.id);
    return Card(
      child: CheckboxListTile(
        value: isSelected,
        onChanged: (selected) => _toggleAddon(addon, selected ?? false),
        title: Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          children: [
            Text(addon.title),
            if (addon.popular)
              const Chip(
                label: Text('Most Popular'),
                visualDensity: VisualDensity.compact,
              ),
          ],
        ),
        subtitle: Text(
          '${addon.description}\n+£${addon.pricePerPerson.toStringAsFixed(0)} /person · Total +£${(addon.pricePerPerson * _session.guests).toStringAsFixed(0)}',
        ),
        controlAffinity: ListTileControlAffinity.leading,
        isThreeLine: true,
      ),
    );
  }

  Widget _titleField({
    required String value,
    required List<String> titles,
    Map<String, String> labels = const {},
    required ValueChanged<String> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DropdownButtonFormField<String>(
        initialValue: titles.contains(value) ? value : titles.first,
        decoration: const InputDecoration(
          labelText: 'Title',
          border: OutlineInputBorder(),
        ),
        items: titles
            .map(
              (title) => DropdownMenuItem(
                value: title,
                child: Text(labels[title] ?? title),
              ),
            )
            .toList(growable: false),
        onChanged: (selected) {
          if (selected != null) onChanged(selected);
        },
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    TextInputType? keyboardType,
    String? Function(String?)? validator,
    bool requiredField = true,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        textCapitalization: TextCapitalization.words,
        onChanged: requiredField ? (_) => _updateContinueState() : null,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        validator: validator ??
            (requiredField
                ? (value) => value == null || value.trim().isEmpty
                    ? 'This field is required.'
                    : null
                : null),
      ),
    );
  }
}
