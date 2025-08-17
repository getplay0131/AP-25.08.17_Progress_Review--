// ============================================================================
// File: models/product.dart
// 역할(Role): 상품 도메인 모델 정의 (재고/가격/카테고리/정보 갱신 로직 포함)
// 중요도(Importance): ★★★★☆ (주요 비즈니스 엔티티 - 다른 CartItem/OrderItem 변환 근간)
// 흐름(Flow):
//   - 필드 정의 -> 안전 Getter -> 비즈니스 메서드(계산/검증/변경) -> 비교/도우미
// 설계 메모(Design Notes):
//   - 필드 nullable: 외부/JSON 미완 데이터 수용, Getter 로 null-safe 접근 통일
//   - updateProductInfo / deleteProduct 로 상태 변경 허용 (Immutable 필요 시 copyWith 도입 고려)
//   - enum category 로 카테고리 안정적 표현
// ============================================================================

// ========================================================================
// 상품 카테고리 분류 enum (UI 필터/검색/표시에서 활용)
// 확장 시 새로운 카테고리 추가만으로 전체 시스템에 반영됨
// ========================================================================
enum category {
  ELECTRONICS, // 전자제품 - 스마트폰, 이어폰, 워치 등
  CLOTHING, // 의류 - 후드티, 재킷, 셔츠 등
  HOME, // 홈 - 캔들, 화분, 인테리어 소품 등
  BEAUTY, // 뷰티 - 립스틱, 화보집, 스킨케어 등
  SPORTS, // 스포츠 - 요가매트, 운동복, 피트니스 용품 등
  TOYS, // 장난감 - 퍼즐, 게임, 교육용품 등
}

class product {
  // ========================================================================
  // 원시 필드 (nullable) : 외부 데이터 소스의 결측 가능성 반영
  // JSON 파싱이나 외부 API 연동 시 일부 필드가 누락될 수 있음을 고려한 설계
  // ========================================================================
  String? productId; // 고유 식별자 (기본키 역할)
  String? productName; // 상품명 (사용자에게 표시되는 이름)
  String? imageUrl; // 대표 이미지 경로/URL (assets 또는 네트워크)
  int? price; // 단가 (원 단위)
  int? stock; // 재고 수량 (0이면 품절 처리)
  String? description; // 상품 설명 (상세 정보)
  category? categoryType; // 카테고리 분류

  // ========================================================================
  // 생성자: 모든 핵심 속성 필수(required)로 받음 (imageUrl만 선택)
  // 상품 생성 시 기본 정보는 반드시 제공되어야 함
  // ========================================================================
  product({
    required this.productId,
    required this.productName,
    required this.price,
    required this.stock,
    required this.description,
    required this.categoryType,
    this.imageUrl, // 이미지는 선택적 (나중에 추가 가능)
  });

  // ========================================================================
  // Null-Safe Getter: UI/로직에서 직접 필드 접근 대신 사용 권장
  // 일관된 기본값 제공으로 분기/NullCheck 제거 -> 코드 단순화
  // ========================================================================
  String get getProductId => productId ?? ''; // 빈 문자열로 안전 처리
  String get getProductName => productName ?? ''; // 상품명 없으면 빈 문자열
  int get getPrice => price ?? 0; // 가격 없으면 0원
  int get getStock => stock ?? 0; // 재고 없으면 0개 (품절)
  String get getDescription => description ?? ''; // 설명 없으면 빈 문자열
  String get getImageUrl => imageUrl ?? ''; // 이미지 없으면 빈 문자열
  category get getCategoryType =>
      categoryType ?? category.ELECTRONICS; // 기본 전자제품

  // ========================================================================
  // 비즈니스 로직: 금액 계산 / 재고 확인 / 재고 감소
  // 실제 쇼핑몰 로직에서 필요한 핵심 연산들
  // ========================================================================

  // 수량별 총 금액 계산 (장바구니/주문에서 활용)
  int calculateTotalPrice(int quantity) => (price ?? 0) * quantity;

  // 재고 충분 여부 확인 (장바구니 추가 전 검증)
  bool isInStock(int quantity) => (stock ?? 0) >= quantity;

  // 재고 차감 (주문 완료 시 호출 - 실제 재고 관리)
  void reduceStock(int quantity) {
    if (isInStock(quantity)) {
      stock = (stock ?? 0) - quantity; // 안전한 재고 감소
    } else {
      throw Exception('재고가 부족합니다. 요청: $quantity, 현재: ${stock ?? 0}');
    }
  }

  // ========================================================================
  // 정보 출력 (디버깅/로그용)
  // 개발 중 상품 정보 확인이나 디버깅 시 활용
  // ========================================================================
  String displayProductInfo() =>
      '상품ID: $getProductId, 상품명: $getProductName, 가격: $getPrice, '
      '재고: $getStock, 설명: $getDescription, 카테고리: ${getCategoryType.name}, '
      '이미지URL: $getImageUrl';

  // ========================================================================
  // 부분 갱신 (선택적 파라미터) : Null 전달 항목은 유지
  // 상품 정보 수정 시 변경할 필드만 전달하여 부분 업데이트 지원
  // ========================================================================
  void updateProductInfo({
    String? newId,
    String? newName,
    int? newPrice,
    int? newStock,
    String? newDescription,
    String? newImageUrl,
    category? newCategoryType,
  }) {
    if (newId != null) productId = newId;
    if (newName != null) productName = newName;
    if (newPrice != null) price = newPrice;
    if (newStock != null) stock = newStock;
    if (newDescription != null) description = newDescription;
    if (newImageUrl != null) imageUrl = newImageUrl;
    if (newCategoryType != null) categoryType = newCategoryType;
  }

  // ========================================================================
  // 소프트 삭제 개념: 내부 필드 초기화 (실제 삭제 대신 비활성화)
  // 데이터베이스의 소프트 삭제와 유사한 개념 (복구 가능성 고려)
  // ========================================================================
  void deleteProduct() {
    productId = null;
    productName = null;
    price = null;
    stock = null;
    description = null;
    imageUrl = null;
    categoryType = null;
  }

  // ========================================================================
  // 동등성 비교 (모든 속성 vs ID만 비교) : 캐싱/동기화 판단에 활용
  // 상품 정보 변경 감지나 중복 체크에 사용
  // ========================================================================

  // 전체 필드 기반 완전 동등성 검사
  bool isEqual(product other) =>
      getProductId == other.getProductId &&
      getProductName == other.getProductName &&
      getPrice == other.getPrice &&
      getStock == other.getStock &&
      getDescription == other.getDescription &&
      getImageUrl == other.getImageUrl &&
      getCategoryType == other.getCategoryType;

  // ID만으로 같은 상품인지 판단 (빠른 식별용)
  bool isSameId(product other) => getProductId == other.getProductId;

  // ========================================================================
  // 카테고리 단일 변경 (명시적 의도 표현)
  // 상품 분류 변경 시 실수 방지를 위한 전용 메서드
  // ========================================================================
  void setCategory(category cat) {
    categoryType = cat;
  }
}
