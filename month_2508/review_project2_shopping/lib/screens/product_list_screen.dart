// ============================================================================
// File: screens/product_list_screen.dart
// 역할(Role): 상품 리스트/검색/필터/좋아요/카테고리 기능 제공 (메인 진입 화면)
// 중요도(Importance): ★★★★★ (사용자 최초 상호작용 지점 / 탐색 → 상세/구매 전환 허브)
// 흐름(Flow): initState 초기목록 -> 다중 카테고리/가격/정렬 필터 -> GridView 렌더 -> 상세 이동
// 설계 메모:
//   - 다중 카테고리 선택으로 필터 유연성 증대
//   - 가격 범위 슬라이더로 직관적 필터링
//   - 정렬 옵션으로 사용자 맞춤 탐색 지원
//   - Shimmer 로딩 효과로 사용자 경험 개선
// ============================================================================
import 'package:flutter/material.dart';
import 'package:review_project2_shopping/models/cart_provider.dart';
import 'package:review_project2_shopping/models/product.dart';
import 'package:provider/provider.dart';
import 'package:review_project2_shopping/models/favorite_provider.dart';
import 'package:shimmer/shimmer.dart';

// 정렬 옵션 열거형
enum SortOption {
  name('이름순'),
  priceAsc('가격 낮은순'),
  priceDesc('가격 높은순'),
  stock('재고순'),
  popularity('인기순'); // 좋아요 수 기준

  const SortOption(this.displayName);
  final String displayName;
}

class ProductListScreen extends StatefulWidget {
  const ProductListScreen({Key? key}) : super(key: key);

  @override
  State<ProductListScreen> createState() => _ProductListScreenState();
}

class _ProductListScreenState extends State<ProductListScreen> {
  // ------------------------------ 카테고리 한/영 매핑 ------------------------------
  final Map<category, String> categoryKor = {
    category.ELECTRONICS: '전자제품',
    category.CLOTHING: '의류',
    category.HOME: '홈',
    category.BEAUTY: '뷰티',
    category.SPORTS: '스포츠',
    category.TOYS: '장난감',
  };

  // ------------------------------ 상태 필드 ------------------------------
  List<product> productList = []; // 전체 상품 원본
  List<product> filteredList = []; // 현재 필터된 결과
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _searchController = TextEditingController();
  String _errorMessage = ''; // 검색 에러 메시지

  // 다중 카테고리 선택
  Set<category> selectedCategories = {}; // 빈 Set = 전체 선택

  // 가격 범위 필터
  RangeValues _priceRange = const RangeValues(0, 50000);
  final double _minPrice = 0;
  final double _maxPrice = 50000;

  // 정렬 옵션
  SortOption _currentSort = SortOption.name;

  bool showFavoritesOnly = false; // 좋아요 필터 여부
  bool _isLoading = false; // 로딩 상태

  // 임시 상품 (null ID 대비 안전장치)
  product tempProduct = product(
    productId: '000',
    productName: '임시 상품',
    price: 0,
    stock: 0,
    description: '임시 상품 설명',
    categoryType: category.ELECTRONICS,
  );

