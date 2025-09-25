import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/deck_provider.dart';
import '../models/deck.dart';
import '../models/flashcard.dart';
import '../services/voice_service.dart';

class CreateDeckScreen extends StatefulWidget {
  final Deck? editDeck;

  const CreateDeckScreen({super.key, this.editDeck});

  @override
  State<CreateDeckScreen> createState() => _CreateDeckScreenState();
}

class _CreateDeckScreenState extends State<CreateDeckScreen> {
  final _deckNameController = TextEditingController();
  final _questionController = TextEditingController();
  final _answerController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  
  List<Flashcard> _cards = [];
  bool _isEditing = false;

  @override
  void initState() {
    super.initState();
    if (widget.editDeck != null) {
      _isEditing = true;
      _deckNameController.text = widget.editDeck!.name;
      _cards = List.from(widget.editDeck!.cards);
    }
    
    // Set up voice command listener
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final voiceService = Provider.of<VoiceService>(context, listen: false);
      voiceService.addListener(_handleVoiceCommand);
    });
  }

  void _handleVoiceCommand() {
    final voiceService = Provider.of<VoiceService>(context, listen: false);
    final command = voiceService.lastCommand;
    
    switch (command) {
      case VoiceCommand.home:
        Navigator.of(context).popUntil((route) => route.isFirst);
        break;
      default:
        break;
    }
  }

  @override
  void dispose() {
    final voiceService = Provider.of<VoiceService>(context, listen: false);
    voiceService.removeListener(_handleVoiceCommand);
    _deckNameController.dispose();
    _questionController.dispose();
    _answerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Deck' : 'Create New Deck'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          Consumer<VoiceService>(
            builder: (context, voiceService, child) {
              return IconButton(
                onPressed: voiceService.isListening
                    ? voiceService.stopListening
                    : voiceService.startListening,
                icon: Icon(
                  voiceService.isListening ? Icons.mic : Icons.mic_none,
                  color: voiceService.isListening ? Colors.red : null,
                ),
                tooltip: voiceService.isListening ? 'Stop Voice' : 'Start Voice',
              );
            },
          ),
          TextButton(
            onPressed: _saveDeck,
            child: const Text(
              'Save',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
              // Deck Name Input
              TextFormField(
                controller: _deckNameController,
                decoration: InputDecoration(
                  labelText: 'Deck Name',
                  hintText: 'Enter deck name (e.g., Math, Science)',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  prefixIcon: const Icon(Icons.folder),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter a deck name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),
              
              // Add Card Section
              Card(
                elevation: 2,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Add New Card',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _questionController,
                        decoration: InputDecoration(
                          labelText: 'Question',
                          hintText: 'Enter the question',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          prefixIcon: const Icon(Icons.help_outline),
                        ),
                        maxLines: 2,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _answerController,
                        decoration: InputDecoration(
                          labelText: 'Answer',
                          hintText: 'Enter the answer',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          prefixIcon: const Icon(Icons.lightbulb_outline),
                        ),
                        maxLines: 2,
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _addCard,
                          icon: const Icon(Icons.add),
                          label: const Text('Add Card'),
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              
              // Cards List
              Text(
                'Cards (${_cards.length})',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              
              SizedBox(
                height: 300, // Fixed height for the cards list
                child: _cards.isEmpty
                    ? const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.note_add_outlined,
                              size: 60,
                              color: Colors.grey,
                            ),
                            SizedBox(height: 16),
                            Text(
                              'No cards added yet',
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.grey,
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        itemCount: _cards.length,
                        itemBuilder: (context, index) {
                          final card = _cards[index];
                          return _buildCardItem(card, index);
                        },
                      ),
              ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCardItem(Flashcard card, int index) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ExpansionTile(
        title: Text(
          card.question,
          style: const TextStyle(fontWeight: FontWeight.w500),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          'Card ${index + 1}',
          style: TextStyle(color: Colors.grey[600]),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Question:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(card.question),
                const SizedBox(height: 12),
                const Text(
                  'Answer:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(card.answer),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton.icon(
                      onPressed: () => _removeCard(index),
                      icon: const Icon(Icons.delete, color: Colors.red),
                      label: const Text(
                        'Remove',
                        style: TextStyle(color: Colors.red),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _addCard() {
    if (_questionController.text.trim().isEmpty ||
        _answerController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter both question and answer'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final card = Flashcard(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      question: _questionController.text.trim(),
      answer: _answerController.text.trim(),
    );

    setState(() {
      _cards.add(card);
    });

    _questionController.clear();
    _answerController.clear();

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Card added successfully!'),
        backgroundColor: Colors.green,
        duration: Duration(seconds: 1),
      ),
    );
  }

  void _removeCard(int index) {
    setState(() {
      _cards.removeAt(index);
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Card removed'),
        backgroundColor: Colors.red,
        duration: Duration(seconds: 1),
      ),
    );
  }

  Future<void> _saveDeck() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_cards.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please add at least one card to the deck'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    try {
      final deckProvider = context.read<DeckProvider>();
      
      if (_isEditing && widget.editDeck != null) {
        // For editing, we'll delete the old deck and create a new one
        // This is a simple approach; in a production app, you might want to implement an update method
        await deckProvider.deleteDeck(widget.editDeck!.id);
      }
      
      // Create new deck
      final deck = Deck(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        name: _deckNameController.text.trim(),
        cards: _cards,
        createdAt: DateTime.now(),
      );

      // Use the proper method to add complete deck
      await deckProvider.addCompleteDeck(deck);
      
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_isEditing 
                ? 'Deck updated successfully!' 
                : 'Deck created successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving deck: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}
