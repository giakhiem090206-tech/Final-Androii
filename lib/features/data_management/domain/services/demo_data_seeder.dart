import '../../../budget/domain/entities/budget_entity.dart';
import '../../../budget/domain/entities/budget_period.dart';
import '../../../budget/domain/repositories/budget_repository.dart';
import '../../../debt/domain/entities/debt_direction.dart';
import '../../../debt/domain/entities/debt_entity.dart';
import '../../../debt/domain/entities/debt_status.dart';
import '../../../debt/domain/entities/interest_type.dart';
import '../../../debt/domain/entities/repayment_entity.dart';
import '../../../debt/domain/repositories/debt_repository.dart';
import '../../../integration/domain/entities/asset_type.dart';
import '../../../integration/domain/entities/investment_entity.dart';
import '../../../integration/domain/repositories/investment_repository.dart';
import '../../../recurring/domain/entities/recurring_frequency.dart';
import '../../../recurring/domain/entities/recurring_rule_entity.dart';
import '../../../recurring/domain/repositories/recurring_repository.dart';
import '../../../social/domain/entities/group_activity_entity.dart';
import '../../../social/domain/entities/group_entity.dart';
import '../../../social/domain/entities/group_expense_entity.dart';
import '../../../social/domain/entities/group_member_entity.dart';
import '../../../social/domain/repositories/group_repository.dart';
import '../../../social/domain/services/group_split_service.dart';
import '../../../transaction/domain/entities/transaction_entity.dart';
import '../../../transaction/domain/entities/transaction_source.dart';
import '../../../transaction/domain/entities/transaction_type.dart';
import '../../../transaction/domain/repositories/category_repository.dart';
import '../../../transaction/domain/repositories/transaction_repository.dart';

/// Loads ~3 months of realistic Vietnamese sample data for the signed-in user so charts,
/// forecasts, anomaly alerts, budgets, loans, groups, and investments have rich demo data.
///
/// Every document uses a fixed `demo_...` id where supported, so running it twice overwrites
/// instead of duplicating.
class DemoDataSeeder {
  final TransactionRepository transactions;
  final CategoryRepository categories;
  final BudgetRepository budgets;
  final DebtRepository debts;
  final RecurringRepository recurring;
  final GroupRepository? groups;
  final InvestmentRepository? investments;

  DemoDataSeeder({
    required this.transactions,
    required this.categories,
    required this.budgets,
    required this.debts,
    required this.recurring,
    this.groups,
    this.investments,
  });

