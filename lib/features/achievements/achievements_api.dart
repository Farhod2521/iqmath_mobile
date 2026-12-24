import 'package:dio/dio.dart';

import '../../constants/constants.dart';
import '../../core/widgets/dash_ui.dart';
import '../../injector_container.dart';

/// O'quvchi yutuqlari (medallar) — sayt bilan bir xil API.
///
///   GET  /func_student/achievements/        — barcha yutuqlar: earned, is_new, progress...
///   POST /func_student/achievements/claim/  — {"all": true}: yangi medallarni "ko'rildi" deb belgilash
class AchievementsApi {
  AchievementsApi._();

  static Dio get _dio => sl<Dio>();

  static Future<Map<String, dynamic>> list() async {
    final res = await _dio.get('${Constants.baseUrl}/func_student/achievements/');
    return asMap(res.data);
  }

  static Future<void> claimAll() async {
    await _dio.post('${Constants.baseUrl}/func_student/achievements/claim/', data: {'all': true});
  }
}
