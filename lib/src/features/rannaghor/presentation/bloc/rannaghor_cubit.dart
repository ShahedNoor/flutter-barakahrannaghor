import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:barakahrannaghor/src/utils/stream_subscriptions_mixin.dart';

import '../../domain/entities/auth_session.dart';
import '../../domain/entities/bazar_expense.dart';
import '../../domain/entities/chef_account.dart';
import '../../domain/entities/meal_order.dart';
import '../../domain/entities/member_account.dart';
import '../../domain/entities/rannaghor_enums.dart';
import '../../domain/repositories/rannaghor_repository.dart';
import '../../domain/utils/bangla_format.dart';
import '../../domain/utils/default_weekly_menu.dart';

class RannaghorState extends Equatable {
  const RannaghorState({
    required this.now,
    this.authReady = false,
    this.session,
    this.publicMembers = const [],
    this.adminMembers,
    this.chefs = const [],
    this.orders = const {},
    this.weeklyMenu = defaultWeeklyMenuDays,
    this.dailyMenus = const {},
    this.cutoffs = defaultCutoffs,
    this.bazarExpenses = const [],
  });

  final DateTime now;
  final bool authReady;
  final RannaghorSession? session;
  final List<MemberAccount> publicMembers;
  final List<MemberAccount>? adminMembers;
  final List<ChefAccount> chefs;
  final OrdersByDate orders;
  final List<WeeklyMenuDay> weeklyMenu;
  final Map<String, DailyMenu> dailyMenus;
  final CutoffSettings cutoffs;
  final List<BazarExpense> bazarExpenses;

  List<MemberAccount> get members => adminMembers ?? publicMembers;

  String dateISOFor(DateKey key) => toLocalDateISO(getDateForKey(key, now));

  bool hasDailyMenuOverride(String dateISO) => dailyMenus.containsKey(dateISO);

  DailyMenu menuForDateISO(String dateISO) {
    final override = dailyMenus[dateISO];
    if (override != null) return override;
    return buildDailyMenuFromWeekly(parseLocalISO(dateISO, now), weeklyMenu);
  }

  DailyMenu menuForDate(DateKey key) => menuForDateISO(dateISOFor(key));

  MealOrderRecord seatOrderForISO(String dateISO, String seatNumber) {
    return orders[dateISO]?[seatNumber] ?? const MealOrderRecord();
  }

  MealOrderRecord seatOrderFor(DateKey key, String seatNumber) =>
      seatOrderForISO(dateISOFor(key), seatNumber);

  RannaghorState copyWith({
    DateTime? now,
    bool? authReady,
    RannaghorSession? session,
    bool clearSession = false,
    List<MemberAccount>? publicMembers,
    List<MemberAccount>? adminMembers,
    bool clearAdminMembers = false,
    List<ChefAccount>? chefs,
    OrdersByDate? orders,
    List<WeeklyMenuDay>? weeklyMenu,
    Map<String, DailyMenu>? dailyMenus,
    CutoffSettings? cutoffs,
    List<BazarExpense>? bazarExpenses,
  }) {
    return RannaghorState(
      now: now ?? this.now,
      authReady: authReady ?? this.authReady,
      session: clearSession ? null : (session ?? this.session),
      publicMembers: publicMembers ?? this.publicMembers,
      adminMembers:
          clearAdminMembers ? null : (adminMembers ?? this.adminMembers),
      chefs: chefs ?? this.chefs,
      orders: orders ?? this.orders,
      weeklyMenu: weeklyMenu ?? this.weeklyMenu,
      dailyMenus: dailyMenus ?? this.dailyMenus,
      cutoffs: cutoffs ?? this.cutoffs,
      bazarExpenses: bazarExpenses ?? this.bazarExpenses,
    );
  }

  @override
  List<Object?> get props => [
        now,
        authReady,
        session,
        publicMembers,
        adminMembers,
        chefs,
        orders,
        weeklyMenu,
        dailyMenus,
        cutoffs,
        bazarExpenses,
      ];
}

