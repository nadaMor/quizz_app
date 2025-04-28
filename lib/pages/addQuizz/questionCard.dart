import 'package:flutter/material.dart';

class QuestionCard extends StatelessWidget {
  final String questionText;

  const QuestionCard({
    Key? key,
    required this.questionText,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.2),
            spreadRadius: 1,
            blurRadius: 5,
          ),
        ],
      ),
      child: Center(
        child: Text(
          questionText,
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}

class VotesLegend extends StatelessWidget {
  final Map<String, dynamic> question;

  const VotesLegend({
    Key? key,
    required this.question,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Convert options to List<String> safely
    final options = (question['options'] as List).map((e) => e.toString()).toList();
    final votes = (question['votes'] as List<int>).cast<int>();

    return Wrap(
      spacing: 16,
      runSpacing: 8,
      children: options.asMap().entries.map((entry) {
        final index = entry.key;
        final option = entry.value;
        final voteCount = votes[index];
        final colors = [Colors.red, Colors.blue, Colors.green, Colors.yellow];
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: colors[index % colors.length],
              ),
            ),
            const SizedBox(width: 8),
            Text('$option: $voteCount votes'),
          ],
        );
      }).toList(),
    );
  }
}