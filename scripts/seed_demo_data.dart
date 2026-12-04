import 'dart:convert';
import 'dart:io';

/// Seed Script for Final APP (Demo User with 6 months of realistic Vietnamese data)
/// Run with: dart run scripts/seed_demo_data.dart
void main() async {
  print('========================================');
  print('Final APP - Demo Data Seeding Script');
  print('========================================');

  final seedData = generateDemoSeedData();

  // Export to JSON artifact for Firestore / local persistence import
  final file = File('demo_seed_data.json');
  await file.writeAsString(const JsonEncoder.withIndent('  ').convert(seedData));

  print('Successfully generated 6 months of realistic Vietnamese demo data!');
  print('Exported to: ${file.absolute.path}');
  print('Summary of Seeded Entities:');
  print(' - User Profile: Nguyen Van An (Salary 22,000,000 VND/month)');
  print(' - Transactions: ${seedData['transactions'].length} transactions over 6 months');
  print(' - Budgets: ${seedData['budgets'].length} categories (with 1 over-limit)');
  print(' - Debts / Loans: ${seedData['debts'].length} active loan with repayment history');
  print(' - Group Trips: 1 trip in Da Lat with 4-person split');
  print(' - Foreign Transactions: 2 USD transactions');
  print(' - Anomalies (Z-score test): 3 planted anomalies');
  print(' - Investments: 2 assets (SJC Gold & Bitcoin)');
  print(' - Recurring Reminders: ${seedData['recurring'].length} recurring rules');
  print('========================================');
}

