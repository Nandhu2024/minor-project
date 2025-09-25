import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:permission_handler/permission_handler.dart';

enum VoiceCommand {
  home,
  selectDeck,
  answer,
  next,
  back,
  unknown,
}

class VoiceService with ChangeNotifier {
  final SpeechToText _speechToText = SpeechToText();
  bool _isListening = false;
  bool _isAvailable = false;
  String _recognizedWords = '';
  VoiceCommand? _lastCommand;
  String? _commandParameter; // For commands like "select car deck"

  bool get isListening => _isListening;
  bool get isAvailable => _isAvailable;
  String get recognizedWords => _recognizedWords;
  VoiceCommand? get lastCommand => _lastCommand;
  String? get commandParameter => _commandParameter;

  Future<void> initialize() async {
    try {
      debugPrint('VoiceService: Starting initialization...');
      
      // Request microphone permission
      final status = await Permission.microphone.status;
      debugPrint('VoiceService: Microphone permission status: $status');
      
      if (status != PermissionStatus.granted) {
        final result = await Permission.microphone.request();
        debugPrint('VoiceService: Permission request result: $result');
        if (result != PermissionStatus.granted) {
          debugPrint('VoiceService: Microphone permission denied');
          return;
        }
      }

      _isAvailable = await _speechToText.initialize(
        onError: (error) {
          debugPrint('VoiceService: Speech recognition error: $error');
          _stopListening();
        },
        onStatus: (status) {
          debugPrint('VoiceService: Speech recognition status: $status');
          if (status == 'done' || status == 'notListening') {
            _stopListening();
          }
        },
      );
      
      debugPrint('VoiceService: Initialization complete. Available: $_isAvailable');
      notifyListeners();
    } catch (e) {
      debugPrint('Error initializing speech recognition: $e');
      _isAvailable = false;
      notifyListeners();
    }
  }

  Future<void> startListening() async {
    debugPrint('VoiceService: startListening called. Available: $_isAvailable, Currently listening: $_isListening');
    
    if (!_isAvailable || _isListening) {
      debugPrint('VoiceService: Cannot start listening - not available or already listening');
      return;
    }

    try {
      debugPrint('VoiceService: Starting to listen...');
      _recognizedWords = '';
      _lastCommand = null;
      _commandParameter = null;
      
      await _speechToText.listen(
        onResult: (result) {
          _recognizedWords = result.recognizedWords.toLowerCase();
          debugPrint('VoiceService: Speech result - words: "${result.recognizedWords}", final: ${result.finalResult}');
          
          // Process both final and confident partial results
          if (result.finalResult || (result.hasConfidenceRating && result.confidence > 0.8)) {
            debugPrint('VoiceService: Processing speech result: "${_recognizedWords}"');
            _processVoiceCommand(_recognizedWords);
          }
          notifyListeners();
        },
        listenFor: const Duration(seconds: 4),
        pauseFor: const Duration(seconds: 2),
        partialResults: true,
        onSoundLevelChange: (level) {
          // Optional: handle sound level changes
        },
      );
      
      _isListening = true;
      notifyListeners();
    } catch (e) {
      debugPrint('Error starting speech recognition: $e');
    }
  }

  void _stopListening() {
    if (_isListening) {
      _speechToText.stop();
      _isListening = false;
      
      // Process any remaining recognized words when stopping
      if (_recognizedWords.isNotEmpty) {
        debugPrint('VoiceService: Processing remaining words on stop: "$_recognizedWords"');
        _processVoiceCommand(_recognizedWords);
      }
      
      notifyListeners();
    }
  }

  void stopListening() {
    _stopListening();
  }

