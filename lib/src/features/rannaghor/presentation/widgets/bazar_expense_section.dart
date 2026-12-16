import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/bazar_expense.dart';
import '../../domain/utils/bangla_format.dart';
import '../bloc/rannaghor_cubit.dart';

/// Shared Bazar Expense widget used by BOTH:
/// - Chef (`/chef` -> "বাজার খরচ" tab): daily purchase logging + edit/delete
/// - Admin (`/admin` -> "বাজার ও হিসাব" tab): Monthly Meal Earnings vs Bazar Cost
///   summary + full add/edit/delete of all bazar entries.
class BazarExpenseSection extends StatefulWidget {
  const BazarExpenseSection({
    super.key,
    required this.state,
    required this.isAdmin,
  });

  final RannaghorState state;
  final bool isAdmin;

  @override
  State<BazarExpenseSection> createState() => _BazarExpenseSectionState();
}

class _BazarExpenseSectionState extends State<BazarExpenseSection> {
  late String _selectedDateISO;
  late String _selectedMonth;
  bool _adminShowWholeMonth = true;

  final _itemCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final now = widget.state.now;
    _selectedDateISO = toLocalDateISO(now);
    _selectedMonth = '${now.year}-${now.month.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    _itemCtrl.dispose();
    _amountCtrl.dispose();
    super.dispose();
  }

  void _toast(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          backgroundColor:
              isError ? const Color(0xFFB91C1C) : const Color(0xFF117A37),
          content: Text(msg),
        ),
      );
  }

  List<String> _recentMonths(DateTime now) {
    final list = <String>[];
    for (var offset = -5; offset <= 1; offset++) {
      final d = DateTime(now.year, now.month + offset, 1);
      list.add('${d.year}-${d.month.toString().padLeft(2, '0')}');
    }
    return list.reversed.toList();
  }

  Future<void> _pickDate() async {
    final initial = parseLocalISO(_selectedDateISO, widget.state.now);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2024),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      setState(() {
        _selectedDateISO = toLocalDateISO(picked);
        _selectedMonth = _selectedDateISO.substring(0, 7);
      });
    }
  }

  Future<void> _submitNewExpense() async {
    final item = _itemCtrl.text.trim();
    final amount =
        int.tryParse(normalizeDigits(_amountCtrl.text).trim()) ?? 0;

    if (item.isEmpty) {
      _toast('কী কিনেছেন তার নাম লিখুন (যেমন: সবজি, মাংস)।', isError: true);
      return;
    }
    if (amount <= 0) {
      _toast('সঠিক টাকার পরিমাণ লিখুন।', isError: true);
      return;
    }

    setState(() => _saving = true);
    final err = await context.read<RannaghorCubit>().addBazarExpense(
          dateISO: _selectedDateISO,
          itemType: item,
          amount: amount,
        );
    if (!mounted) return;
    setState(() => _saving = false);
    if (err != null) {
      _toast(err, isError: true);
      return;
    }
    _itemCtrl.clear();
    _amountCtrl.clear();
    _toast('বাজার খরচ ($item — ${toBanglaDigits(amount)} টাকা) যোগ হয়েছে!');
  }

  Future<void> _showEditDialog(BazarExpense expense) async {
    final itemCtrl = TextEditingController(text: expense.itemType);
    final amountCtrl = TextEditingController(text: '${expense.amount}');
    var draftDateISO = expense.dateISO;

    await showDialog<void>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setLocal) {
          final colors = Theme.of(ctx).colorScheme;
          final textTheme = Theme.of(ctx).textTheme;
          final dateObj = parseLocalISO(draftDateISO, widget.state.now);

          return AlertDialog(
            insetPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 24),
            backgroundColor: Colors.white,
            title: Text(
              'বাজার খরচ পরিবর্তন',
              style: textTheme.titleLarge?.copyWith(
                color: colors.onSurface,
                fontWeight: FontWeight.w800,
              ),
            ),
            content: SizedBox(
              width: double.maxFinite,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'তারিখ',
                      style: textTheme.titleSmall?.copyWith(
                        color: colors.onSurface,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: dateObj,
                          firstDate: DateTime(2024),
                          lastDate: DateTime(2030),
                        );
                        if (picked != null) {
                          setLocal(
                              () => draftDateISO = toLocalDateISO(picked));
                        }
                      },
                      icon: const Icon(Icons.calendar_today_rounded, size: 18),
                      label: Text(
                        '${formatBanglaDate(dateObj)}, ${toBanglaDigits(dateObj.year)}',
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'খাবারের ধরন / বাজার',
                      style: textTheme.titleSmall?.copyWith(
                        color: colors.onSurface,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: itemCtrl,
                      decoration: const InputDecoration(
                        hintText: 'যেমন: সবজি, মাংস, মাছ',
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'দাম (টাকা)',
                      style: textTheme.titleSmall?.copyWith(
                        color: colors.onSurface,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: amountCtrl,
                      keyboardType: TextInputType.number,
                    ),
                  ],
                ),
              ),
            ),
            actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            actions: [
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(dialogCtx).pop(),
                      child: const Text('বাতিল'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: () async {
                        final amt = int.tryParse(
                                normalizeDigits(amountCtrl.text).trim()) ??
                            0;
                        if (itemCtrl.text.trim().isEmpty || amt <= 0) {
                          _toast('সঠিক নাম ও টাকা দিন।', isError: true);
                          return;
                        }
                        final err = await context
                            .read<RannaghorCubit>()
                            .updateBazarExpense(
                              id: expense.id,
                              dateISO: draftDateISO,
                              itemType: itemCtrl.text,
                              amount: amt,
                            );
                        if (!dialogCtx.mounted) return;
                        Navigator.of(dialogCtx).pop();
                        _toast(
                          err ?? 'বাজার খরচ আপডেট হয়েছে।',
                          isError: err != null,
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF117A37),
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('সংরক্ষণ করুন'),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _confirmDelete(BazarExpense expense) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 24),
        backgroundColor: Colors.white,
        title: const Text('খরচটি মুছে ফেলবেন?'),
        content: Text(
          '"${expense.itemType}" (${toBanglaDigits(expense.amount)} টাকা) তালিকা থেকে মুছে ফেলা হবে।',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('না, থাক'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFB91C1C),
              foregroundColor: Colors.white,
            ),
            child: const Text('হ্যাঁ, মুছুন'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final err =
        await context.read<RannaghorCubit>().deleteBazarExpense(expense.id);
    if (!mounted) return;
    _toast(err ?? 'খরচটি মুছে ফেলা হয়েছে।', isError: err != null);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final now = widget.state.now;

    final todayISO = toLocalDateISO(now);
    final yesterdayISO =
        toLocalDateISO(DateTime(now.year, now.month, now.day - 1));
    final selectedDateObj = parseLocalISO(_selectedDateISO, now);

    // ── Monthly Financial Calculations (Admin Dashboard) ────────────────────
    final monthExpenses = widget.state.bazarExpenses
        .where((e) => e.month == _selectedMonth)
        .toList();
    final monthTotalCost =
        monthExpenses.fold<int>(0, (sum, e) => sum + e.amount);

    var monthMealEarnings = 0;
    var monthTotalMealsSold = 0;
    widget.state.orders.forEach((dateISO, seatMap) {
      if (!dateISO.startsWith(_selectedMonth)) return;
      final dayMenu = widget.state.menuForDateISO(dateISO);
      for (final rec in seatMap.values) {
        monthTotalMealsSold += rec.totalCount;
        monthMealEarnings += rec.breakfast * dayMenu.breakfast.price +
            rec.lunch * dayMenu.lunch.price +
            rec.dinner * dayMenu.dinner.price;
      }
    });
    final monthNetBalance = monthMealEarnings - monthTotalCost;

    // ── Filtered List for Display ───────────────────────────────────────────
    final displayedExpenses = widget.isAdmin && _adminShowWholeMonth
        ? monthExpenses
        : widget.state.bazarExpenses
            .where((e) => e.dateISO == _selectedDateISO)
            .toList();
    final displayedTotal =
        displayedExpenses.fold<int>(0, (sum, e) => sum + e.amount);

    final months = _recentMonths(now);

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        // ── ADMIN-ONLY: Monthly Earnings vs Bazar Costing Summary ──────────
        if (widget.isAdmin) ...[
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF1C1917),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.account_balance_wallet_rounded,
                      color: Color(0xFFFBBF24),
                      size: 24,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'মাসিক খাবার আয় ও বাজার খরচ',
                        style: textTheme.titleLarge?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Month Picker
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF292524),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFF44403C)),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: months.contains(_selectedMonth)
                          ? _selectedMonth
                          : months.first,
                      isExpanded: true,
                      dropdownColor: const Color(0xFF292524),
                      iconEnabledColor: Colors.white,
                      style: textTheme.titleMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                      items: [
                        for (final ym in months)
                          DropdownMenuItem(
                            value: ym,
                            child: Text(formatBanglaMonthYear(ym)),
                          ),
                      ],
                      onChanged: (v) {
                        if (v != null) setState(() => _selectedMonth = v);
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // Two giant summary cards: Total Earnings vs Total Food Costing
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFF117A37),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'মোট মিল বিক্রি (আয়)',
                              style: textTheme.labelMedium?.copyWith(
                                color: const Color(0xFFD1FAE5),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${toBanglaDigits(monthMealEarnings)} ৳',
                              style: textTheme.headlineSmall?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${toBanglaDigits(monthTotalMealsSold)} টি মিল',
                              style: textTheme.labelSmall?.copyWith(
                                color: const Color(0xFFD1FAE5),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFC81E3A),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'মোট বাজার খরচ (ব্যয়)',
                              style: textTheme.labelMedium?.copyWith(
                                color: const Color(0xFFFFE4E6),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${toBanglaDigits(monthTotalCost)} ৳',
                              style: textTheme.headlineSmall?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${toBanglaDigits(monthExpenses.length)} টি এন্ট্রি',
                              style: textTheme.labelSmall?.copyWith(
                                color: const Color(0xFFFFE4E6),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Net Profit / Deficit Strip
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF292524),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        monthNetBalance >= 0
                            ? 'মাসিক নিট লাভ (আয় − খরচ)'
                            : 'মাসিক ঘাটতি (খরচ বেশি)',
                        style: textTheme.titleSmall?.copyWith(
                          color: const Color(0xFFE7E2D8),
                        ),
                      ),
                      Text(
                        '${monthNetBalance >= 0 ? '+' : '-'}${toBanglaDigits(monthNetBalance.abs())} টাকা',
                        style: textTheme.titleLarge?.copyWith(
                          color: monthNetBalance >= 0
                              ? const Color(0xFF4ADE80)
                              : const Color(0xFFFCA5A5),
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],

        // ── ADD NEW BAZAR EXPENSE FORM (Chef & Admin) ──────────────────────
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: colors.outlineVariant, width: 1.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(Icons.shopping_basket_rounded,
                      color: colors.primary, size: 24),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'নতুন বাজার খরচ লিখুন',
                      style: textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Date Selector (Today selected by default!)
              Text('বাজারের তারিখ *', style: textTheme.titleSmall),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: _DatePickChip(
                      label: 'আজ',
                      selected: _selectedDateISO == todayISO,
                      onTap: () => setState(() {
                        _selectedDateISO = todayISO;
                        _selectedMonth = todayISO.substring(0, 7);
                      }),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _DatePickChip(
                      label: 'গতকাল',
                      selected: _selectedDateISO == yesterdayISO,
                      onTap: () => setState(() {
                        _selectedDateISO = yesterdayISO;
                        _selectedMonth = yesterdayISO.substring(0, 7);
                      }),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _DatePickChip(
                      label: 'অন্য তারিখ',
                      selected: _selectedDateISO != todayISO &&
                          _selectedDateISO != yesterdayISO,
                      onTap: _pickDate,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'নির্বাচিত তারিখ: ${formatBanglaDate(selectedDateObj)}, ${toBanglaDigits(selectedDateObj.year)}',
                style: textTheme.bodySmall?.copyWith(
                  color: colors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 14),

              // Quick 1-Tap Food Type Chips (super easy for illiterate/busy chefs!)
              Text(
                'দ্রুত বাছাই করুন (অথবা নিচে লিখুন):',
                style: textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final preset in bazarItemPresets)
                    ChoiceChip(
                      label: Text(preset),
                      selected: _itemCtrl.text.trim() == preset,
                      selectedColor: const Color(0xFFFFF5F6),
                      onSelected: (_) => setState(() {
                        _itemCtrl.text = preset;
                      }),
                    ),
                ],
              ),
              const SizedBox(height: 12),

              // Food Type Input
              Text('খাবারের ধরন / বাজারের বিবরণ *',
                  style: textTheme.titleSmall),
              const SizedBox(height: 6),
              TextField(
                controller: _itemCtrl,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  hintText: 'যেমন: সবজি, মুরগির মাংস, রুই মাছ, আলু...',
                  prefixIcon: Icon(Icons.fastfood_outlined),
                ),
              ),
              const SizedBox(height: 12),

              // Price Input
              Text('টাকার পরিমাণ (মূল্য) *', style: textTheme.titleSmall),
              const SizedBox(height: 6),
              TextField(
                controller: _amountCtrl,
                keyboardType: TextInputType.number,
                style: textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
                decoration: const InputDecoration(
                  hintText: 'যেমন: ১২০০',
                  prefixIcon: Icon(Icons.payments_outlined),
                  suffixText: 'টাকা',
                ),
              ),
              const SizedBox(height: 14),

              SizedBox(
                height: 54,
                child: ElevatedButton.icon(
                  onPressed: _saving ? null : _submitNewExpense,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF117A37),
                    foregroundColor: Colors.white,
                  ),
                  icon: _saving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.add_circle_rounded),
                  label: Text(
                    _saving ? 'সংরক্ষণ হচ্ছে...' : 'বাজার খরচ যোগ করুন',
                    style: textTheme.titleMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // ── BAZAR EXPENSE HISTORY LIST ─────────────────────────────────────
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: colors.outlineVariant, width: 1.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.isAdmin && _adminShowWholeMonth
                              ? '${formatBanglaMonthYear(_selectedMonth)}-এর বাজার তালিকা'
                              : '${formatBanglaDate(selectedDateObj)}-এর বাজার তালিকা',
                          style: textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'মোট: ${toBanglaDigits(displayedTotal)} টাকা (${toBanglaDigits(displayedExpenses.length)} টি এন্ট্রি)',
                          style: textTheme.titleSmall?.copyWith(
                            color: colors.primary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (widget.isAdmin) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _DatePickChip(
                        label: 'পুরো মাস',
                        selected: _adminShowWholeMonth,
                        onTap: () =>
                            setState(() => _adminShowWholeMonth = true),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _DatePickChip(
                        label: 'শুধু নির্বাচিত তারিখ',
                        icon: Icons.calendar_today_rounded,
                        selected: !_adminShowWholeMonth,
                        onTap: () async {
                          setState(() => _adminShowWholeMonth = false);
                          await _pickDate();
                        },
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              if (displayedExpenses.isEmpty)
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: colors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: colors.outlineVariant),
                  ),
                  child: Column(
                    children: [
                      Icon(Icons.receipt_long_rounded,
                          size: 36, color: colors.onSurfaceVariant),
                      const SizedBox(height: 6),
                      Text(
                        'এই সময়ের কোনো বাজার খরচ এখনো যোগ করা হয়নি',
                        textAlign: TextAlign.center,
                        style: textTheme.bodyMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                )
              else
                for (final exp in displayedExpenses) ...[
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: colors.outlineVariant),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    exp.itemType,
                                    style: textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    '${formatBanglaDate(parseLocalISO(exp.dateISO, now))} · ${exp.addedByName} (${exp.addedByRole.banglaLabel})',
                                    style: textTheme.bodySmall?.copyWith(
                                      color: colors.onSurfaceVariant,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFF5F6),
                                borderRadius: BorderRadius.circular(12),
                                border:
                                    Border.all(color: const Color(0xFFF2B8C2)),
                              ),
                              child: Text(
                                '${toBanglaDigits(exp.amount)} ৳',
                                style: textTheme.titleMedium?.copyWith(
                                  color: colors.primary,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            OutlinedButton.icon(
                              onPressed: () => _showEditDialog(exp),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 40),
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 12),
                              ),
                              icon: const Icon(Icons.edit_rounded, size: 16),
                              label: const Text('এডিট'),
                            ),
                            const SizedBox(width: 8),
                            OutlinedButton.icon(
                              onPressed: () => _confirmDelete(exp),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFFB91C1C),
                                side: const BorderSide(
                                    color: Color(0xFFFCA5A5)),
                                minimumSize: const Size(0, 40),
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 12),
                              ),
                              icon: const Icon(Icons.delete_outline_rounded,
                                  size: 16),
                              label: const Text('মুছুন'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
            ],
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}

class _DatePickChip extends StatelessWidget {
  const _DatePickChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? Colors.white : const Color(0xFF1C1917);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF1C1917) : const Color(0xFFFAF8F4),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? const Color(0xFF1C1917) : const Color(0xFFE7E2D8),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 15, color: fg),
              const SizedBox(width: 5),
            ],
            Flexible(
              child: Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: fg,
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
