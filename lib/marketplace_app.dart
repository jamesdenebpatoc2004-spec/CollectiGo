import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'data/trade_repository.dart';

const _ink = Color(0xFF182A22);
const _paper = Color(0xFFF6F5F0);
const _green = Color(0xFF287457);

class MyApp extends StatelessWidget {
  MyApp({super.key, TradeRepository? repository})
    : repository = repository ?? DemoTradeRepository();

  final TradeRepository repository;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Collectigo',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: _paper,
        colorScheme: ColorScheme.fromSeed(
          seedColor: _green,
          surface: _paper,
          primary: _green,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: _paper,
          foregroundColor: _ink,
          surfaceTintColor: Colors.transparent,
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: Colors.white,
          indicatorColor: _green.withValues(alpha: 0.12),
          labelTextStyle: WidgetStateProperty.all(
            const TextStyle(fontWeight: FontWeight.w600, fontSize: 11),
          ),
        ),
      ),
      home: MarketplaceHome(repository: repository),
    );
  }
}

class MarketplaceHome extends StatefulWidget {
  const MarketplaceHome({super.key, required this.repository});

  final TradeRepository repository;

  @override
  State<MarketplaceHome> createState() => _MarketplaceHomeState();
}

class _MarketplaceHomeState extends State<MarketplaceHome> {
  int _selectedTab = 0;
  bool _isLoading = true;
  String? _loadError;
  List<TradeCard> _cards = [];
  List<TradeRequest> _requests = [];

  // Demo accounts: pick who you are from the avatar menu in the app bar.
  // Names must match the `seller` / `requester` / `owner` values in Firestore.
  static const _accounts = [
    'You',
    'Cardboard Castle',
    'Meeple Market',
    'Top Deck Trading',
    'Blue Mana Games',
  ];
  String _currentUser = _accounts.first;

  bool _owns(TradeCard card) => card.seller == _currentUser;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      final cards = await widget.repository.loadCards();
      final requests = await widget.repository.loadRequests();
      if (!mounted) return;
      setState(() {
        _cards = cards;
        _requests = requests;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = error is FirebaseException
            ? (error.message ?? 'Firestore could not load marketplace data.')
            : 'Could not load data: $error';
        _isLoading = false;
      });
    }
  }

  Future<void> _perform(Future<void> Function() operation) async {
    try {
      await operation();
      await _loadData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Your changes have been saved.')),
        );
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error is FirebaseException
                ? (error.message ?? 'Firestore could not save your changes.')
                : 'Could not save your changes: $error',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final titles = ['Collectigo', 'My requests', 'My inventory', 'Trade inbox'];
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 20,
        title: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: _green,
                borderRadius: BorderRadius.circular(11),
              ),
              child: const Icon(
                Icons.style_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titles[_selectedTab].toUpperCase(),
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.1,
                  ),
                ),
                Text(
                  '${widget.repository.isDemo ? 'DEMO' : 'LIVE'}  -  VIEWING AS ${_currentUser.toUpperCase()}',
                  style: TextStyle(
                    color: _ink.withValues(alpha: 0.52),
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Open trade inbox',
            onPressed: () => setState(() => _selectedTab = 3),
            icon: const Icon(Icons.notifications_none_rounded),
          ),
          PopupMenuButton<String>(
            tooltip: 'Switch demo account',
            onSelected: (user) {
              setState(() => _currentUser = user);
              _loadData();
            },
            itemBuilder: (context) => [
              for (final account in _accounts)
                CheckedPopupMenuItem<String>(
                  value: account,
                  checked: account == _currentUser,
                  child: Text(account),
                ),
            ],
            child: Padding(
              padding: const EdgeInsets.only(right: 16),
              child: CircleAvatar(
                radius: 17,
                backgroundColor: const Color(0xFFE7D8BF),
                child: Text(
                  _currentUser[0].toUpperCase(),
                  style: const TextStyle(
                    color: _ink,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _loadError != null
          ? _LoadError(message: _loadError!, onRetry: _loadData)
          : IndexedStack(
              index: _selectedTab,
              children: [
                _explorePage(),
                _requestsPage(),
                _inventoryPage(),
                _inboxPage(),
              ],
            ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedTab,
        onDestinationSelected: (index) => setState(() => _selectedTab = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.storefront_outlined),
            selectedIcon: Icon(Icons.storefront_rounded),
            label: 'Explore',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long_rounded),
            label: 'Requests',
          ),
          NavigationDestination(
            icon: Icon(Icons.collections_bookmark_outlined),
            selectedIcon: Icon(Icons.collections_bookmark_rounded),
            label: 'Inventory',
          ),
          NavigationDestination(
            icon: Icon(Icons.swap_horiz_rounded),
            selectedIcon: Icon(Icons.swap_horiz_rounded),
            label: 'Inbox',
          ),
        ],
      ),
    );
  }

  Widget _explorePage() {
    return _ExplorePage(
      cards: _cards,
      currentUser: _currentUser,
      onCardTap: _showCardDetails,
      onProposeTrade: _proposeTrade,
      onRefresh: _loadData,
    );
  }

  Widget _requestsPage() {
    final requests = _requests.where((request) => request.requester == _currentUser).toList();
    return _RequestListPage(
      requests: requests,
      emptyTitle: 'No requests sent yet',
      emptyMessage: 'Find a card you love and propose your first trade.',
      onAction: _updateStatus,
    );
  }

  Widget _inventoryPage() {
    final ownedCards = _cards.where(_owns).toList();
    return _InventoryPage(
      cards: ownedCards,
      currentUser: _currentUser,
      onAddListing: _addListing,
      onCardTap: _showCardDetails,
    );
  }

  Widget _inboxPage() {
    final requests = _requests.where((request) => request.owner == _currentUser).toList();
    return _RequestListPage(
      requests: requests,
      emptyTitle: 'Your inbox is quiet',
      emptyMessage: 'Trade offers from other collectors will show up here.',
      onAction: _updateStatus,
      isInbox: true,
    );
  }

  Future<void> _showCardDetails(TradeCard card) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.all(12),
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD8D8D2),
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: _CardArtwork(
                      card: card,
                      height: 190,
                      borderRadius: 20,
                    ),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _RarityPill(label: card.rarity),
                        const SizedBox(height: 10),
                        Text(
                          card.name,
                          style: const TextStyle(
                            color: _ink,
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            height: 1.1,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          card.setName,
                          style: const TextStyle(color: Colors.black54),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          '\$${card.price.toStringAsFixed(2)}',
                          style: const TextStyle(
                            color: _green,
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          'Listed by ${card.seller}',
                          style: const TextStyle(
                            color: Colors.black54,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _owns(card)
                      ? null
                      : () {
                          Navigator.pop(sheetContext);
                          _proposeTrade(card);
                        },
                  icon: const Icon(Icons.swap_horiz_rounded),
                  label: Text(
                    _owns(card) ? 'In your collection' : 'Propose a trade',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _proposeTrade(TradeCard card) async {
    final offeredItem = await _showOfferDialog(card);
    if (offeredItem == null || !mounted) return;

    await _perform(
      () => widget.repository.submitRequest(
        TradeRequest(
          id: '',
          cardName: card.name,
          setName: card.setName,
          offeredItem: offeredItem,
          requester: _currentUser,
          owner: card.seller,
          isIncoming: false,
          status: TradeStatus.pending,
          createdAt: DateTime.now(),
        ),
      ),
    );
    if (mounted) setState(() => _selectedTab = 1);
  }

  Future<String?> _showOfferDialog(TradeCard card) async {
    return showDialog<String>(
      context: context,
      builder: (_) => _OfferDialog(card: card),
    );
  }

  Future<void> _updateStatus(TradeRequest request, TradeStatus status) {
    return _perform(
      () => widget.repository.updateRequestStatus(request.id, status),
    );
  }

  Future<void> _addListing() async {
    final card = await _showListingDialog();
    if (card == null) return;
    await _perform(() => widget.repository.addListing(card));
  }

  Future<TradeCard?> _showListingDialog() async {
    return showDialog<TradeCard>(
      context: context,
      builder: (_) => _AddListingDialog(seller: _currentUser),
    );
  }
}

class _OfferDialog extends StatefulWidget {
  const _OfferDialog({required this.card});

  final TradeCard card;

  @override
  State<_OfferDialog> createState() => _OfferDialogState();
}

class _OfferDialogState extends State<_OfferDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Propose a trade'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('What would you offer for ${widget.card.name}?'),
          const SizedBox(height: 14),
          TextField(
            controller: _controller,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Your offer',
              hintText: 'e.g. Moonlit Mage + \$5',
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            final value = _controller.text.trim();
            if (value.isNotEmpty) Navigator.pop(context, value);
          },
          child: const Text('Send request'),
        ),
      ],
    );
  }
}

