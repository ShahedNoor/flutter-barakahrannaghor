import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:barakahrannaghor/src/routing/app_routes.dart';
import '../../domain/entities/meal_order.dart';
import '../../domain/entities/rannaghor_enums.dart';
import '../../domain/utils/bangla_format.dart';
import '../bloc/rannaghor_cubit.dart';
import '../widgets/admin_tabs_extra.dart';
import '../widgets/bazar_expense_section.dart';
import '../widgets/bill_receipt_widget.dart';

/// Complete 9-tab Admin Control Center (`/admin`) in the exact requested tab order.
class AdminPanelScreen extends StatefulWidget {
  const AdminPanelScreen({super.key});

  @override
  State<AdminPanelScreen> createState() => _AdminPanelScreenState();
}

class _AdminPanelScreenState extends State<AdminPanelScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  String? _customDateISO;

  // Row-level Edit Lock so Admin never accidentally edits a meal by stray tap
  String? _editingSeat;
  int _draftBreakfast = 0;
  int _draftLunch = 0;
  int _draftDinner = 0;

  static const _tabLabels = [
    'অর্ডার ও সংশোধন',
    'বাজার ও হিসাব',
    'মেন্যু ও মূল্য',
    'নির্ধারিত মেন্যু',
    'শেফ ও স্টাফ',
    'অর্ডার সময়সীমা',
    'সদস্য ও সিট',
    'অন্যান্য বিল',
    'বিল জেনারেট',
    'অ্যাডমিন প্রোফাইল',
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabLabels.length, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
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

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return BlocBuilder<RannaghorCubit, RannaghorState>(
      builder: (context, state) {
        final session = state.session;
        if (session == null || session.role != UserRole.admin) {
          return Scaffold(
            appBar: AppBar(title: const Text('অ্যাডমিন প্যানেল')),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.admin_panel_settings_outlined,
                        size: 56, color: colors.primary),
                    const SizedBox(height: 12),
                    Text(
                      'শুধুমাত্র অ্যাডমিন এই প্যানেল ব্যবহার করতে পারবেন',
                      textAlign: TextAlign.center,
                      style: textTheme.titleLarge,
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () => context.go(AppRoutes.home),
                      child: const Text('হোম স্ক্রিনে যান'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        final todayISO = state.dateISOFor(DateKey.today);
        final tomorrowISO = state.dateISOFor(DateKey.tomorrow);
        final selectedISO = _customDateISO ?? todayISO;

        return Scaffold(
          backgroundColor: colors.surface,
          appBar: AppBar(
            backgroundColor: Colors.white,
            centerTitle: false,
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'অ্যাডমিন কন্ট্রোল প্যানেল',
                  style: textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  '${session.displayName} (${session.identifier})',
                  style: textTheme.labelMedium?.copyWith(
                    color: colors.primary,
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                onPressed: () async {
                  await context.read<RannaghorCubit>().logout();
                  if (context.mounted) context.go(AppRoutes.home);
                },
                icon: const Icon(Icons.logout_rounded),
                tooltip: 'লগআউট',
              ),
            ],
            bottom: TabBar(
              controller: _tabController,
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              indicatorWeight: 3,
              tabs: [
                for (final label in _tabLabels) Tab(text: label),
              ],
            ),
          ),
          body: TabBarView(
            controller: _tabController,
            children: [
              // 1. Orders & Overrides
              _buildOrdersTab(
                state: state,
                todayISO: todayISO,
                tomorrowISO: tomorrowISO,
                selectedISO: selectedISO,
              ),

              // 2. Bazar Expenses & Monthly Earnings vs Costing
              BazarExpenseSection(state: state, isAdmin: true),

              // 3. Daily Menu & Prices
              _buildDailyMenuTab(
                state: state,
                todayISO: todayISO,
                tomorrowISO: tomorrowISO,
                selectedISO: selectedISO,
              ),

              // 3. Setted Weekly Menu
              _buildWeeklyMenuTab(state),

              // 4. Chefs & Staff
              AdminChefsTab(state: state),

              // 5. Cutoffs
              AdminCutoffsTab(state: state),

              // 6. Members & Seats
              AdminMembersTab(state: state),

              // 7. Other Bills
              AdminOtherBillsTab(state: state),

              // 8. Bill Generate
              BillReceiptWidget(state: state),

              // 9. Admin Profile & Password
              AdminProfileTab(state: state),
            ],
          ),
        );
      },
    );
  }

  // ── Shared Date Bar (আজ / আগামীকাল / অন্যান্য তারিখ) ────────────────────
  Widget _buildDateSelectorBar({
    required RannaghorState state,
    required String todayISO,
    required String tomorrowISO,
    required String selectedISO,
  }) {
    final isToday = selectedISO == todayISO;
    final isTomorrow = selectedISO == tomorrowISO;
    final isCustom = !isToday && !isTomorrow;
    final selectedDate = parseLocalISO(selectedISO, state.now);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE7E2D8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: _SmallDateBtn(
                  label: 'আজ',
                  selected: isToday,
                  onTap: () => setState(() {
                    _customDateISO = todayISO;
                    _editingSeat = null;
                  }),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _SmallDateBtn(
                  label: 'আগামীকাল',
                  selected: isTomorrow,
                  onTap: () => setState(() {
                    _customDateISO = tomorrowISO;
                    _editingSeat = null;
                  }),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _SmallDateBtn(
                  label: 'অন্যান্য তারিখ',
                  selected: isCustom,
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: selectedDate,
                      firstDate: DateTime(2024),
                      lastDate: DateTime(2030),
                    );
                    if (picked != null) {
                      setState(() {
                        _customDateISO = toLocalDateISO(picked);
                        _editingSeat = null;
                      });
                    }
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'নির্বাচিত তারিখ: ${formatBanglaDate(selectedDate)}, ${toBanglaDigits(selectedDate.year)}',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: const Color(0xFFC81E3A),
                ),
          ),
        ],
      ),
    );
  }

  // ── TAB 1: ORDERS & OVERRIDES (with Row-Level Edit Lock) ────────────────
  Widget _buildOrdersTab({
    required RannaghorState state,
    required String todayISO,
    required String tomorrowISO,
    required String selectedISO,
  }) {
    final menu = state.menuForDateISO(selectedISO);
    final dateOrders = state.orders[selectedISO] ?? const {};
    final members = state.members;
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    var totalDayMeals = 0;
    var totalDayBill = 0;
    for (final m in members) {
      final rec = dateOrders[m.seatNumber];
      if (rec != null) {
        totalDayMeals += rec.totalCount;
        totalDayBill += rec.breakfast * menu.breakfast.price +
            rec.lunch * menu.lunch.price +
            rec.dinner * menu.dinner.price;
      }
    }

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        // Compact KPI Row
        Row(
          children: [
            Expanded(
              child: _KpiTile(
                label: 'মোট মিল',
                value: '${toBanglaDigits(totalDayMeals)} টি',
                accent: const Color(0xFF117A37),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _KpiTile(
                label: 'আনুমানিক বিল',
                value: '${toBanglaDigits(totalDayBill)} টাকা',
                accent: const Color(0xFFC81E3A),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        _buildDateSelectorBar(
          state: state,
          todayISO: todayISO,
          tomorrowISO: tomorrowISO,
          selectedISO: selectedISO,
        ),
        const SizedBox(height: 12),

        if (members.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: Text('এখনো কোনো সদস্য নিবন্ধিত নেই।')),
          )
        else
          for (final m in members) ...[
            Builder(
              builder: (context) {
                final rec = dateOrders[m.seatNumber] ?? const MealOrderRecord();
                final isEditing = _editingSeat == m.seatNumber;
                final b = isEditing ? _draftBreakfast : rec.breakfast;
                final l = isEditing ? _draftLunch : rec.lunch;
                final d = isEditing ? _draftDinner : rec.dinner;
                final bill = b * menu.breakfast.price +
                    l * menu.lunch.price +
                    d * menu.dinner.price;

                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color:
                          isEditing ? colors.primary : colors.outlineVariant,
                      width: isEditing ? 2 : 1.2,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFF1C1917),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              'সিট ${toBanglaDigits(m.seatNumber)}',
                              style: textTheme.titleSmall?.copyWith(
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(m.name, style: textTheme.titleMedium),
                                Text(
                                  'বিল: ${toBanglaDigits(bill)} টাকা',
                                  style: textTheme.labelMedium?.copyWith(
                                    color: colors.primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (!isEditing)
                            OutlinedButton.icon(
                              onPressed: () => setState(() {
                                _editingSeat = m.seatNumber;
                                _draftBreakfast = rec.breakfast;
                                _draftLunch = rec.lunch;
                                _draftDinner = rec.dinner;
                              }),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 40),
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 12),
                              ),
                              icon: const Icon(Icons.edit_rounded, size: 16),
                              label: const Text('এডিট'),
                            )
                          else
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                TextButton(
                                  onPressed: () =>
                                      setState(() => _editingSeat = null),
                                  child: const Text('বাতিল'),
                                ),
                                ElevatedButton(
                                  onPressed: () async {
                                    final err = await context
                                        .read<RannaghorCubit>()
                                        .saveSeatDayOrderByISO(
                                          dateISO: selectedISO,
                                          seatNumber: m.seatNumber,
                                          breakfast: _draftBreakfast,
                                          lunch: _draftLunch,
                                          dinner: _draftDinner,
                                        );
                                    if (!context.mounted) return;
                                    setState(() => _editingSeat = null);
                                    _toast(
                                      err ??
                                          'সিট ${toBanglaDigits(m.seatNumber)}-এর অর্ডার সংরক্ষিত হয়েছে।',
                                      isError: err != null,
                                    );
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF117A37),
                                    foregroundColor: Colors.white,
                                    minimumSize: const Size(0, 40),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12),
                                  ),
                                  child: const Text('সেভ'),
                                ),
                              ],
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (!isEditing)
                        Row(
                          children: [
                            Expanded(
                                child: _ReadOnlyMealChip(
                                    label: 'সকাল', count: b)),
                            const SizedBox(width: 8),
                            Expanded(
                                child: _ReadOnlyMealChip(
                                    label: 'দুপুর', count: l)),
                            const SizedBox(width: 8),
                            Expanded(
                                child: _ReadOnlyMealChip(
                                    label: 'রাত', count: d)),
                          ],
                        )
                      else
                        Column(
                          children: [
                            _EditCountRow(
                              label: 'সকাল',
                              value: _draftBreakfast,
                              onSelect: (v) =>
                                  setState(() => _draftBreakfast = v),
                            ),
                            const SizedBox(height: 8),
                            _EditCountRow(
                              label: 'দুপুর',
                              value: _draftLunch,
                              onSelect: (v) => setState(() => _draftLunch = v),
                            ),
                            const SizedBox(height: 8),
                            _EditCountRow(
                              label: 'রাত',
                              value: _draftDinner,
                              onSelect: (v) => setState(() => _draftDinner = v),
                            ),
                          ],
                        ),
                    ],
                  ),
                );
              },
            ),
          ],
      ],
    );
  }

  // ── TAB 2: DAILY MENU & PRICES ──────────────────────────────────────────
  Widget _buildDailyMenuTab({
    required RannaghorState state,
    required String todayISO,
    required String tomorrowISO,
    required String selectedISO,
  }) {
    final menu = state.menuForDateISO(selectedISO);
    final hasOverride = state.hasDailyMenuOverride(selectedISO);
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        _buildDateSelectorBar(
          state: state,
          todayISO: todayISO,
          tomorrowISO: tomorrowISO,
          selectedISO: selectedISO,
        ),
        const SizedBox(height: 10),
        if (hasOverride)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF3C7),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'এই দিনের জন্য কাস্টম মেন্যু চালু আছে',
                    style: TextStyle(
                      color: Color(0xFF92400E),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () async {
                    await context
                        .read<RannaghorCubit>()
                        .clearDailyMenuOverride(selectedISO);
                    _toast('নির্ধারিত সাপ্তাহিক মেন্যুতে ফিরিয়ে আনা হয়েছে।');
                  },
                  child: const Text('ডিফল্টে ফেরান'),
                ),
              ],
            ),
          ),
        const SizedBox(height: 10),
        for (final meal in MealType.order) ...[
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: colors.outlineVariant),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(meal.fullBangla, style: textTheme.titleMedium),
                      const SizedBox(height: 4),
                      Text(menu.forMeal(meal).title,
                          style: textTheme.bodyMedium),
                      const SizedBox(height: 4),
                      Text(
                        'মূল্য: ${toBanglaDigits(menu.forMeal(meal).price)} টাকা',
                        style: textTheme.titleSmall?.copyWith(
                          color: colors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () => _editDailyMealDialog(
                    dateISO: selectedISO,
                    meal: meal,
                    item: menu.forMeal(meal),
                  ),
                  icon: const Icon(Icons.edit_rounded, size: 17),
                  label: const Text('এডিট'),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _editDailyMealDialog({
    required String dateISO,
    required MealType meal,
    required MealMenuItem item,
  }) async {
    final titleCtrl = TextEditingController(text: item.title);
    final priceCtrl = TextEditingController(text: '${item.price}');
    await showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 24),
        title: Text('${meal.fullBangla} পরিবর্তন'),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'খাবারের বিবরণ'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: priceCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'মূল্য (টাকা)'),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: const Text('বাতিল'),
          ),
          ElevatedButton(
            onPressed: () async {
              final price = int.tryParse(normalizeDigits(priceCtrl.text)) ??
                  item.price;
              await context.read<RannaghorCubit>().updateMealMenuByISO(
                    dateISO: dateISO,
                    meal: meal,
                    title: titleCtrl.text,
                    price: price,
                  );
              if (dialogCtx.mounted) Navigator.of(dialogCtx).pop();
              _toast('${meal.fullBangla} আপডেট হয়েছে।');
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF117A37),
              foregroundColor: Colors.white,
            ),
            child: const Text('সংরক্ষণ'),
          ),
        ],
      ),
    );
  }

  // ── TAB 3: SETTED WEEKLY MENU (Synced live to Home Screen Poster) ───────
  Widget _buildWeeklyMenuTab(RannaghorState state) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        for (final day in state.weeklyMenu)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: colors.outlineVariant),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        day.dayName,
                        style: textTheme.titleLarge?.copyWith(
                          color: colors.primary,
                        ),
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _editWeeklyDayDialog(day),
                      icon: const Icon(Icons.edit_rounded, size: 17),
                      label: const Text('এডিট'),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'সকাল: ${day.breakfast.items} (${day.breakfast.priceText})',
                  style: textTheme.bodyMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  'দুপুর: ${day.lunch.items} (${day.lunch.priceText})',
                  style: textTheme.bodyMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  'রাত: ${day.dinner.items} (${day.dinner.priceText})',
                  style: textTheme.bodyMedium,
                ),
              ],
            ),
          ),
      ],
    );
  }

  Future<void> _editWeeklyDayDialog(WeeklyMenuDay day) async {
    final bItems = TextEditingController(text: day.breakfast.items);
    final bPrice = TextEditingController(text: day.breakfast.priceText);
    final lItems = TextEditingController(text: day.lunch.items);
    final lPrice = TextEditingController(text: day.lunch.priceText);
    final dItems = TextEditingController(text: day.dinner.items);
    final dPrice = TextEditingController(text: day.dinner.priceText);

    await showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 24),
        title: Text('${day.dayName} — নির্ধারিত মেন্যু'),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
              TextField(
                controller: bItems,
                decoration: const InputDecoration(labelText: 'সকালের মেন্যু'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: bPrice,
                decoration: const InputDecoration(labelText: 'সকালের মূল্য'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: lItems,
                decoration: const InputDecoration(labelText: 'দুপুরের মেন্যু'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: lPrice,
                decoration: const InputDecoration(labelText: 'দুপুরের মূল্য'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: dItems,
                decoration: const InputDecoration(labelText: 'রাতের মেন্যু'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: dPrice,
                decoration: const InputDecoration(labelText: 'রাতের মূল্য'),
              ),
            ],
          ),
        ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: const Text('বাতিল'),
          ),
          ElevatedButton(
            onPressed: () async {
              final err = await context
                  .read<RannaghorCubit>()
                  .updateWeeklyMenuDay(
                    dayIndex: day.dayIndex,
                    breakfast: day.breakfast.copyWith(
                      items: bItems.text,
                      priceText: bPrice.text,
                    ),
                    lunch: day.lunch.copyWith(
                      items: lItems.text,
                      priceText: lPrice.text,
                    ),
                    dinner: day.dinner.copyWith(
                      items: dItems.text,
                      priceText: dPrice.text,
                    ),
                  );
              if (dialogCtx.mounted) Navigator.of(dialogCtx).pop();
              _toast(
                err ?? '${day.dayName}-এর সাপ্তাহিক মেন্যু আপডেট হয়েছে।',
                isError: err != null,
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF117A37),
              foregroundColor: Colors.white,
            ),
            child: const Text('সংরক্ষণ'),
          ),
        ],
      ),
    );
  }
}

