import '../entities/meal_order.dart';
import '../entities/rannaghor_enums.dart';
import 'bangla_format.dart';

const int defaultRoomRent = 4300;
const CutoffSettings defaultCutoffs = CutoffSettings();

const List<String> floorOptions = [
  'প্রথম তলা',
  'দ্বিতীয় তলা',
  'তৃতীয় তলা',
  'চতুর্থ তলা',
  'পঞ্চম তলা',
];

const List<String> roomTypeOptions = [
  'বেলকনি রুম',
  'সাধারণ রুম',
  'সিঙ্গেল রুম',
  'অ্যাটাচড বাথ রুম',
];

/// Exact 7-day weekly menu matching the Barakah Rannaghor poster (Fri -> Thu).
const List<WeeklyMenuDay> defaultWeeklyMenuDays = [
  WeeklyMenuDay(
    dayIndex: 5,
    dayName: 'শুক্রবার',
    colorHex: '#C81E3A',
    softBgHex: '#FFF5F6',
    borderColorHex: '#F2B8C2',
    breakfast: WeeklyMenuMeal(
      label: 'সকালে',
      items: 'রেনডম মিল',
      priceText: '৫০-৭০ টাকা',
    ),
    lunch: WeeklyMenuMeal(
      label: 'দুপুরে',
      items: 'মোরগ পোলাও',
      priceText: '১৫০ টাকা',
    ),
    dinner: WeeklyMenuMeal(
      label: 'রাতে',
      items: 'স্পেশাল লেটকা খিচুড়ি',
      priceText: '৮০ টাকা',
    ),
  ),
  WeeklyMenuDay(
    dayIndex: 6,
    dayName: 'শনিবার',
    colorHex: '#0B4B8C',
    softBgHex: '#F3F8FE',
    borderColorHex: '#B8D3F2',
    breakfast: WeeklyMenuMeal(
      label: 'সকাল',
      items: 'তেল ছাড়া পরোটা ২ পিস + সবজি ভাজি + সিদ্ধ ডিম।',
      priceText: '৫০ টাকা',
    ),
    lunch: WeeklyMenuMeal(
      label: 'দুপুর',
      items: 'ভাত + সবজি ভাজি + মাছ কারি + ডাল।',
      priceText: '৯০ টাকা',
    ),
    dinner: WeeklyMenuMeal(
      label: 'রাত',
      items: 'ভাত + মুরগি কারি + মিনি সাইড ডিশ + ডাল।',
      priceText: '৮০ টাকা',
    ),
  ),
  WeeklyMenuDay(
    dayIndex: 0,
    dayName: 'রবিবার',
    colorHex: '#117A37',
    softBgHex: '#F2FBF5',
    borderColorHex: '#B3E2C4',
    breakfast: WeeklyMenuMeal(
      label: 'সকাল',
      items: 'রেনডম মিল',
      priceText: '৫০-৭০ টাকা',
    ),
    lunch: WeeklyMenuMeal(
      label: 'দুপুর',
      items: 'ভাতের চাল ও ডাল দিয়ে খিচুড়ি + আলু দিয়ে ঝাল মুরগি কারি + সালাত।',
      priceText: '৯০ টাকা',
    ),
    dinner: WeeklyMenuMeal(
      label: 'রাত',
      items: 'রেনডম মিল',
      priceText: '৮০ টাকা',
    ),
  ),
  WeeklyMenuDay(
    dayIndex: 1,
    dayName: 'সোমবার',
    colorHex: '#D95B16',
    softBgHex: '#FFF8F3',
    borderColorHex: '#F5CBB2',
    breakfast: WeeklyMenuMeal(
      label: 'সকাল',
      items: 'ভাত + ডাল + আলু ভর্তা + ডিম ভাজা।',
      priceText: '৫০ টাকা',
    ),
    lunch: WeeklyMenuMeal(
      label: 'দুপুর',
      items: 'ভাত + ঝাল মুরগি কারি + ভর্তা / ভাজি + ডাল।',
      priceText: '৯০ টাকা',
    ),
    dinner: WeeklyMenuMeal(
      label: 'রাত',
      items: 'ভাত + স্পেশাল মুরগি কারি + ডাল।',
      priceText: '৮০ টাকা',
    ),
  ),
  WeeklyMenuDay(
    dayIndex: 2,
    dayName: 'মঙ্গলবার',
    colorHex: '#0A7A86',
    softBgHex: '#F2FAFB',
    borderColorHex: '#B2DFE4',
    breakfast: WeeklyMenuMeal(
      label: 'সকাল',
      items: 'রেনডম মিল',
      priceText: '৫০-৭০ টাকা',
    ),
    lunch: WeeklyMenuMeal(
      label: 'দুপুর',
      items: 'ভাত + মাছ কারি + ভর্তা / ভাজি + ডাল।',
      priceText: '৯০ টাকা',
    ),
    dinner: WeeklyMenuMeal(
      label: 'রাত',
      items: 'ভাতের চাল ও ডাল দিয়ে ভুনা খিচুড়ি + মুরগি কারি + সালাত।',
      priceText: '৮০ টাকা',
    ),
  ),
  WeeklyMenuDay(
    dayIndex: 3,
    dayName: 'বুধবার',
    colorHex: '#8B2D84',
    softBgHex: '#FCF4FB',
    borderColorHex: '#E4BBE0',
    breakfast: WeeklyMenuMeal(
      label: 'সকাল',
      items: 'তেল ছাড়া পরোটা ২ পিস + সবজি ভাজি + সিদ্ধ ডিম।',
      priceText: '৫০ টাকা',
    ),
    lunch: WeeklyMenuMeal(
      label: 'দুপুর',
      items: 'ভাত + মাছ কারি + ভর্তা / ভাজি + ডাল।',
      priceText: '৯০ টাকা',
    ),
    dinner: WeeklyMenuMeal(
      label: 'রাত',
      items: 'স্পেশাল রেনডম মেন্যু',
      priceText: '২৫০ থেকে ৩৫০ টাকা',
    ),
  ),
  WeeklyMenuDay(
    dayIndex: 4,
    dayName: 'বৃহস্পতিবার',
    colorHex: '#8A5311',
    softBgHex: '#FDF8F2',
    borderColorHex: '#E5C9A8',
    breakfast: WeeklyMenuMeal(
      label: 'সকাল',
      items: 'রেনডম মিল',
      priceText: '৫০ টাকা',
    ),
    lunch: WeeklyMenuMeal(
      label: 'দুপুর',
      items: 'ভাত + মুরগি কারি + ভর্তা / ভাজি + ডাল।',
      priceText: '৯০ টাকা',
    ),
    dinner: WeeklyMenuMeal(
      label: 'রাত',
      items: 'সাদা ভাত + স্পেশাল চিকেন ভুনা + মিনি সাইড ডিস + মুগ ডাল',
      priceText: '১০০ টাকা',
    ),
  ),
];

DailyMenu buildDailyMenuFromWeekly(
  DateTime date, [
  List<WeeklyMenuDay> days = defaultWeeklyMenuDays,
]) {
  final dow = jsDayIndex(date);
  final day = days.firstWhere(
    (d) => d.dayIndex == dow,
    orElse: () => days.first,
  );

  MealMenuItem toItem(WeeklyMenuMeal meal, int fallbackPrice) {
    final parts = meal.items
        .split('+')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    return MealMenuItem(
      title: meal.items,
      items: parts.isEmpty ? [meal.items] : parts,
      price: parsePriceFromText(meal.priceText, fallbackPrice),
      note: meal.priceText,
      kitchenStatus: KitchenStatus.pending,
    );
  }

  return DailyMenu(
    breakfast: toItem(day.breakfast, 50),
    lunch: toItem(day.lunch, 90),
    dinner: toItem(day.dinner, 80),
  );
}