class _AddListingDialog extends StatefulWidget {
  const _AddListingDialog({required this.seller});

  final String seller;

  @override
  State<_AddListingDialog> createState() => _AddListingDialogState();
}

class _AddListingDialogState extends State<_AddListingDialog> {
  final _nameController = TextEditingController();
  final _setController = TextEditingController();
  final _priceController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _setController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  void _save() {
    final name = _nameController.text.trim();
    final setName = _setController.text.trim();
    final price = double.tryParse(_priceController.text.trim());
    if (name.isEmpty || setName.isEmpty || price == null || price < 0) return;
    Navigator.pop(
      context,
      TradeCard(
        id: '',
        name: name,
        setName: setName,
        rarity: 'Uncommon',
        price: price,
        category: 'Creature',
        seller: widget.seller,
        isOwned: true,
        isPublished: true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add a card to your inventory'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: 'Card name'),
            ),
            TextField(
              controller: _setController,
              decoration: const InputDecoration(labelText: 'Set name'),
            ),
            TextField(
              controller: _priceController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Estimated value',
                prefixText: '\$ ',
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _save, child: const Text('Save card')),
      ],
    );
  }
}

class _ExplorePage extends StatefulWidget {
  const _ExplorePage({
    required this.cards,
    required this.onCardTap,
    required this.onProposeTrade,
    required this.onRefresh,
    required this.currentUser,
  });

  final List<TradeCard> cards;
  final String currentUser;
  final ValueChanged<TradeCard> onCardTap;
  final ValueChanged<TradeCard> onProposeTrade;
  final Future<void> Function() onRefresh;

