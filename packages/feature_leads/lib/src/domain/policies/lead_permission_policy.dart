import 'package:core_common/core_common.dart';
import 'package:feature_leads/feature_leads.dart';

class LeadPermissionPolicy {
  const LeadPermissionPolicy();

  Either<Failure, Unit> canChangeStatus({
    required UserRole role,
    required LeadStatus statusTo,
    LeadStatus? statusFrom,
  }) {
    final changing = statusFrom != statusTo;
    if (changing && statusTo.isMangerOnly && !role.isManger) {
      return const Left(
        ForbiddenFailure('Only mangers can mark a lead as won or lost'),
      );
    }
    return Right(unit);
  }
}
