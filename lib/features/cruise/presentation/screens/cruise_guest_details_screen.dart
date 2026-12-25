import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/primary_button.dart';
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
  late final TextEditingController _specialRequests;
  late final List<TextEditingController> _additionalFirstNames;
  late final List<TextEditingController> _additionalLastNames;

  @override
  void initState() {
    super.initState();
    _session = getIt<CruiseBookingSession>();
    final guest = _session.guestDetails;
    _firstName = TextEditingController(text: guest.leadFirstName);
    _lastName = TextEditingController(text: guest.leadLastName);
    _email = TextEditingController(text: guest.email);
    _phone = TextEditingController(text: guest.phone);
    _specialRequests = TextEditingController(text: guest.specialRequests);
    _additionalFirstNames = List.generate(
      guest.additionalGuests.length,
      (index) => TextEditingController(
        text: guest.additionalGuests[index].firstName,
      ),
    );
    _additionalLastNames = List.generate(
      guest.additionalGuests.length,
      (index) => TextEditingController(
        text: guest.additionalGuests[index].lastName,
      ),
    );
  }

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _email.dispose();
    _phone.dispose();
    _specialRequests.dispose();
    for (final controller in [..._additionalFirstNames, ..._additionalLastNames]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _continue() {
    if (!_formKey.currentState!.validate()) return;
    final current = _session.guestDetails;
    _session.guestDetails = current.copyWith(
      leadFirstName: _firstName.text.trim(),
      leadLastName: _lastName.text.trim(),
      email: _email.text.trim(),
      phone: _phone.text.trim(),
      specialRequests: _specialRequests.text.trim(),
      additionalGuests: List.generate(
        _additionalFirstNames.length,
        (index) => CruiseGuestPassenger(
          firstName: _additionalFirstNames[index].text.trim(),
          lastName: _additionalLastNames[index].text.trim(),
        ),
      ),
    );
    context.push('/cruises/booking/payment');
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
              Text('Lead guest', style: AppTextStyles.h4),
              const SizedBox(height: 12),
              _field(_firstName, 'First name'),
              _field(_lastName, 'Last name'),
              _field(
                _email,
                'Email address',
                keyboardType: TextInputType.emailAddress,
                validator: (value) {
                  final email = value?.trim() ?? '';
                  if (email.isEmpty || !email.contains('@')) {
                    return 'Enter a valid email address.';
                  }
                  return null;
                },
              ),
              _field(
                _phone,
                'Phone number',
                keyboardType: TextInputType.phone,
              ),
              if (_additionalFirstNames.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text('Additional guests', style: AppTextStyles.h4),
                const SizedBox(height: 8),
                for (var index = 0;
                    index < _additionalFirstNames.length;
                    index++) ...[
                  Text('Guest ${index + 2}', style: AppTextStyles.bodyMedium),
                  _field(_additionalFirstNames[index], 'First name'),
                  _field(_additionalLastNames[index], 'Last name'),
                ],
              ],
              const SizedBox(height: 16),
              Text('Special requests', style: AppTextStyles.h4),
              const SizedBox(height: 8),
              TextFormField(
                controller: _specialRequests,
                maxLines: 3,
                decoration: const InputDecoration(
                  hintText: 'Optional',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 24),
              PrimaryButton(
                label: 'Continue to payment',
                onPressed: _continue,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        textCapitalization: TextCapitalization.words,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        validator: validator ??
            (value) => value == null || value.trim().isEmpty
                ? 'This field is required.'
                : null,
      ),
    );
  }
}