  @override
  State<_ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends State<_ExplorePage> {
  final _searchController = TextEditingController();
  String _category = 'All cards';
  final _categories = const ['All cards', 'Creatures', 'Spells', 'Relics'];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text.toLowerCase();
    final filteredCards = widget.cards.where((card) {
      final categoryMatches =
          _category == 'All cards' ||
          card.category.toLowerCase() ==
              _category.substring(0, _category.length - 1).toLowerCase();
      final queryMatches =
          card.name.toLowerCase().contains(query) ||
          card.setName.toLowerCase().contains(query) ||
          card.seller.toLowerCase().contains(query);
      return categoryMatches &&
          queryMatches &&
          (card.seller != widget.currentUser || card.isPublished);
    }).toList();

    return RefreshIndicator(
      onRefresh: widget.onRefresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          const Text(
            'Trade your way to\nyour next great pull.',
            style: TextStyle(
              color: _ink,
              fontSize: 30,
              height: 1.08,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.8,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Discover cards from collectors and local game stores.',
            style: TextStyle(color: Color(0xFF68736D), fontSize: 14),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _searchController,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Search cards, sets, or stores',
              prefixIcon: const Icon(Icons.search_rounded),
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 18),
          _StorefrontBanner(
            onTap: () => setState(() {
              _category = 'All cards';
              _searchController.text = 'Cardboard Castle';
            }),
          ),
          const SizedBox(height: 25),
          const _SectionHeader(title: 'Browse the floor', trailing: 'See all'),
          const SizedBox(height: 12),
          SizedBox(
            height: 38,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _categories.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final category = _categories[index];
                final selected = category == _category;
                return ChoiceChip(
                  label: Text(category),
                  selected: selected,
                  onSelected: (_) => setState(() => _category = category),
                  showCheckmark: false,
                  labelStyle: TextStyle(
                    color: selected ? Colors.white : _ink,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                  selectedColor: _green,
                  backgroundColor: Colors.white,
                  side: BorderSide.none,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 14),
          if (filteredCards.isEmpty)
            const _EmptyState(
              icon: Icons.search_off_rounded,
              title: 'No cards found',
              message: 'Try a different search or category.',
            )
          else
            _CardGrid(
              cards: filteredCards,
              currentUser: widget.currentUser,
              onCardTap: widget.onCardTap,
              onProposeTrade: widget.onProposeTrade,
            ),
          const SizedBox(height: 20),
          const _SectionHeader(
            title: 'Collectors are trading',
            trailing: 'Community',
          ),
          const SizedBox(height: 12),
          const _CommunityNote(),
        ],
      ),
    );
  }
}

class _StorefrontBanner extends StatelessWidget {
  const _StorefrontBanner({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: _ink,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: const Color(0xFFD9A45B),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(Icons.casino_rounded, color: _ink, size: 27),
            ),
            const SizedBox(width: 14),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "THIS WEEK'S STOREFRONT",
                    style: TextStyle(
                      color: Color(0xFFC9D8CF),
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Cardboard Castle',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    'Trade with a 4.9-star community favorite',
                    style: TextStyle(color: Color(0xFFD4DCD7), fontSize: 11),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_rounded, color: Colors.white),
          ],
        ),
      ),
    );
  }
}

class _CardGrid extends StatelessWidget {
  const _CardGrid({
    required this.cards,
    required this.currentUser,
    required this.onCardTap,
    required this.onProposeTrade,
  });

  final List<TradeCard> cards;
  final String currentUser;
  final ValueChanged<TradeCard> onCardTap;
  final ValueChanged<TradeCard> onProposeTrade;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: cards.length,
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 220,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.68,
      ),
      itemBuilder: (context, index) {
        final card = cards[index];
        return _CardTile(
          card: card,
          canTrade: card.seller != currentUser,
          onTap: () => onCardTap(card),
          onProposeTrade: () => onProposeTrade(card),
        );
      },
    );
  }
}

class _CardTile extends StatelessWidget {
  const _CardTile({
    required this.card,
    required this.canTrade,
    required this.onTap,
    required this.onProposeTrade,
  });

