import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:barakahrannaghor/src/routing/app_routes.dart';
import '../../domain/entities/rannaghor_enums.dart';
import '../../domain/utils/bangla_format.dart';
import '../bloc/rannaghor_cubit.dart';
import '../widgets/developer_credit_footer.dart';

/// Member Daily Meal Order screen (`/order`).
/// Giant ১ / ২ / ৩ buttons + popping green "সম্পন্ন" button.
class MemberOrderScreen extends StatefulWidget {
  const MemberOrderScreen({super.key});

  @override
  State<MemberOrderScreen> createState() => _MemberOrderScreenState();
}

class _MemberOrderScreenState extends State<MemberOrderScreen> {
  DateKey _selectedDate = DateKey.today;
  final Map<String, int> _drafts = {};
  final Set<String> _savingKeys = {};

  String _draftKey(DateKey dateKey, MealType meal) =>
      '${dateKey.name}_${meal.key}';

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return BlocBuilder<RannaghorCubit, RannaghorState>(
      builder: (context, state) {
        final session = state.session;
        if (session == null || session.role != UserRole.user) {
          return Scaffold(
            appBar: AppBar(title: const Text('দৈনিক মিল অর্ডার')),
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
                      'অর্ডার করতে সদস্য অ্যাকাউন্টে লগইন করুন',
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

        final seat = session.identifier;
        final savedRecord = state.seatOrderFor(_selectedDate, seat);
        final menu = state.menuForDate(_selectedDate);
        final todayDate = getDateForKey(DateKey.today, state.now);
        final tomorrowDate = getDateForKey(DateKey.tomorrow, state.now);

        final totalDayMeals = savedRecord.totalCount;
        final totalDayPrice = savedRecord.breakfast * menu.breakfast.price +
            savedRecord.lunch * menu.lunch.price +
            savedRecord.dinner * menu.dinner.price;

        return Scaffold(
          backgroundColor: colors.surface,
          appBar: AppBar(
            backgroundColor: Colors.white,
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'দৈনিক মিল অর্ডার',
                  style: textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  'সিট ${toBanglaDigits(seat)} · ${session.displayName}',
                  style: textTheme.labelMedium?.copyWith(
                    color: colors.secondary,
                  ),
                ),
              ],
            ),
            centerTitle: false,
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
          ),
          body: ListView(
            padding: const EdgeInsets.all(14),
            children: [
              // Greeting & Day Summary Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: colors.outlineVariant, width: 1.5),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'আসসালামু আলাইকুম,',
                            style: textTheme.bodyMedium?.copyWith(
                              color: colors.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            session.displayName,
                            style: textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '১, ২ বা ৩ চাপুন, তারপর সবুজ "সম্পন্ন" বাটনে চাপ দিন।',
                            style: textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: colors.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: colors.outlineVariant),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '${_selectedDate.banglaLabel} মোট',
                            style: textTheme.labelSmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                          Text(
                            '${toBanglaDigits(totalDayMeals)} টি মিল',
                            style: textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w900,
                              color: colors.secondary,
                            ),
                          ),
                          Text(
                            '${toBanglaDigits(totalDayPrice)} টাকা',
                            style: textTheme.labelMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: colors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Big Date Selector: আজ / আগামীকাল
              Row(
                children: [
                  Expanded(
                    child: _OrderDateButton(
                      title: 'আজ',
                      subtitle: formatBanglaDate(todayDate),
                      selected: _selectedDate == DateKey.today,
                      onTap: () =>
                          setState(() => _selectedDate = DateKey.today),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _OrderDateButton(
                      title: 'আগামীকাল',
                      subtitle: formatBanglaDate(tomorrowDate),
                      selected: _selectedDate == DateKey.tomorrow,
                      onTap: () =>
                          setState(() => _selectedDate = DateKey.tomorrow),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // 3 Meal Cards: Breakfast, Lunch, Dinner
              for (final meal in MealType.order) ...[
                Builder(
                  builder: (context) {
                    final cutoff = evaluateBanglaCutoff(
                      dateKey: _selectedDate,
                      meal: meal,
                      now: state.now,
                      cutoffs: state.cutoffs,
                    );
                    final savedCount = savedRecord.countFor(meal);
                    final key = _draftKey(_selectedDate, meal);
                    final selectedCount = _drafts[key] ?? savedCount;
                    final hasUnsavedChange = selectedCount != savedCount;
                    final isSaving = _savingKeys.contains(key);
                    final menuItem = menu.forMeal(meal);

                    return _MealOrderCard(
                      meal: meal,
                      menuTitle: menuItem.title,
                      price: menuItem.price,
                      cutoff: cutoff,
                      savedCount: savedCount,
                      savedTime: savedRecord.updatedAtFor(meal),
                      selectedCount: selectedCount,
                      hasUnsavedChange: hasUnsavedChange,
                      isSaving: isSaving,
                      onSelectCount: cutoff.isOpen
                          ? (count) => setState(() => _drafts[key] = count)
                          : null,
                      onSave: cutoff.isOpen && hasUnsavedChange && !isSaving
                          ? () async {
                              setState(() => _savingKeys.add(key));
                              final err = await context
                                  .read<RannaghorCubit>()
                                  .saveMealOrder(
                                    dateKey: _selectedDate,
                                    seatNumber: seat,
                                    meal: meal,
                                    count: selectedCount,
                                  );
                              if (!context.mounted) return;
                              setState(() {
                                _savingKeys.remove(key);
                                if (err == null) _drafts.remove(key);
                              });
                              ScaffoldMessenger.of(context)
                                ..clearSnackBars()
                                ..showSnackBar(
                                  SnackBar(
                                    backgroundColor: err == null
                                        ? const Color(0xFF117A37)
                                        : const Color(0xFFB91C1C),
                                    content: Text(
                                      err ??
                                          '${meal.fullBangla}: ${selectedCount == 0 ? 'বাতিল' : '${toBanglaDigits(selectedCount)} টি মিল'} সংরক্ষিত হয়েছে!',
                                    ),
                                  ),
                                );
                            }
                          : null,
                    );
                  },
                ),
                const SizedBox(height: 14),
              ],
              const DeveloperCreditFooter(),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }
}

class _OrderDateButton extends StatelessWidget {
  const _OrderDateButton({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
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
            Row(
              children: [
                Icon(
                  Icons.calendar_today_rounded,
                  size: 16,
                  color: selected
                      ? const Color(0xFFFBBF24)
                      : const Color(0xFFC81E3A),
                ),
                const SizedBox(width: 6),
                Text(
                  title,
                  style: textTheme.titleMedium?.copyWith(
                    color: selected ? Colors.white : const Color(0xFF1C1917),
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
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

class _MealOrderCard extends StatelessWidget {
  const _MealOrderCard({
    required this.meal,
    required this.menuTitle,
    required this.price,
    required this.cutoff,
    required this.savedCount,
    required this.savedTime,
    required this.selectedCount,
    required this.hasUnsavedChange,
    required this.isSaving,
    required this.onSelectCount,
    required this.onSave,
  });

  final MealType meal;
  final String menuTitle;
  final int price;
  final CutoffStatus cutoff;
  final int savedCount;
  final String? savedTime;
  final int selectedCount;
  final bool hasUnsavedChange;
  final bool isSaving;
  final ValueChanged<int>? onSelectCount;
  final VoidCallback? onSave;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final (icon, iconBg, iconColor) = switch (meal) {
      MealType.breakfast => (
          Icons.wb_twilight_rounded,
          const Color(0xFFFEF3C7),
          const Color(0xFFB45309)
        ),
      MealType.lunch => (
          Icons.wb_sunny_rounded,
          const Color(0xFFFFEDE6),
          const Color(0xFFC81E3A)
        ),
      MealType.dinner => (
          Icons.nights_stay_rounded,
          const Color(0xFFE0E7FF),
          const Color(0xFF1E3A8A)
        ),
    };

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: hasUnsavedChange
              ? const Color(0xFF117A37)
              : colors.outlineVariant,
          width: hasUnsavedChange ? 2.2 : 1.5,
        ),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: iconColor, size: 26),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          meal.fullBangla,
                          style: textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: colors.surface,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${toBanglaDigits(price)} টাকা',
                            style: textTheme.labelMedium?.copyWith(
                              color: colors.primary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      menuTitle,
                      style: textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: cutoff.isOpen
                            ? const Color(0xFFE6F4EE)
                            : const Color(0xFFFFF5F6),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            cutoff.isOpen
                                ? Icons.schedule_rounded
                                : Icons.lock_rounded,
                            size: 15,
                            color: cutoff.isOpen
                                ? const Color(0xFF117A37)
                                : const Color(0xFFC81E3A),
                          ),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              cutoff.isOpen
                                  ? 'শেষ সময় ${cutoff.cutoffLabel} · ${cutoff.remainingLabel}'
                                  : cutoff.remainingLabel,
                              style: textTheme.labelSmall?.copyWith(
                                color: cutoff.isOpen
                                    ? const Color(0xFF117A37)
                                    : const Color(0xFFC81E3A),
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Giant ১, ২, ৩ Buttons (62dp tall — impossible to miss!)
          Row(
            children: [
              for (final count in [1, 2, 3]) ...[
                if (count > 1) const SizedBox(width: 10),
                Expanded(
                  child: _MealCountTile(
                    count: count,
                    selected: selectedCount == count,
                    enabled: cutoff.isOpen,
                    onTap: onSelectCount == null
                        ? null
                        : () => onSelectCount!(count),
                  ),
                ),
              ],
            ],
          ),

          // Clear / Cancel to 0 button when selectedCount > 0 and open
          if (cutoff.isOpen && selectedCount > 0) ...[
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed:
                  onSelectCount == null ? null : () => onSelectCount!(0),
              icon: const Icon(Icons.close_rounded, size: 18),
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFFB91C1C),
              ),
              label: const Text('মিল বাতিল করুন (০ টি)'),
            ),
          ],

          // Saved status line
          const SizedBox(height: 6),
          Row(
            children: [
              Icon(
                savedCount > 0
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                size: 18,
                color: savedCount > 0
                    ? const Color(0xFF117A37)
                    : colors.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  savedCount > 0
                      ? 'সংরক্ষিত: ${toBanglaDigits(savedCount)} টি মিল${savedTime != null ? ' ($savedTime)' : ''}'
                      : 'এখনো কোনো মিল অর্ডার করা হয়নি (০ টি)',
                  style: textTheme.bodySmall?.copyWith(
                    color: savedCount > 0
                        ? const Color(0xFF117A37)
                        : colors.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),

          // Giant Green DONE button appears whenever user picks a new count!
          if (hasUnsavedChange && cutoff.isOpen) ...[
            const SizedBox(height: 12),
            SizedBox(
              height: 54,
              child: ElevatedButton.icon(
                onPressed: onSave,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF117A37),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                icon: isSaving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.check_circle_rounded, size: 24),
                label: Text(
                  isSaving
                      ? 'সংরক্ষণ হচ্ছে...'
                      : selectedCount == 0
                          ? 'সম্পন্ন — মিল বাতিল নিশ্চিত করুন'
                          : 'সম্পন্ন — ${toBanglaDigits(selectedCount)} টি মিল নিশ্চিত করুন',
                  style: textTheme.titleMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MealCountTile extends StatelessWidget {
  const _MealCountTile({
    required this.count,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final int count;
  final bool selected;
  final bool enabled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(18),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        height: 64,
        decoration: BoxDecoration(
          color: selected
              ? const Color(0xFF117A37)
              : enabled
                  ? const Color(0xFFFAF8F4)
                  : const Color(0xFFF3F1EC),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected
                ? const Color(0xFF117A37)
                : const Color(0xFFD6CFC2),
            width: selected ? 2.2 : 1.5,
          ),
        ),
        child: Center(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                toBanglaDigits(count),
                style: textTheme.headlineMedium?.copyWith(
                  color: selected
                      ? Colors.white
                      : enabled
                          ? const Color(0xFF1C1917)
                          : const Color(0xFFA8A29E),
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                'টি',
                style: textTheme.titleSmall?.copyWith(
                  color: selected
                      ? const Color(0xFFD1FAE5)
                      : enabled
                          ? const Color(0xFF57534E)
                          : const Color(0xFFA8A29E),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
