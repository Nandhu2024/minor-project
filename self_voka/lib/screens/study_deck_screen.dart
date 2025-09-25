import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/deck.dart';
import '../models/flashcard.dart';
import '../services/voice_service.dart';

class StudyDeckScreen extends StatefulWidget {
  final Deck deck;

  const StudyDeckScreen({super.key, required this.deck});

  @override
  State<StudyDeckScreen> createState() => _StudyDeckScreenState();
}

class _StudyDeckScreenState extends State<StudyDeckScreen>
    with TickerProviderStateMixin {
  int _currentCardIndex = 0;
  bool _showAnswer = false;
  late AnimationController _flipController;
  VoiceCommand? _lastProcessedCommand;
  late Animation<double> _flipAnimation;

  @override
  void initState() {
    super.initState();
    _flipController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _flipAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _flipController,
      curve: Curves.easeInOut,
    ));
    
    // Set up voice command listener
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final voiceService = Provider.of<VoiceService>(context, listen: false);
      voiceService.addListener(_handleVoiceCommand);
    });
  }

  void _handleVoiceCommand() {
    final voiceService = Provider.of<VoiceService>(context, listen: false);
    final command = voiceService.lastCommand;
    
    // Prevent processing the same command twice
    if (command == null || command == _lastProcessedCommand) {
      return;
    }
    
    _lastProcessedCommand = command;
    
    switch (command) {
      case VoiceCommand.home:
        Navigator.of(context).popUntil((route) => route.isFirst);
        voiceService.clearLastCommand();
        _lastProcessedCommand = null;
        break;
      case VoiceCommand.answer:
        showAnswer();
        _showCommandFeedback('Showing answer');
        voiceService.clearLastCommand();
        _lastProcessedCommand = null;
        break;
      case VoiceCommand.next:
        nextCard();
        _showCommandFeedback('Next card');
        voiceService.clearLastCommand();
        _lastProcessedCommand = null;
        break;
      default:
        break;
    }
  }

  void _showCommandFeedback(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  void dispose() {
    final voiceService = Provider.of<VoiceService>(context, listen: false);
    voiceService.removeListener(_handleVoiceCommand);
    _flipController.dispose();
    super.dispose();
  }

  void showAnswer() {
    if (!_showAnswer) {
      setState(() {
        _showAnswer = true;
      });
      _flipController.forward();
    }
  }

  void nextCard() {
    if (_currentCardIndex < widget.deck.cards.length - 1) {
      setState(() {
        _currentCardIndex++;
        _showAnswer = false;
      });
      _flipController.reset();
    } else {
      // Auto-navigate to home after completing the deck
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  void previousCard() {
    if (_currentCardIndex > 0) {
      setState(() {
        _currentCardIndex--;
        _showAnswer = false;
      });
      _flipController.reset();
    }
  }



  @override
  Widget build(BuildContext context) {
    if (widget.deck.cards.isEmpty) {
      return Scaffold(
        appBar: AppBar(
          title: Text(widget.deck.name),
          backgroundColor: Theme.of(context).colorScheme.inversePrimary,
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(40),
            child: Container(
              padding: const EdgeInsets.all(8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.mic, color: Colors.blue[600], size: 16),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      'Voice: "home" to go back',
                      style: TextStyle(
                        color: Colors.blue[700],
                        fontSize: 11,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        body: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.error_outline,
                size: 80,
                color: Colors.grey,
              ),
              SizedBox(height: 16),
              Text(
                'No cards in this deck',
                style: TextStyle(fontSize: 20, color: Colors.grey),
              ),
            ],
          ),
        ),
        floatingActionButton: Consumer<VoiceService>(
          builder: (context, voiceService, child) {
            return FloatingActionButton(
              onPressed: voiceService.isListening
                  ? voiceService.stopListening
                  : voiceService.startListening,
              backgroundColor: voiceService.isListening 
                  ? Colors.red 
                  : Theme.of(context).primaryColor,
              child: Icon(
                voiceService.isListening ? Icons.mic : Icons.mic_none,
                color: Colors.white,
              ),
            );
          },
        ),
        floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      );
    }

    final currentCard = widget.deck.cards[_currentCardIndex];

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.deck.name),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          Center(
            child: Padding(
              padding: const EdgeInsets.only(right: 16.0),
              child: Text(
                '${_currentCardIndex + 1} / ${widget.deck.cards.length}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(40),
          child: Container(
            padding: const EdgeInsets.all(8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.mic, color: Colors.blue[600], size: 16),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    'Voice: "answer", "next", "home"',
                    style: TextStyle(
                      color: Colors.blue[700],
                      fontSize: 11,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // Progress indicator
            LinearProgressIndicator(
              value: (_currentCardIndex + 1) / widget.deck.cards.length,
              backgroundColor: Colors.grey[300],
              valueColor: AlwaysStoppedAnimation<Color>(
                Theme.of(context).primaryColor,
              ),
            ),
            const SizedBox(height: 24),

            // Card display
            Expanded(
              flex: 3,
              child: Center(
                child: GestureDetector(
                  onTap: showAnswer,
                  child: AnimatedBuilder(
                    animation: _flipAnimation,
                    builder: (context, child) {
                      final isShowingFront = _flipAnimation.value < 0.5;
                      return Transform(
                        alignment: Alignment.center,
                        transform: Matrix4.identity()
                          ..setEntry(3, 2, 0.001)
                          ..rotateY(_flipAnimation.value * 3.14159),
                        child: isShowingFront
                            ? _buildCardFront(currentCard)
                            : Transform(
                                alignment: Alignment.center,
                                transform: Matrix4.identity()..rotateY(3.14159),
                                child: _buildCardBack(currentCard),
                              ),
                      );
                    },
                  ),
                ),
              ),
            ),

            // Spacer to push buttons up but leave space for FAB
            Expanded(
              flex: 1,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [

            // Action buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                // Previous button
                ElevatedButton.icon(
                  onPressed: _currentCardIndex > 0 ? previousCard : null,
                  icon: const Icon(Icons.arrow_back),
                  label: const Text('Previous'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                  ),
                ),

                // Show answer button
                ElevatedButton.icon(
                  onPressed: _showAnswer ? null : showAnswer,
                  icon: const Icon(Icons.visibility),
                  label: Text(_showAnswer ? 'Answer Shown' : 'Show Answer'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _showAnswer 
                        ? Colors.grey 
                        : Theme.of(context).primaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                  ),
                ),

                // Next button
                ElevatedButton.icon(
                  onPressed: nextCard,
                  icon: const Icon(Icons.arrow_forward),
                  label: Text(_currentCardIndex == widget.deck.cards.length - 1 
                      ? 'Finish' 
                      : 'Next'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                  ),
                ),
              ],
            ),
                ],
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: Consumer<VoiceService>(
        builder: (context, voiceService, child) {
          return FloatingActionButton(
            onPressed: voiceService.isListening
                ? voiceService.stopListening
                : voiceService.startListening,
            backgroundColor: voiceService.isListening 
                ? Colors.red 
                : Theme.of(context).primaryColor,
            child: Icon(
              voiceService.isListening ? Icons.mic : Icons.mic_none,
              color: Colors.white,
            ),
          );
        },
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }

  Widget _buildCardFront(Flashcard card) {
    return Card(
      elevation: 8,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Container(
        width: double.infinity,
        height: 300,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Theme.of(context).primaryColor.withOpacity(0.1),
              Theme.of(context).primaryColor.withOpacity(0.05),
            ],
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.help_outline,
              size: 40,
              color: Colors.grey,
            ),
            const SizedBox(height: 16),
            const Text(
              'QUESTION',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Colors.grey,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: Center(
                child: Text(
                  card.question,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w500,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
            if (!_showAnswer)
              Text(
                'Tap to reveal answer',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                  fontStyle: FontStyle.italic,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildCardBack(Flashcard card) {
    return Card(
      elevation: 8,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Container(
        width: double.infinity,
        height: 300,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.green.withOpacity(0.1),
              Colors.green.withOpacity(0.05),
            ],
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.lightbulb_outline,
              size: 40,
              color: Colors.green,
            ),
            const SizedBox(height: 16),
            const Text(
              'ANSWER',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Colors.green,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: Center(
                child: Text(
                  card.answer,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w500,
                    color: Colors.green,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