  final TradeCard card;
  final bool canTrade;
  final VoidCallback onTap;
  final VoidCallback onProposeTrade;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(9),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: _CardArtwork(card: card, borderRadius: 14),
                    ),
                    Positioned(
                      top: 8,
                      left: 8,
                      child: _RarityPill(label: card.rarity),
                    ),
                    if (canTrade)
                      Positioned(
                        right: 7,
                        bottom: 7,
                        child: Material(
                          color: Colors.white,
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: onProposeTrade,
                            child: const Padding(
                              padding: EdgeInsets.all(8),
                              child: Icon(
                                Icons.swap_horiz_rounded,
                                color: _green,
                                size: 19,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 9),
              Text(
                card.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _ink,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                card.setName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.black54, fontSize: 10),
              ),
              const SizedBox(height: 5),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '\$${card.price.toStringAsFixed(2)}',
                      style: const TextStyle(
                        color: _green,
                        fontWeight: FontWeight.w900,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  const Icon(Icons.verified_rounded, color: _green, size: 14),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CardArtwork extends StatelessWidget {
  const _CardArtwork({required this.card, this.height, this.borderRadius = 16});

  final TradeCard card;
  final double? height;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final colors = switch (card.category.toLowerCase()) {
      'spell' => const [Color(0xFF5C5B9A), Color(0xFFB798D1)],
      'relic' => const [Color(0xFFAC7540), Color(0xFFE8C67E)],
      _ => const [Color(0xFF387E69), Color(0xFF9AC98A)],
    };
    final icon = switch (card.category.toLowerCase()) {
      'spell' => Icons.auto_awesome_rounded,
      'relic' => Icons.diamond_rounded,
      _ => Icons.pets_rounded,
    };

    return Container(
      height: height,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -30,
            right: -15,
            child: Icon(
              Icons.circle,
              size: 115,
              color: Colors.white.withValues(alpha: 0.1),
            ),
          ),
          Positioned(
            bottom: 18,
            left: 14,
            right: 14,
            child: Icon(
              icon,
              size: height == null ? 68 : 100,
              color: Colors.white.withValues(alpha: 0.9),
              shadows: const [
                Shadow(
                  color: Color(0x55332613),
                  blurRadius: 12,
                  offset: Offset(0, 5),
                ),
              ],
            ),
          ),
          Positioned(
            left: 12,
            right: 12,
            top: 12,
            child: Text(
              card.name.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 9,
                letterSpacing: 1.1,
                fontWeight: FontWeight.w900,
                shadows: [Shadow(color: Colors.black45, blurRadius: 5)],
              ),
            ),
          ),
          Positioned(
            bottom: 8,
            right: 10,
            child: Text(
              card.setName.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.8),
                fontSize: 7,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.7,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RarityPill extends StatelessWidget {
  const _RarityPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Text(
          label.toUpperCase(),
          style: const TextStyle(
            color: _ink,
            fontSize: 8,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.4,
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.trailing});

  final String title;
  final String trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              color: _ink,
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        Text(
          trailing,
          style: const TextStyle(
            color: _green,
            fontSize: 11,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _CommunityNote extends StatelessWidget {
  const _CommunityNote();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFFE7EDE5),
        borderRadius: BorderRadius.circular(18),
      ),
      child: const Row(
        children: [
          Icon(Icons.groups_2_rounded, color: _green, size: 28),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'A collector-first marketplace. Every trade starts with a clear offer and ends with both sides in control.',
              style: TextStyle(
                color: _ink,
                height: 1.35,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RequestListPage extends StatelessWidget {
  const _RequestListPage({
    required this.requests,
    required this.emptyTitle,
    required this.emptyMessage,
    required this.onAction,
    this.isInbox = false,
  });

  final List<TradeRequest> requests;
  final String emptyTitle;
  final String emptyMessage;
  final Future<void> Function(TradeRequest, TradeStatus) onAction;
  final bool isInbox;

  @override
  Widget build(BuildContext context) {
    if (requests.isEmpty) {
      return _EmptyState(
        icon: isInbox
            ? Icons.mark_email_read_outlined
            : Icons.receipt_long_outlined,
        title: emptyTitle,
        message: emptyMessage,
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
      itemCount: requests.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final request = requests[index];
        return _TradeRequestCard(
          request: request,
          isInbox: isInbox,
          onAction: (status) => onAction(request, status),
        );
      },
    );
  }
}

class _TradeRequestCard extends StatelessWidget {
  const _TradeRequestCard({
    required this.request,
    required this.isInbox,
    required this.onAction,
  });

  final TradeRequest request;
  final bool isInbox;
  final ValueChanged<TradeStatus> onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  isInbox
                      ? 'OFFER FROM ${request.requester.toUpperCase()}'
                      : 'TRADE REQUEST',
                  style: const TextStyle(
                    color: _green,
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1,
                  ),
                ),
              ),
              _StatusPill(status: request.status),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            request.cardName,
            style: const TextStyle(
              color: _ink,
              fontSize: 19,
              fontWeight: FontWeight.w900,
            ),
          ),
          Text(
            '${request.setName}  -  ${isInbox ? 'Your card' : 'Requested from ${request.owner}'}',
            style: const TextStyle(color: Colors.black54, fontSize: 11),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _paper,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Row(
              children: [
                const Icon(Icons.swap_horiz_rounded, color: _green),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'OFFERED',
                        style: TextStyle(
                          color: Colors.black45,
                          fontSize: 8,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1,
                        ),
                      ),
                      Text(
                        request.offeredItem,
                        style: const TextStyle(
                          color: _ink,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (isInbox && request.status == TradeStatus.pending) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => onAction(TradeStatus.rejected),
                    child: const Text('Decline'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: () => onAction(TradeStatus.accepted),
                    child: const Text('Accept offer'),
                  ),
                ),
              ],
            ),
          ],
          if (isInbox && request.status == TradeStatus.accepted) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: FilledButton.tonal(
                onPressed: () => onAction(TradeStatus.complete),
                child: const Text('Mark trade complete'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.status});

  final TradeStatus status;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      TradeStatus.pending => ('Pending', const Color(0xFFAA7322)),
      TradeStatus.accepted => ('Accepted', _green),
      TradeStatus.rejected => ('Declined', const Color(0xFFAB5149)),
      TradeStatus.complete => ('Complete', const Color(0xFF516B91)),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _InventoryPage extends StatelessWidget {
  const _InventoryPage({
    required this.cards,
    required this.currentUser,
    required this.onAddListing,
    required this.onCardTap,
  });

  final List<TradeCard> cards;
  final String currentUser;
  final VoidCallback onAddListing;
  final ValueChanged<TradeCard> onCardTap;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
      children: [
        Row(
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Your collection',
                    style: TextStyle(
                      color: _ink,
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Text(
                    'Keep track of cards you can trade.',
                    style: TextStyle(color: Colors.black54, fontSize: 12),
                  ),
                ],
              ),
            ),
            FilledButton.icon(
              onPressed: onAddListing,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Add card'),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _ink,
            borderRadius: BorderRadius.circular(19),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.collections_bookmark_rounded,
                color: Color(0xFFD9A45B),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  '${cards.length} ${cards.length == 1 ? 'card' : 'cards'} in your trade binder',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: Colors.white70),
            ],
          ),
        ),
        const SizedBox(height: 18),
        if (cards.isEmpty)
          const _EmptyState(
            icon: Icons.add_card_rounded,
            title: 'Your binder is empty',
            message: 'Add a card to start building your trade inventory.',
          )
        else
          _CardGrid(
            cards: cards,
            currentUser: currentUser,
            onCardTap: onCardTap,
            onProposeTrade: (_) {},
          ),
      ],
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.icon,
    required this.title,
    required this.message,
    this.onRetry,
  });

  final IconData icon;
  final String title;
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 48),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 38, color: _green),
            const SizedBox(height: 10),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: _ink,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.black54, fontSize: 12),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 14),
              OutlinedButton(
                onPressed: onRetry,
                child: const Text('Try again'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return _EmptyState(
      icon: Icons.cloud_off_rounded,
      title: 'Could not load the marketplace',
      message: message,
      onRetry: onRetry,
    );
  }
}
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'data/trade_repository.dart';

