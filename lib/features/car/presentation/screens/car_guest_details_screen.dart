import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../domain/entities/car_search_criteria.dart';
import '../../domain/entities/car_vehicle.dart';

class CarGuestDetailsScreen extends StatefulWidget {
  const CarGuestDetailsScreen({
    super.key,
    this.car,
    this.criteria,
    this.total,
    this.extras = const [],
  });

  final CarVehicle? car;
  final CarSearchCriteria? criteria;
  final double? total;
  final List<String> extras;

  @override
  State<CarGuestDetailsScreen> createState() => _CarGuestDetailsScreenState();
}

class _CarGuestDetailsScreenState extends State<CarGuestDetailsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _flightController = TextEditingController();
  List<Map<String, dynamic>> _savedTravellers = [];
  bool _loadingTravellers = true;
  bool _travellersLoadFailed = false;
  String _title = 'Mr';

  @override
  void initState() {
    super.initState();
    _loadSavedTravellers();
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _flightController.dispose();
    super.dispose();
  }

  Future<void> _loadSavedTravellers() async {
    final travellers = <Map<String, dynamic>>[];
    var loadFailed = false;
    final api = getIt<ApiClient>();

    try {
      final response = await api.get<dynamic>('/profile/personal');
      if (response.data is Map) {
        travellers.add(Map<String, dynamic>.from(response.data as Map));
      }
    } catch (_) {
      loadFailed = true;
    }

    try {
      final response = await api.get<dynamic>('/profile/travellers');
      if (response.data is List) {
        travellers.addAll(
          (response.data as List)
              .whereType<Map>()
              .map((traveller) => Map<String, dynamic>.from(traveller)),
        );
      }
    } catch (_) {
      loadFailed = true;
    }

    if (!mounted) return;
    setState(() {
      _savedTravellers = travellers;
      _loadingTravellers = false;
      _travellersLoadFailed = loadFailed;
    });
  }

  String _travellerName(Map<String, dynamic> traveller) {
    final parts = [
      traveller['title']?.toString() ?? '',
      traveller['firstName']?.toString() ?? '',
      traveller['lastName']?.toString() ?? '',
    ].where((part) => part.isNotEmpty);
    final name = parts.join(' ');
    if (name.isNotEmpty) return name;
    return traveller['name']?.toString().isNotEmpty == true
        ? traveller['name'].toString()
        : 'Saved traveller';
  }

  void _selectSavedTraveller(Map<String, dynamic> traveller) {
    setState(() {
      final savedTitle = traveller['title']?.toString();
      _title =
          ['Mr', 'Mrs', 'Ms', 'Dr'].contains(savedTitle) ? savedTitle! : 'Mr';
      _firstNameController.text = traveller['firstName']?.toString() ?? '';
      _lastNameController.text = traveller['lastName']?.toString() ?? '';
      _emailController.text = traveller['email']?.toString() ?? '';
      _phoneController.text = traveller['phone']?.toString() ?? '';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Guest details')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [
            _buildSavedTravellers(),
            const SizedBox(height: 16),
            Text('Who is the main driver?', style: AppTextStyles.h3),
            const SizedBox(height: 6),
            Text(
                'Enter the details exactly as they appear on the driving licence.',
                style: AppTextStyles.bodyMedium
                    .copyWith(color: AppColors.textSecondary)),
            const SizedBox(height: 20),
            _buildSection(
              title: 'Driver details',
              children: [
                DropdownButtonFormField<String>(
                  initialValue: _title,
                  decoration: const InputDecoration(labelText: 'Title'),
                  items: ['Mr', 'Mrs', 'Ms', 'Dr']
                      .map((value) =>
                          DropdownMenuItem(value: value, child: Text(value)))
                      .toList(),
                  onChanged: (value) => setState(() => _title = value ?? 'Mr'),
                ),
                const SizedBox(height: 12),
                _field(_firstNameController, 'First name'),
                const SizedBox(height: 12),
                _field(_lastNameController, 'Last name'),
              ],
            ),
            const SizedBox(height: 16),
            _buildSection(
              title: 'Contact details',
              children: [
                _field(_emailController, 'Email address',
                    keyboardType: TextInputType.emailAddress),
                const SizedBox(height: 12),
                _field(_phoneController, 'Mobile number',
                    keyboardType: TextInputType.phone),
              ],
            ),
            const SizedBox(height: 16),
            _buildSection(
              title: 'Collection details',
              children: [
                _field(_flightController, 'Flight number (optional)',
                    required: false),
              ],
            ),
            if (widget.car != null) ...[
              const SizedBox(height: 16),
              _buildSummary(),
            ],
            const SizedBox(height: 24),
            PrimaryButton(
              label: 'Continue to payment',
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSavedTravellers() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Saved travellers', style: AppTextStyles.h4),
            const SizedBox(height: 12),
            if (_loadingTravellers)
              const Center(child: CircularProgressIndicator())
            else if (_savedTravellers.isEmpty)
              Text(
                _travellersLoadFailed
                    ? 'Saved travellers could not be loaded. Enter the driver details below.'
                    : 'No saved travellers yet. Enter the driver details below.',
                style: AppTextStyles.bodySmall,
              )
            else
              DropdownButtonFormField<int>(
                decoration:
                    const InputDecoration(labelText: 'Choose a traveller'),
                items: [
                  for (var index = 0; index < _savedTravellers.length; index++)
                    DropdownMenuItem(
                      value: index,
                      child: Text(_travellerName(_savedTravellers[index])),
                    ),
                ],
                onChanged: (index) {
                  if (index != null) {
                    _selectSavedTraveller(_savedTravellers[index]);
                  }
                },
              ),
            if (_travellersLoadFailed && _savedTravellers.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Some saved travellers could not be loaded.',
                style: AppTextStyles.bodySmall
                    .copyWith(color: AppColors.textSecondary),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _field(TextEditingController controller, String label,
      {TextInputType? keyboardType, bool required = true}) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      textInputAction: TextInputAction.next,
      decoration: InputDecoration(labelText: label),
      validator: required
          ? (value) =>
              value == null || value.trim().isEmpty ? 'Enter $label' : null
          : null,
    );
  }

  Widget _buildSection({
    required String title,
    required List<Widget> children,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: AppTextStyles.h4),
            const SizedBox(height: 14),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _buildSummary() {
    final car = widget.car!;
    final days = widget.criteria?.rentalDays ?? 1;
    return Card(
      color: AppColors.surface,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Booking summary', style: AppTextStyles.h4),
            const SizedBox(height: 10),
            Text(car.name,
                style: AppTextStyles.bodyLarge
                    .copyWith(fontWeight: FontWeight.w600)),
            Text('$days day${days == 1 ? '' : 's'} · ${car.companyName}',
                style: AppTextStyles.bodySmall),
            if (widget.extras.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('Extras: ${widget.extras.join(', ')}',
                  style: AppTextStyles.bodySmall),
            ],
            const Divider(height: 24),
            Row(
              children: [
                Text('Estimated total', style: AppTextStyles.h4),
                const Spacer(),
                Text(
                    '£${(widget.total ?? car.dailyPrice * days).toStringAsFixed(2)}',
                    style: AppTextStyles.price),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    context.push('/car-search/checkout/payment', extra: {
      'car': widget.car,
      'criteria': widget.criteria,
      'total': widget.total,
      'extras': widget.extras,
      'title': _title,
      'firstName': _firstNameController.text.trim(),
      'lastName': _lastNameController.text.trim(),
      'email': _emailController.text.trim(),
      'phone': _phoneController.text.trim(),
      'flightNumber': _flightController.text.trim(),
    });
  }
}