Map<String, dynamic> generateDemoSeedData() {
  final now = DateTime.now();
  final sixMonthsAgo = DateTime(now.year, now.month - 6, now.day);

  // 1. User Profile
  final user = {
    'uid': 'demo_user_vietnam_001',
    'fullName': 'Nguyen Van An',
    'email': 'an.nguyen@example.vn',
    'phone': '+84901234567',
    'monthlySalary': 22000000,
    'currency': 'VND',
    'createdAt': sixMonthsAgo.toIso8601String(),
  };

  // 2. Categories
  final categories = [
    {'id': 'cat_salary', 'name': 'Lương (Salary)', 'type': 'income', 'color': '#4CAF50', 'icon': 'payments'},
    {'id': 'cat_food', 'name': 'Ăn uống (Food & Dining)', 'type': 'expense', 'color': '#FF5722', 'icon': 'restaurant'},
    {'id': 'cat_transport', 'name': 'Di chuyển (Transport/Grab)', 'type': 'expense', 'color': '#2196F3', 'icon': 'directions_car'},
    {'id': 'cat_bills', 'name': 'Hóa đơn (Bills & Utilities)', 'type': 'expense', 'color': '#FFC107', 'icon': 'bolt'},
    {'id': 'cat_travel', 'name': 'Du lịch (Travel - Da Lat)', 'type': 'expense', 'color': '#9C27B0', 'icon': 'flight'},
    {'id': 'cat_shopping', 'name': 'Mua sắm & Khác', 'type': 'expense', 'color': '#E91E63', 'icon': 'shopping_bag'},
    {'id': 'cat_investment', 'name': 'Đầu tư (Gold & Crypto)', 'type': 'asset', 'color': '#009688', 'icon': 'trending_up'},
  ];

  // 3. Transactions (6 months: Salary, Food, Coffee, Grab, Bills, USD foreign txns, Da Lat trip, Anomalies)
  final transactions = <Map<String, dynamic>>[];
  int txIdCounter = 1;

  for (int monthOffset = 0; monthOffset < 6; monthOffset++) {
    final monthDate = DateTime(sixMonthsAgo.year, sixMonthsAgo.month + monthOffset, 15);

    // Monthly Salary
    transactions.add({
      'id': 'tx_${txIdCounter++}',
      'title': 'Lương tháng ${monthDate.month}/${monthDate.year}',
      'amountMinor': 22000000,
      'currency': 'VND',
      'categoryId': 'cat_salary',
      'type': 'income',
      'date': DateTime(monthDate.year, monthDate.month, 5).toIso8601String(),
      'payee': 'Tech Corporation Vietnam',
      'note': 'Chuyển khoản lương hàng tháng',
    });

    // Monthly Bills (Electricity, Water, Internet)
    transactions.add({
      'id': 'tx_${txIdCounter++}',
      'title': 'Tiền điện EVN',
      'amountMinor': 850000,
      'currency': 'VND',
      'categoryId': 'cat_bills',
      'type': 'expense',
      'date': DateTime(monthDate.year, monthDate.month, 10).toIso8601String(),
      'payee': 'EVN HCMC',
      'note': 'Hóa đơn tiền điện tháng ${monthDate.month}',
    });

    transactions.add({
      'id': 'tx_${txIdCounter++}',
      'title': 'Tiền nước SAWACO',
      'amountMinor': 180000,
      'currency': 'VND',
      'categoryId': 'cat_bills',
      'type': 'expense',
      'date': DateTime(monthDate.year, monthDate.month, 12).toIso8601String(),
      'payee': 'SAWACO',
      'note': 'Hóa đơn tiền nước',
    });

    transactions.add({
      'id': 'tx_${txIdCounter++}',
      'title': 'Internet VNPT Cáp Quang',
      'amountMinor': 275000,
      'currency': 'VND',
      'categoryId': 'cat_bills',
      'type': 'expense',
      'date': DateTime(monthDate.year, monthDate.month, 14).toIso8601String(),
      'payee': 'VNPT',
      'note': 'Cước Internet hàng tháng',
    });

    // Daily Food, Coffee, Grab (simulated spread over the month)
    for (int day = 1; day <= 28; day += 3) {
      final txDate = DateTime(monthDate.year, monthDate.month, day);
      transactions.add({
        'id': 'tx_${txIdCounter++}',
        'title': day % 2 == 0 ? 'Phở Bò 24h' : 'Cơm Tấm Sườn Bì',
        'amountMinor': day % 2 == 0 ? 65000 : 55000,
        'currency': 'VND',
        'categoryId': 'cat_food',
        'type': 'expense',
        'date': txDate.toIso8601String(),
        'payee': day % 2 == 0 ? 'Phở 24' : 'Cơm Tấm Cali',
        'note': 'Bữa ăn trưa văn phòng',
      });

      transactions.add({
        'id': 'tx_${txIdCounter++}',
        'title': 'Highlands Coffee Iced Sữa Đá',
        'amountMinor': 45000,
        'currency': 'VND',
        'categoryId': 'cat_food',
        'type': 'expense',
        'date': txDate.add(const Duration(hours: 3)).toIso8601String(),
        'payee': 'Highlands Coffee',
        'note': 'Cà phê sáng làm việc',
      });

      transactions.add({
        'id': 'tx_${txIdCounter++}',
        'title': 'GrabBike đến công ty',
        'amountMinor': 42000,
        'currency': 'VND',
        'categoryId': 'cat_transport',
        'type': 'expense',
        'date': txDate.add(const Duration(hours: 1)).toIso8601String(),
        'payee': 'Grab Vietnam',
        'note': 'Di chuyển sáng',
      });
    }
  }

  // 2 USD Foreign Transactions
  transactions.add({
    'id': 'tx_${txIdCounter++}',
    'title': 'GitHub Copilot Subscription',
    'amountMinor': 1000, // $10.00 USD stored in minor units or converted (exchange rate applied)
    'currency': 'USD',
    'exchangeRate': 25400.0,
    'categoryId': 'cat_shopping',
    'type': 'expense',
    'date': DateTime(now.year, now.month, 2).toIso8601String(),
    'payee': 'GitHub Inc',
    'note': 'Foreign USD transaction 1',
  });

  transactions.add({
    'id': 'tx_${txIdCounter++}',
    'title': 'AWS Cloud Hosting',
    'amountMinor': 3500, // $35.00 USD
    'currency': 'USD',
    'exchangeRate': 25400.0,
    'categoryId': 'cat_shopping',
    'type': 'expense',
    'date': DateTime(now.year, now.month, 5).toIso8601String(),
    'payee': 'Amazon Web Services',
    'note': 'Foreign USD transaction 2',
  });

  // 3 Planted Anomalies for Z-score testing (Extreme high expenses)
  transactions.add({
    'id': 'tx_anomaly_1',
    'title': 'Mua Đồng Hồ Thụy Sĩ Luxury (Anomaly)',
    'amountMinor': 18500000,
    'currency': 'VND',
    'categoryId': 'cat_shopping',
    'type': 'expense',
    'date': DateTime(now.year, now.month - 1, 12).toIso8601String(),
    'payee': 'Tissot Official Store',
    'note': 'Planted anomaly 1: Z-score > 3.0 outlier',
  });

  transactions.add({
    'id': 'tx_anomaly_2',
    'title': 'Tiệc Tất Niên Công Ty Quá Đà (Anomaly)',
    'amountMinor': 7500000,
    'currency': 'VND',
    'categoryId': 'cat_food',
    'type': 'expense',
    'date': DateTime(now.year, now.month - 2, 20).toIso8601String(),
    'payee': 'Hải Sản Biển Đông',
    'note': 'Planted anomaly 2: Z-score > 2.8 outlier',
  });

  transactions.add({
    'id': 'tx_anomaly_3',
    'title': 'Sửa Xe Máy Đại Tu Đột Xuất (Anomaly)',
    'amountMinor': 5200000,
    'currency': 'VND',
    'categoryId': 'cat_transport',
    'type': 'expense',
    'date': DateTime(now.year, now.month - 3, 8).toIso8601String(),
    'payee': 'Honda Head Service',
    'note': 'Planted anomaly 3: Z-score > 2.5 outlier',
  });

  // 4. Budgets (with one over-limit category: Food & Dining)
  const budgets = [
    {
      'id': 'bud_food',
      'name': 'Ngân sách Ăn uống',
      'categoryId': 'cat_food',
      'limitAmount': 3500000,
      'spentAmount': 4850000, // OVER LIMIT!
      'period': 'monthly',
      'currency': 'VND',
    },
    {
      'id': 'bud_transport',
      'name': 'Ngân sách Di chuyển',
      'categoryId': 'cat_transport',
      'limitAmount': 1500000,
      'spentAmount': 1100000,
      'period': 'monthly',
      'currency': 'VND',
    },
    {
      'id': 'bud_bills',
      'name': 'Ngân sách Hóa đơn',
      'categoryId': 'cat_bills',
      'limitAmount': 2000000,
      'spentAmount': 1305000,
      'period': 'monthly',
      'currency': 'VND',
    },
  ];

  // 5. Trip in Da Lat with 4-person group split
  final groups = [
    {
      'id': 'group_dalat_trip',
      'name': 'Đà Lạt Chill Trip 4 Người',
      'description': 'Chuyến đi nghỉ mát Đà Lạt 3N2Đ cùng nhóm bạn thân',
      'currency': 'VND',
      'members': [
        {'id': 'm1', 'name': 'Nguyen Van An (Me)', 'email': 'an@example.vn', 'isUser': true},
        {'id': 'm2', 'name': 'Tran Thi Binh', 'email': 'binh@example.vn', 'isUser': false},
        {'id': 'm3', 'name': 'Le Hoang Cuong', 'email': 'cuong@example.vn', 'isUser': false},
        {'id': 'm4', 'name': 'Pham Minh Dung', 'email': 'dung@example.vn', 'isUser': false},
      ],
      'expenses': [
        {
          'id': 'ge_1',
          'title': 'Khách sạn Colline Da Lat (2 đêm)',
          'amountMinor': 3600000,
          'paidBy': 'm1',
          'splitType': 'equal',
          'date': DateTime(now.year, now.month - 1, 10).toIso8601String(),
        },
        {
          'id': 'ge_2',
          'title': 'Lẩu Gà Lá É Tao Ngộ',
          'amountMinor': 800000,
          'paidBy': 'm2',
          'splitType': 'equal',
          'date': DateTime(now.year, now.month - 1, 11).toIso8601String(),
        },
        {
          'id': 'ge_3',
          'title': 'Cà phê Mê Linh Garden',
          'amountMinor': 320000,
          'paidBy': 'm3',
          'splitType': 'equal',
          'date': DateTime(now.year, now.month - 1, 12).toIso8601String(),
        },
      ],
      'settlements': [
        {
          'id': 'set_1',
          'fromMemberId': 'm2',
          'toMemberId': 'm1',
          'amountMinor': 900000,
          'isSettled': true,
          'settledAt': DateTime(now.year, now.month - 1, 13).toIso8601String(),
        },
      ]
    }
  ];

  // 6. Loan with Repayment History
  final debts = [
    {
      'id': 'debt_loan_01',
      'title': 'Vay mua xe máy Honda AirBlade',
      'direction': 'borrowed', // borrowed from friend / bank
      'counterparty': 'Tran Van Minh (Friend)',
      'totalAmountMinor': 30000000,
      'remainingAmountMinor': 10000000,
      'interestRate': 5.0,
      'startDate': DateTime(now.year, now.month - 5, 1).toIso8601String(),
      'dueDate': DateTime(now.year, now.month + 7, 1).toIso8601String(),
      'status': 'active',
      'repayments': [
        {
          'id': 'rep_1',
          'amountMinor': 10000000,
          'date': DateTime(now.year, now.month - 3, 1).toIso8601String(),
          'note': 'Trả đợt 1',
        },
        {
          'id': 'rep_2',
          'amountMinor': 10000000,
          'date': DateTime(now.year, now.month - 1, 1).toIso8601String(),
          'note': 'Trả đợt 2',
        },
      ]
    }
  ];

  // 7. Investments (Gold & Crypto)
  final investments = [
    {
      'id': 'inv_gold_01',
      'name': 'Vàng miếng SJC 9999',
      'symbol': 'SJC',
      'type': 'gold',
      'currentPrice': 85000000.0, // per tael (lượng)
      'lastUpdated': now.toIso8601String(),
      'lots': [
        {
          'id': 'lot_g1',
          'buyDate': DateTime(now.year, now.month - 4, 10).toIso8601String(),
          'quantity': 2.0, // 2 taels
          'costBasisPerUnit': 78000000.0,
        }
      ]
    },
    {
      'id': 'inv_crypto_01',
      'name': 'Bitcoin (BTC)',
      'symbol': 'BTC',
      'type': 'crypto',
      'currentPrice': 2450000000.0, // VND per BTC
      'lastUpdated': now.toIso8601String(),
      'lots': [
        {
          'id': 'lot_c1',
          'buyDate': DateTime(now.year, now.month - 2, 15).toIso8601String(),
          'quantity': 0.15, // 0.15 BTC
          'costBasisPerUnit': 2100000000.0,
        }
      ]
    }
  ];

  // 8. Recurring Reminders / Rules
  final recurring = [
    {
      'id': 'rec_netflix',
      'title': 'Netflix Premium Subscription',
      'amountMinor': 260000,
      'currency': 'VND',
      'categoryId': 'cat_shopping',
      'frequency': 'monthly',
      'nextDueDate': DateTime(now.year, now.month + 1, 1).toIso8601String(),
      'isActive': true,
    },
    {
      'id': 'rec_rent',
      'title': 'Tiền thuê căn hộ chung cư',
      'amountMinor': 7500000,
      'currency': 'VND',
      'categoryId': 'cat_bills',
      'frequency': 'monthly',
      'nextDueDate': DateTime(now.year, now.month + 1, 5).toIso8601String(),
      'isActive': true,
    }
  ];

  return {
    'user': user,
    'categories': categories,
    'transactions': transactions,
    'budgets': budgets,
    'groups': groups,
    'debts': debts,
    'investments': investments,
    'recurring': recurring,
  };
}
