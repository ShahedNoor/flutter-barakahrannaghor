import '../entities/meal_order.dart';
import '../entities/rannaghor_enums.dart';

const List<String> bnDigits = ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];

const List<String> bnWeekdays = [
  'রবিবার',
  'সোমবার',
  'মঙ্গলবার',
  'বুধবার',
  'বৃহস্পতিবার',
  'শুক্রবার',
  'শনিবার',
];

const List<String> bnMonths = [
  'জানুয়ারি',
  'ফেব্রুয়ারি',
  'মার্চ',
  'এপ্রিল',
  'মে',
  'জুন',
  'জুলাই',
  'আগস্ট',
  'সেপ্টেম্বর',
  'অক্টোবর',
  'নভেম্বর',
  'ডিসেম্বর',
];

String toBanglaDigits(Object input) {
  final str = input.toString();
  final buffer = StringBuffer();
  for (final code in str.codeUnits) {
    if (code >= 48 && code <= 57) {
      buffer.write(bnDigits[code - 48]);
    } else {
      buffer.writeCharCode(code);
    }
  }
  return buffer.toString();
}

/// Converts Bengali numerals (০-৯) to ASCII numerals (0-9) for reliable parsing/auth.
String normalizeDigits(String input) {
  final buffer = StringBuffer();
  for (final rune in input.runes) {
    if (rune >= 0x09E6 && rune <= 0x09EF) {
      buffer.writeCharCode(48 + (rune - 0x09E6));
    } else {
      buffer.writeCharCode(rune);
    }
  }
  return buffer.toString();
}

/// Converts Dart DateTime.weekday (Mon=1..Sun=7) to JS Date.getDay() (Sun=0..Sat=6).
int jsDayIndex(DateTime date) => date.weekday % 7;

String toLocalDateISO(DateTime date) {
  final y = date.year.toString().padLeft(4, '0');
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

DateTime parseLocalISO(String iso, DateTime fallback) {
  final parts = iso.split('-');
  if (parts.length == 3) {
    final y = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final d = int.tryParse(parts[2]);
    if (y != null && m != null && d != null) {
      return DateTime(y, m, d, 12);
    }
  }
  return fallback;
}

DateTime getDateForKey(DateKey key, DateTime now) {
  final base = DateTime(now.year, now.month, now.day, 12);
  return key == DateKey.today ? base : base.add(const Duration(days: 1));
}

String formatBanglaDate(DateTime date) {
  final weekday = bnWeekdays[jsDayIndex(date)];
  final day = toBanglaDigits(date.day);
  final month = bnMonths[date.month - 1];
  return '$weekday, $day $month';
}

String formatBanglaMonthYear(String yearMonth) {
  final parts = yearMonth.split('-');
  if (parts.length == 2) {
    final y = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (y != null && m != null && m >= 1 && m <= 12) {
      return '${bnMonths[m - 1]} ${toBanglaDigits(y)}';
    }
  }
  return toBanglaDigits(yearMonth);
}

String formatBanglaMonthOnly(String yearMonth) {
  final parts = yearMonth.split('-');
  if (parts.length == 2) {
    final m = int.tryParse(parts[1]);
    if (m != null && m >= 1 && m <= 12) {
      return bnMonths[m - 1];
    }
  }
  return toBanglaDigits(yearMonth);
}

String formatBanglaTime(int hour, int minute) {
  final period = hour < 6
      ? 'ভোর'
      : hour < 12
          ? 'সকাল'
          : hour < 15
              ? 'দুপুর'
              : hour < 18
                  ? 'বিকাল'
                  : hour < 20
                      ? 'সন্ধ্যা'
                      : 'রাত';
  final h12 = hour % 12 == 0 ? 12 : hour % 12;
  final mm = minute.toString().padLeft(2, '0');
  return '$period ${toBanglaDigits(h12)}:${toBanglaDigits(mm)} টা';
}

String formatBanglaClock(DateTime date) =>
    formatBanglaTime(date.hour, date.minute);

/// Automatically picks Breakfast / Lunch / Dinner tab based on current time.
MealType getAutoSelectedMeal(DateTime now) {
  final totalMinutes = now.hour * 60 + now.minute;
  if (totalMinutes < 9 * 60 + 30) return MealType.breakfast;
  if (totalMinutes < 15 * 60) return MealType.lunch;
  return MealType.dinner;
}

class CutoffStatus {
  const CutoffStatus({
    required this.isOpen,
    required this.cutoffLabel,
    required this.remainingLabel,
  });

  final bool isOpen;
  final String cutoffLabel;
  final String remainingLabel;
}

CutoffStatus evaluateBanglaCutoff({
  required DateKey dateKey,
  required MealType meal,
  required DateTime now,
  required CutoffSettings cutoffs,
}) {
  final targetDate = getDateForKey(dateKey, now);
  final (hour, minute) = cutoffs.forMeal(meal);
  final deadline = DateTime(
    targetDate.year,
    targetDate.month,
    targetDate.day,
    hour,
    minute,
  );
  final cutoffLabel = formatBanglaTime(hour, minute);
  final diff = deadline.difference(now);

  if (diff.inSeconds <= 0) {
    return CutoffStatus(
      isOpen: false,
      cutoffLabel: cutoffLabel,
      remainingLabel: 'সময় শেষ ($cutoffLabel)',
    );
  }

  final totalMinutes = diff.inMinutes;
  final hours = totalMinutes ~/ 60;
  final mins = totalMinutes % 60;

  final remaining = hours > 0
      ? '${toBanglaDigits(hours)} ঘণ্টা ${toBanglaDigits(mins)} মিনিট বাকি'
      : '${toBanglaDigits(mins < 1 ? 1 : mins)} মিনিট বাকি';

  return CutoffStatus(
    isOpen: true,
    cutoffLabel: cutoffLabel,
    remainingLabel: remaining,
  );
}

int parsePriceFromText(String priceText, int fallback) {
  final ascii = normalizeDigits(priceText);
  final match = RegExp(r'\d+').firstMatch(ascii);
  if (match == null) return fallback;
  return int.tryParse(match.group(0)!) ?? fallback;
}