class _SmallDateBtn extends StatelessWidget {
  const _SmallDateBtn({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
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
        child: Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: selected ? Colors.white : const Color(0xFF1C1917),
              ),
        ),
      ),
    );
  }
}

class _KpiTile extends StatelessWidget {
  const _KpiTile({
    required this.label,
    required this.value,
    required this.accent,
  });

  final String label;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE7E2D8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: textTheme.labelMedium?.copyWith(
              color: const Color(0xFF57534E),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: textTheme.titleLarge?.copyWith(
              color: accent,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _ReadOnlyMealChip extends StatelessWidget {
  const _ReadOnlyMealChip({required this.label, required this.count});

  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    final active = count > 0;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: active ? const Color(0xFFE6F4EE) : const Color(0xFFFAF8F4),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: active ? const Color(0xFFB3E2C4) : const Color(0xFFE7E2D8),
        ),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: const Color(0xFF57534E),
                ),
          ),
          Text(
            '${toBanglaDigits(count)} টি',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: active
                      ? const Color(0xFF117A37)
                      : const Color(0xFF78716C),
                  fontWeight: FontWeight.w900,
                ),
          ),
        ],
      ),
    );
  }
}

class _EditCountRow extends StatelessWidget {
  const _EditCountRow({
    required this.label,
    required this.value,
    required this.onSelect,
  });

  final String label;
  final int value;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 54,
          child: Text(label, style: Theme.of(context).textTheme.titleSmall),
        ),
        for (final n in [0, 1, 2, 3]) ...[
          const SizedBox(width: 6),
          Expanded(
            child: InkWell(
              onTap: () => onSelect(n),
              borderRadius: BorderRadius.circular(10),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: value == n
                      ? (n == 0
                          ? const Color(0xFF57534E)
                          : const Color(0xFF117A37))
                      : const Color(0xFFFAF8F4),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFD6CFC2)),
                ),
                child: Text(
                  toBanglaDigits(n),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color:
                            value == n ? Colors.white : const Color(0xFF1C1917),
                        fontWeight: FontWeight.w900,
                      ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
