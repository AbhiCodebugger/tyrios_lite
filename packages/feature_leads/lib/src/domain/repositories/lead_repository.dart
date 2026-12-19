import 'package:core_common/core_common.dart';
import 'package:feature_leads/feature_leads.dart';

abstract interface class LeadRepository {
  Future<Either<Failure, LeadPage>> getLeads({
    required int page,
    String? query,
    bool forceRefresh = false,
  });

  Future<Either<Failure, Lead>> createLead(Lead lead);
  Future<Either<Failure, Lead>> updateLead(Lead lead);
}
