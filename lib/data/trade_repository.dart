import 'package:cloud_firestore/cloud_firestore.dart';

class TradeCard {
  const TradeCard({
    required this.id,
    required this.name,
    required this.setName,
    required this.rarity,
    required this.price,
    required this.category,
    required this.seller,
    this.isOwned = false,
    this.isPublished = false,
  });

  final String id;
  final String name;
  final String setName;
  final String rarity;
  final double price;
  final String category;
  final String seller;
  final bool isOwned;
  final bool isPublished;

  Map<String, Object> toMap() => {
    'name': name,
    'setName': setName,
    'rarity': rarity,
    'price': price,
    'category': category,
    'seller': seller,
    'isOwned': isOwned,
    'isPublished': isPublished,
  };

  factory TradeCard.fromMap(String id, Map<String, dynamic> data) {
    return TradeCard(
      id: id,
      name: _readString(data, 'name', 'Untitled card'),
      setName: _readString(data, 'setName', 'Unknown set'),
      rarity: _readString(data, 'rarity', 'Common'),
      price: _readNumber(data, 'price'),
      category: _readString(data, 'category', 'Creature'),
      seller: _readString(data, 'seller', 'Community seller'),
      isOwned: data['isOwned'] == true,
      isPublished: data['isPublished'] == true,
    );
  }
}

enum TradeStatus { pending, accepted, rejected, complete }

class TradeRequest {
  const TradeRequest({
    required this.id,
    required this.cardName,
    required this.setName,
    required this.offeredItem,
    required this.requester,
    required this.owner,
    required this.isIncoming,
    required this.status,
    required this.createdAt,
  });

  final String id;
  final String cardName;
  final String setName;
  final String offeredItem;
  final String requester;
  final String owner;
  final bool isIncoming;
  final TradeStatus status;
  final DateTime createdAt;

  TradeRequest copyWith({TradeStatus? status}) => TradeRequest(
    id: id,
    cardName: cardName,
    setName: setName,
    offeredItem: offeredItem,
    requester: requester,
    owner: owner,
    isIncoming: isIncoming,
    status: status ?? this.status,
    createdAt: createdAt,
  );

  Map<String, Object> toMap() => {
    'cardName': cardName,
    'setName': setName,
    'offeredItem': offeredItem,
    'requester': requester,
    'owner': owner,
    'isIncoming': isIncoming,
    'status': status.name,
    'createdAt': createdAt.toIso8601String(),
  };

  factory TradeRequest.fromMap(String id, Map<String, dynamic> data) {
    final statusName = _readString(data, 'status', 'pending');
    final status = TradeStatus.values.firstWhere(
      (value) => value.name == statusName,
      orElse: () => TradeStatus.pending,
    );
    final rawDate = data['createdAt'];
    final createdAt = switch (rawDate) {
      Timestamp value => value.toDate(),
      DateTime value => value,
      String value => DateTime.tryParse(value) ?? DateTime.now(),
      _ => DateTime.now(),
    };

    return TradeRequest(
      id: id,
      cardName: _readString(data, 'cardName', 'Unknown card'),
      setName: _readString(data, 'setName', 'Unknown set'),
      offeredItem: _readString(data, 'offeredItem', 'Open to offers'),
      requester: _readString(data, 'requester', 'Community member'),
      owner: _readString(data, 'owner', 'Community seller'),
      isIncoming: data['isIncoming'] == true,
      status: status,
      createdAt: createdAt,
    );
  }
}

abstract interface class TradeRepository {
  bool get isDemo;

  Future<List<TradeCard>> loadCards();

  Future<List<TradeRequest>> loadRequests();

  Future<void> submitRequest(TradeRequest request);

  Future<void> updateRequestStatus(String id, TradeStatus status);

  Future<void> addListing(TradeCard card);
}

const demoCards = [
  TradeCard(
    id: 'skybound-dragon',
    name: 'Skybound Dragon',
    setName: 'Legends of the Rift',
    rarity: 'Ultra rare',
    price: 42,
    category: 'Creature',
    seller: 'Cardboard Castle',
  ),
  TradeCard(
    id: 'moonlit-mage',
    name: 'Moonlit Mage',
    setName: 'Astral Archives',
    rarity: 'Rare',
    price: 18.5,
    category: 'Spell',
    seller: 'Meeple Market',
  ),
  TradeCard(
    id: 'verdant-guardian',
    name: 'Verdant Guardian',
    setName: 'Wildwood Rising',
    rarity: 'Promo',
    price: 24,
    category: 'Creature',
    seller: 'You',
    isOwned: true,
  ),
  TradeCard(
    id: 'ancient-relic',
    name: 'Ancient Relic',
    setName: 'Lost Kingdoms',
    rarity: 'Rare',
    price: 12,
    category: 'Relic',
    seller: 'Top Deck Trading',
  ),
  TradeCard(
    id: 'ember-fox',
    name: 'Ember Fox',
    setName: 'Legends of the Rift',
    rarity: 'Uncommon',
    price: 8.5,
    category: 'Creature',
    seller: 'Cardboard Castle',
  ),
  TradeCard(
    id: 'tidal-leviathan',
    name: 'Tidal Leviathan',
    setName: 'Deep Current',
    rarity: 'Mythic',
    price: 36,
    category: 'Creature',
    seller: 'Blue Mana Games',
  ),
];