  // 다양한 카테고리와 가격대의 상품들로 확장 - 각기 다른 이미지 사용
  final List<product> initialProducts = [
    // 전자제품
    product(
      productId: '001',
      productName: '갤럭시 월페이퍼',
      price: 15000,
      stock: 50,
      description: '고화질 갤럭시 테마 배경화면',
      categoryType: category.ELECTRONICS,
      imageUrl:
          'assets/imgs/chuu-loona-for-galaxy-store-wallpaper-71439_w635.webp',
    ),
    product(
      productId: '008',
      productName: '무선 이어폰',
      price: 89000,
      stock: 25,
      description: '고음질 블루투스 무선 이어폰',
      categoryType: category.ELECTRONICS,
      imageUrl: 'assets/imgs/402ca72d54bbd4d0d3968f4042d1a3590446ada5.jpg',
    ),
    product(
      productId: '009',
      productName: '스마트워치',
      price: 45000,
      stock: 15,
      description: '건강 관리 스마트워치',
      categoryType: category.ELECTRONICS,
      imageUrl: 'assets/imgs/66cbeee9e3b27363073aedc4512fe6a6.jpg',
    ),

    // 뷰티
    product(
      productId: '002',
      productName: '뷰티 화보집',
      price: 25000,
      stock: 30,
      description: '박보영 맥심 화보 컬렉션',
      categoryType: category.BEAUTY,
      imageUrl: 'assets/imgs/Seul_박보영_맥심27.jpg',
    ),
    product(
      productId: '003',
      productName: '포카리 컬렉션 01',
      price: 12000,
      stock: 20,
      description: '츄 포카리 광고 사진집',
      categoryType: category.BEAUTY,
      imageUrl: 'assets/imgs/Seul_포카리BH_츄01.jpg',
    ),
    product(
      productId: '004',
      productName: '포카리 컬렉션 03',
      price: 12000,
      stock: 25,
      description: '츄 포카리 스페셜 에디션',
      categoryType: category.BEAUTY,
      imageUrl: 'assets/imgs/Seul_포카리BH_츄03.jpg',
    ),
    product(
      productId: '010',
      productName: '프리미엄 립스틱',
      price: 32000,
      stock: 40,
      description: '고급 매트 립스틱',
      categoryType: category.BEAUTY,
      imageUrl: 'assets/imgs/Seul_박보영_맥심21.jpg',
    ),

    // 스포츠
    product(
      productId: '005',
      productName: '포카리 컬렉션 06',
      price: 13500,
      stock: 18,
      description: '츄 포카리 리미티드 에디션',
      categoryType: category.SPORTS,
      imageUrl: 'assets/imgs/Seul_포카리BH_츄06.jpg',
    ),
    product(
      productId: '006',
      productName: '포카리 컬렉션 11',
      price: 14000,
      stock: 22,
      description: '츄 포카리 프리미엄 컬렉션',
      categoryType: category.SPORTS,
      imageUrl: 'assets/imgs/Seul_포카리BH_츄11.jpg',
    ),
    product(
      productId: '007',
      productName: '포카리 컬렉션 12',
      price: 14500,
      stock: 15,
      description: '츄 포카리 파이널 에디션',
      categoryType: category.SPORTS,
      imageUrl: 'assets/imgs/Seul_포카리BH_츄12.jpg',
    ),
    product(
      productId: '011',
      productName: '프로 요가매트',
      price: 28000,
      stock: 35,
      description: '친환경 고급 요가매트',
      categoryType: category.SPORTS,
      imageUrl: 'assets/imgs/Seul_포카리BH_츄14.jpg',
    ),

    // 의류
    product(
      productId: '012',
      productName: '캐주얼 후드티',
      price: 39000,
      stock: 28,
      description: '편안한 일상 후드티',
      categoryType: category.CLOTHING,
      imageUrl: 'assets/imgs/desktop-wallpaper-iu-aiyu-iu-korean-thumbnail.jpg',
    ),
    product(
      productId: '013',
      productName: '데님 재킷',
      price: 65000,
      stock: 12,
      description: '빈티지 스타일 데님 재킷',
      categoryType: category.CLOTHING,
      imageUrl: 'assets/imgs/9954DA505D25EA541A.jpg',
    ),

    // 홈
    product(
      productId: '014',
      productName: '아로마 캔들',
      price: 18000,
      stock: 45,
      description: '릴렉싱 아로마 캔들',
      categoryType: category.HOME,
      imageUrl: 'assets/imgs/99B94D455D25EA461B.jpg',
    ),
    product(
      productId: '015',
      productName: '미니 화분',
      price: 8500,
      stock: 60,
      description: '인테리어 미니 다육식물',
      categoryType: category.HOME,
      imageUrl: 'assets/imgs/m_20200316013238_tuvglfxp.jpg',
    ),

    // 장난감
    product(
      productId: '016',
      productName: '퍼즐 게임',
      price: 22000,
      stock: 30,
      description: '1000피스 직소퍼즐',
      categoryType: category.TOYS,
      imageUrl: 'assets/imgs/m_20200316013240_fahsrvgg.jpg',
    ),
  ];

  // ------------------------------ 라이프사이클 ------------------------------
  @override
  void initState() {
    super.initState();
    productList.addAll(initialProducts);
    filteredList = List.from(productList);
    _simulateInitialLoading();
  }

