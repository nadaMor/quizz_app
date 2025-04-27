import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:quizz_app/services/auth_service.dart';
import 'package:quizz_app/services/quizz_services.dart';
import 'package:quizz_app/services/session_service.dart';
import 'appBar.dart';
import 'leftPanel.dart';
import 'rightPanel.dart';
import 'mainArea.dart';

class QuizzPage extends StatefulWidget {
  final Map<String, dynamic> userData;
  const QuizzPage({super.key, required this.userData});
  

  @override
  State<QuizzPage> createState() => _QuizzState();
  
}

class _QuizzState extends State<QuizzPage> {
  int _selectedQuestionIndex = 0;
  List<Map<String, dynamic>> _questions = [];
  String? _quizId; // Store the created quiz's document ID
  String? _sessionId; // Store the session ID

  final QuizService _quizService = QuizService(); 
  final SessionService _sessionService = SessionService();

   @override
  void initState() {
    super.initState();
    print('Received userData: ${widget.userData}');
    _createNewQuiz();
    
  }

  Future<void> _createNewQuiz() async {
    final user = widget.userData;
    String? quizId = await _quizService.createNewQuiz(user['uid']);
    if (quizId != null) {
      setState(() {
        _quizId = quizId;
      });
      print('New quiz created with ID: $quizId');
    }
  }


  Future<void> _createNewSession() async {
    if (_quizId != null) {
      String? sessionId = await _sessionService.createNewSession(_quizId!);
      if (sessionId != null) {
        setState(() {
          _sessionId = sessionId;
        });
        print('Session created with ID: $sessionId');
      }
    }
  }

  Future<void> _addQuestion() async {
    if (_quizId == null) {
      print('Quiz not created yet.');
      return;
    }

    await _quizService.addQuestion(_quizId!);
    setState(() {
      _questions.add({
        'type': 'question',
        'text': 'New Question ${_questions.length + 1}',
        'options': ['Option 1', 'Option 2', 'Option 3', 'Option 4'],
        'correctOption': [false, false, true, false],
        'votes': [0, 0, 0, 0],
      });
    });

    if (_questions.length == 1) {
      _createNewSession();
    }
  }

  int _selectedVisualization = 0; // 0 = bars, 1 = pie, 2 = donut
  final TextEditingController _searchController = TextEditingController();
  bool _isSearchVisible = false;

  void _handleLogout() async {
    await AuthService().signout(context: context);
  }

  void _selectQuestion(int index) {
    setState(() {
      _selectedQuestionIndex = index;
    });
  }

  void _removeQuestion(int index) {
    setState(() {
      _questions.removeAt(index);
      if (_selectedQuestionIndex >= index && _selectedQuestionIndex > 0) {
        _selectedQuestionIndex--;
      }
    });
  }



  void _addLeaderboard(String title) {
    setState(() {
      _questions.add({
        'type': 'leaderboard',
        'title': title,
        'entries': [
          {'name': 'user1', 'score': 0},
          {'name': 'user2', 'score': 0},
          {'name': 'user3', 'score': 0},
        ]
      });
    });
  }

  void _toggleSearch() {
    setState(() {
      _isSearchVisible = !_isSearchVisible;
    });
  }

  void _changeVisualization(int visualizationType) {
    setState(() {
      _selectedVisualization = visualizationType;
    });
  }

  void _updateOptionCorrect(int optionIndex, bool? isCorrect) {
    final currentItem = _questions[_selectedQuestionIndex];
    setState(() {
      // Reset all correct options to false
      for (int i = 0; i < currentItem['correctOption'].length; i++) {
        currentItem['correctOption'][i] = false;
      }
      // Set the selected one to true
      currentItem['correctOption'][optionIndex] = isCorrect ?? false;
    });
  }

  void _updateOptionText(int optionIndex, String newText) {
    setState(() {
      _questions[_selectedQuestionIndex]['options'][optionIndex] = newText;
    });
  }

  void _removeOption(int optionIndex) {
    setState(() {
      final currentItem = _questions[_selectedQuestionIndex];
      currentItem['options'].removeAt(optionIndex);
      currentItem['correctOption'].removeAt(optionIndex);
      currentItem['votes'].removeAt(optionIndex);
    });
  }

  void _addOption() {
    setState(() {
      final currentItem = _questions[_selectedQuestionIndex];
      currentItem['options'].add('New Option');
      currentItem['correctOption'].add(false);
      currentItem['votes'].add(0);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: QuizzAppBar(
        isSearchVisible: _isSearchVisible,
        searchController: _searchController,
        onSearchToggle: _toggleSearch,
        onLogout: _handleLogout,
      ),
      body: SafeArea(
        child: Row(
          children: [
            LeftSidebar(
              questions: _questions,
              selectedQuestionIndex: _selectedQuestionIndex,
              onQuestionSelected: _selectQuestion,
              onQuestionRemoved: _removeQuestion,
              onAddQuestion: _addQuestion,
              onLeaderboardAdded: _addLeaderboard,
            ),
            Expanded(
  child: _questions.isEmpty 
      ? Center(child: Text('Aucune question. Ajoutez une question pour commencer.'))
      : Row(
          children: [
            MainContent(
              currentItem: _questions[_selectedQuestionIndex],
              selectedVisualization: _selectedVisualization,
              selectedQuestionIndex: _selectedQuestionIndex,
            ),
            RightPanel(
              currentItem: _questions[_selectedQuestionIndex],
              selectedVisualization: _selectedVisualization,
              onVisualizationChanged: _changeVisualization,
              onOptionCorrectChanged: _updateOptionCorrect,
              onOptionTextChanged: _updateOptionText,
              onOptionRemoved: _removeOption,
              onAddOption: _addOption,
            ),
          ],
        ),
),

          ],
        ),
      ),
    );
  }
}