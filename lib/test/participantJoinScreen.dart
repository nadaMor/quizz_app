import 'package:flutter/material.dart';
import 'package:quizz_app/test/quizz_screen.dart';
import 'package:quizz_app/test/sessionService.dart';

class ParticipantJoinScreen extends StatefulWidget {
  const ParticipantJoinScreen({Key? key}) : super(key: key);

  @override
  State<ParticipantJoinScreen> createState() => _ParticipantJoinScreenState();
}

class _ParticipantJoinScreenState extends State<ParticipantJoinScreen> {
  final SessionService _sessionService = SessionService();
  final _formKey = GlobalKey<FormState>();
  final _codeController = TextEditingController();
  final _nameController = TextEditingController();
  
  bool _isJoining = false;

  @override
  void dispose() {
    _codeController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _joinSession() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isJoining = true;
    });

    try {
      final sessionCode = _codeController.text.trim().toUpperCase();
      final participantName = _nameController.text.trim();
      
      // Join session
      final participantData = await _sessionService.joinSession(
        sessionCode,
        participantName,
      );

      // Navigate to quiz screen
      if (!mounted) return;
      
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => QuizScreen(
            sessionId: participantData['sessionId'],
            participantId: participantData['participantId'],
            participantName: participantName,
          ),
        ),
      );
    } catch (error) {
      print('Error joining session: $error');
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to join session: ${error.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
      
      setState(() {
        _isJoining = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Join Quiz'),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // App logo or icon
                Icon(
                  Icons.quiz,
                  size: 80,
                  color: Theme.of(context).primaryColor,
                ),
                SizedBox(height: 24),
                
                Text(
                  'Join a Quiz Session',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 32),
                
                // Session code field
                TextFormField(
                  controller: _codeController,
                  decoration: InputDecoration(
                    labelText: 'Session Code',
                    hintText: 'Enter the code provided by the presenter',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.code),
                  ),
                  textCapitalization: TextCapitalization.characters,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter the session code';
                    }
                    return null;
                  },
                ),
                SizedBox(height: 16),
                
                // Name field
                TextFormField(
                  controller: _nameController,
                  decoration: InputDecoration(
                    labelText: 'Your Name',
                    hintText: 'Enter your name to appear on the leaderboard',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.person),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter your name';
                    }
                    return null;
                  },
                ),
                SizedBox(height: 32),
                
                // Join button
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _isJoining ? null : _joinSession,
                    child: _isJoining
                        ? CircularProgressIndicator(color: Colors.white)
                        : Text('JOIN QUIZ', style: TextStyle(fontSize: 16)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

