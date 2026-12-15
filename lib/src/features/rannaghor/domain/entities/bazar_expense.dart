import 'package:equatable/equatable.dart';
import 'rannaghor_enums.dart';

/// Daily food / bazar purchase expense entry (e.g. সবজি, মাংস, মাছ, চাল-ডাল).
class BazarExpense extends Equatable {
  const BazarExpense({
    required this.id,
    required this.dateISO,
    required this.month,
    required this.itemType,
    required this.amount,
    required this.addedByUid,
    required this.addedByName,
    required this.addedByRole,
  });

  final String id;
  final String dateISO;
  final String month;
  final String itemType;
  final int amount;
  final String addedByUid;
  final String addedByName;
  final UserRole addedByRole;

  @override
  List<Object?> get props => [
        id,
        dateISO,
        month,
        itemType,
        amount,
        addedByUid,
        addedByName,
        addedByRole,
      ];
}

/// Quick 1-tap food/bazar category presets for effortless entry by chefs.
const List<String> bazarItemPresets = [
  'সবজি',
  'মুরগি / মাংস',
  'মাছ',
  'চাল ও ডাল',
  'তেল ও মসলা',
  'ডিম',
  'গ্যাস / জ্বালানি',
  'অন্যান্য বাজার',
];
