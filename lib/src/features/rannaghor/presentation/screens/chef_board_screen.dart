import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:barakahrannaghor/src/routing/app_routes.dart';
import '../../domain/entities/rannaghor_enums.dart';
import '../../domain/utils/bangla_format.dart';
import '../bloc/rannaghor_cubit.dart';
import '../widgets/bazar_expense_section.dart';
import '../widgets/developer_credit_footer.dart';

/// Chef Kitchen Board (`/chef`) — super large numbers, 1-tap kitchen status,
/// quick menu editor, and searchable seat-by-seat serving sheet.
class ChefBoardScreen extends StatefulWidget {
  const ChefBoardScreen({super.key});

  @override
  State<ChefBoardScreen> createState() => _ChefBoardScreenState();
}

class _ChefBoardScreenState extends State<ChefBoardScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  DateKey _selectedDate = DateKey.today;
  String _search = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return BlocBuilder<RannaghorCubit, RannaghorState>(
      builder: (context, state) {
        final session = state.session;
        final canAccess = session != null &&
            (session.role == UserRole.chef || session.role == UserRole.admin);

        if (!canAccess) {
          return Scaffold(
            appBar: AppBar(title: const Text('শেফ রান্নাঘর বোর্ড')),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.lock_outline_rounded,
                        size: 56, color: colors.primary),
                    const SizedBox(height: 12),
                    Text(
                      'শুধুমাত্র শেফ বা অ্যাডমিন এই প্যানেল ব্যবহার করতে পারবেন',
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

        final dateISO = state.dateISOFor(_selectedDate);
        final menu = state.menuForDateISO(dateISO);
        final dateOrders = state.orders[dateISO] ?? const {};
        final activeMembers = state.members.where((m) => m.active).toList();

        final query = normalizeDigits(_search).trim().toLowerCase();
        final filteredMembers = activeMembers.where((m) {
          if (query.isEmpty) return true;
          return m.seatNumber.toLowerCase().contains(query) ||
              m.name.toLowerCase().contains(query);
        }).toList();

        int mealSum(MealType meal) {
          var s = 0;
          for (final m in activeMembers) {
            s += dateOrders[m.seatNumber]?.countFor(meal) ?? 0;
          }
          return s;
        }

        int peopleSum(MealType meal) {
          var p = 0;
          for (final m in activeMembers) {
            if ((dateOrders[m.seatNumber]?.countFor(meal) ?? 0) > 0) p++;
          }
          return p;
        }

        final todayDate = getDateForKey(DateKey.today, state.now);
        final tomorrowDate = getDateForKey(DateKey.tomorrow, state.now);

        return Scaffold(
          backgroundColor: colors.surface,
          appBar: AppBar(
            backgroundColor: Colors.white,
            centerTitle: false,
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'রান্নাঘর বোর্ড (শেফ)',
                  style: textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  '${session.displayName} (${session.identifier})',
                  style: textTheme.labelMedium?.copyWith(
                    color: colors.secondary,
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
              indicatorWeight: 3,
              tabs: const [
                Tab(
                  icon: Icon(Icons.soup_kitchen_rounded),
                  text: 'রান্না ও মিল',
                ),
                Tab(
                  icon: Icon(Icons.shopping_basket_rounded),
                  text: 'বাজার খরচ',
                ),
              ],
            ),
          ),
          body: TabBarView(
            controller: _tabController,
            children: [
              ListView(
                padding: const EdgeInsets.all(14),
                children: [
              // Date tabs
              Row(
                children: [
                  Expanded(
                    child: _ChefDateTab(
                      label: 'আজ',
                      dateText: formatBanglaDate(todayDate),
                      selected: _selectedDate == DateKey.today,
                      onTap: () =>
                          setState(() => _selectedDate = DateKey.today),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _ChefDateTab(
                      label: 'আগামীকাল',
                      dateText: formatBanglaDate(tomorrowDate),
                      selected: _selectedDate == DateKey.tomorrow,
                      onTap: () =>
                          setState(() => _selectedDate = DateKey.tomorrow),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // 3 Meal Prep Cards with Giant Totals + 1-Tap Status Progression
              for (final meal in MealType.order) ...[
                _ChefMealPrepCard(
                  meal: meal,
                  totalMeals: mealSum(meal),
                  totalPeople: peopleSum(meal),
                  menuTitle: menu.forMeal(meal).title,
                  price: menu.forMeal(meal).price,
                  status: menu.forMeal(meal).kitchenStatus,
                  onAdvanceStatus: () async {
                    final next = menu.forMeal(meal).kitchenStatus.next;
                    final err = await context
                        .read<RannaghorCubit>()
                        .updateKitchenStatus(
                          dateKey: _selectedDate,
                          meal: meal,
                          status: next,
                        );
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context)
                      ..clearSnackBars()
                      ..showSnackBar(
                        SnackBar(
                          backgroundColor: err == null
                              ? const Color(0xFF117A37)
                              : const Color(0xFFB91C1C),
                          content: Text(
                            err ??
                                '${meal.fullBangla}: "${next.banglaLabel}" হিসেবে আপডেট হয়েছে।',
                          ),
                        ),
                      );
                  },
                  onEditMenu: () => _showEditMenuDialog(
                    context,
                    dateISO: dateISO,
                    meal: meal,
                    currentTitle: menu.forMeal(meal).title,
                    currentPrice: menu.forMeal(meal).price,
                  ),
                ),
                const SizedBox(height: 12),
              ],

              const SizedBox(height: 8),

              // Searchable Seat-by-Seat Serving Sheet
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: colors.outlineVariant, width: 1.5),
                ),
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'সিট অনুযায়ী পরিবেশন তালিকা',
                      style: textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      onChanged: (v) => setState(() => _search = v),
                      decoration: const InputDecoration(
                        hintText: 'সিট নম্বর বা নাম লিখে খুঁজুন...',
                        prefixIcon: Icon(Icons.search_rounded),
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (filteredMembers.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          'কোনো সদস্য পাওয়া যায়নি',
                          textAlign: TextAlign.center,
                          style: textTheme.bodyMedium?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      )
                    else
                      for (final m in filteredMembers) ...[
                        Builder(
                          builder: (context) {
                            final rec = dateOrders[m.seatNumber];
                            final b = rec?.breakfast ?? 0;
                            final l = rec?.lunch ?? 0;
                            final d = rec?.dinner ?? 0;
                            return Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: colors.surface,
                                borderRadius: BorderRadius.circular(16),
                                border:
                                    Border.all(color: colors.outlineVariant),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF1C1917),
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        child: Text(
                                          'সিট ${toBanglaDigits(m.seatNumber)}',
                                          style:
                                              textTheme.titleSmall?.copyWith(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          m.name,
                                          style:
                                              textTheme.titleMedium?.copyWith(
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _MiniCountPill(
                                          label: 'সকাল',
                                          count: b,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: _MiniCountPill(
                                          label: 'দুপুর',
                                          count: l,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: _MiniCountPill(
                                          label: 'রাত',
                                          count: d,
                                        ),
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
                ),
              ),
              const SizedBox(height: 8),
              const DeveloperCreditFooter(),
              const SizedBox(height: 16),
                ],
              ),
              BazarExpenseSection(state: state, isAdmin: false),
            ],
          ),
        );
      },
    );
  }

  Future<void> _showEditMenuDialog(
    BuildContext context, {
    required String dateISO,
    required MealType meal,
    required String currentTitle,
    required int currentPrice,
  }) async {
    final titleCtrl = TextEditingController(text: currentTitle);
    final priceCtrl = TextEditingController(text: currentPrice.toString());

    await showDialog<void>(
      context: context,
      builder: (dialogCtx) {
        final colors = Theme.of(dialogCtx).colorScheme;
        final textTheme = Theme.of(dialogCtx).textTheme;
        return AlertDialog(
          insetPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 24),
          backgroundColor: Colors.white,
          title: Text(
            '${meal.fullBangla} — মেন্যু পরিবর্তন',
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
                    'খাবারের বিবরণ',
                    style: textTheme.titleSmall?.copyWith(
                      color: colors.onSurface,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: titleCtrl,
                    maxLines: 3,
                    style: textTheme.bodyLarge?.copyWith(
                      color: colors.onSurface,
                      fontWeight: FontWeight.w600,
                    ),
                    decoration: const InputDecoration(
                      hintText: 'যেমন: ভাত + মাছ কারি + ডাল',
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'মূল্য (টাকা)',
                    style: textTheme.titleSmall?.copyWith(
                      color: colors.onSurface,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: priceCtrl,
                    keyboardType: TextInputType.number,
                    style: textTheme.titleMedium?.copyWith(
                      color: colors.onSurface,
                      fontWeight: FontWeight.w700,
                    ),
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
                      final price =
                          int.tryParse(normalizeDigits(priceCtrl.text)) ??
                              currentPrice;
                      await context.read<RannaghorCubit>().updateMealMenuByISO(
                            dateISO: dateISO,
                            meal: meal,
                            title: titleCtrl.text,
                            price: price,
                          );
                      if (dialogCtx.mounted) Navigator.of(dialogCtx).pop();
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
    );
  }
}

class _ChefDateTab extends StatelessWidget {
  const _ChefDateTab({
    required this.label,
    required this.dateText,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String dateText;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF1C1917) : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? const Color(0xFF1C1917) : const Color(0xFFE7E2D8),
            width: 1.5,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: textTheme.titleMedium?.copyWith(
                color: selected ? Colors.white : const Color(0xFF1C1917),
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              dateText,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodySmall?.copyWith(
                color: selected
                    ? const Color(0xFFD6CFC2)
                    : const Color(0xFF57534E),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChefMealPrepCard extends StatelessWidget {
  const _ChefMealPrepCard({
    required this.meal,
    required this.totalMeals,
    required this.totalPeople,
    required this.menuTitle,
    required this.price,
    required this.status,
    required this.onAdvanceStatus,
    required this.onEditMenu,
  });

  final MealType meal;
  final int totalMeals;
  final int totalPeople;
  final String menuTitle;
  final int price;
  final KitchenStatus status;
  final VoidCallback onAdvanceStatus;
  final VoidCallback onEditMenu;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final (statusBg, statusFg, nextButtonText) = switch (status) {
      KitchenStatus.pending => (
          const Color(0xFFFEF3C7),
          const Color(0xFF92400E),
          'রান্না শুরু করুন →'
        ),
      KitchenStatus.preparing => (
          const Color(0xFFFFEDD5),
          const Color(0xFFC2410C),
          'রান্না প্রস্তুত হয়েছে →'
        ),
      KitchenStatus.ready => (
          const Color(0xFFE6F4EE),
          const Color(0xFF117A37),
          'পরিবেশিত হিসেবে চিহ্নিত করুন →'
        ),
      KitchenStatus.served => (
          const Color(0xFFE0E7FF),
          const Color(0xFF1E3A8A),
          'আবার অপেক্ষমাণে নিন'
        ),
    };

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: colors.outlineVariant, width: 1.5),
      ),
      padding: const EdgeInsets.all(16),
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
                      meal.fullBangla,
                      style: textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: statusBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        'অবস্থা: ${status.banglaLabel}',
                        style: textTheme.labelMedium?.copyWith(
                          color: statusFg,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFF1C1917),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    Text(
                      '${toBanglaDigits(totalMeals)} টি',
                      style: textTheme.headlineSmall?.copyWith(
                        color: const Color(0xFFFBBF24),
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      '${toBanglaDigits(totalPeople)} জন',
                      style: textTheme.labelSmall?.copyWith(
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'মেন্যু: $menuTitle (${toBanglaDigits(price)} টাকা)',
            style: textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: onAdvanceStatus,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF117A37),
                    foregroundColor: Colors.white,
                    minimumSize: const Size(0, 48),
                  ),
                  child: Text(nextButtonText),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: onEditMenu,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
                icon: const Icon(Icons.edit_rounded, size: 18),
                label: const Text('মেন্যু'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniCountPill extends StatelessWidget {
  const _MiniCountPill({required this.label, required this.count});

  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    final active = count > 0;
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: active ? const Color(0xFF117A37) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: active ? const Color(0xFF117A37) : const Color(0xFFE7E2D8),
        ),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: textTheme.labelSmall?.copyWith(
              color: active
                  ? const Color(0xFFD1FAE5)
                  : const Color(0xFF78716C),
            ),
          ),
          Text(
            active ? '${toBanglaDigits(count)} টি' : '০',
            style: textTheme.titleMedium?.copyWith(
              color: active ? Colors.white : const Color(0xFFA8A29E),
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}
