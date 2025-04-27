import 'package:flutter/material.dart';

class RightPanel extends StatelessWidget {
  final Map<String, dynamic> currentItem;
  final int selectedVisualization;
  final Function(int) onVisualizationChanged;
  final Function(int, bool?) onOptionCorrectChanged;
  final Function(int, String) onOptionTextChanged;
  final Function(int) onOptionRemoved;
  final VoidCallback onAddOption;

  const RightPanel({
    Key? key,
    required this.currentItem,
    required this.selectedVisualization,
    required this.onVisualizationChanged,
    required this.onOptionCorrectChanged,
    required this.onOptionTextChanged,
    required this.onOptionRemoved,
    required this.onAddOption,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (currentItem['type'] != 'question') {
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
          _buildOptionsSection(),
        ],
      ),
    );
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

  Widget _buildOptionsSection() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Options', style: TextStyle(fontSize: 14)),
          const SizedBox(height: 16),
          ...(currentItem['options'] as List<String>).asMap().entries.map((entry) {
            final index = entry.key;
            final option = entry.value;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8.0),
              child: Row(
                children: [
                  Checkbox(
                    value: currentItem['correctOption'][index],
                    onChanged: (value) => onOptionCorrectChanged(index, value),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      initialValue: option,
                      onChanged: (value) => onOptionTextChanged(index, value),
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(horizontal: 8),
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.red, size: 18),
                    onPressed: () => onOptionRemoved(index),
                  ),
                ],
              ),
            );
          }).toList(),
          const SizedBox(height: 8),
          _buildAddOptionButton(),
        ],
      ),
    );
  }

  Widget _buildAddOptionButton() {
    return Center(
      child: ElevatedButton.icon(
        onPressed: onAddOption,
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
          onPressed: () => onVisualizationChanged(0),
          icon: const Icon(Icons.bar_chart),
          style: IconButton.styleFrom(
            backgroundColor: selectedVisualization == 0 ? Colors.blue[100] : Colors.grey.shade100,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ),
        IconButton(
          onPressed: () => onVisualizationChanged(1),
          icon: const Icon(Icons.pie_chart),
          style: IconButton.styleFrom(
            backgroundColor: selectedVisualization == 1 ? Colors.blue[100] : Colors.grey.shade100,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ),
        IconButton(
          onPressed: () => onVisualizationChanged(2),
          icon: const Icon(Icons.donut_large),
          style: IconButton.styleFrom(
            backgroundColor: selectedVisualization == 2 ? Colors.blue[100] : Colors.grey.shade100,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ),
      ],
    );
  }
}