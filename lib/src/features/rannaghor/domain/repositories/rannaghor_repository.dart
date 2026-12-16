import 'package:barakahrannaghor/src/utils/typedefs.dart';
import '../entities/auth_session.dart';
import '../entities/bazar_expense.dart';
import '../entities/chef_account.dart';
import '../entities/meal_order.dart';
import '../entities/member_account.dart';
import '../entities/rannaghor_enums.dart';

typedef OrdersByDate = Map<String, Map<String, MealOrderRecord>>;

abstract class RannaghorRepository {
  Stream<RannaghorSession?> watchSession();
  Stream<List<MemberAccount>> watchPublicMembers();
  Stream<List<MemberAccount>> watchAdminMembers();
  Stream<List<ChefAccount>> watchChefs();
  Stream<OrdersByDate> watchOrders();
  Stream<List<WeeklyMenuDay>> watchWeeklyMenu();
  Stream<CutoffSettings> watchCutoffs();
  Stream<Map<String, DailyMenu>> watchDailyMenus();
  Stream<List<BazarExpense>> watchBazarExpenses();

  FutureEither<RannaghorSession> login({
    required String identifier,
    required String password,
  });

  FutureEither<RannaghorSession> signupMember({
    required String seatNumber,
    required String name,
    required String nidNumber,
    required String phone,
    required String password,
  });

  FutureEither<void> logout();

  FutureEither<void> saveMealOrder({
    required String dateISO,
    required String seatNumber,
    required MealOrderRecord current,
    required MealType meal,
    required int count,
    required String timeLabel,
  });

  FutureEither<void> saveSeatDayOrderByISO({
    required String dateISO,
    required String seatNumber,
    required int breakfast,
    required int lunch,
    required int dinner,
    required String timeLabel,
  });

  FutureEither<void> saveDailyMenu({
    required String dateISO,
    required DailyMenu menu,
  });

  FutureEither<void> clearDailyMenuOverride(String dateISO);

  FutureEither<void> saveWeeklyMenu(List<WeeklyMenuDay> days);

  FutureEither<void> saveCutoffs(CutoffSettings cutoffs);

  FutureEither<void> addMember({
    required String seatNumber,
    required String name,
    required String floor,
    required String roomType,
    required String phone,
    required String nidNumber,
    required int roomRent,
    required String password,
  });

  FutureEither<void> updateMember({
    required MemberAccount current,
    required String seatNumber,
    required String name,
    required String floor,
    required String roomType,
    required String phone,
    required String nidNumber,
    required int roomRent,
    String? newPassword,
  });

  FutureEither<void> toggleMemberActive(MemberAccount member);

  FutureEither<void> deleteMember(MemberAccount member);

  FutureEither<void> updateMemberCustomBills({
    required String memberId,
    required List<CustomBillItem> bills,
  });

  FutureEither<void> updateMemberRoomRent({
    required String memberId,
    required int roomRent,
  });

  FutureEither<void> addChef({
    required String staffId,
    required String name,
    required ChefShift shift,
    required String specialty,
    required String password,
  });

  FutureEither<void> updateChef({
    required ChefAccount current,
    required String staffId,
    required String name,
    required ChefShift shift,
    required String specialty,
    required bool active,
    required List<ChefAccount> existingChefs,
    String? newPassword,
  });

  FutureEither<void> deleteChef(ChefAccount chef);

  FutureEither<void> toggleChefActive(ChefAccount chef);

  FutureEither<void> resetUserPassword({
    required String targetUid,
    required String newPassword,
  });

  FutureEither<RannaghorSession> updateAdminProfile({
    required String name,
    required String staffId,
    required List<ChefAccount> existingChefs,
  });

  FutureEither<void> changeMyPassword({
    required String currentPassword,
    required String newPassword,
  });

  FutureEither<void> addBazarExpense({
    required String dateISO,
    required String itemType,
    required int amount,
    required String addedByName,
    required UserRole addedByRole,
  });

  FutureEither<void> updateBazarExpense({
    required String id,
    required String dateISO,
    required String itemType,
    required int amount,
  });

  FutureEither<void> deleteBazarExpense(String id);

  Future<void> syncFcmToken();
}
