import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/primary_button.dart';

class CoinGateCheckoutResult {
  const CoinGateCheckoutResult({
    required this.orderId,
    required this.reference,
  });

  final String orderId;

  final String reference;
}


class CoinGateCheckoutScreen extends StatefulWidget {
  const CoinGateCheckoutScreen({
    super.key,
    required this.amount,
    required this.summary,
    required this.referencePrefix,
    this.currency = 'GBP',
  });

  final double amount;
  final String summary;
  final String referencePrefix;
  final String currency;

  @override
  State<CoinGateCheckoutScreen> createState() => _CoinGateCheckoutScreenState();
}

class _CoinGateCheckoutScreenState extends State<CoinGateCheckoutScreen> {
  WebViewController? _webController;
  bool _isLoading = true;
  bool _done = false;
  String? _error;
  String _reference = '';
  String _orderId = '';

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    setState(() {
      _isLoading = true;
      _error = null;
      _done = false;
      _webController = null;
    });

    try {
      _reference =
      '${widget.referencePrefix}-${DateTime.now().millisecondsSinceEpoch}';

      final amount = double.parse(widget.amount.toStringAsFixed(2));
      if (amount < 0.50) {
        throw Exception(
            'The amount is too low to process a crypto payment.');
      }

      final response = await getIt<ApiClient>().post<dynamic>(
        '/payment/coingate/create-order',
        data: {
          'amount': amount,
          'currency': widget.currency,
          'summary': widget.summary,
          'externalReference': _reference,
          'successUrl': 'http://localhost:5173/crypto-success?ref=$_reference',
        },
      );

      final data = Map<String, dynamic>.from(response.data as Map);
      final paymentUrl = data['paymentUrl'] as String?;
      final orderId = data['orderId']?.toString() ?? '';
      if (paymentUrl == null || paymentUrl.isEmpty || orderId.isEmpty) {
        throw Exception('Failed to get crypto payment link. Please try again.');
      }
      _orderId = orderId;

      final controller = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setNavigationDelegate(
          NavigationDelegate(onNavigationRequest: _onNavigation),
        )
        ..loadRequest(Uri.parse(paymentUrl));

      if (!mounted) return;
      setState(() {
        _webController = controller;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = _readError(e);
        _isLoading = false;
      });
    }
  }

  NavigationDecision _onNavigation(NavigationRequest request) {
    final url = request.url;
    if (url.contains('crypto-success')) {
      _succeed();
      return NavigationDecision.prevent;
    }
    // The backend's CoinGate cancel_url.
    if (url.contains('flight-payment-declined')) {
      _fail('Crypto payment was cancelled.');
      return NavigationDecision.prevent;
    }
    return NavigationDecision.navigate;
  }

  void _succeed() {
    if (_done || !mounted) return;
    _done = true;
    Navigator.of(context).pop(
      CoinGateCheckoutResult(orderId: _orderId, reference: _reference),
    );
  }

  void _fail(String message) {
    if (_done || !mounted) return;
    setState(() {
      _error = message;
      _webController = null;
    });
  }

  String _readError(Object e) {
    if (e is DioException) {
      final data = e.response?.data;
      if (data is Map && data['error'] is String) {
        return data['error'] as String;
      }
      return 'Network error. Please check your connection and try again.';
    }
    return e.toString().replaceFirst('Exception: ', '');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pay with Crypto')),
      body: SafeArea(
        child: _isLoading
            ? const Center(
          child: Padding(
            padding: EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(color: AppColors.primary),
                SizedBox(height: 16),
                Text('Preparing crypto payment...'),
              ],
            ),
          ),
        )
            : _error != null
            ? _buildErrorView()
            : _buildWebView(),
      ),
    );
  }

  Widget _buildWebView() {
    final controller = _webController;
    if (controller == null) return const SizedBox.shrink();

    return Column(
      children: [
        Expanded(child: WebViewWidget(controller: controller)),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          color: AppColors.info.withValues(alpha: 0.08),
          child: Text(
            'After you have paid, tap "Back to merchant" on the payment page to finish.',
            style: AppTextStyles.bodySmall,
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }

  Widget _buildErrorView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.error_outline,
                      color: AppColors.error, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _error!,
                      style: const TextStyle(color: AppColors.error),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Text(
              '${widget.currency} ${widget.amount.toStringAsFixed(2)}',
              style: AppTextStyles.h4,
            ),
            const SizedBox(height: 24),
            PrimaryButton(label: 'Retry', onPressed: _start),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Back to payment'),
            ),
          ],
        ),
      ),
    );
  }
}