  /// Returns the number of transactions written.
  Future<int> seed({required String userId, String? userName, DateTime? now}) async {
    final today = now ?? DateTime.now();
    await categories.ensureDefaultCategories(userId: userId, locale: 'vi');

    final txs = buildTransactions(today);
    for (final tx in txs) {
      await transactions.addTransaction(tx, userId: userId);
    }

    final monthStart = DateTime(today.year, today.month, 1);
    final monthEnd = DateTime(today.year, today.month + 1, 0, 23, 59, 59);
    // 1) Food: 4,200,000 spent vs 3,500,000 limit -> 120% (Red Exceeded)
    await budgets.createBudget(BudgetEntity(
      id: 'demo_budget_food',
      categoryId: 'food',
      limitAmount: 3500000,
      period: BudgetPeriod.monthly,
      startDate: monthStart,
      endDate: monthEnd,
      userId: userId,
    ));
    // 2) Shopping: 6,950,000 spent vs 8,000,000 limit -> 86.9% (Amber Warning)
    await budgets.createBudget(BudgetEntity(
      id: 'demo_budget_shopping',
      categoryId: 'shopping',
      limitAmount: 8000000,
      period: BudgetPeriod.monthly,
      startDate: monthStart,
      endDate: monthEnd,
      userId: userId,
    ));
    // 3) Bills: 900,000 spent vs 2,000,000 limit -> 45.0% (Green Healthy)
    await budgets.createBudget(BudgetEntity(
      id: 'demo_budget_bills',
      categoryId: 'bills',
      limitAmount: 2000000,
      period: BudgetPeriod.monthly,
      startDate: monthStart,
      endDate: monthEnd,
      userId: userId,
    ));

    final loanStart = DateTime(today.year, today.month - 2, 1);
    await debts.createDebt(DebtEntity(
      id: 'demo_debt_motorbike',
      title: 'Vay mua xe máy',
      counterparty: 'Ngân hàng VCB',
      direction: DebtDirection.borrowed,
      principal: 30000000,
      interestRate: 5,
      interestType: InterestType.reducingBalance,
      startDate: loanStart,
      termMonths: 12,
      dueDate: DateTime(loanStart.year + 1, loanStart.month, loanStart.day),
      status: DebtStatus.active,
      remainingBalance: 30000000,
      note: 'Trả góp 12 tháng dư nợ giảm dần',
      userId: userId,
    ));
    await debts.recordRepayment(
      RepaymentEntity(
        id: 'demo_rep_1',
        debtId: 'demo_debt_motorbike',
        amount: 2568224,
        date: DateTime(today.year, today.month - 1, 1),
        principalPortion: 2443224,
        interestPortion: 125000,
        note: 'Kỳ trả góp tháng đầu',
      ),
    );

    await debts.createDebt(DebtEntity(
      id: 'demo_debt_friend',
      title: 'Cho bạn mượn',
      counterparty: 'Minh Anh',
      direction: DebtDirection.lent,
      principal: 2000000,
      interestRate: 0,
      interestType: InterestType.none,
      startDate: DateTime(today.year, today.month - 1, 15),
      termMonths: 1,
      dueDate: today.add(const Duration(days: 10)),
      status: DebtStatus.active,
      remainingBalance: 2000000,
      userId: userId,
    ));

    await recurring.createRecurringRule(
      RecurringRuleEntity(
        id: 'demo_rec_netflix',
        title: 'Netflix',
        amount: 260000,
        categoryId: 'entertainment',
        frequency: RecurringFrequency.monthly,
        nextDueDate: today.add(const Duration(days: 2)),
        autoCreateTransaction: true,
        reminderLeadDays: 3,
        userId: userId,
      ),
      userId: userId,
    );
    await recurring.createRecurringRule(
      RecurringRuleEntity(
        id: 'demo_rec_rent',
        title: 'Tiền thuê nhà',
        amount: 3500000,
        categoryId: 'bills',
        frequency: RecurringFrequency.monthly,
        nextDueDate: DateTime(today.year, today.month + 1, 1),
        autoCreateTransaction: true,
        reminderLeadDays: 3,
        userId: userId,
      ),
      userId: userId,
    );

    if (groups != null) {
      await _seedDemoGroup(groups!, userId: userId, userName: userName, today: today);
    }

    if (investments != null) {
      await _seedDemoInvestments(investments!, today: today);
    }

    return txs.length;
  }

