import '../../domain/entities/bazar_expense.dart';
import '../../domain/entities/chef_account.dart';
import '../../domain/entities/meal_order.dart';
import '../../domain/entities/member_account.dart';
import '../../domain/entities/rannaghor_enums.dart';
import '../../domain/utils/default_weekly_menu.dart';

/// Firestore <-> Domain serialization models matching `firestore.rules` 100%.
abstract final class RannaghorModels {
  static CustomBillItem customBillFromMap(Map<String, dynamic> map) {
    return CustomBillItem(
      id: (map['id'] ?? '').toString(),
      name: (map['name'] ?? '').toString(),
      amount: _toInt(map['amount'], 0),
      month: (map['month'] ?? 'recurring').toString(),
    );
  }

  static Map<String, dynamic> customBillToMap(CustomBillItem item) => {
        'id': item.id,
        'name': item.name,
        'amount': item.amount,
        'month': item.month,
      };

  static MemberAccount publicMemberFromDoc(
    String docId,
    Map<String, dynamic> data,
  ) {
    final floor = (data['floor'] ?? 'প্রথম তলা').toString();
    final roomType = (data['roomType'] ?? 'সাধারণ রুম').toString();
    return MemberAccount(
      id: (data['uid'] ?? docId).toString(),
      seatNumber: (data['seatNumber'] ?? docId).toString(),
      name: (data['name'] ?? '').toString(),
      floor: floor,
      roomType: roomType,
      room: (data['room'] ?? '$floor · $roomType').toString(),
      phone: '—',
      nidNumber: '—',
      roomRent: defaultRoomRent,
      customBills: const [],
      active: data['active'] != false,
    );
  }

  static MemberAccount adminMemberFromDoc(
    String uid,
    Map<String, dynamic> data,
  ) {
    final floor = (data['floor'] ?? 'প্রথম তলা').toString();
    final roomType = (data['roomType'] ?? 'সাধারণ রুম').toString();
    final rawBills = data['customBills'];
    final bills = <CustomBillItem>[];
    if (rawBills is List) {
      for (final b in rawBills) {
        if (b is Map<String, dynamic>) {
          bills.add(customBillFromMap(b));
        } else if (b is Map) {
          bills.add(customBillFromMap(Map<String, dynamic>.from(b)));
        }
      }
    }
    return MemberAccount(
      id: uid,
      seatNumber: (data['seatNumber'] ?? '').toString(),
      name: (data['name'] ?? '').toString(),
      floor: floor,
      roomType: roomType,
      room: (data['room'] ?? '$floor · $roomType').toString(),
      phone: (data['phone'] ?? '—').toString(),
      nidNumber: (data['nidNumber'] ?? '—').toString(),
      roomRent: _toInt(data['roomRent'], defaultRoomRent),
      customBills: bills,
      active: data['active'] != false,
    );
  }

  static ChefAccount chefFromDoc(String uid, Map<String, dynamic> data) {
    return ChefAccount(
      id: uid,
      staffId: (data['staffId'] ?? '').toString(),
      name: (data['name'] ?? '').toString(),
      shift: ChefShift.fromString(data['shift']?.toString()),
      specialty: (data['specialty'] ?? 'সাধারণ রান্না').toString(),
      active: data['active'] != false,
    );
  }

  static BazarExpense bazarExpenseFromDoc(
    String id,
    Map<String, dynamic> data,
  ) {
    final dateISO = (data['dateISO'] ?? '').toString();
    final month = (data['month'] ??
            (dateISO.length >= 7 ? dateISO.substring(0, 7) : ''))
        .toString();
    return BazarExpense(
      id: id,
      dateISO: dateISO,
      month: month,
      itemType: (data['itemType'] ?? '').toString(),
      amount: _toInt(data['amount'], 0),
      addedByUid: (data['addedByUid'] ?? '').toString(),
      addedByName: (data['addedByName'] ?? '').toString(),
      addedByRole: UserRole.fromString(data['addedByRole']?.toString()),
    );
  }

  static MealOrderRecord mealOrderFromMap(Map<String, dynamic> data) {
    final rawUpdated = data['updatedAt'];
    final updatedMap = <MealType, String>{};
    if (rawUpdated is Map) {
      for (final meal in MealType.order) {
        final v = rawUpdated[meal.key];
        if (v is String && v.isNotEmpty) {
          updatedMap[meal] = v;
        }
      }
    }
    return MealOrderRecord(
      breakfast: _toInt(data['breakfast'], 0).clamp(0, 3),
      lunch: _toInt(data['lunch'], 0).clamp(0, 3),
      dinner: _toInt(data['dinner'], 0).clamp(0, 3),
      updatedAt: updatedMap,
    );
  }

