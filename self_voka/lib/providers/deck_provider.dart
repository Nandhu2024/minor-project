import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/deck.dart';
import '../models/flashcard.dart';

class DeckProvider with ChangeNotifier {
  List<Deck> _decks = [];
  static const String _storageKey = 'flashcard_decks';

  List<Deck> get decks => _decks;

  // Load decks from SharedPreferences
  Future<void> loadDecks() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? decksJson = prefs.getString(_storageKey);
      
      if (decksJson != null) {
        final List<dynamic> decoded = json.decode(decksJson);
        _decks = decoded.map((deck) => Deck.fromMap(deck)).toList();
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Error loading decks: $e');
    }
  }

  // Save decks to SharedPreferences
  Future<void> _saveDecks() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String encoded = json.encode(_decks.map((deck) => deck.toMap()).toList());
      await prefs.setString(_storageKey, encoded);
    } catch (e) {
      debugPrint('Error saving decks: $e');
    }
  }

  // Add a new deck
  Future<void> addDeck(String name) async {
    final deck = Deck(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: name,
      cards: [],
      createdAt: DateTime.now(),
    );
    
    _decks.add(deck);
    await _saveDecks();
    notifyListeners();
  }

  // Add a complete deck (with cards)
  Future<void> addCompleteDeck(Deck deck) async {
    _decks.add(deck);
    await _saveDecks();
    notifyListeners();
  }

  // Add a card to a deck
  Future<void> addCardToDeck(String deckId, String question, String answer) async {
    final deckIndex = _decks.indexWhere((deck) => deck.id == deckId);
    if (deckIndex != -1) {
      final card = Flashcard(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        question: question,
        answer: answer,
      );
      
      final updatedCards = List<Flashcard>.from(_decks[deckIndex].cards)..add(card);
      _decks[deckIndex] = _decks[deckIndex].copyWith(cards: updatedCards);
      
      await _saveDecks();
      notifyListeners();
    }
  }

  // Delete a deck
  Future<void> deleteDeck(String deckId) async {
    _decks.removeWhere((deck) => deck.id == deckId);
    await _saveDecks();
    notifyListeners();
  }

  // Get a deck by ID
  Deck? getDeckById(String deckId) {
    try {
      return _decks.firstWhere((deck) => deck.id == deckId);
    } catch (e) {
      return null;
    }
  }

  // Find deck by name (for voice commands)
  Deck? findDeckByName(String name) {
    try {
      return _decks.firstWhere(
        (deck) => deck.name.toLowerCase().contains(name.toLowerCase()),
      );
    } catch (e) {
      return null;
    }
  }

  // Clear all decks (for testing)
  Future<void> clearAllDecks() async {
    _decks.clear();
    await _saveDecks();
    notifyListeners();
  }
}
