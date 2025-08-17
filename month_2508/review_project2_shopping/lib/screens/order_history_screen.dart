// ============================================================================
// File: screens/order_history_screen.dart
// 역할(Role): 사용자 주문 내역 목록 및 각 주문 상세(상품/주소/금액) 확인 화면
// 중요도(Importance): ★★★★☆ (구매 후 이력 확인 / 고객 신뢰 & CS 근거 데이터 제공)
// 흐름(Flow): Provider(OrderProvider) 구독 -> 역순 정렬 주문 리스트 -> ExpansionTile로 상세 확장
// 설계 메모:
//   - 최신 주문 우선 표시 (reversed.toList()로 시간 역순 정렬)
//   - ExpansionTile로 공간 효율적 상세 정보 제공
//   - 금액 계산은 Order 스냅샷 값 사용 (과거 정책 변경 영향 차단)
//   - 향후 확장: 주문 상태 필터, 날짜 범위 필터, 재주문 기능 추가 용이
// ============================================================================
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:review_project2_shopping/models/order_provider.dart';
import 'package:review_project2_shopping/models/order.dart';

class OrderHistoryScreen extends StatelessWidget {
  const OrderHistoryScreen({Key? key}) : super(key: key);

  // ========================================================================
  // 주문 상태 한글 변환 헬퍼 (enum -> 사용자 친화적 텍스트)
  // UI 표시를 위한 간단한 매핑 로직
  // ========================================================================
  String _statusText(OrderStatus status) {
    switch (status) {
      case OrderStatus.pending:
        return '결제 대기'; // 주문 생성됨, 결제 미완료
      case OrderStatus.paid:
        return '결제 완료'; // 결제 성공, 배송 준비중
      case OrderStatus.cancelled:
        return '주문 취소'; // 사용자/시스템 취소
    }
  }

  // ========================================================================
  // 할인 금액 계산 헬퍼 (스냅샷 데이터에서 역산)
  // Order 엔티티에 별도 discountValue 필드가 없어서 계산으로 추출
  // ========================================================================
  int _calculateDiscountAmount(Order order) {
    // 공식: 할인금액 = 상품금액 - (최종금액 - 배송비)
    final beforeShipping = order.finalAmount - order.shippingFee;
    return (order.subtotal - beforeShipping).clamp(0, order.subtotal);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // ========================================================================
      // AppBar: 간단한 타이틀과 뒤로가기 버튼
      // ========================================================================
      appBar: AppBar(
        title: Text(
          '주문 내역',
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: Colors.grey[800],
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: IconThemeData(color: Colors.grey[800]),
      ),

      backgroundColor: Colors.grey[50], // 전체적인 밝은 배경
      // ========================================================================
      // 메인 바디: OrderProvider 구독 -> 주문 목록 표시
      // Consumer로 주문 데이터 변경사항 실시간 반영
      // ========================================================================
      body: Consumer<OrderProvider>(
        builder: (context, orderProvider, _) {
          final orders = orderProvider.orders.reversed.toList(); // 최신순 정렬

          // ================================================================
          // 빈 상태 처리: 주문 내역이 없을 때 안내 메시지
          // ================================================================
          if (orders.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.receipt_long_outlined,
                    size: 80,
                    color: Colors.grey[400],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    '주문 내역이 없습니다',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w500,
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '상품을 주문하고 내역을 확인해보세요!',
                    style: TextStyle(fontSize: 14, color: Colors.grey[500]),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text('쇼핑하러 가기'),
                  ),
                ],
              ),
            );
          }

          // ================================================================
          // 주문 목록 표시: ListView.separated로 구분선과 함께 리스트 렌더링
          // ================================================================
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: orders.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12), // 카드 간격
            itemBuilder: (context, index) {
              final order = orders[index];
              final discountAmount = _calculateDiscountAmount(order);

              // =============================================================
              // 개별 주문 카드: ExpansionTile로 접을 수 있는 상세 정보
              // =============================================================
              return Card(
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ExpansionTile(
                  tilePadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  childrenPadding: const EdgeInsets.all(16),

                  // ========================================================
                  // 주문 요약 정보 (접힌 상태에서 보이는 부분)
                  // ========================================================
                  title: Text(
                    '주문번호: ${order.orderId}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '주문일: ${order.createdAt.toLocal().toString().split(' ')[0]}',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: order.status == OrderStatus.paid
                                    ? Colors.green[100]
                                    : order.status == OrderStatus.cancelled
                                    ? Colors.red[100]
                                    : Colors.orange[100],
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                _statusText(order.status),
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: order.status == OrderStatus.paid
                                      ? Colors.green[700]
                                      : order.status == OrderStatus.cancelled
                                      ? Colors.red[700]
                                      : Colors.orange[700],
                                ),
                              ),
                            ),
                            Text(
                              '₩${order.finalAmount}',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.green,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // ========================================================
                  // 주문 상세 정보 (펼친 상태에서 보이는 부분)
                  // ========================================================
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ============================================
                        // 주문 상품 목록 섹션
                        // ============================================
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.blue[50],
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            '📦 주문 상품',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),

                        // 개별 상품 목록 표시
                        ...order.items.map(
                          (item) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              children: [
                                // 상품명 (좌측, 확장 가능)
                                Expanded(
                                  flex: 3,
                                  child: Text(
                                    item.productName,
                                    style: const TextStyle(fontSize: 14),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                // 수량 (중앙)
                                Expanded(
                                  flex: 1,
                                  child: Text(
                                    'x${item.quantity}',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey[600],
                                    ),
                                  ),
                                ),
                                // 라인 총액 (우측)
                                Expanded(
                                  flex: 1,
                                  child: Text(
                                    '₩${item.lineTotal}',
                                    textAlign: TextAlign.right,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 16),
                        const Divider(),

                        // ============================================
                        // 배송 정보 섹션
                        // ============================================
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.green[50],
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            '🚚 배송 정보',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),

                        _buildInfoRow('수령인', order.buyerName),
                        _buildInfoRow('연락처', order.buyerPhone),
                        _buildInfoRow('배송지', order.buyerAddress),

                        const SizedBox(height: 16),
                        const Divider(),

                        // ============================================
                        // 결제 정보 섹션
                        // ============================================
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.orange[50],
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            '💳 결제 정보',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),

                        // 상품 금액
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('상품 금액'),
                            Text('₩${order.subtotal}'),
                          ],
                        ),

                        // 할인 금액 (있는 경우만 표시)
                        if (discountAmount > 0) ...[
                          const SizedBox(height: 4),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '할인 (${(order.discountRate * 100).toStringAsFixed(0)}%)',
                                style: TextStyle(color: Colors.red[600]),
                              ),
                              Text(
                                '-₩$discountAmount',
                                style: TextStyle(color: Colors.red[600]),
                              ),
                            ],
                          ),
                        ],

                        // 배송비
                        const SizedBox(height: 4),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('배송비'),
                            Text(
                              order.shippingFee == 0
                                  ? '무료배송'
                                  : '₩${order.shippingFee}',
                            ),
                          ],
                        ),

                        const SizedBox(height: 8),
                        const Divider(),

                        // 최종 결제 금액 (강조)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              '최종 결제 금액',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              '₩${order.finalAmount}',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.green,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  // ========================================================================
  // 정보 행 빌더 헬퍼 위젯 (라벨: 값 형태의 일관된 표시)
  // 배송 정보 섹션에서 재사용되는 UI 패턴
  // ========================================================================
  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 60,
            child: Text(
              '$label:',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}
