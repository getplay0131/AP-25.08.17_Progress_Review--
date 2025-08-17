// ============================================================================
// File: models/user_provider.dart
// 역할(Role): 사용자 프로필 전역 상태 관리 (로드, 업데이트, 구매금액 누적, 영속화)
// 중요도(Importance): ★★★★☆ (주문 시 할인/배송비 계산 및 개인화 데이터 중앙 관리)
// 흐름(Flow): load(초기화) -> updateProfile -> addSpent(주문완료시) -> _persist -> notify
// 설계 메모:
//   - UserProfile 객체 래핑으로 상태 변경 추적 및 알림 제공
//   - 주문 완료 시 addSpent()로 누적 금액 증가 -> 등급 자동 업데이트
//   - SharedPreferences 통한 간단 JSON 영속화
// ============================================================================
import 'package:flutter/material.dart';
import 'package:review_project2_shopping/models/user_profile.dart';
import 'package:review_project2_shopping/utils/shared_prefs_util.dart';

class UserProvider extends ChangeNotifier {
  // ========================================================================
  // 내부 상태 필드
  // ========================================================================
  UserProfile _profile = UserProfile(); // 내부 프로필 객체 (외부 직접 수정 차단)
  bool _loaded = false; // 초기 로드 완료 플래그 (중복 로드 방지)

  // ========================================================================
  // 읽기 전용 접근자 (외부에서 안전한 접근 제공)
  // ========================================================================
  UserProfile get profile => _profile; // 프로필 데이터 조회용
  bool get isLoaded => _loaded; // 로딩 상태 확인용

  // ========================================================================
  // 초기 로드: SharedPreferences에서 저장된 프로필 복원
  // 앱 시작 시 main.dart에서 호출되어 이전 프로필 데이터 복구
  // ========================================================================
  Future<void> load() async {
    if (_loaded) return; // 중복 로드 방지 (이미 로드된 경우 스킵)

    try {
      // SharedPreferences에서 JSON 문자열 형태로 저장된 프로필 로드
      final jsonStr = await SharedPrefsUtil.loadString('user_profile');
      if (jsonStr != null && jsonStr.isNotEmpty) {
        _profile = UserProfile.fromJsonString(jsonStr);
      }
    } catch (e) {
      // 로드 실패 시 기본 프로필 유지 (앱 크래시 방지)
      debugPrint('UserProfile 로드 실패: $e');
      _profile = UserProfile(); // 빈 프로필로 초기화
    }

    _loaded = true; // 로드 완료 플래그 설정
    notifyListeners(); // UI 업데이트 알림
  }

  // ========================================================================
  // 프로필 정보 업데이트 (부분 수정 지원)
  // 주문 화면에서 사용자 정보 입력/수정 시 호출
  // ========================================================================
  Future<void> updateProfile({
    String? name,
    String? phone,
    String? address,
  }) async {
    // UserProfile의 부분 업데이트 메서드 활용
    _profile.updateProfile(newName: name, newPhone: phone, newAddress: address);

    await _persist(); // 변경사항 즉시 저장
    notifyListeners(); // UI 업데이트 알림 (프로필 화면 등 반영)
  }

  // ========================================================================
  // 구매 금액 누적 (주문 완료 시 호출) -> 등급 자동 재계산
  // OrderScreen에서 결제 완료 후 호출되어 사용자 등급 업데이트
  // ========================================================================
  Future<void> addSpent(int amount) async {
    if (amount <= 0) return; // 유효하지 않은 금액은 무시

    _profile.addSpent(amount); // UserProfile의 누적 금액 증가
    await _persist(); // 등급 변경사항 즉시 저장
    notifyListeners(); // UI 업데이트 (등급 표시 등 반영)
  }

  // ========================================================================
  // 전체 프로필 재설정 (개발/테스트용)
  // 개발 중 데이터 초기화나 로그아웃 기능 구현 시 활용
  // ========================================================================
  Future<void> resetProfile() async {
    _profile = UserProfile(); // 새로운 빈 프로필로 교체
    await _persist(); // 초기화 상태 저장
    notifyListeners(); // UI 업데이트
  }

  // ========================================================================
  // 내부 영속화: JSON 문자열로 SharedPreferences 저장
  // 모든 프로필 변경사항을 로컬 저장소에 동기화
  // ========================================================================
  Future<void> _persist() async {
    try {
      await SharedPrefsUtil.saveString(
        'user_profile',
        _profile.toJsonString(), // UserProfile을 JSON 문자열로 변환
      );
    } catch (e) {
      debugPrint('UserProfile 저장 실패: $e');
      // 저장 실패해도 앱 동작은 계속 (메모리상 데이터 유지)
    }
  }

  // ========================================================================
  // 등급 정보 조회 헬퍼 (UI에서 간편 접근)
  // 주문 화면이나 프로필 화면에서 등급 표시용
  // ========================================================================
  String get tierDisplayName {
    switch (_profile.tier) {
      case UserTier.bronze:
        return '브론즈';
      case UserTier.silver:
        return '실버';
      case UserTier.gold:
        return '골드';
    }
  }

  // ========================================================================
  // 다음 등급까지 필요한 구매 금액 계산
  // 프로필 화면에서 등급 업그레이드 유도 메시지 표시용
  // ========================================================================
  int get amountToNextTier {
    switch (_profile.tier) {
      case UserTier.bronze:
        return 100000 - _profile.totalSpent; // 실버까지 남은 금액
      case UserTier.silver:
        return 500000 - _profile.totalSpent; // 골드까지 남은 금액
      case UserTier.gold:
        return 0; // 최고 등급 (더 이상 업그레이드 없음)
    }
  }
}
