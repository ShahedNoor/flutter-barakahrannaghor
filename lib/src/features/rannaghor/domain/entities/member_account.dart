import 'package:equatable/equatable.dart';

class CustomBillItem extends Equatable {
  const CustomBillItem({
    required this.id,
    required this.name,
    required this.amount,
    required this.month,
  });

  final String id;
  final String name;
  final int amount;

  /// `'recurring'` or `'YYYY-MM'`
  final String month;

  @override
  List<Object?> get props => [id, name, amount, month];
}

class MemberAccount extends Equatable {
  const MemberAccount({
    required this.id,
    required this.seatNumber,
    required this.name,
    required this.floor,
    required this.roomType,
    required this.room,
    required this.phone,
    required this.nidNumber,
    required this.roomRent,
    required this.customBills,
    required this.active,
  });

  final String id;
  final String seatNumber;
  final String name;
  final String floor;
  final String roomType;
  final String room;
  final String phone;
  final String nidNumber;
  final int roomRent;
  final List<CustomBillItem> customBills;
  final bool active;

  MemberAccount copyWith({
    String? seatNumber,
    String? name,
    String? floor,
    String? roomType,
    String? room,
    String? phone,
    String? nidNumber,
    int? roomRent,
    List<CustomBillItem>? customBills,
    bool? active,
  }) {
    return MemberAccount(
      id: id,
      seatNumber: seatNumber ?? this.seatNumber,
      name: name ?? this.name,
      floor: floor ?? this.floor,
      roomType: roomType ?? this.roomType,
      room: room ?? this.room,
      phone: phone ?? this.phone,
      nidNumber: nidNumber ?? this.nidNumber,
      roomRent: roomRent ?? this.roomRent,
      customBills: customBills ?? this.customBills,
      active: active ?? this.active,
    );
  }

  @override
  List<Object?> get props => [
        id,
        seatNumber,
        name,
        floor,
        roomType,
        room,
        phone,
        nidNumber,
        roomRent,
        customBills,
        active,
      ];
}