  void _processVoiceCommand(String words) {
    final cleanWords = words.trim().toLowerCase();
    debugPrint('VoiceService: Processing command: "$cleanWords"');
    
    // Home command
    if (cleanWords.contains('home') || cleanWords.contains('go home')) {
      _lastCommand = VoiceCommand.home;
      _commandParameter = null;
      debugPrint('VoiceService: Set HOME command');
    }
    // Single number commands (1, 2, 3, etc.) or number words (one, two, three, etc.)
    else if (RegExp(r'^\d+$').hasMatch(cleanWords) || _isNumberWord(cleanWords)) {
      _lastCommand = VoiceCommand.selectDeck;
      _commandParameter = _convertToNumber(cleanWords); // Convert to number string
      debugPrint('VoiceService: Set selectDeck command with parameter: $_commandParameter');
    }
    // Select deck command - handles multiple formats
    else if ((cleanWords.contains('select') && cleanWords.contains('deck')) || 
             cleanWords.startsWith('deck ') || 
             cleanWords.startsWith('open ')) {
      _lastCommand = VoiceCommand.selectDeck;
      
      if (cleanWords.startsWith('deck ')) {
        // Handle "deck 1", "deck one", etc.
        final words = cleanWords.split(' ');
        if (words.length >= 2) {
          final deckIdentifier = words[1];
          _commandParameter = _convertToNumber(deckIdentifier); // Convert word to number
          debugPrint('VoiceService: Set deck command with parameter: $_commandParameter');
        }
      } else if (cleanWords.startsWith('open ')) {
        // Handle "open cars", "open math", "open deck 1", etc.
        final words = cleanWords.split(' ');
        if (words.length >= 2) {
          if (words.contains('deck') && words.length >= 3) {
            // "open deck cars" or "open deck 1"
            final deckIndex = words.indexOf('deck');
            if (deckIndex + 1 < words.length) {
              final deckIdentifier = words[deckIndex + 1];
              _commandParameter = _isNumberWord(deckIdentifier) || RegExp(r'^\d+$').hasMatch(deckIdentifier) 
                  ? _convertToNumber(deckIdentifier) 
                  : deckIdentifier;
            }
          } else {
            // "open cars", "open math"
            final deckName = words.sublist(1).join(' ');
            _commandParameter = deckName;
          }
          debugPrint('VoiceService: Set open command with parameter: $_commandParameter');
        }
      } else {
        // Handle "select [name] deck"
        final words = cleanWords.split(' ');
        final selectIndex = words.indexOf('select');
        final deckIndex = words.indexOf('deck');
        
        if (selectIndex != -1 && deckIndex != -1 && deckIndex > selectIndex + 1) {
          final deckNameWords = words.sublist(selectIndex + 1, deckIndex);
          _commandParameter = deckNameWords.join(' ');
        }
      }
    }
    // Answer command
    else if (cleanWords.contains('answer') || cleanWords.contains('show answer')) {
      _lastCommand = VoiceCommand.answer;
      _commandParameter = null;
    }
    // Next command
    else if (cleanWords.contains('next') || cleanWords.contains('next card')) {
      _lastCommand = VoiceCommand.next;
      _commandParameter = null;
    }
    // Back command
    else if (cleanWords.contains('back') || cleanWords.contains('go back')) {
      _lastCommand = VoiceCommand.back;
      _commandParameter = null;
    }
    else {
      // Try to use the command as a direct deck name
      _lastCommand = VoiceCommand.selectDeck;
      _commandParameter = cleanWords; // Use the whole phrase as deck name
      debugPrint('VoiceService: Trying as deck name: "$cleanWords"');
    }
  }

  void clearLastCommand() {
    _lastCommand = null;
    _commandParameter = null;
    notifyListeners();
  }

  // Helper method to check if a word is a number word
  bool _isNumberWord(String word) {
    const numberWords = {
      'one': '1', 'two': '2', 'three': '3', 'four': '4', 'five': '5',
      'six': '6', 'seven': '7', 'eight': '8', 'nine': '9', 'ten': '10',
      'eleven': '11', 'twelve': '12', 'thirteen': '13', 'fourteen': '14', 'fifteen': '15',
      'sixteen': '16', 'seventeen': '17', 'eighteen': '18', 'nineteen': '19', 'twenty': '20'
    };
    return numberWords.containsKey(word);
  }

  // Helper method to convert number words to digits
  String _convertToNumber(String word) {
    const numberWords = {
      'one': '1', 'two': '2', 'three': '3', 'four': '4', 'five': '5',
      'six': '6', 'seven': '7', 'eight': '8', 'nine': '9', 'ten': '10',
      'eleven': '11', 'twelve': '12', 'thirteen': '13', 'fourteen': '14', 'fifteen': '15',
      'sixteen': '16', 'seventeen': '17', 'eighteen': '18', 'nineteen': '19', 'twenty': '20'
    };
    
    // If it's already a digit, return as is
    if (RegExp(r'^\d+$').hasMatch(word)) {
      return word;
    }
    
    // Convert number word to digit
    return numberWords[word] ?? word;
  }

  @override
  void dispose() {
    _speechToText.cancel();
    super.dispose();
  }
}