class RannaghorCubit extends Cubit<RannaghorState>
    with StreamSubscriptionsMixin {
  RannaghorCubit({required RannaghorRepository repository})
      : _repository = repository,
        super(RannaghorState(now: DateTime.now())) {
    _startStreams();
  }

  final RannaghorRepository _repository;
  Timer? _clockTimer;
  StreamSubscription<List<MemberAccount>>? _adminMembersSub;
  StreamSubscription<List<ChefAccount>>? _chefsSub;
  StreamSubscription<List<BazarExpense>>? _bazarSub;

  void _startStreams() {
    _clockTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (!isClosed) emit(state.copyWith(now: DateTime.now()));
    });

    addSubscription(
      _repository.watchSession().listen(
        (session) {
          _syncAdminSubscriptions(session);
          emit(
            state.copyWith(
              authReady: true,
              session: session,
              clearSession: session == null,
              clearAdminMembers: session?.role != UserRole.admin,
              chefs: session?.role == UserRole.admin ? state.chefs : const [],
              bazarExpenses: (session?.role == UserRole.admin ||
                      session?.role == UserRole.chef)
                  ? state.bazarExpenses
                  : const [],
            ),
          );
          if (session != null) {
            unawaited(_repository.syncFcmToken());
          }
        },
        onError: (_) {
          emit(state.copyWith(authReady: true, clearSession: true));
        },
      ),
    );

    addSubscription(
      _repository.watchPublicMembers().listen(
            (list) => emit(state.copyWith(publicMembers: list)),
            onError: (_) {},
          ),
    );

    addSubscription(
      _repository.watchOrders().listen(
            (map) => emit(state.copyWith(orders: map)),
            onError: (_) {},
          ),
    );

    addSubscription(
      _repository.watchWeeklyMenu().listen(
            (days) => emit(state.copyWith(weeklyMenu: days)),
            onError: (_) {},
          ),
    );

    addSubscription(
      _repository.watchCutoffs().listen(
            (c) => emit(state.copyWith(cutoffs: c)),
            onError: (_) {},
          ),
    );

    addSubscription(
      _repository.watchDailyMenus().listen(
            (menus) => emit(state.copyWith(dailyMenus: menus)),
            onError: (_) {},
          ),
    );
  }

  void _syncAdminSubscriptions(RannaghorSession? session) {
    if (session?.role == UserRole.admin) {
      _adminMembersSub ??= _repository.watchAdminMembers().listen(
            (list) => emit(state.copyWith(adminMembers: list)),
            onError: (_) {},
          );
      _chefsSub ??= _repository.watchChefs().listen(
            (list) => emit(state.copyWith(chefs: list)),
            onError: (_) {},
          );
    } else {
      unawaited(_adminMembersSub?.cancel());
      unawaited(_chefsSub?.cancel());
      _adminMembersSub = null;
      _chefsSub = null;
    }

    if (session?.role == UserRole.admin || session?.role == UserRole.chef) {
      _bazarSub ??= _repository.watchBazarExpenses().listen(
            (list) => emit(state.copyWith(bazarExpenses: list)),
            onError: (_) {},
          );
    } else {
      unawaited(_bazarSub?.cancel());
      _bazarSub = null;
    }
  }

  /// Pull-to-refresh handler: refreshes clock & fetches latest Firestore data.
  Future<void> refresh() async {
    final startedAt = DateTime.now();
    emit(state.copyWith(now: startedAt));

    try {
      final results = await Future.wait<Object?>([
        _repository.watchPublicMembers().first.catchError((_) => state.publicMembers),
        _repository.watchOrders().first.catchError((_) => state.orders),
        _repository.watchWeeklyMenu().first.catchError((_) => state.weeklyMenu),
        _repository.watchCutoffs().first.catchError((_) => state.cutoffs),
        _repository.watchDailyMenus().first.catchError((_) => state.dailyMenus),
      ]).timeout(const Duration(seconds: 5));

      if (!isClosed) {
        emit(
          state.copyWith(
            now: DateTime.now(),
            publicMembers: results[0] as List<MemberAccount>,
            orders: results[1] as OrdersByDate,
            weeklyMenu: results[2] as List<WeeklyMenuDay>,
            cutoffs: results[3] as CutoffSettings,
            dailyMenus: results[4] as Map<String, DailyMenu>,
          ),
        );
      }
    } catch (_) {
      if (!isClosed) {
        emit(state.copyWith(now: DateTime.now()));
      }
    }

    final elapsed = DateTime.now().difference(startedAt);
    if (elapsed < const Duration(milliseconds: 450)) {
      await Future<void>.delayed(const Duration(milliseconds: 450) - elapsed);
    }
  }

  // ── Auth Actions ─────────────────────────────────────────────────────────

  Future<(RannaghorSession?, String?)> login({
    required String identifier,
    required String password,
  }) async {
    final res = await _repository.login(
      identifier: identifier,
      password: password,
    );
    return res.fold(
      (failure) => (null, failure.message),
      (session) {
        _syncAdminSubscriptions(session);
        emit(state.copyWith(authReady: true, session: session));
        unawaited(_repository.syncFcmToken());
        return (session, null);
      },
    );
  }

  Future<(RannaghorSession?, String?)> signupMember({
    required String seatNumber,
    required String name,
    required String nidNumber,
    required String phone,
    required String password,
  }) async {
    final res = await _repository.signupMember(
      seatNumber: seatNumber,
      name: name,
      nidNumber: nidNumber,
      phone: phone,
      password: password,
    );
    return res.fold(
      (failure) => (null, failure.message),
      (session) {
        emit(state.copyWith(authReady: true, session: session));
        unawaited(_repository.syncFcmToken());
        return (session, null);
      },
    );
  }

  Future<void> logout() async {
    await _repository.logout();
    _syncAdminSubscriptions(null);
    emit(
      state.copyWith(
        clearSession: true,
        clearAdminMembers: true,
        chefs: const [],
        bazarExpenses: const [],
      ),
    );
  }

  // ── Meal Ordering ────────────────────────────────────────────────────────

  Future<String?> saveMealOrder({
    required DateKey dateKey,
    required String seatNumber,
    required MealType meal,
    required int count,
  }) async {
    final dateISO = state.dateISOFor(dateKey);
    final current = state.seatOrderForISO(dateISO, seatNumber);
    final res = await _repository.saveMealOrder(
      dateISO: dateISO,
      seatNumber: seatNumber,
      current: current,
      meal: meal,
      count: count,
      timeLabel: formatBanglaClock(DateTime.now()),
    );
    return res.fold((f) => f.message, (_) => null);
  }

  Future<String?> saveSeatDayOrderByISO({
    required String dateISO,
    required String seatNumber,
    required int breakfast,
    required int lunch,
    required int dinner,
  }) async {
    final res = await _repository.saveSeatDayOrderByISO(
      dateISO: dateISO,
      seatNumber: seatNumber,
      breakfast: breakfast,
      lunch: lunch,
      dinner: dinner,
      timeLabel: formatBanglaClock(DateTime.now()),
    );
    return res.fold((f) => f.message, (_) => null);
  }

  // ── Menus & Cutoffs ──────────────────────────────────────────────────────

  Future<String?> updateKitchenStatus({
    required DateKey dateKey,
    required MealType meal,
    required KitchenStatus status,
  }) async {
    final dateISO = state.dateISOFor(dateKey);
    final current = state.menuForDateISO(dateISO);
    final next = current.withMeal(
      meal,
      current.forMeal(meal).copyWith(kitchenStatus: status),
    );
    final res = await _repository.saveDailyMenu(dateISO: dateISO, menu: next);
    return res.fold((f) => f.message, (_) => null);
  }

  Future<String?> updateMealMenuByISO({
    required String dateISO,
    required MealType meal,
    required String title,
    required int price,
  }) async {
    final current = state.menuForDateISO(dateISO);
    final parts = title
        .split('+')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    final updatedItem = current.forMeal(meal).copyWith(
          title: title.trim().isEmpty ? 'মিল' : title.trim(),
          items: parts.isEmpty ? [title.trim()] : parts,
          price: price < 0 ? 0 : price,
          note: '${toBanglaDigits(price < 0 ? 0 : price)} টাকা',
        );
    final next = current.withMeal(meal, updatedItem);
    final res = await _repository.saveDailyMenu(dateISO: dateISO, menu: next);
    return res.fold((f) => f.message, (_) => null);
  }

  Future<String?> clearDailyMenuOverride(String dateISO) async {
    final res = await _repository.clearDailyMenuOverride(dateISO);
    return res.fold((f) => f.message, (_) => null);
  }

  Future<String?> updateWeeklyMenuDay({
    required int dayIndex,
    required WeeklyMenuMeal breakfast,
    required WeeklyMenuMeal lunch,
    required WeeklyMenuMeal dinner,
  }) async {
    final nextDays = state.weeklyMenu
        .map(
          (d) => d.dayIndex == dayIndex
              ? d.copyWith(breakfast: breakfast, lunch: lunch, dinner: dinner)
              : d,
        )
        .toList();
    final res = await _repository.saveWeeklyMenu(nextDays);
    return res.fold((f) => f.message, (_) => null);
  }

  Future<String?> saveCutoffs(CutoffSettings cutoffs) async {
    final res = await _repository.saveCutoffs(cutoffs);
    return res.fold((f) => f.message, (_) => null);
  }

  // ── Admin Member, Chef & Billing ─────────────────────────────────────────

  Future<String?> addMember({
    required String seatNumber,
    required String name,
    required String floor,
    required String roomType,
    required String phone,
    required String nidNumber,
    required int roomRent,
    required String password,
  }) async {
    final res = await _repository.addMember(
      seatNumber: seatNumber,
      name: name,
      floor: floor,
      roomType: roomType,
      phone: phone,
      nidNumber: nidNumber,
      roomRent: roomRent,
      password: password,
    );
    return res.fold((f) => f.message, (_) => null);
  }

  Future<String?> updateMember({
    required MemberAccount current,
    required String seatNumber,
    required String name,
    required String floor,
    required String roomType,
    required String phone,
    required String nidNumber,
    required int roomRent,
    String? newPassword,
  }) async {
    final res = await _repository.updateMember(
      current: current,
      seatNumber: seatNumber,
      name: name,
      floor: floor,
      roomType: roomType,
      phone: phone,
      nidNumber: nidNumber,
      roomRent: roomRent,
      newPassword: newPassword,
    );
    return res.fold((f) => f.message, (_) => null);
  }

  Future<String?> toggleMemberActive(MemberAccount member) async {
    final res = await _repository.toggleMemberActive(member);
    return res.fold((f) => f.message, (_) => null);
  }

  Future<String?> deleteMember(MemberAccount member) async {
    final res = await _repository.deleteMember(member);
    return res.fold((f) => f.message, (_) => null);
  }

  Future<String?> addCustomBill({
    required MemberAccount member,
    required String name,
    required int amount,
    required String month,
  }) async {
    final next = [
      ...member.customBills,
      CustomBillItem(
        id: 'cb-${DateTime.now().millisecondsSinceEpoch}',
        name: name.trim(),
        amount: amount,
        month: month,
      ),
    ];
    final res = await _repository.updateMemberCustomBills(
      memberId: member.id,
      bills: next,
    );
    return res.fold((f) => f.message, (_) => null);
  }

  Future<String?> removeCustomBill({
    required MemberAccount member,
    required String billId,
  }) async {
    final next = member.customBills.where((b) => b.id != billId).toList();
    final res = await _repository.updateMemberCustomBills(
      memberId: member.id,
      bills: next,
    );
    return res.fold((f) => f.message, (_) => null);
  }

  Future<String?> updateMemberRoomRent({
    required String memberId,
    required int roomRent,
  }) async {
    final res = await _repository.updateMemberRoomRent(
      memberId: memberId,
      roomRent: roomRent,
    );
    return res.fold((f) => f.message, (_) => null);
  }

  Future<String?> addChef({
    required String staffId,
    required String name,
    required ChefShift shift,
    required String specialty,
    required String password,
  }) async {
    final res = await _repository.addChef(
      staffId: staffId,
      name: name,
      shift: shift,
      specialty: specialty,
      password: password,
    );
    return res.fold((f) => f.message, (_) => null);
  }

  Future<String?> updateChef({
    required ChefAccount current,
    required String staffId,
    required String name,
    required ChefShift shift,
    required String specialty,
    required bool active,
    String? newPassword,
  }) async {
    final res = await _repository.updateChef(
      current: current,
      staffId: staffId,
      name: name,
      shift: shift,
      specialty: specialty,
      active: active,
      existingChefs: state.chefs,
      newPassword: newPassword,
    );
    return res.fold((f) => f.message, (_) => null);
  }

  Future<String?> deleteChef(ChefAccount chef) async {
    final res = await _repository.deleteChef(chef);
    return res.fold((f) => f.message, (_) => null);
  }

  Future<String?> toggleChefActive(ChefAccount chef) async {
    final res = await _repository.toggleChefActive(chef);
    return res.fold((f) => f.message, (_) => null);
  }

  Future<String?> resetUserPassword({
    required String targetUid,
    required String newPassword,
  }) async {
    final res = await _repository.resetUserPassword(
      targetUid: targetUid,
      newPassword: newPassword,
    );
    return res.fold((f) => f.message, (_) => null);
  }

  Future<String?> updateAdminProfile({
    required String name,
    required String staffId,
  }) async {
    final res = await _repository.updateAdminProfile(
      name: name,
      staffId: staffId,
      existingChefs: state.chefs,
    );
    return res.fold(
      (f) => f.message,
      (updatedSession) {
        emit(state.copyWith(session: updatedSession));
        return null;
      },
    );
  }

  Future<String?> changeMyPassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final res = await _repository.changeMyPassword(
      currentPassword: currentPassword,
      newPassword: newPassword,
    );
    return res.fold((f) => f.message, (_) => null);
  }

  // ── Daily Bazar Expenses (Chef & Admin) ──────────────────────────────────

  Future<String?> addBazarExpense({
    required String dateISO,
    required String itemType,
    required int amount,
  }) async {
    final session = state.session;
    if (session == null ||
        (session.role != UserRole.chef && session.role != UserRole.admin)) {
      return 'শুধুমাত্র শেফ বা অ্যাডমিন বাজার খরচ যোগ করতে পারবেন।';
    }
    final res = await _repository.addBazarExpense(
      dateISO: dateISO,
      itemType: itemType,
      amount: amount,
      addedByName: session.displayName,
      addedByRole: session.role,
    );
    return res.fold((f) => f.message, (_) => null);
  }

  Future<String?> updateBazarExpense({
    required String id,
    required String dateISO,
    required String itemType,
    required int amount,
  }) async {
    final res = await _repository.updateBazarExpense(
      id: id,
      dateISO: dateISO,
      itemType: itemType,
      amount: amount,
    );
    return res.fold((f) => f.message, (_) => null);
  }

  Future<String?> deleteBazarExpense(String id) async {
    final res = await _repository.deleteBazarExpense(id);
    return res.fold((f) => f.message, (_) => null);
  }

  @override
  Future<void> close() async {
    _clockTimer?.cancel();
    await _adminMembersSub?.cancel();
    await _chefsSub?.cancel();
    await _bazarSub?.cancel();
    await cancelSubscriptions();
    return super.close();
  }
}
