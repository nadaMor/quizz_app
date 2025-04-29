
import 'package:flutter/material.dart';
import 'package:quizz_app/test/quizzService.dart';

class CreateQuizScreen extends StatefulWidget {
  final String adminId;

  const CreateQuizScreen({Key? key, required this.adminId}) : super(key: key);

  @override
  State<CreateQuizScreen> createState() => _CreateQuizScreenState();
}

class _CreateQuizScreenState extends State<CreateQuizScreen> {
  final QuizService _quizService = QuizService();
  final _quizFormKey = GlobalKey<FormState>();
  final _questionFormKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _questionController = TextEditingController();
  final _responseControllers = <TextEditingController>[];
  final _correctAnswers = <bool>[];
  
  String? _quizId;
  String _quizTitle = '';
  List<Map<String, dynamic>> _questions = [];
  int _timeLimit = 30; // Default time limit
  bool _isCreatingQuiz = false;
  bool _isAddingQuestion = false;

  @override
  void initState() {
    super.initState();
    // Initialize 4 response fields by default
    for (int i = 0; i < 4; i++) {
      _responseControllers.add(TextEditingController());
      _correctAnswers.add(false);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _questionController.dispose();
    for (var controller in _responseControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _createQuiz() async {
    if (!_quizFormKey.currentState!.validate()) return;

    setState(() {
      _isCreatingQuiz = true;
    });

    try {
      _quizTitle = _titleController.text.trim();
      final quizId = await _quizService.createQuiz(widget.adminId, _quizTitle);
      
      setState(() {
        _quizId = quizId;
        _isCreatingQuiz = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Quiz created! Now add some questions.')),
      );
    } catch (error) {
      print('Error creating quiz: $error');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to create quiz: $error'),
          backgroundColor: Colors.red,
        ),
      );
      setState(() {
        _isCreatingQuiz = false;
      });
    }
  }

  Future<void> _addQuestion() async {
    if (!_questionFormKey.currentState!.validate()) return;

    // Ensure at least one answer is marked as correct
    if (!_correctAnswers.contains(true)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Please mark at least one answer as correct'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() {
      _isAddingQuestion = true;
    });

    try {
      final questionText = _questionController.text.trim();
      final questionId = await _quizService.addQuestion(_quizId!, questionText, _timeLimit);
      
      // Add responses
      for (int i = 0; i < _responseControllers.length; i++) {
        final responseText = _responseControllers[i].text.trim();
        if (responseText.isNotEmpty) {
          await _quizService.addResponse(_quizId!, questionId, responseText, _correctAnswers[i]);
        }
      }

      // Add to local list
      final newQuestion = {
        'id': questionId,
        'question': questionText,
        'temps': _timeLimit,
        'responses': _responseControllers
            .asMap()
            .entries
            .where((entry) => entry.value.text.trim().isNotEmpty)
            .map((entry) => {
                  'reponse': entry.value.text.trim(),
                  'estCorrecte': _correctAnswers[entry.key],
                })
            .toList(),
      };

      setState(() {
        _questions.add(newQuestion);
        _isAddingQuestion = false;
        
        // Reset form
        _questionController.clear();
        for (var controller in _responseControllers) {
          controller.clear();
        }
        for (int i = 0; i < _correctAnswers.length; i++) {
          _correctAnswers[i] = false;
        }
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Question added successfully!')),
      );
    } catch (error) {
      print('Error adding question: $error');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to add question: $error'),
          backgroundColor: Colors.red,
        ),
      );
      setState(() {
        _isAddingQuestion = false;
      });
    }
  }

