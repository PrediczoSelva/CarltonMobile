import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../data/repositories/cruise_repository.dart';
import '../../domain/entities/cruise_booking_session.dart';
import '../../domain/entities/cruise_sailing_option.dart';

class CruiseBookingScreen extends StatefulWidget {
  const CruiseBookingScreen({super.key});

  @override
  State<CruiseBookingScreen> createState() => _CruiseBookingScreenState();
}

class _CruiseBookingScreenState extends State<CruiseBookingScreen> {
  late final CruiseBookingSession _session;
  bool _loading = true;
  String? _error;

  List<String> get _sailingKeys {
    final cruise = _session.cruise!;
    if (cruise.departureDates.isNotEmpty) return cruise.departureDates;
    return cruise.sailings.keys.toList(growable: false);
  }

  @override
  void initState() {
    super.initState();
    _session = getIt<CruiseBookingSession>();
    if (_session.cruise == null) {
      _error = 'Cruise details are unavailable. Please return to search.';
      _loading = false;
    } else if (_sailingKeys.isEmpty) {
      _error = 'No sailing dates are currently available for this cruise.';
      _loading = false;
    } else {
      _loadSailing(_session.selectedDate.isNotEmpty
          ? _session.selectedDate
          : _sailingKeys.first);
    }
  }

  Future<void> _loadSailing(String key) async {
    setState(() {
      _loading = true;
      _error = null;
      _session.selectedDate = key;
      _session.cabin = null;
    });
    try {
      final sailing = await getIt<CruiseRepository>().getSailingDetail(
        _session.cruise!.id,
        key,
      );
      if (!mounted) return;
      setState(() {
        _session.sailing = sailing;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _session.sailing = null;
        _loading = false;
        _error = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final cruise = _session.cruise;
    if (cruise == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Choose sailing')),
        body: Center(child: Text(_error ?? 'Cruise details are unavailable.')),
      );
    }

    final cabins = _session.sailing?.cabins ?? const <CruiseCabin>[];
    final availableCabins = cabins.where((cabin) {
      final status = cabin.availability?.toLowerCase();
      return status != 'closed' &&
          status != 'sold_out' &&
          cabin.availableCount > 0;
    }).toList(growable: false);

    return Scaffold(
      appBar: AppBar(title: const Text('Choose sailing & cabin')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(cruise.title, style: AppTextStyles.h3),
            const SizedBox(height: 8),
            Text('${cruise.shipName} · ${cruise.durationNights} nights',
                style: AppTextStyles.bodyMedium),
            const SizedBox(height: 24),
            Text('Departure date', style: AppTextStyles.h4),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: _sailingKeys.contains(_session.selectedDate)
                  ? _session.selectedDate
                  : _sailingKeys.first,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.calendar_month_outlined),
              ),
              items: _sailingKeys
                  .map((key) => DropdownMenuItem(
                        value: key,
                        child: Text(_formatDate(key)),
                      ))
                  .toList(growable: false),
              onChanged: _loading
                  ? null
                  : (key) {
                      if (key != null) _loadSailing(key);
                    },
            ),
            const SizedBox(height: 24),
            Text('Available cabins', style: AppTextStyles.h4),
            const SizedBox(height: 10),
            if (_loading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (_error != null)
              _ErrorPanel(message: _error!, onRetry: () {
                _loadSailing(_session.selectedDate);
              })
            else if (availableCabins.isEmpty)
              const _ErrorPanel(
                  message: 'No cabin availability was returned for this date.')
            else
              RadioGroup<String>(
                groupValue: _session.cabin?.id,
                onChanged: (value) {
                  for (final cabin in availableCabins) {
                    if (cabin.id == value) {
                      setState(() => _session.cabin = cabin);
                      break;
                    }
                  }
                },
                child: Column(
                  children: availableCabins.map(_cabinTile).toList(),
                ),
              ),
            if (_session.cabin != null) ...[
              const SizedBox(height: 16),
              Text(
                'Estimated total: £${_session.totalPrice.toStringAsFixed(2)}',
                style: AppTextStyles.price,
              ),
            ],
            const SizedBox(height: 24),
            PrimaryButton(
              label: 'Continue to guest details',
              onPressed: !_loading && _session.cabin != null
                  ? () => context.push('/cruises/booking/guests')
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  Widget _cabinTile(CruiseCabin cabin) {
    final selected = _session.cabin?.id == cabin.id;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: RadioListTile<String>(
        value: cabin.id,
        title: Text(cabin.name.isEmpty ? cabin.type : cabin.name),
        subtitle: Text([
          if (cabin.categoryCode.isNotEmpty) cabin.categoryCode,
          if (cabin.description.isNotEmpty) cabin.description,
          '${cabin.availableCount} available',
        ].join(' · ')),
        secondary: Text(
          '£${cabin.pricePerPerson.toStringAsFixed(2)}\nper person',
          textAlign: TextAlign.end,
          style: AppTextStyles.bodyMedium.copyWith(
            fontWeight: FontWeight.w700,
            color: selected ? AppColors.primary : null,
          ),
        ),
      ),
    );
  }

  String _formatDate(String value) {
    final date = DateTime.tryParse(value);
    return date == null ? value : DateFormat('EEE d MMM yyyy').format(date);
  }
}

class _ErrorPanel extends StatelessWidget {
  const _ErrorPanel({required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Card(
        color: Theme.of(context).colorScheme.errorContainer,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(message),
              if (onRetry != null) ...[
                const SizedBox(height: 8),
                TextButton(onPressed: onRetry, child: const Text('Try again')),
              ],
            ],
          ),
        ),
      );
}
