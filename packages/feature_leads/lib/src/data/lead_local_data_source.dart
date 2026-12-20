import 'dart:convert';
import 'dart:math';

import 'package:feature_leads/feature_leads.dart';
import 'package:feature_leads/src/data/lead_json.dart';
import 'package:hive_ce/hive_ce.dart';

class LeadLocalDataSource {
  LeadLocalDataSource(this._box);

  final Box<String> _box;

  bool get isEmpty => _box.isEmpty;

  Future<void> upsertAll(Iterable<Lead> leads) => _box.putAll({
    for (final lead in leads) lead.id: jsonEncode(leadToJson(lead)),
  });

  Future<void> upsert(Lead lead) => upsertAll([lead]);

  Lead? get(String id) {
    final raw = _box.get(id);
    return raw == null ? null : _decode(raw);
  }

  Future<void> remove(String id) => _box.delete(id);

  List<Lead> all() => _box.values.map(_decode).toList();

  LeadPage querypage({
    required int page,
    required int pageSize,
    String? query,
  }) {
    final q = query?.trim().toLowerCase() ?? '';
    final matches =
        all()
            .where((l) => q.isEmpty || l.name.toLowerCase().contains(q))
            .toList()
          ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

    final start = (page - 1) * pageSize;
    final items = start >= matches.length
        ? <Lead>[]
        : matches.sublist(start, min(start + pageSize, matches.length));

    return LeadPage(
      items: items,
      page: page,
      hasMore: start + items.length < matches.length,
      fromCache: true,
    );
  }

  Lead _decode(String raw) =>
      leadFromJson(jsonDecode(raw) as Map<String, dynamic>);
}