const _ink = Color(0xFF182A22);
const _paper = Color(0xFFF6F5F0);
const _green = Color(0xFF287457);

class MyApp extends StatelessWidget {
  const MyApp({super.key, required this.repository});

  final TradeRepository repository;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Collectigo',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: _paper,
        colorScheme: ColorScheme.fromSeed(
          seedColor: _green,
          surface: _paper,
          primary: _green,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: _paper,
          foregroundColor: _ink,
          surfaceTintColor: Colors.transparent,
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: Colors.white,
          indicatorColor: _green.withValues(alpha: 0.12),
          labelTextStyle: WidgetStateProperty.all(
            const TextStyle(fontWeight: FontWeight.w600, fontSize: 11),
          ),
        ),
      ),
      home: MarketplaceHome(repository: repository),
    );
  }
}

class MarketplaceHome extends StatefulWidget {
  const MarketplaceHome({super.key, required this.repository});

  final TradeRepository repository;

  @override
  State<MarketplaceHome> createState() => _MarketplaceHomeState();
}

class _MarketplaceHomeState extends State<MarketplaceHome> {
  int _selectedTab = 0;
  bool _isLoading = true;
  String? _loadError;
  List<TradeCard> _cards = [];
  List<TradeRequest> _requests = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      final cards = await widget.repository.loadCards();
      final requests = await widget.repository.loadRequests();
      if (!mounted) return;
      setState(() {
        _cards = cards;
        _requests = requests;
        _isLoading = false;
      });
    } on FirebaseException catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError =
            error.message ?? 'Firestore could not load marketplace data.';
        _isLoading = false;
      });
    }
  }

  Future<void> _perform(Future<void> Function() operation) async {
    try {
      await operation();
      await _loadData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Saved')),
        );
      }
    } on FirebaseException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error.message ?? 'Firestore could not save your changes.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final titles = ['Collectigo', 'My requests', 'My inventory', 'Trade inbox'];
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 20,
        title: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: _green,
                borderRadius: BorderRadius.circular(11),
              ),
              child: const Icon(
                Icons.style_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titles[_selectedTab].toUpperCase(),
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.1,
                  ),
                ),
                Text(
                  'Community listings',
                  style: TextStyle(
                    color: _ink.withValues(alpha: 0.52),
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Open trade inbox',
            onPressed: () => setState(() => _selectedTab = 3),
            icon: const Icon(Icons.notifications_none_rounded),
          ),
          const Padding(
            padding: EdgeInsets.only(right: 16),
            child: CircleAvatar(
              radius: 17,
              backgroundColor: Color(0xFFE7D8BF),
              child: Text(
                'A',
                style: TextStyle(color: _ink, fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _loadError != null
          ? _LoadError(message: _loadError!, onRetry: _loadData)
          : IndexedStack(
              index: _selectedTab,
              children: [
                _explorePage(),
                _requestsPage(),
                _inventoryPage(),
                _inboxPage(),
              ],
            ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedTab,
        onDestinationSelected: (index) => setState(() => _selectedTab = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.grid_view_outlined),
            selectedIcon: Icon(Icons.grid_view_rounded),
            label: 'Explore',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long_rounded),
            label: 'Requests',
          ),
          NavigationDestination(
            icon: Icon(Icons.collections_bookmark_outlined),
            selectedIcon: Icon(Icons.collections_bookmark_rounded),
            label: 'Inventory',
          ),
          NavigationDestination(
            icon: Icon(Icons.swap_horiz_rounded),
            selectedIcon: Icon(Icons.swap_horiz_rounded),
            label: 'Inbox',
          ),
        ],
      ),
    );
  }

  Widget _explorePage() {
    return _ExplorePage(
      cards: _cards,
      onCardTap: _showCardDetails,
      onProposeTrade: _proposeTrade,
      onRefresh: _loadData,
    );
  }

  Widget _requestsPage() {
    final requests = _requests.where((request) => !request.isIncoming).toList();
    return _RequestListPage(
      requests: requests,
      emptyTitle: 'Nothing sent yet',
      emptyMessage: 'Browse a listing and send an offer when you find a match.',
      onAction: _updateStatus,
    );
  }

  Widget _inventoryPage() {
    final ownedCards = _cards.where((card) => card.isOwned).toList();
    return _InventoryPage(
      cards: ownedCards,
      onAddListing: _addListing,
      onCardTap: _showCardDetails,
    );
  }

  Widget _inboxPage() {
    final requests = _requests.where((request) => request.isIncoming).toList();
    return _RequestListPage(
      requests: requests,
      emptyTitle: 'Your inbox is quiet',
      emptyMessage: 'Trade offers from other collectors will show up here.',
      onAction: _updateStatus,
      isInbox: true,
    );
  }

  Future<void> _showCardDetails(TradeCard card) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.all(12),
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD8D8D2),
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: _CardArtwork(
                      card: card,
                      height: 190,
                      borderRadius: 20,
                    ),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _RarityPill(label: card.rarity),
                        const SizedBox(height: 10),
                        Text(
                          card.name,
                          style: const TextStyle(
                            color: _ink,
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            height: 1.1,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          card.setName,
                          style: const TextStyle(color: Colors.black54),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          '\$${card.price.toStringAsFixed(2)}',
                          style: const TextStyle(
                            color: _green,
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          'Listed by ${card.seller}',
                          style: const TextStyle(
                            color: Colors.black54,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: card.isOwned
                      ? null
                      : () {
                          Navigator.pop(sheetContext);
                          _proposeTrade(card);
                        },
                  icon: const Icon(Icons.swap_horiz_rounded),
                  label: Text(
                    card.isOwned ? 'In your collection' : 'Propose a trade',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _proposeTrade(TradeCard card) async {
    final offeredItem = await _showOfferDialog(card);
    if (offeredItem == null || !mounted) return;

    await _perform(
      () => widget.repository.submitRequest(
        TradeRequest(
          id: '',
          cardName: card.name,
          setName: card.setName,
          offeredItem: offeredItem,
          requester: 'You',
          owner: card.seller,
          isIncoming: false,
          status: TradeStatus.pending,
          createdAt: DateTime.now(),
        ),
      ),
    );
    if (mounted) setState(() => _selectedTab = 1);
  }

  Future<String?> _showOfferDialog(TradeCard card) async {
    return showDialog<String>(
      context: context,
      builder: (_) => _OfferDialog(card: card),
    );
  }

  Future<void> _updateStatus(TradeRequest request, TradeStatus status) {
    return _perform(
      () => widget.repository.updateRequestStatus(request.id, status),
    );
  }

  Future<void> _addListing() async {
    final card = await _showListingDialog();
    if (card == null) return;
    await _perform(() => widget.repository.addListing(card));
  }

  Future<TradeCard?> _showListingDialog() async {
    return showDialog<TradeCard>(
      context: context,
      builder: (_) => const _AddListingDialog(),
    );
  }
}

class _OfferDialog extends StatefulWidget {
  const _OfferDialog({required this.card});

  final TradeCard card;

  @override
  State<_OfferDialog> createState() => _OfferDialogState();
}

class _OfferDialogState extends State<_OfferDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Propose a trade'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('What would you offer for ${widget.card.name}?'),
          const SizedBox(height: 14),
          TextField(
            controller: _controller,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Your offer',
              hintText: 'e.g. Moonlit Mage + \$5',
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            final value = _controller.text.trim();
            if (value.isNotEmpty) Navigator.pop(context, value);
          },
          child: const Text('Submit offer'),
        ),
      ],
    );
  }
}

