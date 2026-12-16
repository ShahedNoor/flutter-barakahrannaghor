import '../../domain/entities/auth_session.dart';
import '../../domain/entities/bazar_expense.dart';
import '../../domain/entities/chef_account.dart';
import '../../domain/entities/meal_order.dart';
import '../../domain/entities/member_account.dart';
import '../../domain/entities/rannaghor_enums.dart';
import '../../domain/repositories/rannaghor_repository.dart';

abstract class RannaghorRemoteDataSource {
  Stream<RannaghorSession?> watchSession();
  Stream<List<MemberAccount>> watchPublicMembers();
  Stream<List<MemberAccount>> watchAdminMembers();
  Stream<List<ChefAccount>> watchChefs();
  Stream<OrdersByDate> watchOrders();
  Stream<List<WeeklyMenuDay>> watchWeeklyMenu();
  Stream<CutoffSettings> watchCutoffs();
  Stream<Map<String, DailyMenu>> watchDailyMenus();
  Stream<List<BazarExpense>> watchBazarExpenses();

  Future<RannaghorSession> login({
    required String identifier,
    required String password,
  });

  Future<RannaghorSession> signupMember({
    required String seatNumber,
    required String name,
    required String nidNumber,
    required String phone,
    required String password,
  });

  Future<void> logout();

  Future<void> saveMealOrder({
    required String dateISO,
    required String seatNumber,
    required MealOrderRecord current,
    required MealType meal,
    required int count,
    required String timeLabel,
  });

  Future<void> saveSeatDayOrderByISO({
    required String dateISO,
    required String seatNumber,
    required int breakfast,
    required int lunch,
    required int dinner,
    required String timeLabel,
  });

  Future<void> saveDailyMenu({
    required String dateISO,
    required DailyMenu menu,
  });

  Future<void> clearDailyMenuOverride(String dateISO);

  Future<void> saveWeeklyMenu(List<WeeklyMenuDay> days);

  Future<void> saveCutoffs(CutoffSettings cutoffs);

  Future<void> addMember({
    required String seatNumber,
    required String name,
    required String floor,
    required String roomType,
    required String phone,
    required String nidNumber,
    required int roomRent,
    required String password,
  });

  Future<void> updateMember({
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

  Future<void> toggleMemberActive(MemberAccount member);

  Future<void> deleteMember(MemberAccount member);

  Future<void> updateMemberCustomBills({
    required String memberId,
    required List<CustomBillItem> bills,
  });

  Future<void> updateMemberRoomRent({
    required String memberId,
    required int roomRent,
  });

  Future<void> addChef({
    required String staffId,
    required String name,
    required ChefShift shift,
    required String specialty,
    required String password,
  });

  Future<void> updateChef({
    required ChefAccount current,
    required String staffId,
    required String name,
    required ChefShift shift,
    required String specialty,
    required bool active,
    required List<ChefAccount> existingChefs,
    String? newPassword,
  });

  Future<void> deleteChef(ChefAccount chef);

  Future<void> toggleChefActive(ChefAccount chef);

  Future<void> resetUserPassword({
    required String targetUid,
    required String newPassword,
  });

  Future<RannaghorSession> updateAdminProfile({
    required String name,
    required String staffId,
    required List<ChefAccount> existingChefs,
  });

  Future<void> changeMyPassword({
    required String currentPassword,
    required String newPassword,
  });

  Future<void> addBazarExpense({
    required String dateISO,
    required String itemType,
    required int amount,
    required String addedByName,
    required UserRole addedByRole,
  });

  Future<void> updateBazarExpense({
    required String id,
    required String dateISO,
    required String itemType,
    required int amount,
  });

  Future<void> deleteBazarExpense(String id);

  Future<void> syncFcmToken();
}
