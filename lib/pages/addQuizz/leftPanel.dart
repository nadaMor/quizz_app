import 'package:flutter/material.dart';

class LeftSidebar extends StatelessWidget {
  final List<Map<String, dynamic>> questions;
  final int selectedQuestionIndex;
  final Function(int) onQuestionSelected;
  final Function(int) onQuestionRemoved;
  final VoidCallback onAddQuestion;
  final Function(String) onLeaderboardAdded;

  const LeftSidebar({
    Key? key,
    required this.questions,
    required this.selectedQuestionIndex,
    required this.onQuestionSelected,
    required this.onQuestionRemoved,
    required this.onAddQuestion,
    required this.onLeaderboardAdded,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 200,
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.2),
            spreadRadius: 1,
            blurRadius: 3,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.black,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                    minimumSize: const Size(36, 36),
                  ),
                  onPressed: onAddQuestion,
                  child: const Text('Q +', style: TextStyle(color: Colors.white)),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.black,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                    minimumSize: const Size(36, 36),
                  ),
                  onPressed: () => onLeaderboardAdded('The winner is ...'),
                  child: const Text('LB +', style: TextStyle(color: Colors.white)),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: questions.length,
              itemBuilder: (context, index) => _buildQuestionTile(index),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuestionTile(int index) {
    final item = questions[index];
    final title = item['type'] == 'question' 
      ? (item['text'] ?? item['question'] ?? 'Untitled Question')  // Fallback for questions
      : (item['title'] ?? 'Untitled Leaderboard');  // Fallback for leaderboards    
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
      decoration: BoxDecoration(
        border: Border.all(
          color: selectedQuestionIndex == index ? Colors.blue : Colors.grey.shade300,
          width: 1,
        ),
        borderRadius: BorderRadius.circular(8),
        color: Colors.white,
      ),
      child: ListTile(
        leading: Text('${index + 1}.', style: const TextStyle(fontWeight: FontWeight.bold)),
        title: Text(
          title,
          style: const TextStyle(fontSize: 14),
          overflow: TextOverflow.ellipsis,
        ),
        trailing: IconButton(
          icon: const Icon(Icons.close, size: 18, color: Colors.red),
          onPressed: () => onQuestionRemoved(index),
        ),
        onTap: () => onQuestionSelected(index),
      ),
    );
  }
}