class _AddListingDialog extends StatefulWidget {
  const _AddListingDialog();

  @override
  State<_AddListingDialog> createState() => _AddListingDialogState();
}

class _AddListingDialogState extends State<_AddListingDialog> {
  final _nameController = TextEditingController();
  final _setController = TextEditingController();
  final _priceController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _setController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  void _save() {
    final name = _nameController.text.trim();
    final setName = _setController.text.trim();
    final price = double.tryParse(_priceController.text.trim());
    if (name.isEmpty || setName.isEmpty || price == null || price < 0) return;
    Navigator.pop(
      context,
      TradeCard(
        id: '',
        name: name,
        setName: setName,
        rarity: 'Uncommon',
        price: price,
        category: 'Creature',
        seller: 'You',
        isOwned: true,
        isPublished: true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add a card to your inventory'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: 'Card name'),
            ),
            TextField(
              controller: _setController,
              decoration: const InputDecoration(labelText: 'Set name'),
            ),
            TextField(
              controller: _priceController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Estimated value',
                prefixText: '\$ ',
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _save, child: const Text('Save card')),
      ],
    );
  }
}

class _ExplorePage extends StatefulWidget {
  const _ExplorePage({
    required this.cards,
    required this.onCardTap,
    required this.onProposeTrade,
    required this.onRefresh,
  });

  final List<TradeCard> cards;
  final ValueChanged<TradeCard> onCardTap;
  final ValueChanged<TradeCard> onProposeTrade;
  final Future<void> Function() onRefresh;

