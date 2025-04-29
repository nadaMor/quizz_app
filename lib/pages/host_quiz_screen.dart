import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:quizz_app/services/quizz_services.dart';
import 'package:quizz_app/services/session_service.dart';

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
  final QuizService _quizService = QuizService();
  final SessionService _sessionService = SessionService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  String _sessionId = '';
  String _sessionCode = '';
  String _quizTitle = '';
  List<Map<String, dynamic>> _questions = [];
  int _currentQuestionIndex = -1;
  String? _currentQuestionId;
  List<Map<String, dynamic>> _participants = [];
  String _quizStatus = 'waiting'; // waiting, active, finished
  
  bool _isLoading = true;
  
  @override
  void initState() {
    super.initState();
    _initializeQuizSession();
  }
  
  Future<void> _initializeQuizSession() async {
    try {
      // Load quiz data
      final quizData = await _quizService.getQuizById(widget.quizId);
      final questions = await _quizService.getQuestions(widget.quizId);
      
      // Create a session for this quiz
      final sessionData = await _sessionService.createSession(widget.quizId);
      
      setState(() {
        _sessionId = sessionData['id'];
        _sessionCode = sessionData['code'];
        _quizTitle = quizData['titre'];
        _questions = questions;
        _isLoading = false;
      });
      
      // Listen for participants
      _listenForParticipants();
    } catch (error) {
      print('Error initializing quiz session: $error');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to initialize quiz session: $error'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
  
  void _listenForParticipants() {
    _firestore
        .collection('sessions')
        .doc(_sessionId)
        .collection('participants')
        .snapshots()
        .listen((snapshot) {
      final participants = snapshot.docs.map((doc) => {
        'id': doc.id,
        ...doc.data(),
      }).toList();
      
      setState(() {
        _participants = participants;
      });
    });
  }
  
  Future<void> _startQuiz() async {
    if (_questions.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Cannot start quiz: no questions found'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    
    try {
      await _sessionService.startQuizSession(_sessionId);
      
      setState(() {
        _quizStatus = 'active';
        _currentQuestionIndex = 0;
        _currentQuestionId = _questions[0]['id'];
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Quiz started!')),
      );
    } catch (error) {
      print('Error starting quiz: $error');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to start quiz: $error'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
  
  Future<void> _nextQuestion() async {
    if (_currentQuestionIndex >= _questions.length - 1) {
      _endQuiz();
      return;
    }
    
    try {
      final nextQuestionId = await _sessionService.moveToNextQuestion(_sessionId);
      
      if (nextQuestionId == null) {
        _endQuiz();
        return;
      }
      
      setState(() {
        _currentQuestionIndex++;
        _currentQuestionId = nextQuestionId;
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Moved to question ${_currentQuestionIndex + 1}')),
      );
    } catch (error) {
      print('Error moving to next question: $error');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to move to next question: $error'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
  
  Future<void> _endQuiz() async {
    try {
      await _sessionService.endSession(_sessionId);
      
      setState(() {
        _quizStatus = 'finished';
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Quiz completed!')),
      );
    } catch (error) {
      print('Error ending quiz: $error');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to end quiz: $error'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
  
  void _copySessionCode() {
    Clipboard.setData(ClipboardData(text: _sessionCode));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Session code copied to clipboard')),
    );
  }
  
  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: Text('Loading Quiz...')),
        body: Center(child: CircularProgressIndicator()),
      );
    }
    
    return Scaffold(
      appBar: AppBar(
        title: Text('Hosting: $_quizTitle'),
        actions: [
          if (_quizStatus == 'active')
            IconButton(
              icon: Icon(Icons.stop),
              onPressed: _endQuiz,
              tooltip: 'End Quiz',
            ),
        ],
      ),
      body: Column(
        children: [
          // Session info card
          Card(
            margin: EdgeInsets.all(16),
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Session Code',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Row(
                    children: [
                      Text(
                        _sessionCode,
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(width: 8),
                      IconButton(
                        icon: Icon(Icons.copy),
                        onPressed: _copySessionCode,
                        tooltip: 'Copy code',
                      ),
                    ],
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Participants: ${_participants.length}',
                    style: TextStyle(fontSize: 16),
                  ),
                ],
              ),
            ),
          ),
          
          // Quiz status / controls
          if (_quizStatus == 'waiting')
            Expanded(child: _buildWaitingView())
          else if (_quizStatus == 'active')
            Expanded(child: _buildActiveQuizView())
          else
            Expanded(child: _buildQuizResultsView()),
        ],
      ),
    );
  }
  
  Widget _buildWaitingView() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          'Waiting for participants to join...',
          style: TextStyle(fontSize: 18),
        ),
        SizedBox(height: 20),
        
        // Show participants list
        if (_participants.isNotEmpty)
          Expanded(
            child: Column(
              children: [
                Text(
                  'Participants:',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 10),
                Expanded(
                  child: ListView.builder(
                    itemCount: _participants.length,
                    itemBuilder: (context, index) {
                      return ListTile(
                        leading: CircleAvatar(
                          child: Text((index + 1).toString()),
                        ),
                        title: Text(_participants[index]['nom'] as String),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        
        SizedBox(height: 20),
        ElevatedButton.icon(
          icon: Icon(Icons.play_arrow),
          label: Text('Start Quiz'),
          style: ElevatedButton.styleFrom(
            padding: EdgeInsets.symmetric(horizontal: 32, vertical: 16),
          ),
          onPressed: _participants.isNotEmpty ? _startQuiz : null,
        ),
      ],
    );
  }
  
  Widget _buildActiveQuizView() {
    if (_currentQuestionIndex < 0 || _currentQuestionIndex >= _questions.length) {
      return Center(child: Text('No active question'));
    }
    
    final currentQuestion = _questions[_currentQuestionIndex];
    final responses = currentQuestion['responses'] as List<Map<String, dynamic>>;
    
    return Padding(
      padding: EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Question status
          Row(
            children: [
              Text(
                'Question ${_currentQuestionIndex + 1}/${_questions.length}',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              Spacer(),
              Text(
                'Time limit: ${currentQuestion['temps']} seconds',
                style: TextStyle(fontSize: 16),
              ),
            ],
          ),
          
          SizedBox(height: 20),
          
          // Question text
          Text(
            currentQuestion['question'],
            style: TextStyle(fontSize: 24),
          ),
          
          SizedBox(height: 20),
          
          // Answers
          Expanded(
            child: ListView.builder(
              itemCount: responses.length,
              itemBuilder: (context, index) {
                final response = responses[index];
                final isCorrect = response['estCorrecte'] as bool;
                final votes = response['votes'] as int? ?? 0;
                
                return Card(
                  color: isCorrect ? Colors.green.shade100 : null,
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: isCorrect ? Colors.green : Colors.grey.shade300,
                      child: Icon(
                        isCorrect ? Icons.check : Icons.close,
                        color: Colors.white,
                      ),
                    ),
                    title: Text(response['reponse'] as String),
                    trailing: Text(
                      'Votes: $votes',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                );
              },
            ),
          ),
          
          SizedBox(height: 20),
          
          // Next question button
          Center(
            child: ElevatedButton.icon(
              icon: Icon(Icons.navigate_next),
              label: _currentQuestionIndex < _questions.length - 1
                  ? Text('Next Question')
                  : Text('Finish Quiz'),
              style: ElevatedButton.styleFrom(
                padding: EdgeInsets.symmetric(horizontal: 32, vertical: 16),
              ),
              onPressed: _nextQuestion,
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildQuizResultsView() {
    return Padding(
      padding: EdgeInsets.all(16),
      child: Column(
        children: [
          Text(
            'Quiz Completed',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 20),
          
          Text(
            'Final Leaderboard',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 10),
          
          // Leaderboard
          Expanded(
            child: _participants.isEmpty
                ? Center(child: Text('No participants'))
                : ListView.builder(
                    itemCount: _participants.length,
                    itemBuilder: (context, index) {
                      final participant = _participants[index];
                      final rank = participant['classement'] as int;
                      final name = participant['nom'] as String;
                      final score = participant['score'] as int;
                      
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: _getColorForRank(rank),
                          child: Text(rank.toString()),
                        ),
                        title: Text(name),
                        trailing: Text(
                          '$score pts',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      );
                    },
                  ),
          ),
          
          SizedBox(height: 20),
          
          // Back to quizzes button
          ElevatedButton.icon(
            icon: Icon(Icons.home),
            label: Text('Back to Quizzes'),
            style: ElevatedButton.styleFrom(
              padding: EdgeInsets.symmetric(horizontal: 32, vertical: 16),
            ),
            onPressed: () {
              Navigator.of(context).pop();
            },
          ),
        ],
      ),
    );
  }
  
  Color _getColorForRank(int rank) {
    if (rank == 1) return Colors.amber;
    if (rank == 2) return Colors.grey[400]!;
    if (rank == 3) return Colors.brown[300]!;
    return Colors.blue[100]!;
  }
}