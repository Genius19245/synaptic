import 'package:flutter/material.dart';
import '../../models/study_content.dart';

/// Widget for displaying and answering a test question
class TestQuestionWidget extends StatefulWidget {
  final TestQuestion question;
  final int questionNumber;
  final Function(String, String) onAnswerChanged;
  final bool showResults;

  const TestQuestionWidget({
    super.key,
    required this.question,
    required this.questionNumber,
    required this.onAnswerChanged,
    this.showResults = false,
  });

  @override
  State<TestQuestionWidget> createState() => _TestQuestionWidgetState();
}

class _TestQuestionWidgetState extends State<TestQuestionWidget> {
  late TextEditingController _longAnswerController;
  String? _selectedMultipleChoice;

  @override
  void initState() {
    super.initState();
    _longAnswerController = TextEditingController(
      text: widget.question.userAnswer ?? '',
    );
    _selectedMultipleChoice = widget.question.userAnswer;
    _longAnswerController.addListener(_onLongAnswerChanged);
  }

  @override
  void dispose() {
    _longAnswerController.removeListener(_onLongAnswerChanged);
    _longAnswerController.dispose();
    super.dispose();
  }

  void _onLongAnswerChanged() {
    widget.onAnswerChanged(widget.question.id, _longAnswerController.text);
  }

  void _onMultipleChoiceChanged(String? value) {
    setState(() {
      _selectedMultipleChoice = value;
    });
    widget.onAnswerChanged(widget.question.id, value ?? '');
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: widget.showResults
            ? BorderSide(
                color: widget.question.isCorrect == true
                    ? Colors.green
                    : Colors.red,
                width: 2,
              )
            : BorderSide.none,
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Question header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: widget.question.type == QuestionType.multipleChoice
                        ? Colors.blue.shade50
                        : Colors.purple.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'Question ${widget.questionNumber}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: widget.question.type == QuestionType.multipleChoice
                          ? Colors.blue.shade700
                          : Colors.purple.shade700,
                    ),
                  ),
                ),
                const Spacer(),
                Chip(
                  label: Text(
                    widget.question.type == QuestionType.multipleChoice
                        ? 'Multiple Choice'
                        : 'Long Answer',
                    style: const TextStyle(fontSize: 11),
                  ),
                  backgroundColor: Colors.grey.shade100,
                ),
                const SizedBox(width: 8),
                Text(
                  '${widget.question.points} pts',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            
            // Question text
            Text(
              widget.question.question,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 20),
            
            // Answer section
            if (widget.question.type == QuestionType.multipleChoice)
              _buildMultipleChoiceOptions()
            else
              _buildLongAnswerField(),
            
            // Results section
            if (widget.showResults) _buildResultsSection(),
          ],
        ),
      ),
    );
  }

  Widget _buildMultipleChoiceOptions() {
    // If options are null or empty, create default options
    final options = widget.question.options;
    if (options == null || options.isEmpty) {
      return Column(
        children: [
          const Text(
            'Options are being generated...',
            style: TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 16),
          ...List.generate(4, (index) {
            final optionLetter = String.fromCharCode(65 + index);
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: RadioListTile<String>(
                value: optionLetter,
                groupValue: _selectedMultipleChoice,
                onChanged: widget.showResults ? null : _onMultipleChoiceChanged,
                title: Text('Option $optionLetter'),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              ),
            );
          }),
        ],
      );
    }

    return Column(
      children: widget.question.options!.asMap().entries.map((entry) {
        final index = entry.key;
        final option = entry.value;
        final optionLetter = String.fromCharCode(65 + index); // A, B, C, D
        final isSelected = _selectedMultipleChoice == optionLetter;
        final isCorrect = widget.showResults &&
            widget.question.correctAnswer?.toUpperCase() == optionLetter;
        final isWrong = widget.showResults &&
            isSelected &&
            widget.question.correctAnswer?.toUpperCase() != optionLetter;

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: isWrong
                ? Colors.red.shade50
                : isCorrect
                    ? Colors.green.shade50
                    : isSelected
                        ? Colors.blue.shade50
                        : Colors.grey.shade50,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isWrong
                  ? Colors.red
                  : isCorrect
                      ? Colors.green
                      : isSelected
                          ? Colors.blue
                          : Colors.grey.shade300,
              width: isSelected || isCorrect || isWrong ? 2 : 1,
            ),
          ),
          child: RadioListTile<String>(
            value: optionLetter,
            groupValue: _selectedMultipleChoice,
            onChanged: widget.showResults ? null : _onMultipleChoiceChanged,
            title: Text(
              option,
              style: TextStyle(
                fontSize: 14,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                color: isWrong
                    ? Colors.red.shade700
                    : isCorrect
                        ? Colors.green.shade700
                        : Colors.black87,
              ),
            ),
            secondary: widget.showResults
                ? Icon(
                    isCorrect
                        ? Icons.check_circle
                        : isWrong
                            ? Icons.cancel
                            : null,
                    color: isCorrect
                        ? Colors.green
                        : isWrong
                            ? Colors.red
                            : null,
                  )
                : null,
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildLongAnswerField() {
    return TextField(
      controller: _longAnswerController,
      enabled: !widget.showResults,
      maxLines: 6,
      minLines: 4,
      decoration: InputDecoration(
        hintText: 'Type your answer here...',
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        filled: true,
        fillColor: widget.showResults
            ? (widget.question.isCorrect == true
                ? Colors.green.shade50
                : Colors.red.shade50)
            : Colors.grey.shade50,
      ),
      style: const TextStyle(fontSize: 14, height: 1.5),
    );
  }

  Widget _buildResultsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: widget.question.isCorrect == true
                ? Colors.green.shade50
                : Colors.red.shade50,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    widget.question.isCorrect == true
                        ? Icons.check_circle
                        : Icons.cancel_rounded,
                    color: widget.question.isCorrect == true
                        ? Colors.green.shade700
                        : Colors.red.shade700,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    widget.question.isCorrect == true
                        ? 'Correct!'
                        : 'Incorrect',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: widget.question.isCorrect == true
                          ? Colors.green.shade700
                          : Colors.red.shade700,
                    ),
                  ),
                ],
              ),
              if (widget.question.feedback != null) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: widget.question.isCorrect == true
                        ? Colors.green.shade50
                        : Colors.red.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: widget.question.isCorrect == true
                          ? Colors.green.shade200
                          : Colors.red.shade200,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.question.feedback!,
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey.shade800,
                          height: 1.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      if (widget.question.type == QuestionType.multipleChoice &&
                          widget.question.isCorrect != true &&
                          widget.question.correctAnswer != null) ...[
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.blue.shade50,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.lightbulb_outline,
                                  size: 16, color: Colors.blue.shade700),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Correct Answer: ${widget.question.correctAnswer}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.blue.shade700,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
              if (widget.question.correctAnswer != null &&
                  widget.question.type == QuestionType.longAnswer) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.check_circle_outline,
                              size: 16, color: Colors.blue.shade700),
                          const SizedBox(width: 8),
                          Text(
                            'Expected Answer:',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.blue.shade700,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        widget.question.correctAnswer!,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade700,
                          fontStyle: FontStyle.italic,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