  static MealMenuItem mealMenuItemFromMap(Map<String, dynamic> data) {
    final title = (data['title'] ?? 'মিল').toString();
    final rawItems = data['items'];
    final items = <String>[];
    if (rawItems is List) {
      for (final i in rawItems) {
        final s = i.toString().trim();
        if (s.isNotEmpty) items.add(s);
      }
    }
    return MealMenuItem(
      title: title,
      items: items.isEmpty ? [title] : items,
      price: _toInt(data['price'], 0),
      note: (data['note'] ?? '').toString(),
      kitchenStatus: KitchenStatus.fromString(data['kitchenStatus']?.toString()),
    );
  }

  static Map<String, dynamic> mealMenuItemToMap(MealMenuItem item) {
    final title = item.title.trim().isEmpty
        ? 'মিল'
        : _truncate(item.title.trim(), 250);
    final items = item.items
        .map((s) => _truncate(s.trim(), 120))
        .where((s) => s.isNotEmpty)
        .take(15)
        .toList();
    return {
      'title': title,
      'items': items.isEmpty ? [_truncate(title, 120)] : items,
      'note': _truncate(item.note, 200),
      'price': item.price.clamp(0, 10000),
      'kitchenStatus': item.kitchenStatus.key,
    };
  }

  static DailyMenu? dailyMenuFromMap(Map<String, dynamic> data) {
    final b = data['breakfast'];
    final l = data['lunch'];
    final d = data['dinner'];
    if (b is! Map || l is! Map || d is! Map) return null;
    return DailyMenu(
      breakfast: mealMenuItemFromMap(Map<String, dynamic>.from(b)),
      lunch: mealMenuItemFromMap(Map<String, dynamic>.from(l)),
      dinner: mealMenuItemFromMap(Map<String, dynamic>.from(d)),
    );
  }

  static WeeklyMenuMeal weeklyMealFromMap(Map<String, dynamic> data) {
    return WeeklyMenuMeal(
      label: (data['label'] ?? '').toString(),
      items: (data['items'] ?? '').toString(),
      priceText: (data['priceText'] ?? '').toString(),
    );
  }

  static Map<String, dynamic> weeklyMealToMap(WeeklyMenuMeal meal) => {
        'label': _truncate(meal.label.trim(), 40),
        'items': _truncate(meal.items.trim(), 300),
        'priceText': _truncate(meal.priceText.trim(), 60),
      };

  static WeeklyMenuDay weeklyDayFromMap(Map<String, dynamic> data) {
    final meals = data['meals'] is Map
        ? Map<String, dynamic>.from(data['meals'] as Map)
        : <String, dynamic>{};
    return WeeklyMenuDay(
      dayIndex: _toInt(data['dayIndex'], 0).clamp(0, 6),
      dayName: (data['dayName'] ?? '').toString(),
      colorHex: (data['color'] ?? '#C81E3A').toString(),
      softBgHex: (data['softBg'] ?? '#FFF5F6').toString(),
      borderColorHex: (data['borderColor'] ?? '#F2B8C2').toString(),
      breakfast: weeklyMealFromMap(
        meals['breakfast'] is Map
            ? Map<String, dynamic>.from(meals['breakfast'] as Map)
            : const {},
      ),
      lunch: weeklyMealFromMap(
        meals['lunch'] is Map
            ? Map<String, dynamic>.from(meals['lunch'] as Map)
            : const {},
      ),
      dinner: weeklyMealFromMap(
        meals['dinner'] is Map
            ? Map<String, dynamic>.from(meals['dinner'] as Map)
            : const {},
      ),
    );
  }

  static Map<String, dynamic> weeklyDayToMap(WeeklyMenuDay day) => {
        'dayIndex': day.dayIndex,
        'dayName': _truncate(day.dayName, 40),
        'color': _truncate(day.colorHex, 30),
        'softBg': _truncate(day.softBgHex, 30),
        'borderColor': _truncate(day.borderColorHex, 30),
        'meals': {
          'breakfast': weeklyMealToMap(day.breakfast),
          'lunch': weeklyMealToMap(day.lunch),
          'dinner': weeklyMealToMap(day.dinner),
        },
      };

  static CutoffSettings cutoffsFromMap(Map<String, dynamic> d) {
    return CutoffSettings(
      breakfastHour: _toInt(d['breakfastHour'], defaultCutoffs.breakfastHour),
      breakfastMinute:
          _toInt(d['breakfastMinute'], defaultCutoffs.breakfastMinute),
      lunchHour: _toInt(d['lunchHour'], defaultCutoffs.lunchHour),
      lunchMinute: _toInt(d['lunchMinute'], defaultCutoffs.lunchMinute),
      dinnerHour: _toInt(d['dinnerHour'], defaultCutoffs.dinnerHour),
      dinnerMinute: _toInt(d['dinnerMinute'], defaultCutoffs.dinnerMinute),
    );
  }

  static int _toInt(Object? value, int fallback) {
    if (value is int) return value;
    if (value is num) return value.round();
    return int.tryParse(value?.toString() ?? '') ?? fallback;
  }

  static String _truncate(String s, int maxLen) =>
      s.length <= maxLen ? s : s.substring(0, maxLen);
}
