import '../../../auth/domain/entities/app_user.dart';
import '../../domain/entities/managed_account.dart';

abstract final class ManagedAccountModel {
  static ManagedAccount fromJson(Map<String, dynamic> json) => ManagedAccount(
    id: json['id'] as String,
    name: (json['name'] as String?) ?? '',
    email: (json['email'] as String?) ?? '',
    role: UserRole.fromApi(json['role'] as String?),
    status: AccountStatus.fromApi(json['status'] as String?),
    createdAt: DateTime.parse(json['createdAt'] as String),
    reportsCount: (json['reportsCount'] as num?)?.toInt() ?? 0,
    phone: json['phone'] as String?,
    coverageZone: json['coverageZone'] as String?,
  );
}
