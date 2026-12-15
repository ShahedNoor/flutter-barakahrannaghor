import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:barakahrannaghor/src/routing/app_routes.dart';
import '../../domain/entities/member_account.dart';
import '../../domain/entities/rannaghor_enums.dart';
import '../../domain/utils/bangla_format.dart';
import '../bloc/rannaghor_cubit.dart';
import '../widgets/auth_bottom_sheet.dart';
import '../widgets/developer_credit_footer.dart';
import '../widgets/weekly_menu_poster.dart';

/// Public Home Screen — designed so even an illiterate chef can understand
/// every meal count at a single glance.
/// Contains ONLY the 4 requested sections:
/// 1. Header Login / Sign Up (hidden modal until tapped)
/// 2. Daily Ordering Cutoff strip
/// 3. Live Seat-by-Seat Meal Count Board (Date tabs + auto-time Meal tabs)
/// 4. 7-day Weekly Menu Poster
class RannaghorHomeScreen extends StatefulWidget {
  const RannaghorHomeScreen({super.key});

  @override
  State<RannaghorHomeScreen> createState() => _RannaghorHomeScreenState();
}

class _RannaghorHomeScreenState extends State<RannaghorHomeScreen> {
  DateKey _selectedDate = DateKey.today;
  MealType? _manualMeal;
  bool _showZeroOrders = false;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return BlocBuilder<RannaghorCubit, RannaghorState>(
      builder: (context, state) {
        final activeMeal = _manualMeal ?? getAutoSelectedMeal(state.now);
        final selectedISO = state.dateISOFor(_selectedDate);
        final selectedMenu = state.menuForDate(_selectedDate);
        final dateOrders = state.orders[selectedISO] ?? const {};
        final activeMembers = state.members.where((m) => m.active).toList();

        // Compute meal totals per meal for tab badges
        int countForMeal(MealType meal) {
          var sum = 0;
          for (final m in activeMembers) {
            sum += dateOrders[m.seatNumber]?.countFor(meal) ?? 0;
          }
          return sum;
        }

        final orderedMembers = <(MemberAccount, int)>[];
        final zeroMembers = <MemberAccount>[];
        var totalActiveMeals = 0;

        for (final m in activeMembers) {
          final cnt = dateOrders[m.seatNumber]?.countFor(activeMeal) ?? 0;
          if (cnt > 0) {
            orderedMembers.add((m, cnt));
            totalActiveMeals += cnt;
          } else {
            zeroMembers.add(m);
          }
        }

        final todayDate = getDateForKey(DateKey.today, state.now);
        final tomorrowDate = getDateForKey(DateKey.tomorrow, state.now);

        return Scaffold(
          backgroundColor: colors.surface,
          body: SafeArea(
            child: Column(
              children: [
                // Warm top accent ribbon
                Container(
                  height: 5,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Color(0xFFC81E3A),
                        Color(0xFFD95B16),
                        Color(0xFF117A37),
                      ],
                    ),
                  ),
                ),

                // ── SECTION 1: Top Header with Login / Sign Up or Role Shortcut ──
                Container(
                  color: Colors.white,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFAF8F4),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: colors.outlineVariant),
                        ),
                        child: Image.asset(
                          'assets/images/logo.png',
                          fit: BoxFit.contain,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'বারাকাহ রান্নাঘর',
                              style: textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w800,
                                height: 1.15,
                              ),
                            ),
                            Text(
                              'ঘরে তৈরী ঘরের স্বাদ',
                              style: textTheme.labelMedium?.copyWith(
                                color: colors.secondary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (state.session == null) ...[
                        ElevatedButton(
                          onPressed: () => showRannaghorAuthSheet(
                            context,
                            initialMode: AuthSheetMode.login,
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: colors.primary,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(0, 42),
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                          ),
                          child: const Text('লগইন'),
                        ),
                        const SizedBox(width: 6),
                        OutlinedButton(
                          onPressed: () => showRannaghorAuthSheet(
                            context,
                            initialMode: AuthSheetMode.signup,
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: colors.secondary,
                            side: BorderSide(color: colors.secondary, width: 1.8),
                            minimumSize: const Size(0, 42),
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                          ),
                          child: const Text('সাইন আপ'),
                        ),
                      ] else ...[
                        ElevatedButton.icon(
                          onPressed: () {
                            final route = switch (state.session!.role) {
                              UserRole.admin => AppRoutes.admin,
                              UserRole.chef => AppRoutes.chef,
                              UserRole.user => AppRoutes.order,
                            };
                            context.push(route);
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: colors.secondary,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(0, 42),
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                          ),
                          icon: Icon(
                            switch (state.session!.role) {
                              UserRole.admin => Icons.admin_panel_settings_rounded,
                              UserRole.chef => Icons.restaurant_rounded,
                              UserRole.user => Icons.fastfood_rounded,
                            },
                            size: 18,
                          ),
                          label: Text(
                            switch (state.session!.role) {
                              UserRole.admin => 'অ্যাডমিন',
                              UserRole.chef => 'শেফ বোর্ড',
                              UserRole.user => 'মিল অর্ডার',
                            },
                          ),
                        ),
                        const SizedBox(width: 4),
                        IconButton(
                          onPressed: () =>
                              context.read<RannaghorCubit>().logout(),
                          icon: const Icon(Icons.logout_rounded),
                          tooltip: 'লগআউট',
                        ),
                      ],
                    ],
                  ),
                ),
                Divider(height: 1, color: colors.outlineVariant),

                // Main scrollable body with pull-to-refresh
                Expanded(
                  child: RefreshIndicator(
                    color: colors.primary,
                    backgroundColor: Colors.white,
                    onRefresh: () => context.read<RannaghorCubit>().refresh(),
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(14),
                      children: [
                      // ── SECTION 2: Daily Ordering Cutoff Strip ──────────────
                      _CutoffStrip(
                        now: state.now,
                        cutoffs: state.cutoffs,
                      ),
                      const SizedBox(height: 16),

                      // ── SECTION 3: Chef-Friendly Seat-by-Seat Meal Board ───
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: colors.outlineVariant,
                            width: 1.5,
                          ),
                        ),
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.restaurant_menu_rounded,
                                    color: colors.primary, size: 24),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'সিট অনুযায়ী মিলের হিসাব',
                                    style: textTheme.titleLarge?.copyWith(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),

                            // Big Date Tabs: আজ / আগামীকাল
                            Row(
                              children: [
                                Expanded(
                                  child: _BigDateTab(
                                    label: 'আজ',
                                    sublabel: formatBanglaDate(todayDate),
                                    selected: _selectedDate == DateKey.today,
                                    onTap: () => setState(
                                        () => _selectedDate = DateKey.today),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: _BigDateTab(
                                    label: 'আগামীকাল',
                                    sublabel: formatBanglaDate(tomorrowDate),
                                    selected: _selectedDate == DateKey.tomorrow,
                                    onTap: () => setState(
                                        () => _selectedDate = DateKey.tomorrow),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),

                            // Big Meal Tabs: সকাল / দুপুর / রাত
                            Row(
                              children: [
                                for (final meal in MealType.order) ...[
                                  if (meal != MealType.breakfast)
                                    const SizedBox(width: 8),
                                  Expanded(
                                    child: _BigMealTab(
                                      meal: meal,
                                      totalCount: countForMeal(meal),
                                      selected: activeMeal == meal,
                                      onTap: () =>
                                          setState(() => _manualMeal = meal),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 14),

                            // Giant Chef Summary Card (impossible to misread!)
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: const Color(0xFF1C1917),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'মেন্যু: ${selectedMenu.forMeal(activeMeal).title}',
                                    style: textTheme.bodyMedium?.copyWith(
                                      color: const Color(0xFFE7E2D8),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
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
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                'মোট রান্না করতে হবে',
                                                style: textTheme.bodySmall
                                                    ?.copyWith(
                                                  color:
                                                      const Color(0xFFD6CFC2),
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                '${toBanglaDigits(totalActiveMeals)} টি মিল',
                                                style: textTheme.headlineMedium
                                                    ?.copyWith(
                                                  color:
                                                      const Color(0xFFFBBF24),
                                                  fontWeight: FontWeight.w900,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        Container(
                                          width: 1,
                                          height: 44,
                                          color: const Color(0xFF44403C),
                                        ),
                                        const SizedBox(width: 14),
                                        Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'মোট সদস্য',
                                              style:
                                                  textTheme.bodySmall?.copyWith(
                                                color: const Color(0xFFD6CFC2),
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              '${toBanglaDigits(orderedMembers.length)} জন',
                                              style: textTheme.headlineSmall
                                                  ?.copyWith(
                                                color: Colors.white,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 14),

                            // Seat-by-Seat List (Big Seat Badge + Clear Name + Giant Meal Pill)
                            if (orderedMembers.isEmpty)
                              Container(
                                padding: const EdgeInsets.all(22),
                                decoration: BoxDecoration(
                                  color: colors.surface,
                                  borderRadius: BorderRadius.circular(16),
                                  border:
                                      Border.all(color: colors.outlineVariant),
                                ),
                                child: Column(
                                  children: [
                                    Icon(
                                      Icons.no_meals_rounded,
                                      size: 36,
                                      color: colors.onSurfaceVariant,
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'এই বেলায় এখনো কেউ মিল অর্ডার করেননি',
                                      textAlign: TextAlign.center,
                                      style: textTheme.titleMedium?.copyWith(
                                        color: colors.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            else
                              for (final (member, count) in orderedMembers) ...[
                                _ChefSeatCard(member: member, count: count),
                                const SizedBox(height: 10),
                              ],

                            if (zeroMembers.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              TextButton.icon(
                                onPressed: () => setState(
                                    () => _showZeroOrders = !_showZeroOrders),
                                icon: Icon(
                                  _showZeroOrders
                                      ? Icons.keyboard_arrow_up_rounded
                                      : Icons.keyboard_arrow_down_rounded,
                                ),
                                label: Text(
                                  'যারা এই বেলায় অর্ডার করেননি (${toBanglaDigits(zeroMembers.length)} জন) ${_showZeroOrders ? 'লুকান' : 'দেখুন'}',
                                ),
                              ),
                              if (_showZeroOrders) ...[
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    for (final m in zeroMembers)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 8,
                                        ),
                                        decoration: BoxDecoration(
                                          color: colors.surface,
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          border: Border.all(
                                              color: colors.outlineVariant),
                                        ),
                                        child: Text(
                                          'সিট ${toBanglaDigits(m.seatNumber)} · ${m.name}',
                                          style: textTheme.bodySmall?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // ── SECTION 4: Weekly Menu Poster ──────────────────────
                      WeeklyMenuPoster(
                        days: state.weeklyMenu,
                        highlightDayIndex: jsDayIndex(state.now),
                      ),
                      const SizedBox(height: 8),
                      const DeveloperCreditFooter(),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _CutoffStrip extends StatelessWidget {
  const _CutoffStrip({
    required this.now,
    required this.cutoffs,
  });

  final DateTime now;
  final dynamic cutoffs;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.outlineVariant, width: 1.5),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.access_time_filled_rounded,
                  color: colors.primary, size: 20),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'দৈনিক অর্ডারের শেষ সময়',
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: colors.outlineVariant),
                ),
                child: Text(
                  formatBanglaClock(now),
                  style: textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              for (final meal in MealType.order) ...[
                if (meal != MealType.breakfast) const SizedBox(width: 8),
                Expanded(
                  child: Builder(
                    builder: (context) {
                      final status = evaluateBanglaCutoff(
                        dateKey: DateKey.today,
                        meal: meal,
                        now: now,
                        cutoffs: cutoffs,
                      );
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: status.isOpen
                              ? const Color(0xFFF2FBF5)
                              : const Color(0xFFFFF5F6),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: status.isOpen
                                ? const Color(0xFFB3E2C4)
                                : const Color(0xFFF2B8C2),
                          ),
                        ),
                        child: Column(
                          children: [
                            Icon(
                              switch (meal) {
                                MealType.breakfast => Icons.wb_twilight_rounded,
                                MealType.lunch => Icons.wb_sunny_rounded,
                                MealType.dinner => Icons.nights_stay_rounded,
                              },
                              size: 20,
                              color: status.isOpen
                                  ? const Color(0xFF117A37)
                                  : const Color(0xFFC81E3A),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              meal.shortBangla,
                              style: textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              status.cutoffLabel,
                              textAlign: TextAlign.center,
                              style: textTheme.labelSmall?.copyWith(
                                color: status.isOpen
                                    ? const Color(0xFF117A37)
                                    : const Color(0xFFC81E3A),
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _BigDateTab extends StatelessWidget {
  const _BigDateTab({
    required this.label,
    required this.sublabel,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String sublabel;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF1C1917) : const Color(0xFFFAF8F4),
          borderRadius: BorderRadius.circular(16),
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
              sublabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodySmall?.copyWith(
                color: selected
                    ? const Color(0xFFD6CFC2)
                    : const Color(0xFF57534E),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BigMealTab extends StatelessWidget {
  const _BigMealTab({
    required this.meal,
    required this.totalCount,
    required this.selected,
    required this.onTap,
  });

  final MealType meal;
  final int totalCount;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? colors.primary : const Color(0xFFFAF8F4),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? colors.primary : const Color(0xFFE7E2D8),
            width: 1.5,
          ),
        ),
        child: Column(
          children: [
            Icon(
              switch (meal) {
                MealType.breakfast => Icons.wb_twilight_rounded,
                MealType.lunch => Icons.wb_sunny_rounded,
                MealType.dinner => Icons.nights_stay_rounded,
              },
              size: 22,
              color: selected ? Colors.white : colors.primary,
            ),
            const SizedBox(height: 4),
            Text(
              meal.shortBangla,
              style: textTheme.titleSmall?.copyWith(
                color: selected ? Colors.white : const Color(0xFF1C1917),
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: selected
                    ? Colors.white.withValues(alpha: 0.2)
                    : Colors.white,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '${toBanglaDigits(totalCount)} টি',
                style: textTheme.labelSmall?.copyWith(
                  color: selected ? Colors.white : colors.secondary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChefSeatCard extends StatelessWidget {
  const _ChefSeatCard({
    required this.member,
    required this.count,
  });

  final MemberAccount member;
  final int count;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFAF8F4),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE7E2D8), width: 1.5),
      ),
      child: Row(
        children: [
          // Big dark Seat Badge
          Container(
            width: 68,
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFF1C1917),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              children: [
                Text(
                  'সিট',
                  style: textTheme.labelSmall?.copyWith(
                    color: const Color(0xFFD6CFC2),
                  ),
                ),
                Text(
                  toBanglaDigits(member.seatNumber),
                  style: textTheme.titleLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),

          // Name & Floor/Room
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  member.name,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF1C1917),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${member.floor} · ${member.roomType}',
                  style: textTheme.bodyMedium?.copyWith(
                    color: const Color(0xFF57534E),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),

          // Giant Green Meal Count Pill
          Container(
            width: 72,
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFF117A37),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                Text(
                  '${toBanglaDigits(count)} টি',
                  style: textTheme.titleLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  'মিল',
                  style: textTheme.labelSmall?.copyWith(
                    color: const Color(0xFFD1FAE5),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
