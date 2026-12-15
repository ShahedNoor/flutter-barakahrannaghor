/// Pure Dart domain enums for Barakah Rannaghor.
enum UserRole {
  user,
  chef,
  admin;

  static UserRole fromString(String? value) {
    return switch (value) {
      'admin' => UserRole.admin,
      'chef' => UserRole.chef,
      _ => UserRole.user,
    };
  }

  String get value => name;

  String get banglaLabel => switch (this) {
        UserRole.user => 'সদস্য',
        UserRole.chef => 'শেফ',
        UserRole.admin => 'অ্যাডমিন',
      };
}

enum MealType {
  breakfast,
  lunch,
  dinner;

  static const List<MealType> order = [
    MealType.breakfast,
    MealType.lunch,
    MealType.dinner,
  ];

  String get key => name;

  String get shortBangla => switch (this) {
        MealType.breakfast => 'সকাল',
        MealType.lunch => 'দুপুর',
        MealType.dinner => 'রাত',
      };

  String get fullBangla => switch (this) {
        MealType.breakfast => 'সকালের নাস্তা',
        MealType.lunch => 'দুপুরের খাবার',
        MealType.dinner => 'রাতের খাবার',
      };

  String get servingWindowBangla => switch (this) {
        MealType.breakfast => 'সকাল ৭:৩০ – ৯:৩০ টা',
        MealType.lunch => 'দুপুর ১:০০ – ৩:০০ টা',
        MealType.dinner => 'রাত ৮:৩০ – ১০:৩০ টা',
      };
}

enum DateKey {
  today,
  tomorrow;

  String get banglaLabel => switch (this) {
        DateKey.today => 'আজ',
        DateKey.tomorrow => 'আগামীকাল',
      };
}

enum KitchenStatus {
  pending,
  preparing,
  ready,
  served;

  static KitchenStatus fromString(String? value) {
    return switch (value) {
      'preparing' => KitchenStatus.preparing,
      'ready' => KitchenStatus.ready,
      'served' => KitchenStatus.served,
      _ => KitchenStatus.pending,
    };
  }

  String get key => name;

  String get banglaLabel => switch (this) {
        KitchenStatus.pending => 'অপেক্ষমাণ',
        KitchenStatus.preparing => 'রান্না চলছে',
        KitchenStatus.ready => 'প্রস্তুত',
        KitchenStatus.served => 'পরিবেশিত',
      };

  KitchenStatus get next => switch (this) {
        KitchenStatus.pending => KitchenStatus.preparing,
        KitchenStatus.preparing => KitchenStatus.ready,
        KitchenStatus.ready => KitchenStatus.served,
        KitchenStatus.served => KitchenStatus.pending,
      };
}

enum ChefShift {
  morning,
  evening,
  fullDay;

  static ChefShift fromString(String? value) {
    return switch (value) {
      'Morning' => ChefShift.morning,
      'Evening' => ChefShift.evening,
      _ => ChefShift.fullDay,
    };
  }

  String get firestoreValue => switch (this) {
        ChefShift.morning => 'Morning',
        ChefShift.evening => 'Evening',
        ChefShift.fullDay => 'Full Day',
      };

  String get banglaLabel => switch (this) {
        ChefShift.morning => 'সকাল শিফট',
        ChefShift.evening => 'বিকাল শিফট',
        ChefShift.fullDay => 'সারাদিন',
      };
}
