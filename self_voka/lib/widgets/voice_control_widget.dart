import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/voice_service.dart';

class VoiceControlWidget extends StatefulWidget {
  final Widget child;
  final VoidCallback? onHomeCommand;
  final Function(String)? onSelectDeckCommand;
  final VoidCallback? onAnswerCommand;
  final VoidCallback? onNextCommand;
  final VoidCallback? onBackCommand;

  const VoiceControlWidget({
    super.key,
    required this.child,
    this.onHomeCommand,
    this.onSelectDeckCommand,
    this.onAnswerCommand,
    this.onNextCommand,
    this.onBackCommand,
  });

  @override
  State<VoiceControlWidget> createState() => _VoiceControlWidgetState();
}

class _VoiceControlWidgetState extends State<VoiceControlWidget>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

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

    // Initialize voice service
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<VoiceService>().initialize();
    });
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<VoiceService>(
      builder: (context, voiceService, child) {
        // Handle voice commands
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _handleVoiceCommand(voiceService);
        });

        return Scaffold(
          body: widget.child,
          floatingActionButton: Stack(
            children: [
              // Main voice control button
              Positioned(
                bottom: 16,
                right: 16,
                child: _buildVoiceButton(voiceService),
              ),
              
              // Voice status overlay
              if (voiceService.isListening)
                Positioned(
                  bottom: 90,
                  right: 16,
                  child: _buildVoiceStatusOverlay(voiceService),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildVoiceButton(VoiceService voiceService) {
    if (voiceService.isListening) {
      _pulseController.repeat(reverse: true);
    } else {
      _pulseController.stop();
      _pulseController.reset();
    }

    return AnimatedBuilder(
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
          const SizedBox(height: 8),
          _buildCommandHints(),
        ],
      ),
    );
  }

  Widget _buildCommandHints() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Voice Commands:',
          style: TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        ...['• "Home" - Go to home', '• "Select [deck] deck"', '• "Answer" - Show answer', '• "Next" - Next card']
            .map((command) => Text(
                  command,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 10,
                  ),
                )),
      ],
    );
  }

  void _handleVoiceCommand(VoiceService voiceService) {
    if (voiceService.lastCommand == null) return;

    final command = voiceService.lastCommand!;
    final parameter = voiceService.commandParameter;

    switch (command) {
      case VoiceCommand.home:
        widget.onHomeCommand?.call();
        _showCommandFeedback('Going to home');
        break;
      case VoiceCommand.selectDeck:
        if (parameter != null && widget.onSelectDeckCommand != null) {
          widget.onSelectDeckCommand!(parameter);
          _showCommandFeedback('Selecting $parameter deck');
        }
        break;
      case VoiceCommand.answer:
        widget.onAnswerCommand?.call();
        _showCommandFeedback('Showing answer');
        break;
      case VoiceCommand.next:
        widget.onNextCommand?.call();
        _showCommandFeedback('Next card');
        break;
      case VoiceCommand.back:
        widget.onBackCommand?.call();
        _showCommandFeedback('Going back');
        break;
      case VoiceCommand.unknown:
        _showCommandFeedback('Command not recognized', isError: true);
        break;
    }

    // Clear the command after handling
    voiceService.clearLastCommand();
  }

  void _showCommandFeedback(String message, {bool isError = false}) {
    if (!mounted) return;
    
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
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
}
