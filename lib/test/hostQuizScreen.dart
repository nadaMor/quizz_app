import 'dart:async'; 
import 'package:flutter/material.dart';
import 'package:quizz_app/test/sessionService.dart';
import 'package:quizz_app/test/quizControlScreen.dart';

class HostQuizScreen extends StatefulWidget {
  final String quizId;
  final String adminId;

  const HostQuizScreen({
    Key? key,
    required this.quizId,
    required this.adminId,
  }) : super(key: key);

  @override
  State<HostQuizScreen> createState() => _HostQuizScreenState();
}

class _HostQuizScreenState extends State<HostQuizScreen> {
  final SessionService _sessionService = SessionService();
  String? _sessionCode;
  String? _sessionId;
  bool _isLoading = true;
  bool _hasStarted = false;
  int _participantCount = 0;
  StreamSubscription? _participantsSubscription;

  @override
  void initState() {
    super.initState();
    _createSession();
  }

  @override
  void dispose() {
    _participantsSubscription?.cancel();
    super.dispose();
  }

  Future<void> _createSession() async {
    try {
      final sessionData = await _sessionService.createSession(widget.quizId);
      
      setState(() {
        _sessionCode = sessionData['code'];
        _sessionId = sessionData['id'];
        _isLoading = false;
      });

      // Listen for participants joining
      _participantsSubscription = _sessionService
          .getParticipantsStream(_sessionId!)
          .listen((participants) {
            setState(() {
              _participantCount = participants.size;
            });
          });
    } catch (error) {
      print('Error creating session: $error');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to create session: ${error.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _startQuiz() async {
    try {
      await _sessionService.startQuizSession(_sessionId!);
      setState(() {
        _hasStarted = true;
      });
      
      // Navigate to quiz control screen
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => QuizControlScreen(
            sessionId: _sessionId!,
            quizId: widget.quizId,
          ),
        ),
      );
    } catch (error) {
      print('Error starting quiz: $error');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to start quiz: ${error.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Host Quiz Session'),
        actions: [
          if (_sessionCode != null && !_hasStarted)
            IconButton(
              icon: Icon(Icons.refresh),
              onPressed: () {
                // Refresh participant count
                _participantsSubscription?.cancel();
                _participantsSubscription = _sessionService
                    .getParticipantsStream(_sessionId!)
                    .listen((participants) {
                      setState(() {
                        _participantCount = participants.size;
                      });
                    });
              },
            ),
        ],
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : _buildSessionInfo(),
    );
  }

  Widget _buildSessionInfo() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Session Code',
              style: TextStyle(fontSize: 18, color: Colors.grey),
            ),
            SizedBox(height: 8),
            Text(
              _sessionCode!,
              style: TextStyle(
                fontSize: 48,
                fontWeight: FontWeight.bold,
                letterSpacing: 4,
                color: Theme.of(context).primaryColor,
              ),
            ),
            SizedBox(height: 32),
            Icon(
              Icons.people,
              size: 48,
              color: Colors.grey,
            ),
            Text(
              '$_participantCount participant${_participantCount != 1 ? 's' : ''} joined',
              style: TextStyle(fontSize: 18),
            ),
            SizedBox(height: 48),
            if (!_hasStarted)
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _participantCount > 0 ? _startQuiz : null,
                  child: Text(
                    'START QUIZ',
                    style: TextStyle(fontSize: 18),
                  ),
                ),
              ),
            if (_hasStarted)
              Text(
                'Quiz has started!',
                style: TextStyle(
                  fontSize: 18,
                  color: Colors.green,
                ),
              ),
          ],
        ),
      ),
    );
  }
}