  Future<void> _seedDemoGroup(
    GroupRepository groupRepo, {
    required String userId,
    String? userName,
    required DateTime today,
  }) async {
    final existing = await groupRepo.watchUserGroups(userId).first;
    final alreadyExists = existing.any((g) => g.inviteCode == 'DALAT4');
    if (alreadyExists) return;

    final ownerName = (userName != null && userName.trim().isNotEmpty)
        ? userName.trim()
        : 'Gia Khiêm (Me)';
    final members = [
      GroupMemberEntity(
        uid: userId,
        name: ownerName,
        email: 'khiem@student.edu.vn',
        role: GroupRole.owner,
        joinedAt: today.subtract(const Duration(days: 10)),
      ),
      GroupMemberEntity(
        uid: 'demo_member_huy',
        name: 'Bùi Quang Huy',
        email: 'huy@student.edu.vn',
        role: GroupRole.member,
        joinedAt: today.subtract(const Duration(days: 10)),
      ),
      GroupMemberEntity(
        uid: 'demo_member_binh',
        name: 'Trần Minh Anh',
        email: 'minhanh@student.edu.vn',
        role: GroupRole.member,
        joinedAt: today.subtract(const Duration(days: 9)),
      ),
      GroupMemberEntity(
        uid: 'demo_member_nam',
        name: 'Lê Hoàng Nam',
        email: 'nam@student.edu.vn',
        role: GroupRole.member,
        joinedAt: today.subtract(const Duration(days: 9)),
      ),
    ];
    final memberUids = members.map((m) => m.uid).toList();

    final groupId = await groupRepo.createGroup(
      GroupEntity(
        id: '',
        name: 'Chuyến đi Đà Lạt (4 người)',
        description: 'Chia chi phí khách sạn & ăn uống 3N2Đ',
        type: GroupType.trip,
        currency: 'VND',
        createdBy: userId,
        members: members,
        memberUids: memberUids,
        createdAt: today.subtract(const Duration(days: 10)),
        inviteCode: 'DALAT4',
      ),
    );

    final hotelSplits = GroupSplitService.calculateSplits(
      totalAmount: 3600000,
      method: SplitMethod.splitEqually,
      memberUids: memberUids,
    );
    await groupRepo.addGroupExpense(
      GroupExpenseEntity(
        id: 'demo_gexp_hotel',
        groupId: groupId,
        title: 'Khách sạn Đà Lạt 2 đêm',
        amount: 3600000,
        currency: 'VND',
        paidByUid: userId,
        date: today.subtract(const Duration(days: 3)),
        splitMethod: SplitMethod.splitEqually,
        splits: hotelSplits,
        category: 'Accommodation',
        note: 'Chia đều 900.000 ₫/người',
      ),
    );

    final dinnerSplits = GroupSplitService.calculateSplits(
      totalAmount: 800000,
      method: SplitMethod.splitEqually,
      memberUids: memberUids,
    );
    await groupRepo.addGroupExpense(
      GroupExpenseEntity(
        id: 'demo_gexp_hotpot',
        groupId: groupId,
        title: 'Lẩu gà lá é Tao Ngộ',
        amount: 800000,
        currency: 'VND',
        paidByUid: 'demo_member_huy',
        date: today.subtract(const Duration(days: 2)),
        splitMethod: SplitMethod.splitEqually,
        splits: dinnerSplits,
        category: 'Food & Drinks',
        note: 'Chia đều 200.000 ₫/người',
      ),
    );

    await groupRepo.addGroupActivity(
      GroupActivityEntity(
        id: 'demo_gact_1',
        groupId: groupId,
        actorUid: userId,
        actorName: ownerName,
        type: ActivityType.expenseAdded,
        description: '$ownerName added "Khách sạn Đà Lạt 2 đêm" (3,600,000 VND).',
        timestamp: today.subtract(const Duration(days: 3)),
      ),
    );
  }

  Future<void> _seedDemoInvestments(InvestmentRepository invRepo, {required DateTime today}) async {
    final existing = await invRepo.getInvestments();
    if (!existing.any((i) => i.id == 'demo_inv_gold')) {
      await invRepo.addInvestment(
        InvestmentEntity(
          id: 'demo_inv_gold',
          name: 'Vàng miếng SJC 9999',
          symbol: 'SJC',
          type: AssetType.gold,
          currentPrice: 85000000,
          lastUpdated: today,
          notes: 'Tích sản dài hạn',
          lots: [
            InvestmentLotEntity(
              id: 'lot_sjc_1',
              buyDate: DateTime(today.year, today.month - 3, 10),
              quantity: 1.0,
              costBasisPerUnit: 78500000,
            ),
          ],
        ),
      );
    }
    if (!existing.any((i) => i.id == 'demo_inv_fpt')) {
      await invRepo.addInvestment(
        InvestmentEntity(
          id: 'demo_inv_fpt',
          name: 'Cổ phiếu FPT Corp',
          symbol: 'FPT',
          type: AssetType.stock,
          currentPrice: 138000,
          lastUpdated: today,
          notes: 'Cổ phiếu công nghệ',
          lots: [
            InvestmentLotEntity(
              id: 'lot_fpt_1',
              buyDate: DateTime(today.year, today.month - 2, 15),
              quantity: 200,
              costBasisPerUnit: 118000,
            ),
          ],
        ),
      );
    }
  }

