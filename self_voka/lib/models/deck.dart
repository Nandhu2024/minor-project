import 'dart:convert';
import 'flashcard.dart';

class Deck {
  final String id;
  final String name;
  final List<Flashcard> cards;
  final DateTime createdAt;

  Deck({
    required this.id,
    required this.name,
    required this.cards,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'cards': cards.map((x) => x.toMap()).toList(),
      'createdAt': createdAt.millisecondsSinceEpoch,
    };
  }

  factory Deck.fromMap(Map<String, dynamic> map) {
    return Deck(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      cards: List<Flashcard>.from(
          map['cards']?.map((x) => Flashcard.fromMap(x)) ?? []),
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['createdAt'] ?? 0),
    );
  }

  String toJson() => json.encode(toMap());

  factory Deck.fromJson(String source) => Deck.fromMap(json.decode(source));

  Deck copyWith({
    String? id,
    String? name,
    List<Flashcard>? cards,
    DateTime? createdAt,
  }) {
    return Deck(
      id: id ?? this.id,
      name: name ?? this.name,
      cards: cards ?? this.cards,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  String toString() {
    return 'Deck(id: $id, name: $name, cards: $cards, createdAt: $createdAt)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is Deck &&
        other.id == id &&
        other.name == name &&
        other.cards == cards &&
        other.createdAt == createdAt;
  }

  @override
  int get hashCode {
    return id.hashCode ^ name.hashCode ^ cards.hashCode ^ createdAt.hashCode;
  }
}
