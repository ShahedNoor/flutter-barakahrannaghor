import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import 'package:barakahrannaghor/src/config/app_config.dart';
import 'package:barakahrannaghor/src/utils/failure.dart';
import 'package:barakahrannaghor/src/utils/logger.dart';
import '../../domain/entities/auth_session.dart';
import '../../domain/entities/bazar_expense.dart';
import '../../domain/entities/chef_account.dart';
import '../../domain/entities/meal_order.dart';
import '../../domain/entities/member_account.dart';
import '../../domain/entities/rannaghor_enums.dart';
import '../../domain/repositories/rannaghor_repository.dart';
import '../../domain/utils/bangla_format.dart';
import '../../domain/utils/default_weekly_menu.dart';
import '../models/rannaghor_models.dart';
import 'rannaghor_remote_datasource.dart';

class RannaghorRemoteDataSourceImpl implements RannaghorRemoteDataSource {
  RannaghorRemoteDataSourceImpl();

  FirebaseAuth get _auth => AppConfig.firebaseAuth;
  FirebaseFirestore get _db => AppConfig.firestore;
  Dio get _dio => AppConfig.dio;

  // ── Auth Email & Password Helpers (100% compatible with Web App) ─────────

  String _toMemberAuthEmail(String seatNumber) {
    final clean = seatNumber
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9-]'), '');
    return 'seat-$clean@barakah-rannaghor.app';
  }

  String _toStaffAuthEmail(String staffId) {
    final clean = staffId
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9_-]'), '');
    return 'staff-$clean@barakah-rannaghor.app';
  }

  String _toFirebasePassword(String rawPassword) {
    final clean = rawPassword.trim();
    return clean.length < 6 ? 'br#$clean' : clean;
  }

  String _mapAuthError(String code) {
    return switch (code) {
      'invalid-credential' ||
      'wrong-password' ||
      'user-not-found' =>
        'সিট নম্বর/আইডি বা পাসওয়ার্ড সঠিক নয়।',
      'email-already-in-use' =>
        'এই সিট নম্বর বা স্টাফ আইডি ইতিমধ্যে নিবন্ধিত আছে।',
      'weak-password' => 'পাসওয়ার্ড অন্তত ৪ অক্ষরের হতে হবে।',
      'too-many-requests' =>
        'অনেকবার ভুল চেষ্টা করা হয়েছে। কিছুক্ষণ পর আবার চেষ্টা করুন।',
      'requires-recent-login' =>
        'নিরাপত্তার জন্য একবার লগআউট করে পুনরায় লগইন করুন।',
      _ => 'লগইন/নিবন্ধনে সমস্যা হয়েছে। আবার চেষ্টা করুন।',
    };
  }

  int _compareNumeric(String a, String b) {
    final na = int.tryParse(a);
    final nb = int.tryParse(b);
    if (na != null && nb != null) return na.compareTo(nb);
    return a.compareTo(b);
  }

  // ── Real-Time Firestore & Auth Streams ───────────────────────────────────

  @override
  Stream<RannaghorSession?> watchSession() {
    return _auth.authStateChanges().asyncMap((User? fbUser) async {
      if (fbUser == null) return null;
      try {
        final snap = await _db.collection('users').doc(fbUser.uid).get();
        if (!snap.exists) return null;
        final data = snap.data()!;
        if (data['active'] == false) {
          await _auth.signOut();
          return null;
        }
        final role = UserRole.fromString(data['role']?.toString());
        final identifier = role == UserRole.user
            ? (data['seatNumber'] ?? '').toString()
            : (data['staffId'] ?? '').toString();
        return RannaghorSession(
          uid: fbUser.uid,
          role: role,
          identifier: identifier,
          displayName: (data['name'] ?? '').toString(),
        );
      } catch (e, st) {
        AppLogger.error(
          'watchSession failed to read user profile',
          error: e,
          stackTrace: st,
          category: LogCategory.auth,
        );
        return null;
      }
    });
  }

  @override
  Stream<List<MemberAccount>> watchPublicMembers() {
    return _db.collection('publicMembers').snapshots().map((snap) {
      final list = snap.docs
          .map((d) => RannaghorModels.publicMemberFromDoc(d.id, d.data()))
          .toList();
      list.sort((a, b) => _compareNumeric(a.seatNumber, b.seatNumber));
      return list;
    });
  }

  @override
  Stream<List<MemberAccount>> watchAdminMembers() {
    return _db.collection('users').snapshots().map((snap) {
      final list = <MemberAccount>[];
      for (final d in snap.docs) {
        final data = d.data();
        if (data['role'] == 'user') {
          list.add(RannaghorModels.adminMemberFromDoc(d.id, data));
        }
      }
      list.sort((a, b) => _compareNumeric(a.seatNumber, b.seatNumber));
      return list;
    });
  }

  @override
  Stream<List<ChefAccount>> watchChefs() {
    return _db.collection('users').snapshots().map((snap) {
      final list = <ChefAccount>[];
      for (final d in snap.docs) {
        final data = d.data();
        if (data['role'] == 'chef') {
          list.add(RannaghorModels.chefFromDoc(d.id, data));
        }
      }
      list.sort((a, b) => a.staffId.compareTo(b.staffId));
      return list;
    });
  }

  @override
  Stream<OrdersByDate> watchOrders() {
    return _db.collection('mealOrders').snapshots().map((snap) {
      final next = <String, Map<String, MealOrderRecord>>{};
      for (final d in snap.docs) {
        final data = d.data();
        final dateISO = (data['dateISO'] ?? '').toString();
        final seat = (data['seatNumber'] ?? '').toString();
        if (dateISO.isEmpty || seat.isEmpty) continue;
        next.putIfAbsent(dateISO, () => {})[seat] =
            RannaghorModels.mealOrderFromMap(data);
      }
      return next;
    });
  }

  @override
  Stream<List<WeeklyMenuDay>> watchWeeklyMenu() {
    return _db.collection('settings').doc('weeklyMenu').snapshots().map((snap) {
      if (!snap.exists) return defaultWeeklyMenuDays;
      final days = snap.data()?['days'];
      if (days is List && days.length == 7) {
        return days
            .map((e) => RannaghorModels.weeklyDayFromMap(
                Map<String, dynamic>.from(e as Map)))
            .toList();
      }
      return defaultWeeklyMenuDays;
    });
  }

  @override
  Stream<CutoffSettings> watchCutoffs() {
    return _db.collection('settings').doc('cutoffs').snapshots().map((snap) {
      if (!snap.exists) return defaultCutoffs;
      return RannaghorModels.cutoffsFromMap(snap.data() ?? const {});
    });
  }

  @override
  Stream<Map<String, DailyMenu>> watchDailyMenus() {
    return _db.collection('dailyMenus').snapshots().map((snap) {
      final map = <String, DailyMenu>{};
      for (final d in snap.docs) {
        final menu = RannaghorModels.dailyMenuFromMap(d.data());
        if (menu != null) map[d.id] = menu;
      }
      return map;
    });
  }

  @override
  Stream<List<BazarExpense>> watchBazarExpenses() {
    return _db.collection('bazarExpenses').snapshots().map((snap) {
      final list = snap.docs
          .map((d) => RannaghorModels.bazarExpenseFromDoc(d.id, d.data()))
          .toList();
      list.sort((a, b) {
        final cmp = b.dateISO.compareTo(a.dateISO);
        if (cmp != 0) return cmp;
        return b.id.compareTo(a.id);
      });
      return list;
    });
  }

  // ── Unified Login (Seat Number OR Staff/Admin ID) ────────────────────────

  @override
  Future<RannaghorSession> login({
    required String identifier,
    required String password,
  }) async {
    final trimmed = normalizeDigits(identifier).trim().toUpperCase();
    final rawPass = password.trim();
    if (trimmed.isEmpty || rawPass.isEmpty) {
      throw const ServerFailure('সিট নম্বর/আইডি এবং পাসওয়ার্ড দিন।');
    }

    final isStaffHint =
        trimmed.startsWith('ADMIN') || trimmed.startsWith('CHEF');

    if (isStaffHint) {
      return _loginAsStaff(trimmed, rawPass);
    }

    try {
      return await _loginAsMember(trimmed, normalizeDigits(rawPass));
    } on ServerFailure {
      // Fallback: custom/renamed Admin or Chef ID (e.g. SHAHED01)
      return _loginAsStaff(trimmed, rawPass);
    }
  }

  Future<RannaghorSession> _loginAsMember(
    String seatNumber,
    String normalizedPass,
  ) async {
    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: _toMemberAuthEmail(seatNumber),
        password: _toFirebasePassword(normalizedPass),
      );
      final uid = cred.user!.uid;
      final snap = await _db.collection('users').doc(uid).get();
      if (!snap.exists) {
        await _auth.signOut();
        throw const ServerFailure(
          'এই সিটের প্রোফাইল পাওয়া যায়নি। অ্যাডমিনের সাথে যোগাযোগ করুন।',
        );
      }
      final data = snap.data()!;
      if (data['active'] == false) {
        await _auth.signOut();
        throw ServerFailure(
          'সিট ${toBanglaDigits(seatNumber)} বর্তমানে স্থগিত আছে।',
        );
      }
      return RannaghorSession(
        uid: uid,
        role: UserRole.fromString(data['role']?.toString()),
        identifier: (data['seatNumber'] ?? seatNumber).toString(),
        displayName: (data['name'] ?? '').toString(),
      );
    } on FirebaseAuthException catch (e) {
      throw ServerFailure(_mapAuthError(e.code));
    }
  }

  Future<RannaghorSession> _loginAsStaff(
    String staffId,
    String rawPass,
  ) async {
    final normalized = staffId.replaceAll(RegExp(r'[^A-Z0-9_-]'), '');
    if (normalized.isEmpty) {
      throw const ServerFailure('সঠিক স্টাফ আইডি দিন।');
    }

    String resolvedEmail = _toStaffAuthEmail(normalized);
    try {
      final aliasSnap =
          await _db.collection('staffLogins').doc(normalized).get();
      if (aliasSnap.exists) {
        final aliasEmail = aliasSnap.data()?['authEmail']?.toString().trim();
        if (aliasEmail != null && aliasEmail.isNotEmpty) {
          resolvedEmail = aliasEmail;
        }
      }
    } catch (_) {
      // Fall back to deterministic staff email
    }

    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: resolvedEmail,
        password: _toFirebasePassword(rawPass),
      );
      final uid = cred.user!.uid;
      final snap = await _db.collection('users').doc(uid).get();
      if (!snap.exists) {
        await _auth.signOut();
        throw const ServerFailure('স্টাফ প্রোফাইল পাওয়া যায়নি।');
      }
      final data = snap.data()!;
      if (data['active'] == false) {
        await _auth.signOut();
        throw const ServerFailure('এই স্টাফ অ্যাকাউন্টটি বর্তমানে স্থগিত আছে।');
      }

      // Block login if an old/renamed Staff ID was used
      final storedStaffId =
          (data['staffId'] ?? '').toString().trim().toUpperCase();
      if (storedStaffId.isNotEmpty && storedStaffId != normalized) {
        await _auth.signOut();
        throw const ServerFailure('সিট নম্বর/আইডি বা পাসওয়ার্ড সঠিক নয়।');
      }

      return RannaghorSession(
        uid: uid,
        role: UserRole.fromString(data['role']?.toString()),
        identifier: storedStaffId.isEmpty ? normalized : storedStaffId,
        displayName: (data['name'] ?? '').toString(),
      );
    } on FirebaseAuthException catch (e) {
      throw ServerFailure(_mapAuthError(e.code));
    }
  }

  @override
  Future<RannaghorSession> signupMember({
    required String seatNumber,
    required String name,
    required String nidNumber,
    required String phone,
    required String password,
  }) async {
    final seat = normalizeDigits(seatNumber)
        .trim()
        .toUpperCase()
        .replaceAll(RegExp(r'[^A-Z0-9-]'), '');
    final cleanName = name.trim();
    final cleanNid = normalizeDigits(nidNumber).replaceAll(RegExp(r'\s+'), '');
    final cleanPhone = normalizeDigits(phone).trim();
    final cleanPass = normalizeDigits(password).trim();

    if (seat.isEmpty || cleanName.isEmpty || cleanPass.length < 4) {
      throw const ServerFailure(
        'নাম, সিট নম্বর এবং কমপক্ষে ৪ অক্ষরের পাসওয়ার্ড দিন।',
      );
    }
    if (cleanNid.length < 10) {
      throw const ServerFailure(
        'সঠিক জাতীয় পরিচয়পত্র (এনআইডি) নম্বর দিন (কমপক্ষে ১০ সংখ্যা)।',
      );
    }

    final existingSeat =
        await _db.collection('publicMembers').doc(seat).get();
    if (existingSeat.exists) {
      throw ServerFailure(
        'সিট ${toBanglaDigits(seat)} ইতিমধ্যে নিবন্ধিত আছে।',
      );
    }

    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: _toMemberAuthEmail(seat),
        password: _toFirebasePassword(cleanPass),
      );
      final uid = cred.user!.uid;
      const floor = 'প্রথম তলা';
      const roomType = 'সাধারণ রুম';
      const room = '$floor · $roomType';

      final batch = _db.batch();
      batch.set(_db.collection('users').doc(uid), {
        'uid': uid,
        'role': 'user',
        'seatNumber': seat,
        'name': cleanName,
        'floor': floor,
        'roomType': roomType,
        'room': room,
        'phone': cleanPhone.isEmpty ? '—' : cleanPhone,
        'nidNumber': cleanNid,
        'roomRent': defaultRoomRent,
        'customBills': <Map<String, dynamic>>[],
        'active': true,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      batch.set(_db.collection('publicMembers').doc(seat), {
        'seatNumber': seat,
        'uid': uid,
        'name': cleanName,
        'floor': floor,
        'roomType': roomType,
        'room': room,
        'active': true,
      });
      await batch.commit();

      return RannaghorSession(
        uid: uid,
        role: UserRole.user,
        identifier: seat,
        displayName: cleanName,
      );
    } on FirebaseAuthException catch (e) {
      throw ServerFailure(_mapAuthError(e.code));
    }
  }

  @override
  Future<void> logout() => _auth.signOut();

  // ── Meal Orders ──────────────────────────────────────────────────────────

  @override
  Future<void> saveMealOrder({
    required String dateISO,
    required String seatNumber,
    required MealOrderRecord current,
    required MealType meal,
    required int count,
    required String timeLabel,
  }) async {
    final safeCount = count.clamp(0, 3);
    final nextUpdated = Map<String, String>.fromEntries(
      current.updatedAt.entries.map((e) => MapEntry(e.key.key, e.value)),
    );
    nextUpdated[meal.key] = timeLabel;

    final nextRecord = switch (meal) {
      MealType.breakfast => current.copyWith(breakfast: safeCount),
      MealType.lunch => current.copyWith(lunch: safeCount),
      MealType.dinner => current.copyWith(dinner: safeCount),
    };

    final orderId = '${dateISO}_$seatNumber';
    await _db.collection('mealOrders').doc(orderId).set({
      'dateISO': dateISO,
      'month': dateISO.substring(0, 7),
      'seatNumber': seatNumber,
      'breakfast': nextRecord.breakfast,
      'lunch': nextRecord.lunch,
      'dinner': nextRecord.dinner,
      'updatedAt': nextUpdated,
    });
  }

  @override
  Future<void> saveSeatDayOrderByISO({
    required String dateISO,
    required String seatNumber,
    required int breakfast,
    required int lunch,
    required int dinner,
    required String timeLabel,
  }) async {
    final orderId = '${dateISO}_$seatNumber';
    await _db.collection('mealOrders').doc(orderId).set({
      'dateISO': dateISO,
      'month': dateISO.substring(0, 7),
      'seatNumber': seatNumber,
      'breakfast': breakfast.clamp(0, 3),
      'lunch': lunch.clamp(0, 3),
      'dinner': dinner.clamp(0, 3),
      'updatedAt': {
        'breakfast': timeLabel,
        'lunch': timeLabel,
        'dinner': timeLabel,
      },
    });
  }

  // ── Menus & Cutoffs ──────────────────────────────────────────────────────

  @override
  Future<void> saveDailyMenu({
    required String dateISO,
    required DailyMenu menu,
  }) async {
    final uid = _auth.currentUser?.uid;
    final payload = <String, dynamic>{
      'dateISO': dateISO,
      'breakfast': RannaghorModels.mealMenuItemToMap(menu.breakfast),
      'lunch': RannaghorModels.mealMenuItemToMap(menu.lunch),
      'dinner': RannaghorModels.mealMenuItemToMap(menu.dinner),
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (uid != null && uid.isNotEmpty) {
      payload['updatedBy'] = uid;
    }
    await _db.collection('dailyMenus').doc(dateISO).set(payload);
  }

  @override
  Future<void> clearDailyMenuOverride(String dateISO) =>
      _db.collection('dailyMenus').doc(dateISO).delete();

  @override
  Future<void> saveWeeklyMenu(List<WeeklyMenuDay> days) async {
    await _db.collection('settings').doc('weeklyMenu').set({
      'days': days.map(RannaghorModels.weeklyDayToMap).toList(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> saveCutoffs(CutoffSettings cutoffs) async {
    await _db.collection('settings').doc('cutoffs').set({
      'breakfastHour': cutoffs.breakfastHour,
      'breakfastMinute': cutoffs.breakfastMinute,
      'lunchHour': cutoffs.lunchHour,
      'lunchMinute': cutoffs.lunchMinute,
      'dinnerHour': cutoffs.dinnerHour,
      'dinnerMinute': cutoffs.dinnerMinute,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // ── Admin Member Management ──────────────────────────────────────────────

  @override
  Future<void> addMember({
    required String seatNumber,
    required String name,
    required String floor,
    required String roomType,
    required String phone,
    required String nidNumber,
    required int roomRent,
    required String password,
  }) async {
    final seat = normalizeDigits(seatNumber)
        .trim()
        .toUpperCase()
        .replaceAll(RegExp(r'[^A-Z0-9-]'), '');
    if (seat.isEmpty) {
      throw const ServerFailure('সঠিক সিট নম্বর লিখুন।');
    }

    final existingSeat =
        await _db.collection('publicMembers').doc(seat).get();
    if (existingSeat.exists) {
      throw ServerFailure('সিট ${toBanglaDigits(seat)} ইতিমধ্যে আছে।');
    }

    final cleanPass = normalizeDigits(password).trim();
    if (cleanPass.length < 4) {
      throw const ServerFailure('পাসওয়ার্ড অন্তত ৪ অক্ষরের হতে হবে।');
    }

    try {
      final secondaryAuth = await AppConfig.getSecondaryAuth();
      final cred = await secondaryAuth.createUserWithEmailAndPassword(
        email: _toMemberAuthEmail(seat),
        password: _toFirebasePassword(cleanPass),
      );
      final uid = cred.user!.uid;
      await secondaryAuth.signOut();

      final cleanFloor = floor.trim().isEmpty ? 'প্রথম তলা' : floor.trim();
      final cleanRoomType =
          roomType.trim().isEmpty ? 'সাধারণ রুম' : roomType.trim();
      final room = '$cleanFloor · $cleanRoomType';

      final batch = _db.batch();
      batch.set(_db.collection('users').doc(uid), {
        'uid': uid,
        'role': 'user',
        'seatNumber': seat,
        'name': name.trim(),
        'floor': cleanFloor,
        'roomType': cleanRoomType,
        'room': room,
        'phone': phone.trim().isEmpty ? '—' : phone.trim(),
        'nidNumber': normalizeDigits(nidNumber).replaceAll(RegExp(r'\s+'), ''),
        'roomRent': roomRent < 0 ? 0 : roomRent,
        'customBills': <Map<String, dynamic>>[],
        'active': true,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      batch.set(_db.collection('publicMembers').doc(seat), {
        'seatNumber': seat,
        'uid': uid,
        'name': name.trim(),
        'floor': cleanFloor,
        'roomType': cleanRoomType,
        'room': room,
        'active': true,
      });
      await batch.commit();
    } on FirebaseAuthException catch (e) {
      throw ServerFailure(_mapAuthError(e.code));
    }
  }

  @override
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
  }) async {
    final nextSeat = normalizeDigits(seatNumber)
        .trim()
        .toUpperCase()
        .replaceAll(RegExp(r'[^A-Z0-9-]'), '');
    if (nextSeat.isEmpty) {
      throw const ServerFailure('সঠিক সিট নম্বর লিখুন।');
    }

    final seatChanged = nextSeat != current.seatNumber;
    if (seatChanged) {
      final check = await _db.collection('publicMembers').doc(nextSeat).get();
      if (check.exists && check.data()?['uid'] != current.id) {
        throw ServerFailure(
          'সিট ${toBanglaDigits(nextSeat)} অন্য সদস্যের নামে নিবন্ধিত আছে।',
        );
      }
    }

    final cleanPass =
        newPassword == null ? '' : normalizeDigits(newPassword).trim();
    if (cleanPass.isNotEmpty && cleanPass.length < 4) {
      throw const ServerFailure('নতুন পাসওয়ার্ড অন্তত ৪ অক্ষরের হতে হবে।');
    }

    if (cleanPass.isNotEmpty || seatChanged) {
      await _callAdminUpdateUserAuth(
        targetUid: current.id,
        newPassword: cleanPass.isEmpty ? null : cleanPass,
        newSeatNumber: seatChanged ? nextSeat : null,
      );
    }

    final cleanFloor = floor.trim().isEmpty ? 'প্রথম তলা' : floor.trim();
    final cleanRoomType =
        roomType.trim().isEmpty ? 'সাধারণ রুম' : roomType.trim();
    final room = '$cleanFloor · $cleanRoomType';

    final batch = _db.batch();
    batch.update(_db.collection('users').doc(current.id), {
      'seatNumber': nextSeat,
      'name': name.trim(),
      'floor': cleanFloor,
      'roomType': cleanRoomType,
      'room': room,
      'phone': phone.trim().isEmpty ? '—' : phone.trim(),
      'nidNumber': normalizeDigits(nidNumber).replaceAll(RegExp(r'\s+'), ''),
      'roomRent': roomRent < 0 ? 0 : roomRent,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    if (seatChanged) {
      batch.delete(_db.collection('publicMembers').doc(current.seatNumber));
      batch.set(_db.collection('publicMembers').doc(nextSeat), {
        'seatNumber': nextSeat,
        'uid': current.id,
        'name': name.trim(),
        'floor': cleanFloor,
        'roomType': cleanRoomType,
        'room': room,
        'active': current.active,
      });
    } else {
      batch.set(
        _db.collection('publicMembers').doc(nextSeat),
        {
          'seatNumber': nextSeat,
          'uid': current.id,
          'name': name.trim(),
          'floor': cleanFloor,
          'roomType': cleanRoomType,
          'room': room,
          'active': current.active,
        },
        SetOptions(merge: true),
      );
    }
    await batch.commit();
  }

  @override
  Future<void> toggleMemberActive(MemberAccount member) async {
    final nextActive = !member.active;
    final batch = _db.batch();
    batch.update(_db.collection('users').doc(member.id), {
      'active': nextActive,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    batch.set(
      _db.collection('publicMembers').doc(member.seatNumber),
      {'active': nextActive},
      SetOptions(merge: true),
    );
    await batch.commit();
  }

  @override
  Future<void> deleteMember(MemberAccount member) async {
    final batch = _db.batch();
    batch.delete(_db.collection('users').doc(member.id));
    batch.delete(_db.collection('publicMembers').doc(member.seatNumber));
    await batch.commit();
  }

  @override
  Future<void> updateMemberCustomBills({
    required String memberId,
    required List<CustomBillItem> bills,
  }) async {
    await _db.collection('users').doc(memberId).update({
      'customBills': bills.map(RannaghorModels.customBillToMap).toList(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> updateMemberRoomRent({
    required String memberId,
    required int roomRent,
  }) async {
    await _db.collection('users').doc(memberId).update({
      'roomRent': roomRent < 0 ? 0 : roomRent,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // ── Admin Chef Management ────────────────────────────────────────────────

  @override
  Future<void> addChef({
    required String staffId,
    required String name,
    required ChefShift shift,
    required String specialty,
    required String password,
  }) async {
    final cleanId = normalizeDigits(staffId)
        .trim()
        .toUpperCase()
        .replaceAll(RegExp(r'[^A-Z0-9_-]'), '');
    if (cleanId.length < 2 || cleanId.length > 24) {
      throw const ServerFailure('স্টাফ আইডি ২ থেকে ২৪ অক্ষরের হতে হবে।');
    }

    final cleanPass = password.trim();
    if (cleanPass.length < 4) {
      throw const ServerFailure('পাসওয়ার্ড অন্তত ৪ অক্ষরের হতে হবে।');
    }

    try {
      final authEmail = _toStaffAuthEmail(cleanId);
      final secondaryAuth = await AppConfig.getSecondaryAuth();
      final cred = await secondaryAuth.createUserWithEmailAndPassword(
        email: authEmail,
        password: _toFirebasePassword(cleanPass),
      );
      final uid = cred.user!.uid;
      await secondaryAuth.signOut();

      final batch = _db.batch();
      batch.set(_db.collection('users').doc(uid), {
        'uid': uid,
        'role': 'chef',
        'staffId': cleanId,
        'name': name.trim(),
        'shift': shift.firestoreValue,
        'specialty':
            specialty.trim().isEmpty ? 'সাধারণ রান্না' : specialty.trim(),
        'active': true,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      batch.set(_db.collection('staffLogins').doc(cleanId), {
        'staffId': cleanId,
        'authEmail': authEmail,
        'uid': uid,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      await batch.commit();
    } on FirebaseAuthException catch (e) {
      throw ServerFailure(_mapAuthError(e.code));
    }
  }

  @override
  Future<void> updateChef({
    required ChefAccount current,
    required String staffId,
    required String name,
    required ChefShift shift,
    required String specialty,
    required bool active,
    required List<ChefAccount> existingChefs,
    String? newPassword,
  }) async {
    final nextId = normalizeDigits(staffId)
        .trim()
        .toUpperCase()
        .replaceAll(RegExp(r'[^A-Z0-9_-]'), '');
    if (nextId.length < 2 || nextId.length > 24) {
      throw const ServerFailure(
        'স্টাফ আইডি ২ থেকে ২৪ অক্ষরের হতে হবে (ইংরেজি অক্ষর, সংখ্যা, - বা _)।',
      );
    }

    final cleanName = name.trim();
    if (cleanName.isEmpty) {
      throw const ServerFailure('শেফের নাম লিখুন।');
    }

    final oldId = current.staffId.trim().toUpperCase();
    final idChanged = nextId != oldId;

    if (idChanged) {
      if (existingChefs.any(
        (c) =>
            c.id != current.id &&
            normalizeDigits(c.staffId).trim().toUpperCase() == nextId,
      )) {
        throw ServerFailure(
          'স্টাফ আইডি $nextId ইতিমধ্যে অন্য শেফের জন্য ব্যবহৃত হচ্ছে।',
        );
      }
      final seatSnap = await _db.collection('publicMembers').doc(nextId).get();
      if (seatSnap.exists) {
        throw const ServerFailure(
          'এই আইডিটি একটি সদস্য সিট নম্বর হিসেবে ব্যবহৃত হচ্ছে।',
        );
      }
      final aliasSnap = await _db.collection('staffLogins').doc(nextId).get();
      if (aliasSnap.exists && aliasSnap.data()?['uid'] != current.id) {
        throw const ServerFailure(
          'এই স্টাফ আইডিটি ইতিমধ্যে অন্য অ্যাকাউন্টে ব্যবহৃত হচ্ছে।',
        );
      }
    }

    final cleanPass = newPassword?.trim() ?? '';
    if (cleanPass.isNotEmpty && cleanPass.length < 4) {
      throw const ServerFailure('নতুন পাসওয়ার্ড অন্তত ৪ অক্ষরের হতে হবে।');
    }

    if (cleanPass.isNotEmpty || idChanged) {
      await _callAdminUpdateUserAuth(
        targetUid: current.id,
        newPassword: cleanPass.isEmpty ? null : cleanPass,
        newStaffId: idChanged ? nextId : null,
      );
    }

    final cleanSpecialty =
        specialty.trim().isEmpty ? 'সাধারণ রান্না' : specialty.trim();

    final batch = _db.batch();
    batch.update(_db.collection('users').doc(current.id), {
      'staffId': nextId,
      'name': cleanName,
      'shift': shift.firestoreValue,
      'specialty': cleanSpecialty,
      'active': active,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    if (idChanged && oldId.isNotEmpty) {
      batch.delete(_db.collection('staffLogins').doc(oldId));
    }
    batch.set(_db.collection('staffLogins').doc(nextId), {
      'staffId': nextId,
      'authEmail': _toStaffAuthEmail(nextId),
      'uid': current.id,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();
  }

  @override
  Future<void> deleteChef(ChefAccount chef) async {
    final batch = _db.batch();
    batch.delete(_db.collection('users').doc(chef.id));
    final cleanId = chef.staffId.trim().toUpperCase();
    if (cleanId.isNotEmpty) {
      batch.delete(_db.collection('staffLogins').doc(cleanId));
    }
    await batch.commit();
  }

  @override
  Future<void> toggleChefActive(ChefAccount chef) async {
    await _db.collection('users').doc(chef.id).update({
      'active': !chef.active,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // ── Admin Server-Side Password Reset (via Live Vercel Admin API) ─────────

  @override
  Future<void> resetUserPassword({
    required String targetUid,
    required String newPassword,
  }) async {
    final cleanPass = newPassword.trim();
    if (cleanPass.length < 4) {
      throw const ServerFailure('নতুন পাসওয়ার্ড অন্তত ৪ অক্ষরের হতে হবে।');
    }
    await _callAdminUpdateUserAuth(
      targetUid: targetUid,
      newPassword: cleanPass,
    );
  }

  Future<void> _callAdminUpdateUserAuth({
    required String targetUid,
    String? newPassword,
    String? newSeatNumber,
    String? newStaffId,
  }) async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) {
      throw const ServerFailure('আগে অ্যাডমিন হিসেবে লগইন করুন।');
    }
    final idToken = await currentUser.getIdToken();
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/admin/update-user-auth',
        data: {
          'targetUid': targetUid,
          if (newPassword != null) 'newPassword': newPassword,
          if (newSeatNumber != null) 'newSeatNumber': newSeatNumber,
          if (newStaffId != null) 'newStaffId': newStaffId,
        },
        options: Options(
          headers: {'Authorization': 'Bearer $idToken'},
        ),
      );
      final body = response.data;
      if (body == null || body['ok'] != true) {
        throw ServerFailure(
          body?['error']?.toString() ??
              'পাসওয়ার্ড পরিবর্তন করতে সমস্যা হয়েছে।',
        );
      }
    } on DioException catch (e) {
      final data = e.response?.data;
      if (data is Map && data['error'] is String) {
        throw ServerFailure(data['error'] as String);
      }
      throw const ServerFailure(
        'সার্ভারের সাথে সংযোগ করতে সমস্যা হয়েছে। ইন্টারনেট চেক করুন।',
      );
    }
  }

  // ── Admin Own Profile (Name, Login ID, Password) ─────────────────────────

  @override
  Future<RannaghorSession> updateAdminProfile({
    required String name,
    required String staffId,
    required List<ChefAccount> existingChefs,
  }) async {
    final cleanName = name.trim();
    if (cleanName.isEmpty || cleanName.length > 100) {
      throw const ServerFailure('অ্যাডমিনের সঠিক নাম লিখুন।');
    }

    final nextId = normalizeDigits(staffId).trim().toUpperCase();
    if (!RegExp(r'^[A-Z0-9_-]{2,24}$').hasMatch(nextId)) {
      throw const ServerFailure(
        'অ্যাডমিন আইডি ২ থেকে ২৪ অক্ষরের হতে হবে (ইংরেজি অক্ষর, সংখ্যা, - বা _)।',
      );
    }

    final fbUser = _auth.currentUser;
    if (fbUser == null || fbUser.email == null) {
      throw const ServerFailure('আগে অ্যাডমিন হিসেবে লগইন করুন।');
    }

    final userRef = _db.collection('users').doc(fbUser.uid);
    final currentSnap = await userRef.get();
    final currentId =
        (currentSnap.data()?['staffId'] ?? '').toString().trim().toUpperCase();
    final idChanged = nextId != currentId;

    if (idChanged) {
      if (existingChefs.any(
          (c) => normalizeDigits(c.staffId).trim().toUpperCase() == nextId)) {
        throw const ServerFailure(
          'এই আইডিটি একজন শেফের জন্য ব্যবহৃত হচ্ছে। অন্য আইডি দিন।',
        );
      }
      final memberSeatSnap =
          await _db.collection('publicMembers').doc(nextId).get();
      if (memberSeatSnap.exists) {
        throw const ServerFailure(
          'এই আইডিটি একটি সদস্যের সিট নম্বর। অন্য আইডি দিন।',
        );
      }
      final aliasSnap = await _db.collection('staffLogins').doc(nextId).get();
      if (aliasSnap.exists && aliasSnap.data()?['uid'] != fbUser.uid) {
        throw const ServerFailure(
          'এই আইডিটি ইতিমধ্যে অন্য অ্যাকাউন্টে ব্যবহৃত হচ্ছে।',
        );
      }
    }

    final batch = _db.batch();
    batch.update(userRef, {
      'name': cleanName,
      'staffId': nextId,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    if (idChanged && currentId.isNotEmpty) {
      batch.delete(_db.collection('staffLogins').doc(currentId));
    }
    batch.set(_db.collection('staffLogins').doc(nextId), {
      'staffId': nextId,
      'authEmail': fbUser.email,
      'uid': fbUser.uid,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();

    try {
      await fbUser.updateDisplayName(cleanName);
    } catch (_) {
      // Non-blocking Auth displayName update
    }

    return RannaghorSession(
      uid: fbUser.uid,
      role: UserRole.admin,
      identifier: nextId,
      displayName: cleanName,
    );
  }

  @override
  Future<void> changeMyPassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final cleanCurrent = currentPassword.trim();
    final cleanNew = newPassword.trim();
    if (cleanCurrent.isEmpty) {
      throw const ServerFailure('বর্তমান পাসওয়ার্ড লিখুন।');
    }
    if (cleanNew.length < 6) {
      throw const ServerFailure('নতুন পাসওয়ার্ড অন্তত ৬ অক্ষরের হতে হবে।');
    }
    if (cleanCurrent == cleanNew) {
      throw const ServerFailure(
        'নতুন পাসওয়ার্ডটি বর্তমান পাসওয়ার্ড থেকে ভিন্ন হতে হবে।',
      );
    }

    final fbUser = _auth.currentUser;
    if (fbUser == null || fbUser.email == null) {
      throw const ServerFailure('আগে অ্যাডমিন হিসেবে লগইন করুন।');
    }

    try {
      final cred = EmailAuthProvider.credential(
        email: fbUser.email!,
        password: _toFirebasePassword(cleanCurrent),
      );
      await fbUser.reauthenticateWithCredential(cred);
      await fbUser.updatePassword(_toFirebasePassword(cleanNew));
    } on FirebaseAuthException catch (e) {
      if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
        throw const ServerFailure('বর্তমান পাসওয়ার্ড সঠিক নয়।');
      }
      throw ServerFailure(_mapAuthError(e.code));
    }
  }

  // ── Daily Bazar Expenses (Chef & Admin) ──────────────────────────────────

  @override
  Future<void> addBazarExpense({
    required String dateISO,
    required String itemType,
    required int amount,
    required String addedByName,
    required UserRole addedByRole,
  }) async {
    final fbUser = _auth.currentUser;
    if (fbUser == null) {
      throw const ServerFailure('আগে শেফ বা অ্যাডমিন হিসেবে লগইন করুন।');
    }
    final cleanItem = itemType.trim();
    if (cleanItem.isEmpty || cleanItem.length > 120) {
      throw const ServerFailure('খাবারের ধরন বা বাজারের নাম লিখুন।');
    }
    if (amount <= 0 || amount > 1000000) {
      throw const ServerFailure('সঠিক টাকার পরিমাণ লিখুন।');
    }
    final month = dateISO.length >= 7 ? dateISO.substring(0, 7) : '';
    final id = 'bazar_${DateTime.now().millisecondsSinceEpoch}';
    final roleStr = addedByRole == UserRole.admin ? 'admin' : 'chef';

    await _db.collection('bazarExpenses').doc(id).set({
      'dateISO': dateISO,
      'month': month,
      'itemType': cleanItem,
      'amount': amount,
      'addedByUid': fbUser.uid,
      'addedByName': addedByName.trim().isEmpty ? 'স্টাফ' : addedByName.trim(),
      'addedByRole': roleStr,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> updateBazarExpense({
    required String id,
    required String dateISO,
    required String itemType,
    required int amount,
  }) async {
    final cleanItem = itemType.trim();
    if (cleanItem.isEmpty || cleanItem.length > 120) {
      throw const ServerFailure('খাবারের ধরন বা বাজারের নাম লিখুন।');
    }
    if (amount <= 0 || amount > 1000000) {
      throw const ServerFailure('সঠিক টাকার পরিমাণ লিখুন।');
    }
    final month = dateISO.length >= 7 ? dateISO.substring(0, 7) : '';

    await _db.collection('bazarExpenses').doc(id).update({
      'dateISO': dateISO,
      'month': month,
      'itemType': cleanItem,
      'amount': amount,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> deleteBazarExpense(String id) =>
      _db.collection('bazarExpenses').doc(id).delete();

  // ── Native FCM Token Registration (for 8 AM Lunch Reminder Push) ─────────

  @override
  Future<void> syncFcmToken() async {
    final fbUser = _auth.currentUser;
    if (fbUser == null) return;
    try {
      final messaging = FirebaseMessaging.instance;
      final settings = await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      if (settings.authorizationStatus == AuthorizationStatus.denied) return;

      final token = await messaging.getToken();
      if (token == null || token.length < 10) return;

      final userRef = _db.collection('users').doc(fbUser.uid);
      final snap = await userRef.get();
      if (!snap.exists) return;

      final existing = <String>[];
      final raw = snap.data()?['fcmTokens'];
      if (raw is List) {
        for (final t in raw) {
          if (t is String && t.length >= 10) existing.add(t);
        }
      }
      if (!existing.contains(token)) {
        final next = [...existing, token];
        final capped =
            next.length > 10 ? next.sublist(next.length - 10) : next;
        await userRef.update({
          'fcmTokens': capped,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    } catch (e, st) {
      AppLogger.warning(
        'FCM token sync skipped',
        category: LogCategory.app,
        context: {'error': e.toString(), 'stack': st.toString()},
      );
    }
  }
}
