import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class RightPanel extends StatefulWidget {
  final Map<String, dynamic> currentItem;
  final int selectedVisualization;
  final Function(int) onVisualizationChanged;
  final Function(int, bool?) onOptionCorrectChanged;
  final Function(int, String) onOptionTextChanged;
  final Function(int) onOptionRemoved;
  final VoidCallback onAddOption;
  final String quizId;
  final String questionId;

  const RightPanel({
    Key? key,
    required this.currentItem,
    required this.selectedVisualization,
    required this.onVisualizationChanged,
    required this.onOptionCorrectChanged,
    required this.onOptionTextChanged,
    required this.onOptionRemoved,
    required this.onAddOption,
    required this.quizId,
    required this.questionId,
  }) : super(key: key);

  @override
  State<RightPanel> createState() => _RightPanelState();
}

class _RightPanelState extends State<RightPanel> {
  Timer? _debounceTimer;

  @override
  void dispose() {
    _debounceTimer?.cancel();
    super.dispose();
  }

  void _debounce(VoidCallback callback) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 500), callback);
  }

  Future<void> _updateOptionInFirestore(int index, String text, bool isCorrect) async {
    try {
      final responsesSnapshot = await FirebaseFirestore.instance
          .collection('quizzes')
          .doc(widget.quizId)
          .collection('questions')
          .doc(widget.questionId)
          .collection('reponses')
          .get();

      if (index < responsesSnapshot.docs.length) {
        await responsesSnapshot.docs[index].reference.update({
          'reponse': text,
          'estCorrecte': isCorrect,
        });
      }
    } catch (e) {
      print('Error updating option: $e');
    }
  }

  Future<void> _addOptionToFirestore(BuildContext context) async {
    try {
      await FirebaseFirestore.instance
          .collection('quizzes')
          .doc(widget.quizId)
          .collection('questions')
          .doc(widget.questionId)
          .collection('reponses')
          .add({
            'reponse': 'New Option',
            'estCorrecte': false,
          });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to add option: ${e.toString()}')),
      );
    }
  }

  Widget _buildRightPanelHeader() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        children: [
          const Icon(Icons.arrow_back),
          const SizedBox(width: 16),
          const Text('Edit options', style: TextStyle(fontWeight: FontWeight.bold)),
          const Spacer(),
          IconButton(
            icon: const Icon(Icons.close),
            onPressed: () {},
          ),
        ],
      ),
    );
  }

  Widget _buildVisualizationTypeSection() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Visualization type', style: TextStyle(fontSize: 14)),
          const SizedBox(height: 8),
          _buildVisualizationTypeButtons(),
        ],
      ),
    );
  }

  Widget _buildOptionsSection(BuildContext context) {
    final bool canAddMoreOptions = widget.currentItem['options'].length < 4;
    
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Options', style: TextStyle(fontSize: 14)),
          const SizedBox(height: 16),
          ...(widget.currentItem['options'] as List<String>).asMap().entries.map((entry) {
            final index = entry.key;
            final option = entry.value;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8.0),
              child: Row(
                children: [
                  Checkbox(
                    value: widget.currentItem['correctOption'][index],
                    onChanged: (value) {
                      widget.onOptionCorrectChanged(index, value);
                      _updateOptionInFirestore(index, option, value ?? false);
                    },
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      initialValue: option,
                      onChanged: (value) {
                        widget.onOptionTextChanged(index, value);
                        _debounce(() => _updateOptionInFirestore(index, value, widget.currentItem['correctOption'][index]));
                      },
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(horizontal: 8),
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.red, size: 18),
                    onPressed: () => widget.onOptionRemoved(index),
                  ),
                ],
              ),
            );
          }).toList(),
          const SizedBox(height: 8),
          if (canAddMoreOptions) _buildAddOptionButton(context),
          if (!canAddMoreOptions) 
            const Padding(
              padding: EdgeInsets.only(top: 8.0),
              child: Text(
                'Maximum 4 options reached',
                style: TextStyle(color: Colors.grey, fontSize: 12),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildAddOptionButton(BuildContext context) {
    return Center(
      child: ElevatedButton.icon(
        onPressed: () {
          if (widget.currentItem['options'].length < 4) {
            widget.onAddOption();
            _addOptionToFirestore(context);
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Maximum 4 options allowed')),
            );
          }
        },
        icon: const Icon(Icons.add, size: 16),
        label: const Text('Add option'),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.grey.shade200,
          foregroundColor: Colors.black,
        ),
      ),
    );
  }

  Widget _buildVisualizationTypeButtons() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        IconButton(
          onPressed: () => widget.onVisualizationChanged(0),
          icon: const Icon(Icons.bar_chart),
          style: IconButton.styleFrom(
            backgroundColor: widget.selectedVisualization == 0 ? Colors.blue[100] : Colors.grey.shade100,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ),
        IconButton(
          onPressed: () => widget.onVisualizationChanged(1),
          icon: const Icon(Icons.pie_chart),
          style: IconButton.styleFrom(
            backgroundColor: widget.selectedVisualization == 1 ? Colors.blue[100] : Colors.grey.shade100,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ),
        IconButton(
          onPressed: () => widget.onVisualizationChanged(2),
          icon: const Icon(Icons.donut_large),
          style: IconButton.styleFrom(
            backgroundColor: widget.selectedVisualization == 2 ? Colors.blue[100] : Colors.grey.shade100,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.currentItem['type'] != 'question' || widget.currentItem['options'] == null) {
      return Container(
        width: 250,
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.2),
              spreadRadius: 1,
              blurRadius: 3,
              offset: const Offset(-2, 0),
            ),
          ],
        ),
        child: const Center(
          child: Text(
            'Leaderboard settings\ncan be added here',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    
    return Container(
      width: 250,
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.2),
            spreadRadius: 1,
            blurRadius: 3,
            offset: const Offset(-2, 0),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildRightPanelHeader(),
          const Divider(),
          _buildVisualizationTypeSection(),
          const Divider(),
          _buildOptionsSection(context),
        ],
      ),
    );
  }
}