  @override
  State<_ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends State<_ExplorePage> {
  final _searchController = TextEditingController();
  String _category = 'All cards';
  final _categories = const ['All cards', 'Creatures', 'Spells', 'Relics'];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text.toLowerCase();
    final filteredCards = widget.cards.where((card) {
      final categoryMatches =
          _category == 'All cards' ||
          card.category.toLowerCase() ==
              _category.substring(0, _category.length - 1).toLowerCase();
      final queryMatches =
          card.name.toLowerCase().contains(query) ||
          card.setName.toLowerCase().contains(query) ||
          card.seller.toLowerCase().contains(query);
      return categoryMatches &&
          queryMatches &&
          (!card.isOwned || card.isPublished);
    }).toList();

    return RefreshIndicator(
      onRefresh: widget.onRefresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          const Text(
            'Find your next trade.',
            style: TextStyle(
              color: _ink,
              fontSize: 28,
              height: 1.08,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.8,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Cards listed directly by other collectors.',
            style: TextStyle(color: Color(0xFF68736D), fontSize: 14),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _searchController,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Search name, set or seller',
              prefixIcon: const Icon(Icons.search_rounded),
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 20),
          const _SectionHeader(title: 'Available cards', trailing: ''),
          const SizedBox(height: 12),
          SizedBox(
            height: 38,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _categories.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final category = _categories[index];
                final selected = category == _category;
                return ChoiceChip(
                  label: Text(category),
                  selected: selected,
                  onSelected: (_) => setState(() => _category = category),
                  showCheckmark: false,
                  labelStyle: TextStyle(
                    color: selected ? Colors.white : _ink,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                  selectedColor: _green,
                  backgroundColor: Colors.white,
                  side: BorderSide.none,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 14),
          if (filteredCards.isEmpty)
            const _EmptyState(
              icon: Icons.search_off_rounded,
              title: 'No matches',
              message: 'Try a different name or category.',
            )
          else
            _CardGrid(
              cards: filteredCards,
              onCardTap: widget.onCardTap,
              onProposeTrade: widget.onProposeTrade,
            ),
          const SizedBox(height: 20),
          const _SectionHeader(
            title: 'Community board',
            trailing: '',
          ),
          const SizedBox(height: 12),
          const _CommunityNote(),
        ],
      ),
    );
  }
}

class _CardGrid extends StatelessWidget {
  const _CardGrid({
    required this.cards,
    required this.onCardTap,
    required this.onProposeTrade,
  });

  final List<TradeCard> cards;
  final ValueChanged<TradeCard> onCardTap;
  final ValueChanged<TradeCard> onProposeTrade;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: cards.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.68,
      ),
      itemBuilder: (context, index) {
        final card = cards[index];
        return _CardTile(
          card: card,
          onTap: () => onCardTap(card),
          onProposeTrade: () => onProposeTrade(card),
        );
      },
    );
  }
}

class _CardTile extends StatelessWidget {
  const _CardTile({
    required this.card,
    required this.onTap,
    required this.onProposeTrade,
  });