class DemoTradeRepository implements TradeRepository {
  final List<TradeCard> _cards = [...demoCards];
  final List<TradeRequest> _requests = [
    TradeRequest(
      id: 'incoming-1',
      cardName: 'Verdant Guardian',
      setName: 'Wildwood Rising',
      offeredItem: 'Moonlit Mage',
      requester: 'Riley T.',
      owner: 'You',
      isIncoming: true,
      status: TradeStatus.pending,
      createdAt: DateTime.now().subtract(const Duration(hours: 2)),
    ),
    TradeRequest(
      id: 'outgoing-1',
      cardName: 'Skybound Dragon',
      setName: 'Legends of the Rift',
      offeredItem: 'Ancient Relic + \$5',
      requester: 'You',
      owner: 'Paper Lantern Cards',
      isIncoming: false,
      status: TradeStatus.pending,
      createdAt: DateTime.now().subtract(const Duration(days: 1)),
    ),
  ];

  @override
  bool get isDemo => true;

  @override
  Future<List<TradeCard>> loadCards() async => List.unmodifiable(_cards);

  @override
  Future<List<TradeRequest>> loadRequests() async =>
      List.unmodifiable(_requests);

  @override
  Future<void> submitRequest(TradeRequest request) async {
    _requests.insert(
      0,
      TradeRequest(
        id: 'request-${DateTime.now().microsecondsSinceEpoch}',
        cardName: request.cardName,
        setName: request.setName,
        offeredItem: request.offeredItem,
        requester: request.requester,
        owner: request.owner,
        isIncoming: false,
        status: TradeStatus.pending,
        createdAt: DateTime.now(),
      ),
    );
  }

  @override
  Future<void> updateRequestStatus(String id, TradeStatus status) async {
    final index = _requests.indexWhere((request) => request.id == id);
    if (index == -1) {
      throw StateError('Trade request $id was not found.');
    }
    _requests[index] = _requests[index].copyWith(status: status);
  }

  @override
  Future<void> addListing(TradeCard card) async {
    _cards.insert(
      0,
      TradeCard(
        id: 'listing-${DateTime.now().microsecondsSinceEpoch}',
        name: card.name,
        setName: card.setName,
        rarity: card.rarity,
        price: card.price,
        category: card.category,
        seller: 'You',
        isOwned: true,
        isPublished: true,
      ),
    );
  }
}

class FirestoreTradeRepository implements TradeRepository {
  FirestoreTradeRepository(this._firestore);

  final FirebaseFirestore _firestore;

  @override
  bool get isDemo => false;

  @override
  Future<List<TradeCard>> loadCards() async {
    final snapshot = await _firestore.collection('cards').get();
    final storedCards = snapshot.docs
        .map((doc) => TradeCard.fromMap(doc.id, doc.data()))
        .toList();
    final storedIds = storedCards.map((card) => card.id).toSet();
    return [
      ...storedCards,
      ...demoCards.where((card) => !storedIds.contains(card.id)),
    ];
  }

  @override
  Future<List<TradeRequest>> loadRequests() async {
    final snapshot = await _firestore.collection('tradeRequests').get();
    return snapshot.docs
        .map((doc) => TradeRequest.fromMap(doc.id, doc.data()))
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<void> submitRequest(TradeRequest request) async {
    await _firestore.collection('tradeRequests').add(request.toMap());
  }

  @override
  Future<void> updateRequestStatus(String id, TradeStatus status) async {
    await _firestore.collection('tradeRequests').doc(id).update({
      'status': status.name,
    });
  }

  @override
  Future<void> addListing(TradeCard card) async {
    await _firestore.collection('cards').add(card.toMap());
  }
}

String _readString(Map<String, dynamic> data, String key, String fallback) {
  final value = data[key];
  return value is String ? value : fallback;
}

double _readNumber(Map<String, dynamic> data, String key) {
  final value = data[key];
  return value is num ? value.toDouble() : 0;
}
import 'package:cloud_firestore/cloud_firestore.dart';

class TradeCard {
  const TradeCard({
    required this.id,
    required this.name,
    required this.setName,
    required this.rarity,
    required this.price,
    required this.category,
    required this.seller,
    this.isOwned = false,
    this.isPublished = false,
  });

