import 'allergy.dart';

class UserProfile {
  const UserProfile({
    this.id,
    this.name = '',
    this.email = '',
    this.avatarColorIndex = 0,
    this.allergies = const [],
  });

  final int? id;
  final String name;
  final String email;
  final int avatarColorIndex;
  final List<Allergy> allergies;

  String get initial {
    final trimmed = name.trim();
    return trimmed.isEmpty ? '' : trimmed[0].toUpperCase();
  }

  String restrictionsLabel({int maxNames = 2}) {
    final names = allergies.map((allergy) => allergy.name).toList();
    final visible = names.take(maxNames).join(' · ');
    final hidden = names.length - maxNames;
    return hidden > 0 ? '$visible +$hidden' : visible;
  }

  UserProfile copyWith({
    int? id,
    String? name,
    String? email,
    int? avatarColorIndex,
    List<Allergy>? allergies,
  }) {
    return UserProfile(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      avatarColorIndex: avatarColorIndex ?? this.avatarColorIndex,
      allergies: allergies ?? this.allergies,
    );
  }
}
