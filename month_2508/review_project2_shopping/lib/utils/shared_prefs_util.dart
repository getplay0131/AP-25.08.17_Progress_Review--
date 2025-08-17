// ============================================================================
// File: utils/shared_prefs_util.dart
// 역할(Role): SharedPreferences 래퍼 유틸리티 (문자열/리스트/JSON 영속화 헬퍼)
// 중요도(Importance): ★★★☆☆ (데이터 영속화 기반 / Provider 상태 복구 지원)
// 흐름(Flow): save/load 메서드 -> SharedPreferences 접근 -> encode/decode JSON
// 설계 메모:
//   - 예외 처리로 앱 크래시 방지 (null 반환/빈 배열 대체)
//   - JSON 직렬화 실패 시 graceful degradation
//   - 단순 인터페이스로 Provider 계층의 복잡성 최소화
// ============================================================================
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

class SharedPrefsUtil {
  // ------------------------------------------------------------------------
  // 문자열 리스트 저장/로드 (즐겨찾기 등)
  // ------------------------------------------------------------------------
  static Future<void> saveStringList(String key, List<String> values) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(key, values);
  }

  static Future<List<String>> loadStringList(String key) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(key) ?? [];
  }

  // ------------------------------------------------------------------------
  // 단일 문자열 저장/로드 (JSON 직렬화 결과 등)
  // ------------------------------------------------------------------------
  static Future<void> saveString(String key, String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, value);
  }

  static Future<String?> loadString(String key) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(key);
  }

  // ------------------------------------------------------------------------
  // JSON 인코딩/디코딩 (예외 안전 처리)
  // ------------------------------------------------------------------------
  static String? encodeJson(dynamic data) {
    try {
      return jsonEncode(data);
    } catch (e) {
      // 운영 환경에서는 로깅 서비스로 대체 고려
      return null;
    }
  }

  static dynamic decodeJson(String? jsonStr) {
    if (jsonStr == null) return null;
    try {
      return jsonDecode(jsonStr);
    } catch (e) {
      // JSON 파싱 실패 시 null 반환 (호출부에서 기본값 처리)
      return null;
    }
  }
}
