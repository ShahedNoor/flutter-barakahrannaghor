import 'package:equatable/equatable.dart';
import 'rannaghor_enums.dart';

class ChefAccount extends Equatable {
  const ChefAccount({
    required this.id,
    required this.staffId,
    required this.name,
    required this.shift,
    required this.specialty,
    required this.active,
  });

  final String id;
  final String staffId;
  final String name;
  final ChefShift shift;
  final String specialty;
  final bool active;

  @override
  List<Object?> get props => [id, staffId, name, shift, specialty, active];
}
