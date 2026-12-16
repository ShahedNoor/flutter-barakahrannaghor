import 'package:barakahrannaghor/src/utils/logger.dart';
import 'package:barakahrannaghor/src/utils/task_runner.dart';
import 'package:barakahrannaghor/src/utils/typedefs.dart';

import '../../domain/entities/auth_session.dart';
import '../../domain/entities/bazar_expense.dart';
import '../../domain/entities/chef_account.dart';
import '../../domain/entities/meal_order.dart';
import '../../domain/entities/member_account.dart';
import '../../domain/entities/rannaghor_enums.dart';
import '../../domain/repositories/rannaghor_repository.dart';
import '../datasources/rannaghor_remote_datasource.dart';
import '../datasources/rannaghor_remote_datasource_impl.dart';

class RannaghorRepositoryImpl implements RannaghorRepository {
  RannaghorRepositoryImpl({RannaghorRemoteDataSource? remoteDataSource})
      : _remote = remoteDataSource ?? RannaghorRemoteDataSourceImpl();

  final RannaghorRemoteDataSource _remote;

  @override
  Stream<RannaghorSession?> watchSession() => _remote.watchSession();

  @override
  Stream<List<MemberAccount>> watchPublicMembers() =>
      _remote.watchPublicMembers();

  @override
  Stream<List<MemberAccount>> watchAdminMembers() =>
      _remote.watchAdminMembers();

  @override
  Stream<List<ChefAccount>> watchChefs() => _remote.watchChefs();

  @override
  Stream<OrdersByDate> watchOrders() => _remote.watchOrders();

  @override
  Stream<List<WeeklyMenuDay>> watchWeeklyMenu() => _remote.watchWeeklyMenu();

  @override
  Stream<CutoffSettings> watchCutoffs() => _remote.watchCutoffs();

  @override
  Stream<Map<String, DailyMenu>> watchDailyMenus() => _remote.watchDailyMenus();

  @override
  Stream<List<BazarExpense>> watchBazarExpenses() =>
      _remote.watchBazarExpenses();

  @override
  FutureEither<RannaghorSession> login({
    required String identifier,
    required String password,
  }) =>
      runTask(
        () => _remote.login(identifier: identifier, password: password),
        operation: 'rannaghor.login',
        category: LogCategory.auth,
        requiresNetwork: true,
      );

  @override
  FutureEither<RannaghorSession> signupMember({
    required String seatNumber,
    required String name,
    required String nidNumber,
    required String phone,
    required String password,
  }) =>
      runTask(
        () => _remote.signupMember(
          seatNumber: seatNumber,
          name: name,
          nidNumber: nidNumber,
          phone: phone,
          password: password,
        ),
        operation: 'rannaghor.signupMember',
        category: LogCategory.auth,
        requiresNetwork: true,
      );

  @override
  FutureEither<void> logout() => runTask(
        _remote.logout,
        operation: 'rannaghor.logout',
        category: LogCategory.auth,
      );

  @override
  FutureEither<void> saveMealOrder({
    required String dateISO,
    required String seatNumber,
    required MealOrderRecord current,
    required MealType meal,
    required int count,
    required String timeLabel,
  }) =>
      runTask(
        () => _remote.saveMealOrder(
          dateISO: dateISO,
          seatNumber: seatNumber,
          current: current,
          meal: meal,
          count: count,
          timeLabel: timeLabel,
        ),
        operation: 'rannaghor.saveMealOrder',
        category: LogCategory.app,
      );

  @override
  FutureEither<void> saveSeatDayOrderByISO({
    required String dateISO,
    required String seatNumber,
    required int breakfast,
    required int lunch,
    required int dinner,
    required String timeLabel,
  }) =>
      runTask(
        () => _remote.saveSeatDayOrderByISO(
          dateISO: dateISO,
          seatNumber: seatNumber,
          breakfast: breakfast,
          lunch: lunch,
          dinner: dinner,
          timeLabel: timeLabel,
        ),
        operation: 'rannaghor.saveSeatDayOrderByISO',
        category: LogCategory.app,
      );

  @override
  FutureEither<void> saveDailyMenu({
    required String dateISO,
    required DailyMenu menu,
  }) =>
      runTask(
        () => _remote.saveDailyMenu(dateISO: dateISO, menu: menu),
        operation: 'rannaghor.saveDailyMenu',
        category: LogCategory.app,
      );

  @override
  FutureEither<void> clearDailyMenuOverride(String dateISO) => runTask(
        () => _remote.clearDailyMenuOverride(dateISO),
        operation: 'rannaghor.clearDailyMenuOverride',
        category: LogCategory.app,
      );

  @override
  FutureEither<void> saveWeeklyMenu(List<WeeklyMenuDay> days) => runTask(
        () => _remote.saveWeeklyMenu(days),
        operation: 'rannaghor.saveWeeklyMenu',
        category: LogCategory.app,
      );

  @override
  FutureEither<void> saveCutoffs(CutoffSettings cutoffs) => runTask(
        () => _remote.saveCutoffs(cutoffs),
        operation: 'rannaghor.saveCutoffs',
        category: LogCategory.app,
      );

  @override
  FutureEither<void> addMember({
    required String seatNumber,
    required String name,
    required String floor,
    required String roomType,
    required String phone,
    required String nidNumber,
    required int roomRent,
    required String password,
  }) =>
      runTask(
        () => _remote.addMember(
          seatNumber: seatNumber,
          name: name,
          floor: floor,
          roomType: roomType,
          phone: phone,
          nidNumber: nidNumber,
          roomRent: roomRent,
          password: password,
        ),
        operation: 'rannaghor.addMember',
        category: LogCategory.app,
        requiresNetwork: true,
      );

