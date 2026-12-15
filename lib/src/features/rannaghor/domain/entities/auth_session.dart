import 'package:equatable/equatable.dart';
import 'rannaghor_enums.dart';

class RannaghorSession extends Equatable {
  const RannaghorSession({
    required this.uid,
    required this.role,
    required this.identifier,
    required this.displayName,
  });

  final String uid;
  final UserRole role;

  /// Seat number for `user`, Staff ID for `chef` / `admin`.
  final String identifier;
  final String displayName;

  RannaghorSession copyWith({
    String? identifier,
    String? displayName,
  }) {
    return RannaghorSession(
      uid: uid,
      role: role,
      identifier: identifier ?? this.identifier,
      displayName: displayName ?? this.displayName,
    );
  }

  @override
  List<Object?> get props => [uid, role, identifier, displayName];
}