  void _finishQuizCreation() {
    if (_questions.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Please add at least one question before finishing'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }
    
    Navigator.pop(context); // Return to dashboard
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_quizId == null ? 'Create New Quiz' : 'Add Questions'),
        actions: [
          if (_quizId != null)
            TextButton(
              onPressed: _questions.isEmpty ? null : _finishQuizCreation,
              child: Text(
                'FINISH',
                style: TextStyle(
                  color: _questions.isEmpty ? Colors.grey : Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
        ],
      ),
      body: _quizId == null ? _buildQuizCreationForm() : _buildQuestionCreationForm(),
    );
  }

  Widget _buildQuizCreationForm() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Form(
        key: _quizFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Quiz Details',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 16),
            TextFormField(
              controller: _titleController,
              decoration: InputDecoration(
                labelText: 'Quiz Title',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.title),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter a quiz title';
                }
                return null;
              },
            ),
            SizedBox(height: 24),
            ElevatedButton(
              onPressed: _isCreatingQuiz ? null : _createQuiz,
              style: ElevatedButton.styleFrom(
                padding: EdgeInsets.symmetric(vertical: 16),
              ),
              child: _isCreatingQuiz
                  ? CircularProgressIndicator(color: Colors.white)
                  : Text('CREATE QUIZ', style: TextStyle(fontSize: 16)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuestionCreationForm() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Quiz title display
          Card(
            margin: EdgeInsets.only(bottom: 16),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Quiz: $_quizTitle',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 8),
                  Text('Questions: ${_questions.length}'),
                ],
              ),
            ),
          ),

          // Question form
          Form(
            key: _questionFormKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Add New Question',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 16),
                
                // Question text field
                TextFormField(
                  controller: _questionController,
                  decoration: InputDecoration(
                    labelText: 'Question',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter a question';
                    }
                    return null;
                  },
                ),
                SizedBox(height: 16),
                
                // Time limit slider
                Row(
                  children: [
                    Icon(Icons.timer),
                    SizedBox(width: 8),
                    Text('Time Limit: $_timeLimit seconds'),
                    Expanded(
                      child: Slider(
                        value: _timeLimit.toDouble(),
                        min: 5,
                        max: 60,
                        divisions: 11,
                        onChanged: (value) {
                          setState(() {
                            _timeLimit = value.round();
                          });
                        },
                      ),
                    ),
                  ],
                ),
                
                SizedBox(height: 16),
                Text(
                  'Answer Options',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 8),
                
                // Response fields
                for (int i = 0; i < _responseControllers.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12.0),
                    child: Row(
                      children: [
                        Checkbox(
                          value: _correctAnswers[i],
                          onChanged: (value) {
                            setState(() {
                              _correctAnswers[i] = value ?? false;
                            });
                          },
                        ),
                        Expanded(
                          child: TextFormField(
                            controller: _responseControllers[i],
                            decoration: InputDecoration(
                              labelText: 'Answer ${i + 1}',
                              border: OutlineInputBorder(),
                              hintText: i < 2 ? 'Required' : 'Optional',
                            ),
                            validator: (value) {
                              if (i < 2 && (value == null || value.trim().isEmpty)) {
                                return 'At least 2 answers required';
                              }
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                
                SizedBox(height: 24),
                ElevatedButton(
                  onPressed: _isAddingQuestion ? null : _addQuestion,
                  style: ElevatedButton.styleFrom(
                    padding: EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: _isAddingQuestion
                      ? CircularProgressIndicator(color: Colors.white)
                      : Text('ADD QUESTION', style: TextStyle(fontSize: 16)),
                ),
              ],
            ),
          ),

          SizedBox(height: 32),
          
          // Questions list
          if (_questions.isNotEmpty) ...[
            Text(
              'Added Questions',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            ListView.builder(
              shrinkWrap: true,
              physics: NeverScrollableScrollPhysics(),
              itemCount: _questions.length,
              itemBuilder: (context, index) {
                final question = _questions[index];
                return Card(
                  margin: EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    title: Text(question['question']),
                    subtitle: Text('${question['responses'].length} answers • ${question['temps']} seconds'),
                    leading: CircleAvatar(child: Text('${index + 1}')),
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}