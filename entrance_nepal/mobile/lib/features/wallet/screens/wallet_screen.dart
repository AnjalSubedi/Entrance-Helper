import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_constants.dart';
import '../providers/wallet_provider.dart';

class WalletScreen extends ConsumerWidget {
  const WalletScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final walletAsync = ref.watch(walletProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Credit Wallet'),
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.read(walletProvider.notifier).refreshWallet(),
        child: walletAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, stack) => Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, size: 64, color: AppConstants.primaryColor),
                const SizedBox(height: 16),
                const Text('Failed to load wallet data'),
                const SizedBox(height: 8),
                ElevatedButton(
                  onPressed: () => ref.read(walletProvider.notifier).refreshWallet(),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
          data: (wallet) {
            // Check soon-expiring grants (within 3 days)
            final now = DateTime.now();
            final soonExpiringGrants = wallet.grants.where((g) {
              final diff = g.expiresAt.difference(now).inDays;
              return diff >= 0 && diff <= 3;
            }).toList();

            return SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Expiry warnings
                  if (soonExpiringGrants.isNotEmpty) ...[
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.amber[50],
                        border: Border.all(color: Colors.amber[300]!, width: 1.5),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.warning_amber_rounded, color: Colors.amber, size: 28),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Credit Grant Expiring Soon!',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black87,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Some of your credits are expiring in less than 3 days. Use them to start mock tests before they vanish.',
                                  style: TextStyle(fontSize: 13, color: Colors.grey[800]),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],

                  // Credit indicators grid
                  const Text(
                    'Available Credits',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppConstants.navyColor),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      // IOE Credits
                      Expanded(
                        child: _buildCreditCard(
                          title: 'IOE Credits',
                          credits: wallet.ioeCredits,
                          color: AppConstants.primaryColor,
                          icon: Icons.bookmark_outline,
                        ),
                      ),
                      const SizedBox(width: 12),
                      // KU Credits
                      Expanded(
                        child: _buildCreditCard(
                          title: 'KU Credits',
                          credits: wallet.kuCredits,
                          color: AppConstants.navyColor,
                          icon: Icons.school_outlined,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Combo Credits
                  _buildCreditCard(
                    title: 'Combo Credits (IOE & KU Combined)',
                    credits: wallet.comboCredits,
                    color: Colors.blueGrey[800]!,
                    icon: Icons.star_outline,
                    isFullWidth: true,
                  ),
                  const SizedBox(height: 30),

                  // Transaction History
                  const Text(
                    'Purchase History',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppConstants.navyColor),
                  ),
                  const SizedBox(height: 12),
                  Consumer(
                    builder: (context, ref, child) {
                      final txAsync = ref.watch(transactionsProvider(1));
                      return txAsync.when(
                        loading: () => const Center(
                          child: Padding(
                            padding: EdgeInsets.all(20.0),
                            child: CircularProgressIndicator(),
                          ),
                        ),
                        error: (err, stack) => const Center(
                          child: Padding(
                            padding: EdgeInsets.all(20.0),
                            child: Text('Failed to load transaction history.'),
                          ),
                        ),
                        data: (txList) {
                          if (txList.isEmpty) {
                            return Card(
                              elevation: 0,
                              color: Colors.grey[100],
                              child: const Padding(
                                padding: EdgeInsets.all(32.0),
                                child: Column(
                                  children: [
                                    Icon(Icons.payment_outlined, size: 48, color: Colors.grey),
                                    SizedBox(height: 12),
                                    Text('No transactions made yet.', style: TextStyle(color: Colors.grey)),
                                  ],
                                ),
                              ),
                            );
                          }

                          return ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: txList.length,
                            separatorBuilder: (context, index) => const SizedBox(height: 8),
                            itemBuilder: (context, index) {
                              final tx = txList[index];
                              return _buildTransactionRow(tx);
                            },
                          );
                        },
                      );
                    },
                  ),
                ],
              ),
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/buy-tests'),
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('Buy Tests', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: AppConstants.primaryColor,
      ),
    );
  }

  Widget _buildCreditCard({
    required String title,
    required int credits,
    required Color color,
    required IconData icon,
    bool isFullWidth = false,
  }) {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: Colors.white, size: 24),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Colors.white70,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              '$credits Tests',
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTransactionRow(dynamic tx) {
    Color statusColor = Colors.grey;
    if (tx.status == 'COMPLETED') statusColor = Colors.green;
    if (tx.status == 'FAILED') statusColor = AppConstants.primaryColor;

    return Card(
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tx.bundleType.replaceAll('_', ' '),
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    DateFormat('MMM dd, yyyy - hh:mm a').format(tx.createdAt),
                    style: const TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                  if (tx.esewaRefId != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      'Ref ID: ${tx.esewaRefId}',
                      style: const TextStyle(color: Colors.black54, fontSize: 11, fontStyle: FontStyle.italic),
                    ),
                  ]
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  'NPR ${tx.amount}',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    tx.status,
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
