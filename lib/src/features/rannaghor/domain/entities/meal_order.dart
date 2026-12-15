import 'package:equatable/equatable.dart';
import 'rannaghor_enums.dart';

class MealOrderRecord extends Equatable {
  const MealOrderRecord({
    this.breakfast = 0,
    this.lunch = 0,
    this.dinner = 0,
    this.updatedAt = const {},
  });

  final int breakfast;
  final int lunch;
  final int dinner;
  final Map<MealType, String> updatedAt;

  int countFor(MealType meal) => switch (meal) {
        MealType.breakfast => breakfast,
        MealType.lunch => lunch,
        MealType.dinner => dinner,
      };

  String? updatedAtFor(MealType meal) => updatedAt[meal];

  int get totalCount => breakfast + lunch + dinner;

  MealOrderRecord copyWith({
    int? breakfast,
    int? lunch,
    int? dinner,
    Map<MealType, String>? updatedAt,
  }) {
    return MealOrderRecord(
      breakfast: breakfast ?? this.breakfast,
      lunch: lunch ?? this.lunch,
      dinner: dinner ?? this.dinner,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [breakfast, lunch, dinner, updatedAt];
}

class MealMenuItem extends Equatable {
  const MealMenuItem({
    required this.title,
    required this.items,
    required this.price,
    this.note = '',
    this.kitchenStatus = KitchenStatus.pending,
  });

  final String title;
  final List<String> items;
  final int price;
  final String note;
  final KitchenStatus kitchenStatus;

  MealMenuItem copyWith({
    String? title,
    List<String>? items,
    int? price,
    String? note,
    KitchenStatus? kitchenStatus,
  }) {
    return MealMenuItem(
      title: title ?? this.title,
      items: items ?? this.items,
      price: price ?? this.price,
      note: note ?? this.note,
      kitchenStatus: kitchenStatus ?? this.kitchenStatus,
    );
  }

  @override
  List<Object?> get props => [title, items, price, note, kitchenStatus];
}

class DailyMenu extends Equatable {
  const DailyMenu({
    required this.breakfast,
    required this.lunch,
    required this.dinner,
  });

  final MealMenuItem breakfast;
  final MealMenuItem lunch;
  final MealMenuItem dinner;

  MealMenuItem forMeal(MealType meal) => switch (meal) {
        MealType.breakfast => breakfast,
        MealType.lunch => lunch,
        MealType.dinner => dinner,
      };

  DailyMenu withMeal(MealType meal, MealMenuItem next) => switch (meal) {
        MealType.breakfast =>
          DailyMenu(breakfast: next, lunch: lunch, dinner: dinner),
        MealType.lunch =>
          DailyMenu(breakfast: breakfast, lunch: next, dinner: dinner),
        MealType.dinner =>
          DailyMenu(breakfast: breakfast, lunch: lunch, dinner: next),
      };

  @override
  List<Object?> get props => [breakfast, lunch, dinner];
}

class WeeklyMenuMeal extends Equatable {
  const WeeklyMenuMeal({
    required this.label,
    required this.items,
    required this.priceText,
  });

  final String label;
  final String items;
  final String priceText;

  WeeklyMenuMeal copyWith({
    String? label,
    String? items,
    String? priceText,
  }) {
    return WeeklyMenuMeal(
      label: label ?? this.label,
      items: items ?? this.items,
      priceText: priceText ?? this.priceText,
    );
  }

  @override
  List<Object?> get props => [label, items, priceText];
}

class WeeklyMenuDay extends Equatable {
  const WeeklyMenuDay({
    required this.dayIndex,
    required this.dayName,
    required this.colorHex,
    required this.softBgHex,
    required this.borderColorHex,
    required this.breakfast,
    required this.lunch,
    required this.dinner,
  });

  /// Matches JS Date.getDay(): 0 = Sunday ... 5 = Friday, 6 = Saturday
  final int dayIndex;
  final String dayName;
  final String colorHex;
  final String softBgHex;
  final String borderColorHex;
  final WeeklyMenuMeal breakfast;
  final WeeklyMenuMeal lunch;
  final WeeklyMenuMeal dinner;

  WeeklyMenuMeal forMeal(MealType meal) => switch (meal) {
        MealType.breakfast => breakfast,
        MealType.lunch => lunch,
        MealType.dinner => dinner,
      };

  WeeklyMenuDay copyWith({
    WeeklyMenuMeal? breakfast,
    WeeklyMenuMeal? lunch,
    WeeklyMenuMeal? dinner,
  }) {
    return WeeklyMenuDay(
      dayIndex: dayIndex,
      dayName: dayName,
      colorHex: colorHex,
      softBgHex: softBgHex,
      borderColorHex: borderColorHex,
      breakfast: breakfast ?? this.breakfast,
      lunch: lunch ?? this.lunch,
      dinner: dinner ?? this.dinner,
    );
  }

  @override
  List<Object?> get props => [
        dayIndex,
        dayName,
        colorHex,
        softBgHex,
        borderColorHex,
        breakfast,
        lunch,
        dinner,
      ];
}

class CutoffSettings extends Equatable {
  const CutoffSettings({
    this.breakfastHour = 5,
    this.breakfastMinute = 0,
    this.lunchHour = 10,
    this.lunchMinute = 0,
    this.dinnerHour = 17,
    this.dinnerMinute = 0,
  });

  final int breakfastHour;
  final int breakfastMinute;
  final int lunchHour;
  final int lunchMinute;
  final int dinnerHour;
  final int dinnerMinute;

  (int hour, int minute) forMeal(MealType meal) => switch (meal) {
        MealType.breakfast => (breakfastHour, breakfastMinute),
        MealType.lunch => (lunchHour, lunchMinute),
        MealType.dinner => (dinnerHour, dinnerMinute),
      };

  CutoffSettings copyWith({
    int? breakfastHour,
    int? breakfastMinute,
    int? lunchHour,
    int? lunchMinute,
    int? dinnerHour,
    int? dinnerMinute,
  }) {
    return CutoffSettings(
      breakfastHour: breakfastHour ?? this.breakfastHour,
      breakfastMinute: breakfastMinute ?? this.breakfastMinute,
      lunchHour: lunchHour ?? this.lunchHour,
      lunchMinute: lunchMinute ?? this.lunchMinute,
      dinnerHour: dinnerHour ?? this.dinnerHour,
      dinnerMinute: dinnerMinute ?? this.dinnerMinute,
    );
  }

  @override
  List<Object?> get props => [
        breakfastHour,
        breakfastMinute,
        lunchHour,
        lunchMinute,
        dinnerHour,
        dinnerMinute,
      ];
}
