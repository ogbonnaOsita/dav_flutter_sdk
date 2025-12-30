import 'package:fintech_app/models/transaction.dart';
import 'package:fintech_app/providers/theme_provider.dart';
import 'package:fintech_app/ui/widgets/transaction_card.dart';
import 'package:flutter/material.dart';

class TransactionsScreen extends StatelessWidget {
  final List<Transaction> transactions = [
    // Transaction 1
    Transaction(
      id: '1',
      title: 'Grocery Shopping',
      amount: 150.00 * 800,
      date: DateTime.now().subtract(const Duration(days: 1)),
      type: 'debit',
      description: 'Weekly groceries from Walmart',
    ),
    // Transaction 2
    Transaction(
      id: '2',
      title: 'Salary Deposit',
      amount: 5000.00 * 800,
      date: DateTime.now().subtract(const Duration(days: 2)),
      type: 'credit',
      description: 'Monthly salary',
    ),
    // Transaction 3
    Transaction(
      id: '3',
      title: 'Dining Out',
      amount: 30.00 * 800,
      date: DateTime.now().subtract(const Duration(days: 3)),
      type: 'debit',
      description: 'Dinner at a restaurant',
    ),
    // Transaction 4
    Transaction(
      id: '4',
      title: 'Transfer from Moses',
      amount: 50.00 * 800,
      date: DateTime.now().subtract(const Duration(days: 4)),
      type: 'credit',
      description: 'Payment for shoes bought',
    ),
    // Transaction 5
    Transaction(
      id: '5',
      title: 'Electricity Bill',
      amount: 80.00 * 800,
      date: DateTime.now().subtract(const Duration(days: 5)),
      type: 'debit',
      description: 'Monthly electricity bill',
    ),
    // Transaction 6
    Transaction(
      id: '6',
      title: 'Online Shopping',
      amount: 200.00 * 800,
      date: DateTime.now().subtract(const Duration(days: 6)),
      type: 'debit',
      description: 'Purchase of electronics online',
    ),
    // Transaction 7
    Transaction(
      id: '7',
      title: 'Loan Repayment',
      amount: 500.00 * 800,
      date: DateTime.now().subtract(const Duration(days: 7)),
      type: 'debit',
      description: 'Repayment for personal loan',
    ),
    // Transaction 8
    Transaction(
      id: '8',
      title: 'Freelance Income',
      amount: 300.00 * 800,
      date: DateTime.now().subtract(const Duration(days: 8)),
      type: 'credit',
      description: 'Payment for freelance work',
    ),
  ];

  TransactionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Transactions',
          style: TextStyle(
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Total Balance',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          '\₦23,000.00',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    Icon(
                      Icons.account_balance_wallet,
                      size: 40,
                      color: context.customColors.accentColor,
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: transactions.length,
              itemBuilder: (context, index) {
                final transaction = transactions[index];
                return TransactionCard(transaction: transaction);
              },
            ),
          ),
        ],
      ),
    );
  }
}