  final TradeCard card;
  final VoidCallback onTap;
  final VoidCallback onProposeTrade;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(9),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: _CardArtwork(card: card, borderRadius: 14),
                    ),
                    Positioned(
                      top: 8,
                      left: 8,
                      child: _RarityPill(label: card.rarity),
                    ),
                    if (!card.isOwned)
                      Positioned(
                        right: 7,
                        bottom: 7,
                        child: Material(
                          color: Colors.white,
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: onProposeTrade,
                            child: const Padding(
                              padding: EdgeInsets.all(8),
                              child: Icon(
                                Icons.swap_horiz_rounded,
                                color: _green,
                                size: 19,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 9),
              Text(
                card.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _ink,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                card.setName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.black54, fontSize: 10),
              ),
              const SizedBox(height: 5),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '\$${card.price.toStringAsFixed(2)}',
                      style: const TextStyle(
                        color: _green,
                        fontWeight: FontWeight.w900,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  const Icon(Icons.verified_rounded, color: _green, size: 14),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CardArtwork extends StatelessWidget {
  const _CardArtwork({required this.card, this.height, this.borderRadius = 16});

  final TradeCard card;
  final double? height;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final colors = switch (card.category.toLowerCase()) {
      'spell' => const [Color(0xFF5C5B9A), Color(0xFFB798D1)],
      'relic' => const [Color(0xFFAC7540), Color(0xFFE8C67E)],
      _ => const [Color(0xFF387E69), Color(0xFF9AC98A)],
    };
    final icon = switch (card.category.toLowerCase()) {
      'spell' => Icons.auto_awesome_rounded,
      'relic' => Icons.diamond_rounded,
      _ => Icons.pets_rounded,
    };

    return Container(
      height: height,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -30,
            right: -15,
            child: Icon(
              Icons.circle,
              size: 115,
              color: Colors.white.withValues(alpha: 0.1),
            ),
          ),
          Positioned(
            bottom: 18,
            left: 14,
            right: 14,
            child: Icon(
              icon,
              size: height == null ? 68 : 100,
              color: Colors.white.withValues(alpha: 0.9),
              shadows: const [
                Shadow(
                  color: Color(0x55332613),
                  blurRadius: 12,
                  offset: Offset(0, 5),
                ),
              ],
            ),
          ),
          Positioned(
            left: 12,
            right: 12,
            top: 12,
            child: Text(
              card.name.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 9,
                letterSpacing: 1.1,
                fontWeight: FontWeight.w900,
                shadows: [Shadow(color: Colors.black45, blurRadius: 5)],
              ),
            ),
          ),
          Positioned(
            bottom: 8,
            right: 10,
            child: Text(
              card.setName.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.8),
                fontSize: 7,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.7,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RarityPill extends StatelessWidget {
  const _RarityPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Text(
          label.toUpperCase(),
          style: const TextStyle(
            color: _ink,
            fontSize: 8,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.4,
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.trailing});

  final String title;
  final String trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              color: _ink,
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        Text(
          trailing,
          style: const TextStyle(
            color: _green,
            fontSize: 11,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _CommunityNote extends StatelessWidget {
  const _CommunityNote();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFFE7EDE5),
        borderRadius: BorderRadius.circular(18),
      ),
      child: const Row(
        children: [
          Icon(Icons.groups_2_rounded, color: _green, size: 28),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'Agree on the offer and arrange delivery before exchanging cards or payment.',
              style: TextStyle(
                color: _ink,
                height: 1.35,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RequestListPage extends StatelessWidget {
  const _RequestListPage({
    required this.requests,
    required this.emptyTitle,
    required this.emptyMessage,
    required this.onAction,
    this.isInbox = false,
  });

  final List<TradeRequest> requests;
  final String emptyTitle;
  final String emptyMessage;
  final Future<void> Function(TradeRequest, TradeStatus) onAction;
  final bool isInbox;

  @override
  Widget build(BuildContext context) {
    if (requests.isEmpty) {
      return _EmptyState(
        icon: isInbox
            ? Icons.mark_email_read_outlined
            : Icons.receipt_long_outlined,
        title: emptyTitle,
        message: emptyMessage,
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
      itemCount: requests.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final request = requests[index];
        return _TradeRequestCard(
          request: request,
          isInbox: isInbox,
          onAction: (status) => onAction(request, status),
        );
      },
    );
  }
}

class _TradeRequestCard extends StatelessWidget {
  const _TradeRequestCard({
    required this.request,
    required this.isInbox,
    required this.onAction,
  });

  final TradeRequest request;
  final bool isInbox;
  final ValueChanged<TradeStatus> onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  isInbox
                      ? 'OFFER FROM ${request.requester.toUpperCase()}'
                      : 'TRADE REQUEST',
                  style: const TextStyle(
                    color: _green,
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1,
                  ),
                ),
              ),
              _StatusPill(status: request.status),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            request.cardName,
            style: const TextStyle(
              color: _ink,
              fontSize: 19,
              fontWeight: FontWeight.w900,
            ),
          ),
          Text(
            '${request.setName}  -  ${isInbox ? 'Your card' : 'Requested from ${request.owner}'}',
            style: const TextStyle(color: Colors.black54, fontSize: 11),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _paper,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Row(
              children: [
                const Icon(Icons.swap_horiz_rounded, color: _green),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'OFFERED',
                        style: TextStyle(
                          color: Colors.black45,
                          fontSize: 8,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1,
                        ),
                      ),
                      Text(
                        request.offeredItem,
                        style: const TextStyle(
                          color: _ink,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (isInbox && request.status == TradeStatus.pending) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => onAction(TradeStatus.rejected),
                    child: const Text('Decline'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: () => onAction(TradeStatus.accepted),
                    child: const Text('Accept offer'),
                  ),
                ),
              ],
            ),
          ],
          if (isInbox && request.status == TradeStatus.accepted) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: FilledButton.tonal(
                onPressed: () => onAction(TradeStatus.complete),
                child: const Text('Mark trade complete'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.status});

  final TradeStatus status;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      TradeStatus.pending => ('Pending', const Color(0xFFAA7322)),
      TradeStatus.accepted => ('Accepted', _green),
      TradeStatus.rejected => ('Declined', const Color(0xFFAB5149)),
      TradeStatus.complete => ('Complete', const Color(0xFF516B91)),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _InventoryPage extends StatelessWidget {
  const _InventoryPage({
    required this.cards,
    required this.onAddListing,
    required this.onCardTap,
  });

  final List<TradeCard> cards;
  final VoidCallback onAddListing;
  final ValueChanged<TradeCard> onCardTap;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
      children: [
        Row(
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Your collection',
                    style: TextStyle(
                      color: _ink,
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Text(
                    'Cards you have and are willing to trade.',
                    style: TextStyle(color: Colors.black54, fontSize: 12),
                  ),
                ],
              ),
            ),
            FilledButton.icon(
              onPressed: onAddListing,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Add card'),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _ink,
            borderRadius: BorderRadius.circular(19),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.collections_bookmark_rounded,
                color: Color(0xFFD9A45B),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  '${cards.length} ${cards.length == 1 ? 'card' : 'cards'} in your trade binder',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: Colors.white70),
            ],
          ),
        ),
        const SizedBox(height: 18),
        if (cards.isEmpty)
          const _EmptyState(
            icon: Icons.add_card_rounded,
            title: 'Your binder is empty',
            message: 'Add a card to start building your trade inventory.',
          )
        else
          _CardGrid(cards: cards, onCardTap: onCardTap, onProposeTrade: (_) {}),
      ],
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.icon,
    required this.title,
    required this.message,
    this.onRetry,
  });

  final IconData icon;
  final String title;
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 48),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 38, color: _green),
            const SizedBox(height: 10),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: _ink,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.black54, fontSize: 12),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 14),
              OutlinedButton(
                onPressed: onRetry,
                child: const Text('Try again'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return _EmptyState(
      icon: Icons.cloud_off_rounded,
      title: 'Could not load the marketplace',
      message: message,
      onRetry: onRetry,
    );
  }
}
