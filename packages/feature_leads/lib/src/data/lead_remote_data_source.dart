import 'package:dio/dio.dart';
import 'package:feature_leads/feature_leads.dart';
import 'package:feature_leads/src/data/lead_json.dart';

/// Thrown by update() on HTTP 409. [current] is the server's version, if sent.
class LeadConflict implements Exception {
  const LeadConflict(this.current);
  final Lead? current;
}

abstract interface class LeadRemoteDataSource {
  Future<LeadPage> fetchPage({required int page, String? query});
  Future<Lead> create(Lead lead);
  Future<Lead> update(Lead lead);
}

class LeadRemoteDataSourceImpl implements LeadRemoteDataSource {
  LeadRemoteDataSourceImpl(this._dio);

  final Dio _dio;

  @override
  Future<LeadPage> fetchPage({required int page, String? query}) async {
    final q = query?.trim();
    final response = await _dio.get<Map<String, dynamic>>(
      '/leads',
      queryParameters: {'page': page, if (q != null && q.isNotEmpty) 'q': q},
    );
    final data = response.data!;
    return LeadPage(
      items: (data['items'] as List)
          .map((e) => leadFromJson(e as Map<String, dynamic>))
          .toList(),
      page: page,
      hasMore: data['hasMore'] as bool,
    );
  }

  @override
  Future<Lead> create(Lead lead) async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/leads',
      data: {
        'id': lead.id, // client-generated UUID = idempotency key
        'name': lead.name,
        'company': lead.company,
        'phone': lead.phone,
        'status': lead.status.apiValue,
        'assignedTo': lead.assignedTo,
      },
    );
    return leadFromJson(res.data!);
  }

  @override
  Future<Lead> update(Lead lead) async {
    try {
      final res = await _dio.patch<Map<String, dynamic>>(
        '/leads/${lead.id}',
        data: {
          'name': lead.name,
          'company': lead.company,
          'phone': lead.phone,
          'status': lead.status.apiValue,
          'version': lead.version,
        },
      );
      return leadFromJson(res.data!);
    } on DioException catch (e) {
      if (e.response?.statusCode == 409) {
        final data = e.response?.data;
        final current = data is Map ? data['current'] : null;
        throw LeadConflict(
          current is Map<String, dynamic> ? leadFromJson(current) : null,
        );
      }
      rethrow;
    }
  }
}
