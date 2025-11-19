import 'package:flutter/material.dart';
import '/services/localization/applocalizations.dart';

class SearchPage extends StatefulWidget {
  const SearchPage({Key? key}) : super(key: key);

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage>
    with TickerProviderStateMixin {
  final _searchController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  String _query = '';
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this); // 3 tab

    _searchController.addListener(() {
      if (mounted) {
        setState(() {
          _query = _searchController.text;
        });
      }
    });

    _tabController.addListener(() {
      if (mounted) {
        setState(() {
          // Rebuild
        });
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _focusNode.dispose();
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isLightMode = theme.brightness == Brightness.light;
    final Color searchBarColor = isLightMode
        ? Colors.white.withOpacity(0.95)
        : Colors.white.withOpacity(0.05);

    final double screenWidth = MediaQuery.of(context).size.width;
    final double tabWidth = (screenWidth - 32.0 - 4.0) / 3;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            // --- 1. THANH TÌM KIẾM ---
            Padding(
              padding: const EdgeInsets.fromLTRB(16.0, 12.0, 16.0, 12.0),
              child: TextField(
                controller: _searchController,
                focusNode: _focusNode,
                textInputAction: TextInputAction.search,
                onSubmitted: (value) {
                  print('Bắt đầu tìm kiếm: $value');
                  _focusNode.unfocus();
                },
                decoration: InputDecoration(
                  hintText: localizations.translate('searchHint'), // 
                  hintStyle: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onSurfaceVariant.withOpacity(0.7),
                  ),
                  prefixIcon: Icon(
                    Icons.search,
                    color: colorScheme.onSurfaceVariant.withOpacity(0.7),
                  ),
                  suffixIcon: _query.isNotEmpty
                      ? IconButton(
                    icon: const Icon(Icons.clear),
                    color: colorScheme.onSurfaceVariant.withOpacity(0.7),
                    onPressed: () {
                      _searchController.clear();
                      _focusNode.unfocus();
                    },
                  )
                      : null,
                  filled: true,
                  fillColor: searchBarColor,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(30.0),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(30.0),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(vertical: 12.0),
                ),
              ),
            ),

            // --- 2. THANH TAB (Dùng Stack/AnimatedPositioned) ---
            if (_query.isEmpty)
              Container(
                padding: const EdgeInsets.all(2.0),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceVariant.withOpacity(0.7),
                  borderRadius: BorderRadius.circular(30.0),
                ),
                margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                height: 50,
                child: Stack(
                  children: [
                    // "Viên thuốc" di chuyển
                    AnimatedPositioned(
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeInOut,
                      left: tabWidth * _tabController.index,
                      right: tabWidth * (2 - _tabController.index),
                      top: 0,
                      bottom: 0,
                      child: Container(
                        decoration: BoxDecoration(
                          color: colorScheme.primary,
                          borderRadius: BorderRadius.circular(30.0),
                        ),
                      ),
                    ),

                    // Hàng chứa văn bản (3 tab)
                    Row(
                      children: [
                        _buildAnimatedTabItem(context, localizations.translate('suggestions'), 0), // 
                        _buildAnimatedTabItem(context, localizations.translate('people'), 1), // 
                        _buildAnimatedTabItem(context, localizations.translate('hashtags'), 2), // 
                      ],
                    ),
                  ],
                ),
              ),

            // --- 3. KẾT QUẢ/GỢI Ý/NỘI DUNG TAB ---
            Expanded(
              child: _buildResultsOrSuggestions(),
            ),
          ],
        ),
      ),
    );
  }

  // Widget trợ giúp cho Tab Item
  Widget _buildAnimatedTabItem(BuildContext context, String text, int index) {
    final colorScheme = Theme.of(context).colorScheme;

    return Expanded(
      child: GestureDetector(
        onTap: () {
          _tabController.animateTo(index);
        },
        child: Container(
          color: Colors.transparent,
          alignment: Alignment.center,
          child: Text(
            text, // Đã được  khi gọi
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 14.0,
              color: _tabController.index == index
                  ? colorScheme.onPrimary
                  : colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }

  // Widget này quyết định hiển thị nội dung gì
  Widget _buildResultsOrSuggestions() {
    final localizations = AppLocalizations.of(context);

    if (_query.isNotEmpty) {
      // Hiển thị kết quả tìm kiếm trực tiếp
      return ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16.0),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8.0),
            child: Text(
              localizations.translate('resultsFor', {'query': _query}), // 
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          ListTile(
            title: Text('Kết quả 1 cho $_query'),
            onTap: () {},
          ),
        ],
      );
    }

    // Hiển thị nội dung của các tab
    return TabBarView(
      controller: _tabController,
      children: [
        _buildSuggestionsTab(),
        _buildPeopleTab(),
        _buildHashtagTab(),
      ],
    );
  }

  // --- Widget cho các tab (Placeholder) ---

  // Tab 1
  Widget _buildSuggestionsTab() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 48.0),
        child: Text(
          AppLocalizations.of(context).translate('startSearching'), // 
          style: TextStyle(color: Colors.grey),
        ),
      ),
    );
  }

  // Tab 2
  Widget _buildPeopleTab() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 48.0),
        child: Text(
          AppLocalizations.of(context).translate('people'), // 
          style: TextStyle(color: Colors.grey),
        ),
      ),
    );
  }

  // Tab 3
  Widget _buildHashtagTab() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 48.0),
        child: Text(
          AppLocalizations.of(context).translate('hashtags'), // 
          style: TextStyle(color: Colors.grey),
        ),
      ),
    );
  }
}