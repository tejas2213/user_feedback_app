import 'package:equatable/equatable.dart';

/// Represents the authenticated device owner who collects and exports feedback.
class OwnerAccount extends Equatable {
  const OwnerAccount({
    required this.uid,
    required this.displayName,
    required this.email,
    this.photoUrl,
    this.isDemo = false,
  });

  final String uid;
  final String displayName;
  final String email;
  final String? photoUrl;
  final bool isDemo;

  String get formattedOwner {
    final trimmedName = displayName.trim();
    if (trimmedName.isEmpty) return email;
    return '$trimmedName ($email)';
  }

  String get initials {
    final source = displayName.trim().isNotEmpty ? displayName.trim() : email;
    final parts = source.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return 'O';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  List<Object?> get props => [uid, displayName, email, photoUrl, isDemo];
}
