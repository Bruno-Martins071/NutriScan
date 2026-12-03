import '../../domain/entities/allergy.dart';
import '../../domain/entities/user_profile.dart';

abstract final class UserProfileModel {
  static UserProfile fromMap(
    Map<String, Object?> map, {
    List<Allergy> allergies = const [],
  }) {
    return UserProfile(
      id: map['id'] as int,
      name: (map['name'] as String?) ?? '',
      email: (map['email'] as String?) ?? '',
      avatarColorIndex: map['avatar_color'] as int,
      allergies: allergies,
    );
  }

  static Map<String, Object?> toMap(UserProfile profile) {
    return {
      'name': profile.name.trim(),
      'email': profile.email.trim(),
      'avatar_color': profile.avatarColorIndex,
    };
  }
}
