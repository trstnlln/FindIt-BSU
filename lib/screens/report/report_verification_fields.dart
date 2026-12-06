import 'package:flutter/material.dart';

class VerificationQuestionField extends StatelessWidget {
  const VerificationQuestionField({super.key, required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.amber.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.amber.shade300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.vpn_key_rounded,
                size: 16,
                color: Colors.amber.shade900,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Ownership verification (recommended)',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Colors.amber.shade900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Ask something only the true owner would know to prevent fraudulent claims.',
            style: TextStyle(fontSize: 11, color: Colors.brown.shade800),
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: controller,
            decoration: InputDecoration(
              hintText: 'e.g. What sticker/wallpaper/item inside the wallet?',
              hintStyle: const TextStyle(fontSize: 12),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ReportVerificationInput {
  final _amount = TextEditingController();
  final _condition = TextEditingController();
  final _firstQuestion = TextEditingController();
  final _firstAnswer = TextEditingController();
  final _secondQuestion = TextEditingController();
  final _secondAnswer = TextEditingController();

  List<TextEditingController> get controllers => [
    _amount,
    _condition,
    _firstQuestion,
    _firstAnswer,
    _secondQuestion,
    _secondAnswer,
  ];

  Map<String, Object> toMap() => {
    'exactAmount': _amount.text.trim(),
    'foundCondition': _condition.text.trim(),
    'questions': [_firstQuestion.text.trim(), _secondQuestion.text.trim()],
    'answers': [_firstAnswer.text.trim(), _secondAnswer.text.trim()],
  };
}

/// Private fields for reporting found money or wallets.
class PrivateVerificationFields extends StatelessWidget {
  const PrivateVerificationFields({super.key, required this.input});

  final ReportVerificationInput input;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.tertiaryContainer.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.lock_outline_rounded,
                size: 18,
                color: colorScheme.primary,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Private verification details',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Only you can see the answers. Do not mention the amount in the '
            'title, description, or photo. Please hand the item over at the '
            'Security Office and check the claimer\'s school ID.',
            style: TextStyle(fontSize: 12, color: colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 14),
          _secureField(
            input._amount,
            'Exact amount / contents',
            'e.g. 2 x P500, 1 x P100',
          ),
          const SizedBox(height: 12),
          _secureField(
            input._condition,
            'How was it found?',
            'e.g. inside a brown envelope, folded',
          ),
          const SizedBox(height: 12),
          _secureField(
            input._firstQuestion,
            'Question 1 for the claimer',
            'e.g. How much money was it?',
          ),
          const SizedBox(height: 12),
          _secureField(input._firstAnswer, 'Correct answer 1', 'Kept private'),
          const SizedBox(height: 12),
          _secureField(
            input._secondQuestion,
            'Question 2 for the claimer',
            'e.g. What was it kept in?',
          ),
          const SizedBox(height: 12),
          _secureField(input._secondAnswer, 'Correct answer 2', 'Kept private'),
        ],
      ),
    );
  }

  Widget _secureField(
    TextEditingController controller,
    String label,
    String hint,
  ) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
      validator: (value) =>
          (value == null || value.trim().isEmpty) ? 'Required' : null,
    );
  }
}
