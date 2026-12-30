import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/repositories/cruise_booking_repository.dart';
import '../../domain/entities/cruise_booking_session.dart';
import 'cruise_booking_flow.dart';

class CruiseBarclaycardScreen extends StatefulWidget {
  const CruiseBarclaycardScreen({super.key});

  @override
  State<CruiseBarclaycardScreen> createState() =>
      _CruiseBarclaycardScreenState();
}

class _CruiseBarclaycardScreenState extends State<CruiseBarclaycardScreen> {
  bool _loading = true;
  String? _error;
  WebViewController? _controller;
  bool _handledResult = false;

  @override
  void initState() {
    super.initState();
    _createCheckout();
  }

  Future<void> _createCheckout() async {
    try {
      final session = getIt<CruiseBookingSession>();
      final response = await getIt<CruiseBookingRepository>()
          .createSmartpayContext(session.totalPrice);
      final captureContext = response['captureContext']?.toString();
      final libraryUrl = response['clientLibraryUrl']?.toString();
      final integrity = response['clientLibraryIntegrity']?.toString();
      if (captureContext == null ||
          captureContext.isEmpty ||
          libraryUrl == null ||
          Uri.tryParse(libraryUrl)?.scheme != 'https') {
        throw const FormatException(
            'Barclaycard returned an incomplete checkout setup.');
      }

      final safeContext = jsonEncode(captureContext);
      final safeLibraryUrl = jsonEncode(libraryUrl);
      final integrityAttribute = integrity?.isNotEmpty == true
          ? 'integrity=${jsonEncode(integrity)} crossorigin="anonymous"'
          : '';
      final html = '''
<!doctype html>
<html>
<head>
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <script src=$safeLibraryUrl $integrityAttribute></script>
</head>
<body>
  <div id="selection"></div>
  <div id="payment" style="margin-top:12px"></div>
  <script>
    (async function() {
      try {
        if (!window.VAS || !window.VAS.UnifiedCheckout) {
          throw new Error('Barclaycard checkout library did not load.');
        }
        const client = await window.VAS.UnifiedCheckout($safeContext);
        const checkout = await client.createCheckout();
        const result = await checkout.mount({
          paymentSelection: '#selection',
          paymentScreen: '#payment'
        });
        const encoded = result.split('.')[1];
        if (!encoded) throw new Error('Invalid payment result.');
        const base64 = encoded.replace(/-/g, '+').replace(/_/g, '/');
        const payload = JSON.parse(atob(base64 + '='.repeat((4 - base64.length % 4) % 4)));
        const details = payload.details || {};
        if ((payload.status || payload.outcome) !== 'AUTHORIZED' || !payload.id) {
          throw new Error('Your card payment was not approved.');
        }
        location.href = 'carlton://cruise-payment/return?provider=barclaycard&paymentId=' +
          encodeURIComponent(payload.id);
      } catch (error) {
        location.href = 'carlton://cruise-payment/return?provider=barclaycard&error=' +
          encodeURIComponent(error.message || 'Barclaycard payment failed.');
      }
    })();
  </script>
</body>
</html>
''';
      final controller = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setNavigationDelegate(
          NavigationDelegate(
            onNavigationRequest: (request) {
              final uri = Uri.tryParse(request.url);
              if (uri?.scheme == 'carlton' &&
                  uri?.host == 'cruise-payment') {
                _handleResult(uri!);
                return NavigationDecision.prevent;
              }
              return NavigationDecision.navigate;
            },
            onWebResourceError: (error) {
              if (!mounted) return;
              setState(() {
                _error = 'Unable to load secure card checkout: ${error.description}';
                _loading = false;
              });
            },
          ),
        )
        ..loadHtmlString(html);
      if (!mounted) return;
      setState(() {
        _controller = controller;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  Future<void> _handleResult(Uri uri) async {
    if (_handledResult) return;
    _handledResult = true;
    final error = uri.queryParameters['error'];
    final paymentId = uri.queryParameters['paymentId'];
    if (error != null || paymentId == null || paymentId.isEmpty) {
      if (mounted) {
        setState(() {
          _error = error ?? 'Barclaycard payment was not completed.';
          _loading = false;
        });
      }
      return;
    }
    try {
      final session = getIt<CruiseBookingSession>();
      session.barclaycardReference = paymentId;
      await completeCruiseBooking(
        paymentMethod: 'barclaycard',
        paymentReference: paymentId,
      );
      if (mounted) context.go('/cruises/booking/confirmation');
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = error.toString().replaceFirst('Exception: ', '');
          _loading = false;
          _handledResult = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Pay with Barclaycard')),
        body: SafeArea(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.error_outline,
                                color: AppColors.error, size: 44),
                            const SizedBox(height: 12),
                            Text(_error!, textAlign: TextAlign.center),
                            const SizedBox(height: 16),
                            FilledButton(
                              onPressed: () => context.pop(),
                              child: const Text('Back to payment methods'),
                            ),
                          ],
                        ),
                      ),
                    )
                  : _controller == null
                      ? const SizedBox.shrink()
                      : WebViewWidget(controller: _controller!),
        ),
      );
}