  // 초기 로딩 시뮬레이션 (Shimmer 효과 시연)
  void _simulateInitialLoading() async {
    setState(() => _isLoading = true);
    await Future.delayed(const Duration(milliseconds: 800)); // 0.8초 로딩
    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  // ------------------------------ 검증 로직 ------------------------------
  bool validateSearch(String keyword) => keyword.trim().length >= 2;

  // ------------------------------ 필터링 및 정렬 로직 ------------------------------
  void _applyFiltersAndSort() {
    List<product> result = List.from(productList);

    // 1. 카테고리 필터 (다중 선택)
    if (selectedCategories.isNotEmpty) {
      result = result
          .where((p) => selectedCategories.contains(p.categoryType))
          .toList();
    }

    // 2. 가격 범위 필터
    result = result
        .where(
          (p) =>
              p.getPrice >= _priceRange.start && p.getPrice <= _priceRange.end,
        )
        .toList();

    // 3. 검색 키워드 필터
    final keyword = _searchController.text.trim();
    if (keyword.isNotEmpty && validateSearch(keyword)) {
      final kwLower = keyword.toLowerCase();
      result = result.where((p) {
        final name = p.getProductName.toLowerCase();
        final desc = p.getDescription.toLowerCase();
        final priceStr = p.getPrice.toString();
        final categoryEng = p.getCategoryType.name.toLowerCase();
        final categoryKorStr = categoryKor[p.categoryType] ?? '';
        return name.contains(kwLower) ||
            desc.contains(kwLower) ||
            priceStr.contains(kwLower) ||
            categoryEng.contains(kwLower) ||
            categoryKorStr.contains(keyword);
      }).toList();
    }

    // 4. 좋아요 필터
    if (showFavoritesOnly) {
      final favoriteProvider = Provider.of<FavoriteProvider>(
        context,
        listen: false,
      );
      result = result
          .where((p) => favoriteProvider.isFavorite(p.getProductId))
          .toList();
    }

    // 5. 정렬 적용
    _sortProducts(result);

    setState(() {
      filteredList = result;
      _errorMessage = keyword.isNotEmpty && !validateSearch(keyword)
          ? '검색어를 2글자 이상 입력해주세요.'
          : '';
    });
  }

  void _sortProducts(List<product> products) {
    switch (_currentSort) {
      case SortOption.name:
        products.sort((a, b) => a.getProductName.compareTo(b.getProductName));
        break;
      case SortOption.priceAsc:
        products.sort((a, b) => a.getPrice.compareTo(b.getPrice));
        break;
      case SortOption.priceDesc:
        products.sort((a, b) => b.getPrice.compareTo(a.getPrice));
        break;
      case SortOption.stock:
        products.sort((a, b) => b.getStock.compareTo(a.getStock));
        break;
      case SortOption.popularity:
        // 좋아요 수 기준 정렬 (임시로 이름 역순)
        products.sort((a, b) => b.getProductName.compareTo(a.getProductName));
        break;
    }
  }

  // ------------------------------ 검색 실행 ------------------------------
  void performSearch() {
    _applyFiltersAndSort();
    if (filteredList.isEmpty && _searchController.text.trim().isNotEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('검색 결과가 없습니다.')));
    }
  }

  // ------------------------------ Shimmer 로딩 위젯 ------------------------------
  Widget _buildShimmerGrid() {
    return GridView.builder(
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.75,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: 6, // 적당한 수의 스켈레톤
      itemBuilder: (context, index) => Shimmer.fromColors(
        baseColor: Colors.grey[300]!,
        highlightColor: Colors.grey[100]!,
        child: Card(
          margin: const EdgeInsets.all(4),
          child: Column(
            children: [
              Expanded(
                flex: 3,
                child: Container(width: double.infinity, color: Colors.white),
              ),
              Expanded(
                flex: 2,
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Column(
                    children: [
                      Container(
                        width: double.infinity,
                        height: 16,
                        color: Colors.white,
                      ),
                      const SizedBox(height: 8),
                      Container(width: 60, height: 12, color: Colors.white),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ------------------------------ 검색 Form ------------------------------
  Widget _buildSearchForm() => Form(
    key: _formKey,
    child: Container(
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextFormField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: '상품 검색 (이름, 설명, 가격, 카테고리)',
                prefixIcon: Icon(Icons.search, color: Colors.grey[600]),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
              ),
              onFieldSubmitted: (_) => performSearch(),
            ),
          ),
          Container(
            margin: const EdgeInsets.only(right: 8),
            child: ElevatedButton(
              onPressed: performSearch,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
              ),
              child: const Text('검색'),
            ),
          ),
        ],
      ),
    ),
  );

  // ------------------------------ 상세 화면 이동 ------------------------------
  void navigateToProductContentScreen(product selectedProduct) =>
      Navigator.pushNamed(
        context,
        '/productContent',
        arguments: {'product': selectedProduct},
      );

  // ------------------------------ 다중 카테고리 Chip 빌더 ------------------------------
  Widget _buildMultiCategoryChips() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text(
        '카테고리 선택 (다중 선택 가능)',
        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
      ),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          // 전체 선택/해제 버튼
          FilterChip(
            label: Text(
              '전체 ${selectedCategories.isEmpty ? '선택' : '해제'}',
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
            selected: selectedCategories.isEmpty,
            backgroundColor: Colors.blue[50],
            selectedColor: Colors.blue[100],
            onSelected: (selected) {
              setState(() {
                if (selectedCategories.isEmpty) {
                  selectedCategories.addAll(category.values);
                } else {
                  selectedCategories.clear();
                }
                _applyFiltersAndSort();
              });
            },
          ),
          // 개별 카테고리 선택
          ...category.values.map(
            (cat) => FilterChip(
              label: Text(categoryKor[cat]!),
              selected: selectedCategories.contains(cat),
              backgroundColor: Colors.grey[100],
              selectedColor: Colors.blue[100],
              checkmarkColor: Colors.blue[700],
              onSelected: (selected) {
                setState(() {
                  if (selected) {
                    selectedCategories.add(cat);
                  } else {
                    selectedCategories.remove(cat);
                  }
                  _applyFiltersAndSort();
                });
              },
            ),
          ),
        ],
      ),
    ],
  );

  // ------------------------------ 가격 범위 슬라이더 빌더 ------------------------------
  Widget _buildPriceRangeSlider() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            '가격 범위',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          Text(
            '₩${_priceRange.start.round()} - ₩${_priceRange.end.round()}',
            style: TextStyle(
              color: Colors.blue[700],
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
      const SizedBox(height: 8),
      SliderTheme(
        data: SliderTheme.of(context).copyWith(
          activeTrackColor: Colors.blue[300],
          inactiveTrackColor: Colors.grey[300],
          thumbColor: Colors.blue,
          overlayColor: Colors.blue.withOpacity(0.2),
          valueIndicatorColor: Colors.blue,
          rangeValueIndicatorShape:
              const PaddleRangeSliderValueIndicatorShape(),
        ),
        child: RangeSlider(
          values: _priceRange,
          min: _minPrice,
          max: _maxPrice,
          divisions: 50,
          labels: RangeLabels(
            '₩${_priceRange.start.round()}',
            '₩${_priceRange.end.round()}',
          ),
          onChanged: (values) {
            setState(() => _priceRange = values);
          },
          onChangeEnd: (values) {
            _applyFiltersAndSort();
          },
        ),
      ),
    ],
  );

  // ------------------------------ 좋아요 필터 빌더 ------------------------------
  Widget _buildFavoriteFilter() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(
      color: showFavoritesOnly ? Colors.red[50] : Colors.grey[100],
      borderRadius: BorderRadius.circular(8),
      border: Border.all(
        color: showFavoritesOnly ? Colors.red[200]! : Colors.grey[300]!,
      ),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.favorite,
          color: showFavoritesOnly ? Colors.red : Colors.grey[600],
          size: 20,
        ),
        const SizedBox(width: 8),
        Text(
          '좋아요한 상품만 보기',
          style: TextStyle(
            color: showFavoritesOnly ? Colors.red[700] : Colors.grey[700],
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(width: 8),
        Switch(
          value: showFavoritesOnly,
          onChanged: (value) {
            setState(() {
              showFavoritesOnly = value;
              _applyFiltersAndSort();
            });
          },
          activeColor: Colors.red,
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
      ],
    ),
  );

  // ------------------------------ 빈 상태 위젯 빌더 ------------------------------
  Widget _buildEmptyState() => Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.search_off, size: 80, color: Colors.grey[400]),
        const SizedBox(height: 16),
        Text(
          '검색 결과가 없습니다',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.grey[600],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          '다른 검색어나 필터를 시도해보세요',
          style: TextStyle(fontSize: 14, color: Colors.grey[500]),
        ),
        const SizedBox(height: 24),
        ElevatedButton(
          onPressed: () {
            setState(() {
              _searchController.clear();
              selectedCategories.clear();
              _priceRange = RangeValues(_minPrice, _maxPrice);
              showFavoritesOnly = false;
              _applyFiltersAndSort();
            });
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.blue,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          child: const Text('필터 초기화'),
        ),
      ],
    ),
  );

  // ------------------------------ 상품 그리드 빌더 ------------------------------
  Widget _buildProductGrid() => Consumer<FavoriteProvider>(
    builder: (context, favoriteProvider, child) {
      return GridView.builder(
        padding: const EdgeInsets.all(16),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          childAspectRatio: 0.7,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
        ),
        itemCount: filteredList.length,
        itemBuilder: (context, index) {
          final item = filteredList[index];
          final isFav = favoriteProvider.isFavorite(item.getProductId);

          return Card(
            elevation: 4,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => navigateToProductContentScreen(item),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 상품 이미지 영역
                  Expanded(
                    flex: 3,
                    child: Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(16),
                        ),
                        color: Colors.grey[200],
                      ),
                      child: Stack(
                        children: [
                          ClipRRect(
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(16),
                            ),
                            child: item.getImageUrl.isNotEmpty
                                ? Image.asset(
                                    item.getImageUrl,
                                    fit: BoxFit.cover,
                                    width: double.infinity,
                                    height: double.infinity,
                                    errorBuilder: (context, error, stackTrace) {
                                      return Center(
                                        child: Icon(
                                          Icons.image_not_supported,
                                          color: Colors.grey[400],
                                          size: 40,
                                        ),
                                      );
                                    },
                                  )
                                : Center(
                                    child: Icon(
                                      Icons.image,
                                      color: Colors.grey[400],
                                      size: 40,
                                    ),
                                  ),
                          ),
                          // 좋아요 버튼 (우상단)
                          Positioned(
                            top: 8,
                            right: 8,
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.9),
                                shape: BoxShape.circle,
                              ),
                              child: IconButton(
                                icon: Icon(
                                  isFav
                                      ? Icons.favorite
                                      : Icons.favorite_border,
                                  color: isFav ? Colors.red : Colors.grey[600],
                                  size: 20,
                                ),
                                onPressed: () {
                                  favoriteProvider.toggleFavorite(
                                    item.getProductId,
                                  );
                                  if (showFavoritesOnly) {
                                    _applyFiltersAndSort();
                                  }
                                },
                              ),
                            ),
                          ),
                          // 카테고리 태그 (좌상단)
                          Positioned(
                            top: 8,
                            left: 8,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.blue.withOpacity(0.9),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                categoryKor[item.categoryType] ?? '',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // 상품 정보 영역
                  Expanded(
                    flex: 2,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.getProductName,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                item.getDescription,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[600],
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '₩${item.getPrice}',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.green,
                                ),
                              ),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    '재고: ${item.getStock}개',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: item.getStock > 10
                                          ? Colors.blue[600]
                                          : Colors.orange[600],
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  if (item.getStock <= 10)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.orange[100],
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        '품절임박',
                                        style: TextStyle(
                                          fontSize: 9,
                                          color: Colors.orange[700],
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );

  // ------------------------------ Build ------------------------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: Text(
          '상품 목록',
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: Colors.grey[800],
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        actions: [
          // 정렬 옵션 버튼
          PopupMenuButton<SortOption>(
            icon: Icon(Icons.sort, color: Colors.grey[700]),
            onSelected: (SortOption option) {
              setState(() => _currentSort = option);
              _applyFiltersAndSort();
            },
            itemBuilder: (context) => SortOption.values
                .map(
                  (option) => PopupMenuItem(
                    value: option,
                    child: Row(
                      children: [
                        Icon(
                          _currentSort == option ? Icons.check : Icons.sort,
                          size: 20,
                          color: _currentSort == option
                              ? Colors.blue
                              : Colors.grey,
                        ),
                        const SizedBox(width: 8),
                        Text(option.displayName),
                      ],
                    ),
                  ),
                )
                .toList(),
          ),
          // 주문 내역 이동
          IconButton(
            tooltip: '주문 내역',
            icon: Icon(Icons.receipt_long, color: Colors.grey[700]),
            onPressed: () => Navigator.pushNamed(context, '/orders'),
          ),
          // 장바구니
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Consumer<CartProvider>(
              builder: (context, cart, child) => Badge(
                label: Text("${cart.itemCount}"),
                backgroundColor: Colors.red,
                child: IconButton(
                  icon: Icon(
                    Icons.shopping_cart_outlined,
                    color: Colors.grey[700],
                  ),
                  onPressed: () => Navigator.pushNamed(context, '/cart'),
                ),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // 검색 및 필터 섹션
          Container(
            color: Colors.white,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 검색바
                _buildSearchForm(),
                const SizedBox(height: 16),
                // 다중 카테고리 선택
                _buildMultiCategoryChips(),
                const SizedBox(height: 16),
                // 가격 범위 슬라이더
                _buildPriceRangeSlider(),
                const SizedBox(height: 8),
                // 좋아요 필터
                _buildFavoriteFilter(),
                if (_errorMessage.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      _errorMessage,
                      style: const TextStyle(color: Colors.red),
                    ),
                  ),
              ],
            ),
          ),
          // 상품 목록
          Expanded(
            child: _isLoading
                ? _buildShimmerGrid()
                : filteredList.isEmpty
                ? _buildEmptyState()
                : _buildProductGrid(),
          ),
        ],
      ),
    );
  }
}
