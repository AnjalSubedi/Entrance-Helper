import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_constants.dart';
import '../providers/wallet_provider.dart';

class BuyTestsScreen extends ConsumerStatefulWidget {
  const BuyTestsScreen({super.key});

  @override
  ConsumerState<BuyTestsScreen> createState() => _BuyTestsScreenState();
}

class _BuyTestsScreenState extends ConsumerState<BuyTestsScreen> {
  final String _successUrl = 'https://entrancenepal.com/payment-success';
  final String _failureUrl = 'https://entrancenepal.com/payment-failure';

  final List<Map<String, dynamic>> _plans = [
    {
      'id': 'SINGLE_IOE',
      'title': 'Single IOE Test',
      'price': 49,
      'credits': '1 test',
      'validity': '30 days',
      'color': AppConstants.primaryColor,
      'savings': null,
      'tag': null,
    },
    {
      'id': 'SINGLE_KU',
      'title': 'Single KU Test',
      'price': 49,
      'credits': '1 test',
      'validity': '30 days',
      'color': AppConstants.navyColor,
      'savings': null,
      'tag': null,
    },
    {
      'id': 'STARTER_IOE',
      'title': 'Starter IOE Pack',
      'price': 199,
      'credits': '5 tests',
      'validity': '60 days',
      'color': AppConstants.primaryColor,
      'savings': 'Save 19%',
      'tag': 'Popular',
    },
    {
      'id': 'STARTER_KU',
      'title': 'Starter KU Pack',
      'price': 199,
      'credits': '5 tests',
      'validity': '60 days',
      'color': AppConstants.navyColor,
      'savings': 'Save 19%',
      'tag': null,
    },
    {
      'id': 'BOOSTER_IOE',
      'title': 'Booster IOE Pack',
      'price': 399,
      'credits': '12 tests',
      'validity': '90 days',
      'color': AppConstants.primaryColor,
      'savings': 'Save 32%',
      'tag': null,
    },
    {
      'id': 'BOOSTER_KU',
      'title': 'Booster KU Pack',
      'price': 399,
      'credits': '12 tests',
      'validity': '90 days',
      'color': AppConstants.navyColor,
      'savings': 'Save 32%',
      'tag': null,
    },
    {
      'id': 'COMBO',
      'title': 'Combo Value Pack',
      'price': 599,
      'credits': '20 IOE + KU tests',
      'validity': '120 days',
      'color': Colors.teal[800]!,
      'savings': 'Save 39%',
      'tag': 'Best Value',
    },
  ];