  final String id;
  final String name;
  final String setName;
  final String rarity;
  final double price;
  final String category;
  final String seller;
  final bool isOwned;
  final bool isPublished;

  Map<String, Object> toMap() => {
    'name': name,
    'setName': setName,
    'rarity': rarity,
    'price': price,
    'category': category,
    'seller': seller,
    'isOwned': isOwned,
    'isPublished': isPublished,
  };

  factory TradeCard.fromMap(String id, Map<String, dynamic> data) {
    return TradeCard(
      id: id,
      name: _readString(data, 'name', 'Untitled card'),
      setName: _readString(data, 'setName', 'Unknown set'),
      rarity: _readString(data, 'rarity', 'Common'),
      price: _readNumber(data, 'price'),
      category: _readString(data, 'category', 'Creature'),
      seller: _readString(data, 'seller', 'Community seller'),
      isOwned: data['isOwned'] == true,
      isPublished: data['isPublished'] == true,
    );
  }
}

enum TradeStatus { pending, accepted, rejected, complete }

class TradeRequest {
  const TradeRequest({
    required this.id,
    required this.cardName,
    required this.setName,
    required this.offeredItem,
    required this.requester,
    required this.owner,
    required this.isIncoming,
    required this.status,
    required this.createdAt,
  });

  final String id;
  final String cardName;
  final String setName;
  final String offeredItem;
  final String requester;
  final String owner;
  final bool isIncoming;
  final TradeStatus status;
  final DateTime createdAt;

  TradeRequest copyWith({TradeStatus? status}) => TradeRequest(
    id: id,
    cardName: cardName,
    setName: setName,
    offeredItem: offeredItem,
    requester: requester,
    owner: owner,
    isIncoming: isIncoming,
    status: status ?? this.status,
    createdAt: createdAt,
  );

  Map<String, Object> toMap() => {
    'cardName': cardName,
    'setName': setName,
    'offeredItem': offeredItem,
    'requester': requester,
    'owner': owner,
    'isIncoming': isIncoming,
    'status': status.name,
    'createdAt': createdAt.toIso8601String(),
  };

  factory TradeRequest.fromMap(String id, Map<String, dynamic> data) {
    final statusName = _readString(data, 'status', 'pending');
    final status = TradeStatus.values.firstWhere(
      (value) => value.name == statusName,
      orElse: () => TradeStatus.pending,
    );
    final rawDate = data['createdAt'];
    final createdAt = switch (rawDate) {
      Timestamp value => value.toDate(),
      DateTime value => value,
      String value => DateTime.tryParse(value) ?? DateTime.now(),
      _ => DateTime.now(),
    };

    return TradeRequest(
      id: id,
      cardName: _readString(data, 'cardName', 'Unknown card'),
      setName: _readString(data, 'setName', 'Unknown set'),
      offeredItem: _readString(data, 'offeredItem', 'Open to offers'),
      requester: _readString(data, 'requester', 'Community member'),
      owner: _readString(data, 'owner', 'Community seller'),
      isIncoming: data['isIncoming'] == true,
      status: status,
      createdAt: createdAt,
    );
  }
}

abstract interface class TradeRepository {
  Future<List<TradeCard>> loadCards();

  Future<List<TradeRequest>> loadRequests();

  Future<void> submitRequest(TradeRequest request);

  Future<void> updateRequestStatus(String id, TradeStatus status);

  Future<void> addListing(TradeCard card);
}

class FirestoreTradeRepository implements TradeRepository {
  FirestoreTradeRepository(this._firestore);

  final FirebaseFirestore _firestore;

  @override
  Future<List<TradeCard>> loadCards() async {
    final snapshot = await _firestore.collection('cards').get();
    return snapshot.docs
        .map((doc) => TradeCard.fromMap(doc.id, doc.data()))
        .toList();
  }

  @override
  Future<List<TradeRequest>> loadRequests() async {
    final snapshot = await _firestore.collection('tradeRequests').get();
    return snapshot.docs
        .map((doc) => TradeRequest.fromMap(doc.id, doc.data()))
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<void> submitRequest(TradeRequest request) async {
    await _firestore.collection('tradeRequests').add(request.toMap());
  }

  @override
  Future<void> updateRequestStatus(String id, TradeStatus status) async {
    await _firestore.collection('tradeRequests').doc(id).update({
      'status': status.name,
    });
  }

  @override
  Future<void> addListing(TradeCard card) async {
    await _firestore.collection('cards').add(card.toMap());
  }
}

String _readString(Map<String, dynamic> data, String key, String fallback) {
  final value = data[key];
  return value is String ? value : fallback;
}

double _readNumber(Map<String, dynamic> data, String key) {
  final value = data[key];
  return value is num ? value.toDouble() : 0;
}
