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