  void _triggerPayment(Map<String, dynamic> plan) async {
    final notifier = ref.read(buyTestProvider.notifier);
    final params = await notifier.initiate(plan['id']);

    if (params != null && mounted) {
      // Dynamic HTML form generation to trigger post submit inside Webview
      final amount = params['amount'];
      final productCode = params['productCode'];
      final transactionUuid = params['transactionUuid'];
      final signature = params['signature'];

      final htmlContent = '''
        <!DOCTYPE html>
        <html>
        <head>
          <title>Redirecting to eSewa...</title>
        </head>
        <body onload="document.forms[0].submit()">
          <form method="POST" action="https://rc-epay.esewa.com.np/api/epay/main/v2/form">
            <input type="hidden" name="amount" value="$amount" />
            <input type="hidden" name="tax_amount" value="0" />
            <input type="hidden" name="total_amount" value="$amount" />
            <input type="hidden" name="transaction_uuid" value="$transactionUuid" />
            <input type="hidden" name="product_code" value="$productCode" />
            <input type="hidden" name="product_service_charge" value="0" />
            <input type="hidden" name="product_delivery_charge" value="0" />
            <input type="hidden" name="success_url" value="$_successUrl" />
            <input type="hidden" name="failure_url" value="$_failureUrl" />
            <input type="hidden" name="signed_field_names" value="total_amount,transaction_uuid,product_code" />
            <input type="hidden" name="signature" value="$signature" />
          </form>
        </body>
        </html>
      ''';

      // Load Webview modal
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (context) {
          return ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            child: SizedBox(
              height: MediaQuery.of(context).size.height * 0.85,
              child: Scaffold(
                appBar: AppBar(
                  title: const Text('eSewa Checkout Portal'),
                  leading: IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
                body: InAppWebView(
                  initialData: InAppWebViewInitialData(
                    data: htmlContent,
                    mimeType: 'text/html',
                    encoding: 'utf-8',
                  ),
                  onWebViewCreated: (controller) {},
                  onLoadStart: (controller, url) async {
                    final urlString = url.toString();
                    
                    if (urlString.startsWith(_successUrl)) {
                      // Extract the success parameters
                      Navigator.pop(context); // close Webview
                      
                      final uri = Uri.parse(urlString);
                      final base64Data = uri.queryParameters['data'];
                      
                      if (base64Data != null) {
                        _verifyPayment(base64Data);
                      }
                    } else if (urlString.startsWith(_failureUrl)) {
                      Navigator.pop(context); // close Webview
                      _handleFailure(transactionUuid);
                    }
                  },
                ),
              ),
            ),
          );
        },
      );
    }
  }

  void _verifyPayment(String base64Data) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: Card(
          child: Padding(
            padding: EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text('Confirming transaction with eSewa...', style: TextStyle(fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ),
      ),
    );

    // Confirm callback with backend
    await ref.read(buyTestProvider.notifier).confirmPayment(base64Data);
    
    if (mounted) {
      Navigator.pop(context); // Dismiss confirming dialog
      
      final state = ref.read(buyTestProvider);
      if (state.errorMessage == null) {
        // Success dialog
        ref.read(walletProvider.notifier).refreshWallet(); // reload balance
        
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            icon: const Icon(Icons.check_circle_outline, color: Colors.green, size: 64),
            title: const Text('Payment Successful!'),
            content: const Text(
              'Credits have been successfully added to your wallet. You are ready to start prep mock tests.',
              textAlign: TextAlign.center,
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  context.pop(); // Back to wallet dashboard
                },
                child: const Text('Great!'),
              ),
            ],
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(state.errorMessage ?? 'Verification error occurred'),
            backgroundColor: AppConstants.primaryColor,
          ),
        );
      }
    }
  }

  void _handleFailure(String transactionUuid) {
    ref.read(buyTestProvider.notifier).reportFailure(transactionUuid);
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.cancel_outlined, color: AppConstants.primaryColor, size: 64),
        title: const Text('Payment Cancelled'),
        content: const Text(
          'Your transaction was cancelled or could not be completed at this time.',
          textAlign: TextAlign.center,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(buyTestProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Buy Credits'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Monthly Free Highlight Card
            Card(
              elevation: 0,
              color: Colors.green[50],
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: Colors.green[300]!, width: 1.5),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Row(
                  children: [
                    const Icon(Icons.stars, color: Colors.green, size: 36),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Free Monthly Grant Active',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.green),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Every verified student receives 1 free IOE and 1 free KU test credit automatically on the 1st of every month.',
                            style: TextStyle(fontSize: 13, color: Colors.green[800], height: 1.4),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 25),
            const Text(
              'Select Credit Package',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppConstants.navyColor),
            ),
            const SizedBox(height: 12),
            if (state.isLoading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(32.0),
                  child: CircularProgressIndicator(),
                ),
              )
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _plans.length,
                separatorBuilder: (context, index) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final plan = _plans[index];
                  return _buildPlanCard(plan);
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlanCard(Map<String, dynamic> plan) {
    final hasSavings = plan['savings'] != null;
    final hasTag = plan['tag'] != null;

    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: hasTag ? plan['color'] as Color : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            plan['title'] as String,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                          ),
                          if (hasTag) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: plan['color'] as Color,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                plan['tag'] as String,
                                style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                              ),
                            )
                          ]
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Grants ${plan['credits']} (Valid for ${plan['validity']})',
                        style: TextStyle(color: Colors.grey[600], fontSize: 13),
                      ),
                    ],
                  ),
                ),
                Text(
                  'Rs ${plan['price']}',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: plan['color'] as Color,
                  ),
                ),
              ],
            ),
            if (hasSavings) ...[
              const SizedBox(height: 12),
              Divider(color: Colors.grey[200]),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    plan['savings'] as String,
                    style: const TextStyle(color: Colors.green, fontWeight: FontWeight.w600, fontSize: 12),
                  ),
                  GestureDetector(
                    onTap: () => _triggerPayment(plan),
                    child: Row(
                      children: [
                        Text(
                          'Checkout via eSewa',
                          style: TextStyle(color: plan['color'] as Color, fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                        const SizedBox(width: 4),
                        Icon(Icons.arrow_forward_rounded, size: 16, color: plan['color'] as Color),
                      ],
                    ),
                  ),
                ],
              ),
            ] else ...[
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => _triggerPayment(plan),
                style: ElevatedButton.styleFrom(
                  backgroundColor: plan['color'] as Color,
                  minimumSize: const Size(double.infinity, 44),
                ),
                child: const Text('Checkout via eSewa'),
              ),
            ]
          ],
        ),
      ),
    );
  }
}
