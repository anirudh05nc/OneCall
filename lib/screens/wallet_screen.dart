import 'package:callone/app_styles/app_colors.dart';
import 'package:callone/data/models/transaction_model.dart';
import 'package:callone/services/auth_service.dart';
import 'package:callone/services/user_service.dart';
import 'package:callone/widgets/app_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

class WalletScreen extends ConsumerWidget {
  const WalletScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appColors = ref.watch(appColorsProvider);
    final user = ref.watch(authServiceProvider).currentUser;

    if (user == null) {
      return Scaffold(
        backgroundColor: appColors.background,
        appBar: const AppAppBar(name: "Wallet History"),
        body: const Center(child: Text("Please login to view wallet")),
      );
    }

    final transactionsStream = ref.watch(userServiceProvider).getUserTransactions(user.uid);
    // Fetch wallet balance from profile stream
    final userProfileAsync = ref.watch(userProfileProvider(user.uid));

    return Scaffold(
      backgroundColor: appColors.background,
      appBar: const AppAppBar(name: "Wallet History"),
      body: Column(
        children: [
          // Balance Card
          Container(
            padding: const EdgeInsets.all(24),
            child: Card(
              elevation: 0,
              color: appColors.primary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Available Balance",
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.8),
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 8),
                        userProfileAsync.when(
                          data: (snapshot) {
                            final data = snapshot.data() as Map<String, dynamic>?;
                            final balance = (data?['walletBalance'] ?? 0.0).toDouble();
                            return Text(
                              "₹${balance.toStringAsFixed(2)}",
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 32,
                                fontWeight: FontWeight.bold,
                              ),
                            );
                          },
                          loading: () => const Text("...", style: TextStyle(color: Colors.white, fontSize: 32)),
                          error: (_, __) => const Text("Error", style: TextStyle(color: Colors.white)),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(Icons.account_balance_wallet, color: Colors.white, size: 32),
                    ),
                  ],
                ),
              ),
            ),
          ),

          Expanded(
            child: Container(
               decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, -5),
                  )
                ]
              ),
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
                child: StreamBuilder<List<TransactionModel>>(
                  stream: transactionsStream,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snapshot.hasError) {
                      return Center(child: Text("Error: ${snapshot.error}"));
                    }
                
                    final transactions = snapshot.data ?? [];
                
                    if (transactions.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.history, size: 60, color: Colors.grey[300]),
                            const SizedBox(height: 16),
                            Text("No transactions yet", style: TextStyle(color: Colors.grey[500])),
                          ],
                        ),
                      );
                    }
                
                    return ListView.separated(
                      padding: const EdgeInsets.all(24),
                      itemCount: transactions.length,
                      separatorBuilder: (context, index) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final txn = transactions[index];
                        final isCredit = txn.type == TransactionType.credit;
                
                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 0, vertical: 8),
                          leading: CircleAvatar(
                            backgroundColor: isCredit ? Colors.green.withOpacity(0.1) : Colors.red.withOpacity(0.1),
                            child: Icon(
                              isCredit ? Icons.arrow_downward : Icons.arrow_upward,
                              color: isCredit ? Colors.green : Colors.red,
                              size: 20,
                            ),
                          ),
                          title: Text(
                            txn.description,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: appColors.text,
                              fontSize: 16,
                            ),
                          ),
                          subtitle: Text(
                            DateFormat('dd MMM yyyy, hh:mm a').format(txn.date),
                            style: TextStyle(
                              color: Colors.grey[500],
                              fontSize: 12,
                            ),
                          ),
                          trailing: Text(
                            "${isCredit ? '+' : '-'} ₹${txn.amount.toStringAsFixed(2)}",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: isCredit ? Colors.green : Colors.red,
                              fontSize: 16,
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
