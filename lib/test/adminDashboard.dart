import 'package:flutter/material.dart';
import 'package:quizz_app/test/hostQuizScreen.dart';
import 'package:quizz_app/test/quizzService.dart';
import 'package:quizz_app/test/createQuizScreen.dart';
import 'package:quizz_app/test/editQuizScreen.dart';
import 'package:quizz_app/test/quizHistoryScreen.dart';

class AdminDashboard extends StatefulWidget {
  final String adminId;

  const AdminDashboard({Key? key, required this.adminId}) : super(key: key);

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  final QuizService _quizService = QuizService();
  List<Map<String, dynamic>> _quizzes = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadQuizzes();
  }

  Future<void> _loadQuizzes() async {
    try {
      final quizzes = await _quizService.getQuizzesByAdmin(widget.adminId);
      setState(() {
        _quizzes = quizzes;
        _isLoading = false;
      });
    } catch (error) {
      print('Error loading quizzes: $error');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to load quizzes: $error'),
          backgroundColor: Colors.red,
        ),
      );
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _createNewQuiz() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CreateQuizScreen(adminId: widget.adminId),
      ),
    ).then((_) => _loadQuizzes()); // Refresh list when returning
  }

  void _hostQuiz(String quizId, String quizTitle) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => HostQuizScreen(
          quizId: quizId,
          adminId: widget.adminId,
        ),
      ),
    );
  }

  void _editQuiz(String quizId, String quizTitle) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => EditQuizScreen(
          quizId: quizId,
          adminId: widget.adminId,
        ),
      ),
    ).then((_) => _loadQuizzes()); // Refresh list when returning
  }

  void _viewQuizHistory(String quizId, String quizTitle) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => QuizHistoryScreen(
          quizId: quizId,
          quizTitle: quizTitle,
        ),
      ),
    );
  }

  Future<void> _deleteQuiz(String quizId, String quizTitle) async {
    // Confirm deletion
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete Quiz?'),
        content: Text('Are you sure you want to delete "$quizTitle"? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text('CANCEL'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text('DELETE', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    
    if (confirm != true) return;
    
    setState(() {
      _isLoading = true;
    });

    try {
      await _quizService.deleteQuiz(quizId);
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Quiz "$quizTitle" deleted successfully!')),
      );
      
      _loadQuizzes(); // Refresh list
    } catch (error) {
      print('Error deleting quiz: $error');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to delete quiz: $error'),
          backgroundColor: Colors.red,
        ),
      );
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Admin Dashboard'),
        actions: [
          IconButton(
            icon: Icon(Icons.refresh),
            onPressed: _loadQuizzes,
            tooltip: 'Refresh Quizzes',
          ),
        ],
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : _quizzes.isEmpty
              ? _buildEmptyState()
              : _buildQuizList(),
      floatingActionButton: FloatingActionButton(
        onPressed: _createNewQuiz,
        child: Icon(Icons.add),
        tooltip: 'Create New Quiz',
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.quiz, size: 80, color: Colors.grey),
          SizedBox(height: 16),
          Text(
            'No Quizzes Found',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 8),
          Text(
            'Create your first quiz by tapping the + button',
            style: TextStyle(color: Colors.grey),
          ),
          SizedBox(height: 24),
          ElevatedButton.icon(
            icon: Icon(Icons.add),
            label: Text('Create Quiz'),
            onPressed: _createNewQuiz,
          ),
        ],
      ),
    );
  }

  Widget _buildQuizList() {
    return ListView.builder(
      padding: EdgeInsets.all(16),
      itemCount: _quizzes.length,
      itemBuilder: (context, index) {
        final quiz = _quizzes[index];
        return Card(
          margin: EdgeInsets.only(bottom: 16),
          elevation: 2,
          child: Column(
            children: [
              ListTile(
                contentPadding: EdgeInsets.all(16),
                title: Text(
                  quiz['titre'],
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                subtitle: Text('Quiz ID: ${quiz['id']}'),
                onTap: () => _editQuiz(quiz['id'], quiz['titre']),
              ),
              Divider(height: 0),
              ButtonBar(
                alignment: MainAxisAlignment.spaceEvenly,
                children: [
                  TextButton.icon(
                    icon: Icon(Icons.edit),
                    label: Text('EDIT'),
                    onPressed: () => _editQuiz(quiz['id'], quiz['titre']),
                  ),
                  TextButton.icon(
                    icon: Icon(Icons.history),
                    label: Text('HISTORY'),
                    onPressed: () => _viewQuizHistory(quiz['id'], quiz['titre']),
                  ),
                  TextButton.icon(
                    icon: Icon(Icons.play_arrow),
                    label: Text('HOST'),
                    onPressed: () => _hostQuiz(quiz['id'], quiz['titre']),
                  ),
                  TextButton.icon(
                    icon: Icon(Icons.delete, color: Colors.red),
                    label: Text('DELETE', style: TextStyle(color: Colors.red)),
                    onPressed: () => _deleteQuiz(quiz['id'], quiz['titre']),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}