import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:quizz_app/pages/participant_pages/participantNameScreen.dart';
import 'package:quizz_app/services/session_service.dart';

class ParticipantJoinScreen extends StatefulWidget {
  const ParticipantJoinScreen({super.key});

  @override
  State<ParticipantJoinScreen> createState() => _ParticipantJoinScreenState();
}

class _ParticipantJoinScreenState extends State<ParticipantJoinScreen> {
  final TextEditingController _codeController = TextEditingController();
  final SessionService _sessionService = SessionService();
  bool _isLoading = false;
  String? _errorMessage;

  Future<void> _verifyAndJoin() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final sessionData = '';
      //await _sessionService.verifySessionCode(
      //  _codeController.text.trim(),
      //);

      if (sessionData == null) {
        throw Exception('No session found with this code');
      }

      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ParticipantNameScreen(
            sessionId: '',
            //sessionData['sessionId'],
            quizId: '',
            //sessionData['quizId'],
          ),
        ),
      );
    } catch (e) {
      setState(() {
        _errorMessage = 'Error: ${e.toString()}';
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
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 24),
          child: Column(
            children: [
              const Text(
                'LOGO',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 24),

              Container(
                padding: const EdgeInsets.symmetric(vertical: 60, horizontal: 20),
                child: Column(
                  children: [
                    Text(
                      'Welcome to Mentimeter!',
                      style: GoogleFonts.raleway(
                        textStyle: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'From presentations to conversations',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.black54,
                      ),
                    ),
                    const SizedBox(height: 28),

                    const Text(
                      'Enter code to join a live Quiz',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 28),

                    TextField(
                      controller: _codeController,
                      decoration: InputDecoration(
                        hintText: '1234 5678',
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(horizontal: 16),
                      ),
                      keyboardType: TextInputType.number,
                      maxLength: 8,
                    ),
                    const SizedBox(height: 28),

                    if (_errorMessage != null)
                      Text(
                        _errorMessage!,
                        style: TextStyle(color: Colors.red),
                      ),

                    ElevatedButton(
                      onPressed: _isLoading ? null : _verifyAndJoin,
                      child: _isLoading 
                          ? CircularProgressIndicator()
                          : Text('Join'),
                    ),
                  ],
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
    _codeController.dispose();
    super.dispose();
  }
}