  @override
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
  }) =>
      runTask(
        () => _remote.updateMember(
          current: current,
          seatNumber: seatNumber,
          name: name,
          floor: floor,
          roomType: roomType,
          phone: phone,
          nidNumber: nidNumber,
          roomRent: roomRent,
          newPassword: newPassword,
        ),
        operation: 'rannaghor.updateMember',
        category: LogCategory.app,
        requiresNetwork: true,
      );

  @override
  FutureEither<void> toggleMemberActive(MemberAccount member) => runTask(
        () => _remote.toggleMemberActive(member),
        operation: 'rannaghor.toggleMemberActive',
        category: LogCategory.app,
      );

  @override
  FutureEither<void> deleteMember(MemberAccount member) => runTask(
        () => _remote.deleteMember(member),
        operation: 'rannaghor.deleteMember',
        category: LogCategory.app,
      );

  @override
  FutureEither<void> updateMemberCustomBills({
    required String memberId,
    required List<CustomBillItem> bills,
  }) =>
      runTask(
        () => _remote.updateMemberCustomBills(memberId: memberId, bills: bills),
        operation: 'rannaghor.updateMemberCustomBills',
        category: LogCategory.app,
      );

  @override
  FutureEither<void> updateMemberRoomRent({
    required String memberId,
    required int roomRent,
  }) =>
      runTask(
        () => _remote.updateMemberRoomRent(
          memberId: memberId,
          roomRent: roomRent,
        ),
        operation: 'rannaghor.updateMemberRoomRent',
        category: LogCategory.app,
      );

  @override
  FutureEither<void> addChef({
    required String staffId,
    required String name,
    required ChefShift shift,
    required String specialty,
    required String password,
  }) =>
      runTask(
        () => _remote.addChef(
          staffId: staffId,
          name: name,
          shift: shift,
          specialty: specialty,
          password: password,
        ),
        operation: 'rannaghor.addChef',
        category: LogCategory.app,
        requiresNetwork: true,
      );

  @override
  FutureEither<void> updateChef({
    required ChefAccount current,
    required String staffId,
    required String name,
    required ChefShift shift,
    required String specialty,
    required bool active,
    required List<ChefAccount> existingChefs,
    String? newPassword,
  }) =>
      runTask(
        () => _remote.updateChef(
          current: current,
          staffId: staffId,
          name: name,
          shift: shift,
          specialty: specialty,
          active: active,
          existingChefs: existingChefs,
          newPassword: newPassword,
        ),
        operation: 'rannaghor.updateChef',
        category: LogCategory.app,
        requiresNetwork: true,
      );

  @override
  FutureEither<void> deleteChef(ChefAccount chef) => runTask(
        () => _remote.deleteChef(chef),
        operation: 'rannaghor.deleteChef',
        category: LogCategory.app,
      );

  @override
  FutureEither<void> toggleChefActive(ChefAccount chef) => runTask(
        () => _remote.toggleChefActive(chef),
        operation: 'rannaghor.toggleChefActive',
        category: LogCategory.app,
      );

  @override
  FutureEither<void> resetUserPassword({
    required String targetUid,
    required String newPassword,
  }) =>
      runTask(
        () => _remote.resetUserPassword(
          targetUid: targetUid,
          newPassword: newPassword,
        ),
        operation: 'rannaghor.resetUserPassword',
        category: LogCategory.auth,
        requiresNetwork: true,
      );

  @override
  FutureEither<RannaghorSession> updateAdminProfile({
    required String name,
    required String staffId,
    required List<ChefAccount> existingChefs,
  }) =>
      runTask(
        () => _remote.updateAdminProfile(
          name: name,
          staffId: staffId,
          existingChefs: existingChefs,
        ),
        operation: 'rannaghor.updateAdminProfile',
        category: LogCategory.auth,
        requiresNetwork: true,
      );

  @override
  FutureEither<void> changeMyPassword({
    required String currentPassword,
    required String newPassword,
  }) =>
      runTask(
        () => _remote.changeMyPassword(
          currentPassword: currentPassword,
          newPassword: newPassword,
        ),
        operation: 'rannaghor.changeMyPassword',
        category: LogCategory.auth,
        requiresNetwork: true,
      );

  @override
  FutureEither<void> addBazarExpense({
    required String dateISO,
    required String itemType,
    required int amount,
    required String addedByName,
    required UserRole addedByRole,
  }) =>
      runTask(
        () => _remote.addBazarExpense(
          dateISO: dateISO,
          itemType: itemType,
          amount: amount,
          addedByName: addedByName,
          addedByRole: addedByRole,
        ),
        operation: 'rannaghor.addBazarExpense',
        category: LogCategory.app,
      );

  @override
  FutureEither<void> updateBazarExpense({
    required String id,
    required String dateISO,
    required String itemType,
    required int amount,
  }) =>
      runTask(
        () => _remote.updateBazarExpense(
          id: id,
          dateISO: dateISO,
          itemType: itemType,
          amount: amount,
        ),
        operation: 'rannaghor.updateBazarExpense',
        category: LogCategory.app,
      );

  @override
  FutureEither<void> deleteBazarExpense(String id) => runTask(
        () => _remote.deleteBazarExpense(id),
        operation: 'rannaghor.deleteBazarExpense',
        category: LogCategory.app,
      );

  @override
  Future<void> syncFcmToken() => _remote.syncFcmToken();
}
