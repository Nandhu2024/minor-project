import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/deck.dart';
import '../providers/deck_provider.dart';
import '../services/voice_service.dart';
import '../screens/home_screen.dart';
import '../screens/study_deck_screen.dart';

class VoiceControlledMainApp extends StatefulWidget {
  const VoiceControlledMainApp({super.key});

  @override
  State<VoiceControlledMainApp> createState() => _VoiceControlledMainAppState();
}

class _VoiceControlledMainAppState extends State<VoiceControlledMainApp>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;
  bool _servicesInitialized = false;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );
    _pulseAnimation = Tween<double>(
      begin: 1.0,
      end: 1.2,
    ).animate(CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOut,
    ));
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  void _initializeServices(VoiceService voiceService, DeckProvider deckProvider) {
    if (!_servicesInitialized) {
      voiceService.initialize();
      voiceService.addListener(() => _handleVoiceCommands(voiceService, deckProvider));
      _servicesInitialized = true;
    }
  }

  void _handleVoiceCommands(VoiceService voiceService, DeckProvider deckProvider) {
    if (voiceService.lastCommand == null) return;

    final command = voiceService.lastCommand!;
    final parameter = voiceService.commandParameter;
    debugPrint('MainApp: Handling command: $command, parameter: $parameter');

    switch (command) {
      case VoiceCommand.home:
        Navigator.of(context).popUntil((route) => route.isFirst);
        _showCommandFeedback('Going to home');
        voiceService.clearLastCommand();
        break;
      case VoiceCommand.selectDeck:
        if (parameter != null) {
          _selectDeck(parameter, deckProvider, voiceService);
        }
        voiceService.clearLastCommand();
        break;
      case VoiceCommand.answer:
      case VoiceCommand.next:
      case VoiceCommand.back:
        // These will be handled by the study screen if active
        // Don't clear the command here, let the study screen handle it
        break;
      case VoiceCommand.unknown:
        _showCommandFeedback('Command not recognized', isError: true);
        voiceService.clearLastCommand();
        break;
    }
  }

  void _selectDeck(String parameter, DeckProvider deckProvider, VoiceService voiceService) {
    debugPrint('MainApp: _selectDeck called with parameter: "$parameter"');
    Deck? deck;
    String deckIdentifier = parameter;
    
    // Check if parameter is a number (from "1", "2", "deck 1", "deck 2", etc.)
    final deckNumber = int.tryParse(parameter);
    debugPrint('MainApp: Parsed deck number: $deckNumber');
    
    if (deckNumber != null) {
      // Get deck by index (deck number - 1)
      final decks = deckProvider.decks;
      debugPrint('MainApp: Available decks count: ${decks.length}');
      for (int i = 0; i < decks.length; i++) {
        debugPrint('MainApp: Deck ${i + 1}: "${decks[i].name}" (${decks[i].cards.length} cards)');
      }
      
      if (deckNumber > 0 && deckNumber <= decks.length) {
        deck = decks[deckNumber - 1];
        deckIdentifier = 'Deck $deckNumber: ${deck.name}';
        debugPrint('MainApp: Found deck: ${deck.name}');
      } else {
        deckIdentifier = 'Deck $deckNumber';
        debugPrint('MainApp: Deck number $deckNumber out of range (1-${decks.length})');
      }
    } else {
      // Get deck by name - try exact match first, then partial match
      deck = deckProvider.findDeckByName(parameter);
      if (deck == null) {
        // Try to find any deck that contains the parameter as a word
        final decks = deckProvider.decks;
        for (final d in decks) {
          if (d.name.toLowerCase().split(' ').any((word) => 
              word.startsWith(parameter.toLowerCase()) || 
              parameter.toLowerCase().startsWith(word))) {
            deck = d;
            break;
          }
        }
      }
      deckIdentifier = parameter;
      debugPrint('MainApp: Searching for deck by name: "$parameter", found: ${deck?.name ?? 'null'}');
    }
    
    debugPrint('MainApp: Final deck result - deck: ${deck?.name ?? 'null'}, identifier: $deckIdentifier');
    
    if (deck != null) {
      if (deck.cards.isNotEmpty) {
        debugPrint('MainApp: Navigating to deck: ${deck.name}');
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => StudyDeckScreen(deck: deck!),
          ),
        );
        _showCommandFeedback('Opening $deckIdentifier');
      } else {
        debugPrint('MainApp: Deck has no cards: ${deck.name}');
        _showCommandFeedback('$deckIdentifier has no cards yet', isError: true);
      }
    } else {
      debugPrint('MainApp: Deck not found for identifier: $deckIdentifier');
      _showCommandFeedback('$deckIdentifier not found', isError: true);
    }
  }

  void _showCommandFeedback(String message, {bool isError = false}) {
    if (!mounted) return;
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError ? Icons.error_outline : Icons.check_circle_outline,
              color: Colors.white,
              size: 20,
            ),
            const SizedBox(width: 8),
            Text(message),
          ],
        ),
        backgroundColor: isError ? Colors.red : Colors.green,
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.only(
          bottom: 100,
          left: 16,
          right: 16,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer2<VoiceService, DeckProvider>(
      builder: (context, voiceService, deckProvider, child) {
        // Initialize services
        _initializeServices(voiceService, deckProvider);
        
        if (voiceService.isListening) {
          _pulseController.repeat(reverse: true);
        } else {
          _pulseController.stop();
          _pulseController.reset();
        }

        return Scaffold(
          body: const HomeScreen(),
          floatingActionButton: _buildVoiceFAB(voiceService),
          floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
        );
      },
    );
  }

  Widget _buildVoiceFAB(VoiceService voiceService) {
    return Stack(
      children: [
        // Voice control button
        AnimatedBuilder(
          animation: _pulseAnimation,
          builder: (context, child) {
            return Transform.scale(
              scale: voiceService.isListening ? _pulseAnimation.value : 1.0,
              child: FloatingActionButton(
                onPressed: voiceService.isAvailable
                    ? () {
                        if (voiceService.isListening) {
                          voiceService.stopListening();
                        } else {
                          voiceService.startListening();
                        }
                      }
                    : null,
                backgroundColor: voiceService.isListening
                    ? Colors.red
                    : voiceService.isAvailable
                        ? Theme.of(context).primaryColor
                        : Colors.grey,
                foregroundColor: Colors.white,
                heroTag: "voice_fab",
                child: Icon(
                  voiceService.isListening
                      ? Icons.mic
                      : voiceService.isAvailable
                          ? Icons.mic_none
                          : Icons.mic_off,
                  size: 28,
                ),
              ),
            );
          },
        ),
        
        // Voice status overlay
        if (voiceService.isListening)
          Positioned(
            bottom: 70,
            right: -60,
            child: _buildVoiceStatusOverlay(voiceService),
          ),
      ],
    );
  }

  Widget _buildVoiceStatusOverlay(VoiceService voiceService) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.black87,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.mic,
                color: Colors.red,
                size: 20,
              ),
              const SizedBox(width: 8),
              const Text(
                'Listening...',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          if (voiceService.recognizedWords.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              width: 200,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                voiceService.recognizedWords,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