  /// Pure, deterministic list of sample transactions (exposed for unit tests).
  static List<TransactionEntity> buildTransactions(DateTime today) {
    final result = <TransactionEntity>[];
    var n = 0;

    void add(String title, double vnd, String cat, DateTime date, {TransactionType type = TransactionType.expense}) {
      if (date.isAfter(today)) return; // never create future transactions
      result.add(TransactionEntity(
        id: 'demo_${n++}',
        title: title,
        amountMinor: (vnd * 100).round(),
        categoryId: cat,
        type: type,
        date: date,
        source: TransactionSource.manual,
        note: 'Dữ liệu mẫu',
      ));
    }

    const foods = ['Phở bò', 'Cơm tấm', 'Bánh mì', 'Bún chả', 'Highlands Coffee', 'Trà sữa'];
    for (var back = 3; back >= 1; back--) {
      final y = today.year;
      final m = today.month - back;
      DateTime d(int day, [int hour = 12]) => DateTime(y, m, day, hour);

      add('Lương tháng', 15000000, 'salary', d(5, 9), type: TransactionType.income);
      if (back == 1) add('Thưởng dự án', 2000000, 'bonus', d(20, 9), type: TransactionType.income);

      // Food every 2 days; spending creeps up a little each month (for the forecast trend).
      for (var day = 1; day <= 28; day += 2) {
        final base = 35000 + (day * 7919 % 30) * 1000;
        add(foods[day % foods.length], (base + (3 - back) * 5000).toDouble(), 'food', d(day));
      }
      for (var day = 3; day <= 28; day += 6) {
        add('GrabBike', 32000, 'transport', d(day, 8));
      }
      add('Tiền điện EVN', 650000.0 + back * 20000, 'bills', d(10));
      add('Internet VNPT', 250000, 'bills', d(10));
      add('Netflix', 260000, 'entertainment', d(12));
      add('Mua sắm Shopee', 450000.0 + back * 50000, 'shopping', d(18));
      add('Nhà thuốc Long Châu', 120000, 'health', d(22));
    }

    // Current month (placed on days 1..today.day at early morning hours so they are always <= today):
    DateTime curDay(int preferredDay, [int hour = 8]) {
      final safeDay = preferredDay <= today.day ? preferredDay : today.day;
      final candidate = DateTime(today.year, today.month, safeDay, hour);
      return candidate.isAfter(today) ? today.subtract(const Duration(minutes: 5)) : candidate;
    }

    add('Lương tháng', 15000000, 'salary', curDay(1, 8), type: TransactionType.income);
    // Food total this month = 1,200,000 + 1,850,000 + 1,150,000 = 4,200,000 VND (120% of 3,500,000 VND budget!)
    add('Đi siêu thị Co.opmart tuần 1', 1200000, 'food', curDay(1, 10));
    add('Đặt tiệc liên hoan gia đình', 1850000, 'food', curDay(2, 19));
    add('Ăn trưa & Cà phê văn phòng', 1150000, 'food', curDay(3, 12));
    // Bills total this month = 650,000 + 250,000 = 900,000 VND (45% of 2,000,000 VND budget)
    add('Tiền điện EVN', 650000, 'bills', curDay(2, 9));
    add('Internet VNPT', 250000, 'bills', curDay(2, 10));
    add('GrabBike đi học & đi làm', 160000, 'transport', curDay(3, 8));
    // Shopping total this month = 450,000 + 6,500,000 = 6,950,000 VND (86.9% of 8,000,000 VND budget + MAD outlier!)
    add('Mua sắm Shopee', 450000, 'shopping', curDay(1, 15));
    add('Đồng hồ Casio', 6500000, 'shopping', curDay(2, 18));

    return result;
  }
}
