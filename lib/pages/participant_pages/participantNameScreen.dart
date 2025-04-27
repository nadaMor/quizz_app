import 'package:flutter/material.dart';
import 'package:quizz_app/services/session_service.dart';

class ParticipantNameScreen extends StatefulWidget {
  final String sessionId;
  final String quizId;

  const ParticipantNameScreen({
    super.key,
    required this.sessionId,
    required this.quizId,
  });

  @override
  State<ParticipantNameScreen> createState() => _ParticipantNameScreenState();
}

class _ParticipantNameScreenState extends State<ParticipantNameScreen> {
  final TextEditingController _nameController = TextEditingController();
  final FirestoreService _firestoreService = FirestoreService();
  bool _isLoading = false;
  String? _errorMessage;

  Future<void> _registerParticipant() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // Generate a unique ID for the participant (no authentication needed)
      final participantId = DateTime.now().microsecondsSinceEpoch.toString();

      // Register participant directly
      await _firestoreService.registerParticipant(
        sessionId: widget.sessionId,
        name: _nameController.text.trim(),
        participantId: participantId,  // Add this parameter to your service
      );

      if (!mounted) return;
      Navigator.pushReplacementNamed(context, '/quiz_screen', arguments: {
        'sessionId': widget.sessionId,
        'quizId': widget.quizId,
        'participantId': participantId,
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Registration failed: ${e.toString()}';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                'LOGO',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 40),

              TextField(
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: 'Enter your name',
                  border: const OutlineInputBorder(),
                  filled: true,
                  fillColor: Colors.grey[100],
                ),
                textCapitalization: TextCapitalization.words,
              ),
              const SizedBox(height: 20),

              if (_errorMessage != null)
                Text(
                  _errorMessage!,
                  style: const TextStyle(color: Colors.red),
                ),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _registerParticipant,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    backgroundColor: Colors.black,
                    foregroundColor: Colors.white,
                  ),
                  child: _isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text('Join Quiz'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }
}