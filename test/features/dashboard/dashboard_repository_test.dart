import 'package:dio/dio.dart';
import 'package:eazy_manage/core/api/api_client.dart';
import 'package:eazy_manage/core/api/api_config.dart';
import 'package:eazy_manage/core/api/token_storage.dart';
import 'package:eazy_manage/core/navigation/nav_item.dart';
import 'package:eazy_manage/features/dashboard/data/dashboard_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/scripted_adapter.dart';

DashboardRepository _repository(Map<String, int> statusByPath) {
  final dio = Dio(BaseOptions(
    baseUrl: 'http://test.local/api',
    validateStatus: (_) => true,
  ))
    ..httpClientAdapter = ScriptedAdapter(statusByPath: statusByPath);
  // Credentials in memory, so the interceptor never touches secure storage.
  final api = ApiClient(storage: TokenStorage(), dio: dio)
    ..setCredentials(token: 'access', refreshToken: 'refresh');
  return DashboardRepository(api);
}

void main() {
  group('DashboardRepository.load error banner', () {
    test('404 ("nothing yet") is not an error', () async {
      final data = await _repository({
        Endpoints.totalStudents: 404,
        Endpoints.totalExpenses: 404,
      }).load(AppRole.accountant);

      expect(data.loadError, isNull);
      expect(data.totalExpenses, isNull);
    });

    test('other failures keep the backend message of the first one',
        () async {
      final data = await _repository({
        Endpoints.totalFees: 403,
        Endpoints.feesPaid: 500,
      }).load(AppRole.accountant);

      // The scripted backend answers {"message": "status <code>"}. The calls
      // run together, so either may be the first to fail.
      expect(data.loadError, anyOf('status 403', 'status 500'));
      expect(data.totalFees, isNull);
    });

    test('a later load starts clean', () async {
      final repo = _repository({Endpoints.totalStaff: 500});

      expect((await repo.load(AppRole.administrator)).loadError, 'status 500');
      expect((await repo.load(AppRole.accountant)).loadError, isNull);
    });
  });
}
