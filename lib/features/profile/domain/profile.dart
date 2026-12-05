import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../core/utils/dates.dart';

part 'profile.freezed.dart';
part 'profile.g.dart';

/// The signed-in user's settings row (`profiles` table).
@freezed
abstract class Profile with _$Profile {
  const factory Profile({
    required String userId,
    String? displayName,
    @DateOnlyConverter() required DateTime programStart,
    @Default('Cairo') String city,
    double? usdEgpRate,
  }) = _Profile;

  factory Profile.fromJson(Map<String, dynamic> json) => _$ProfileFromJson(json);
}
