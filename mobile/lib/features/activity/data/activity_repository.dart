import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';

class ActivityItem {
  ActivityItem({
    required this.id,
    required this.eventType,
    required this.occurredAt,
    this.shareId,
    this.fileId,
    this.visitorName,
    this.outcome,
  });

  factory ActivityItem.fromJson(Map<String, dynamic> json) => ActivityItem(
        id: json['id'] as String,
        eventType: json['eventType'] as String,
        occurredAt: DateTime.parse(json['occurredAt'] as String),
        shareId: json['shareId'] as String?,
        fileId: json['fileId'] as String?,
        visitorName: json['visitorName'] as String?,
        outcome: json['outcome'] as String?,
      );

  final String id;
  final String eventType;
  final DateTime occurredAt;
  final String? shareId;
  final String? fileId;
  final String? visitorName;
  final String? outcome;
}

class ActivityRepository {
  ActivityRepository(this.api);

  final ApiClient api;

  Future<List<ActivityItem>> recent({String eventFilter = 'All'}) async {
    try {
      final response = await api.dio.get(
        '/api/v1/activities',
        queryParameters: {'size': 50},
      );
      final content = response.data['content'] as List<dynamic>;
      var items = content
          .map((item) => ActivityItem.fromJson(item as Map<String, dynamic>))
          .toList();
      if (eventFilter != 'All') {
        final types = switch (eventFilter) {
          'Link accessed' => const {'SHARE_ACCESSED'},
          'Downloaded' => const {'DOWNLOAD_INITIATED'},
          'Revoked' => const {'SHARE_REVOKED'},
          'Expired' => const {'SHARE_EXPIRED'},
          _ => const <String>{},
        };
        items = items.where((item) => types.contains(item.eventType)).toList();
      }
      return items;
    } on DioException catch (error) {
      throw Exception(api.errorMessage(error));
    }
  }
}
