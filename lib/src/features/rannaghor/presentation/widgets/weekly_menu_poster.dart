import 'package:flutter/material.dart';
import '../../domain/entities/meal_order.dart';
import '../../domain/entities/rannaghor_enums.dart';

Color _parseHex(String hex, Color fallback) {
  final cleaned = hex.replaceFirst('#', '').trim();
  if (cleaned.length != 6) return fallback;
  final value = int.tryParse('FF$cleaned', radix: 16);
  return value == null ? fallback : Color(value);
}

class WeeklyMenuPoster extends StatelessWidget {
  const WeeklyMenuPoster({
    super.key,
    required this.days,
    this.highlightDayIndex,
  });

  final List<WeeklyMenuDay> days;
  final int? highlightDayIndex;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: colors.outlineVariant, width: 1.5),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Poster Header
          Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: const Color(0xFF1C1917),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: const Color(0xFFD4A017),
                        width: 2,
                      ),
                    ),
                    child: const Icon(
                      Icons.soup_kitchen_rounded,
                      color: Color(0xFFF3C969),
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'বারাকাহ রান্নাঘর',
                    style: textTheme.headlineMedium?.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                decoration: BoxDecoration(
                  color: colors.secondary,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'ঘরে তৈরী ঘরের স্বাদ',
                  style: textTheme.labelLarge?.copyWith(
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E293B),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Text(
                  'সাপ্তাহিক মেন্যু',
                  style: textTheme.titleSmall?.copyWith(
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // 7 Day Rows
          for (final day in days) ...[
            _WeeklyDayCard(
              day: day,
              isToday: highlightDayIndex == day.dayIndex,
            ),
            const SizedBox(height: 10),
          ],

          // Footer promise
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: colors.outlineVariant),
            ),
            child: Column(
              children: [
                Text(
                  'পরিচ্ছন্নতা, গুণগত মান ও ভালোবাসা — আমাদের প্রতিটি খাবারের মূল ভিত্তি',
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colors.secondary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'বিঃদ্রঃ খাবারের মান ও পরিমাণ বজায় রাখতে অগ্রিম অর্ডার করুন। মেন্যু পরিবর্তন হতে পারে।',
                  textAlign: TextAlign.center,
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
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

class _WeeklyDayCard extends StatelessWidget {
  const _WeeklyDayCard({
    required this.day,
    required this.isToday,
  });

  final WeeklyMenuDay day;
  final bool isToday;

  @override
  Widget build(BuildContext context) {
    final accent = _parseHex(day.colorHex, const Color(0xFFC81E3A));
    final softBg = _parseHex(day.softBgHex, const Color(0xFFFFF5F6));
    final border = _parseHex(day.borderColorHex, const Color(0xFFF2B8C2));
    final textTheme = Theme.of(context).textTheme;

    return Container(
      decoration: BoxDecoration(
        color: softBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isToday ? accent : border, width: isToday ? 2 : 1.2),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: accent,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  day.dayName,
                  style: textTheme.titleMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (isToday)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'আজ',
                      style: textTheme.labelMedium?.copyWith(
                        color: accent,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                _MealRow(
                  icon: Icons.wb_twilight_rounded,
                  iconColor: const Color(0xFFD97706),
                  meal: day.forMeal(MealType.breakfast),
                  pillColor: accent,
                ),
                Divider(height: 14, color: border.withValues(alpha: 0.6)),
                _MealRow(
                  icon: Icons.wb_sunny_rounded,
                  iconColor: const Color(0xFFEA580C),
                  meal: day.forMeal(MealType.lunch),
                  pillColor: accent,
                ),
                Divider(height: 14, color: border.withValues(alpha: 0.6)),
                _MealRow(
                  icon: Icons.nights_stay_rounded,
                  iconColor: const Color(0xFF1E3A8A),
                  meal: day.forMeal(MealType.dinner),
                  pillColor: accent,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MealRow extends StatelessWidget {
  const _MealRow({
    required this.icon,
    required this.iconColor,
    required this.meal,
    required this.pillColor,
  });

  final IconData icon;
  final Color iconColor;
  final WeeklyMenuMeal meal;
  final Color pillColor;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: iconColor),
        const SizedBox(width: 6),
        SizedBox(
          width: 52,
          child: Text(
            meal.label,
            style: textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: const Color(0xFF1C1917),
            ),
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            meal.items,
            style: textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: const Color(0xFF1C1917),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: pillColor,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(
            meal.priceText,
            style: textTheme.labelSmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }
}
