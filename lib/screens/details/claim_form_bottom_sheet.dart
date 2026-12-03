import 'package:flutter/material.dart';

import '../../models/item_model.dart';
import '../../models/user_model.dart';
import '../../services/claim_service.dart';
import '../../services/item_service.dart';

/// Bottom sheet containing the claim form: message and "something only the owner would know".
class ClaimFormBottomSheet extends StatefulWidget {
  final ItemModel item;
  final UserModel currentUser;

  const ClaimFormBottomSheet({
    super.key,
    required this.item,
    required this.currentUser,
  });

  @override
  State<ClaimFormBottomSheet> createState() => _ClaimFormBottomSheetState();
}

class _ClaimFormBottomSheetState extends State<ClaimFormBottomSheet> {
  final _formKey = GlobalKey<FormState>();
  final _messageController = TextEditingController();
  final _proofController = TextEditingController();
  late final ClaimService _claimService = ClaimService();

  bool _isSubmitting = false;
  String? _errorMessage;

  List<String> _questions = [];
  final List<TextEditingController> _answerControllers = [];
  bool _loadingQuestions = false;

  bool get _isLost => widget.item.type.toLowerCase() == 'lost';

  /// Extra verification applies to found money and wallets/bags.
  bool get _needsVerification =>
      widget.item.type.toLowerCase() == 'found' &&
      (widget.item.category.toLowerCase() == 'money' ||
          widget.item.category.toLowerCase() == 'bags / wallets');

  @override
  void initState() {
    super.initState();
    if (_needsVerification) {
      _loadQuestions();
    }
  }

  Future<void> _loadQuestions() async {
    setState(() => _loadingQuestions = true);
    try {
      final questions = await ItemService().getVerificationQuestions(
        widget.item.id,
      );
      if (!mounted) return;
      setState(() {
        _questions = questions;
        for (final controller in _answerControllers) {
          controller.dispose();
        }
        _answerControllers.clear();
        _answerControllers.addAll(
          questions.map((_) => TextEditingController()),
        );
      });
    } catch (e) {
      debugPrint('loadQuestions error: $e');
      if (mounted) {
        setState(
          () => _errorMessage = 'Could not load verification questions.',
        );
      }
    } finally {
      if (mounted) setState(() => _loadingQuestions = false);
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    _proofController.dispose();
    for (final c in _answerControllers) {
      c.dispose();
    }
    super.dispose();
  }

  Widget _buildVerificationQuestions() {
    if (!_needsVerification) return const SizedBox.shrink();
    if (_loadingQuestions) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_questions.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Verification questions',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
        ),
        const SizedBox(height: 4),
        Text(
          'Answer from memory. The finder will compare your answers.',
          style: TextStyle(
            fontSize: 12,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 12),
        for (int i = 0; i < _questions.length; i++) ...[
          TextFormField(
            controller: _answerControllers[i],
            maxLength: 2000,
            decoration: InputDecoration(
              labelText: _questions[i],
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            validator: (value) => (value == null || value.trim().isEmpty)
                ? 'Please answer this question.'
                : null,
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }

  Future<void> _submitClaim() async {
    if (_isSubmitting || _loadingQuestions) return;
    FocusScope.of(context).unfocus();
    setState(() => _errorMessage = null);

    if (!_formKey.currentState!.validate()) return;

    if (!widget.currentUser.email.trim().toLowerCase().endsWith(
      '@g.batstate-u.edu.ph',
    )) {
      setState(
        () => _errorMessage =
            'Sign in with a university account or an approved staff account to reply to a report.',
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      await _claimService.submitClaim(
        itemId: widget.item.id,
        itemTitle: widget.item.title,
        ownerId: widget.item.ownerId,
        claimantId: widget.currentUser.id,
        claimantName: widget.currentUser.name,
        claimantEmail: widget.currentUser.email,
        message: _messageController.text.trim(),
        proof: _proofController.text.trim(),
        verificationAnswers: _answerControllers
            .map((c) => c.text.trim())
            .toList(),
      );

      if (!mounted) return;

      Navigator.of(context).pop();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isLost
                ? 'Finder response sent for "${widget.item.title}".'
                : 'Claim submitted for "${widget.item.title}"! The owner will review your verification.',
          ),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(
          () => _errorMessage = _isLost
              ? 'Could not send your finder response: $e'
              : 'Failed to submit claim: $e',
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: bottomInset + 20,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Sheet handle
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colorScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Title
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: colorScheme.primary.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.verified_user_rounded,
                      color: colorScheme.primary,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _isLost ? 'I Found This Item' : 'Claim This Item',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          widget.item.title,
                          style: TextStyle(
                            fontSize: 13,
                            color: colorScheme.onSurfaceVariant,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Info note
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest.withValues(
                    alpha: 0.5,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  _isLost
                      ? 'Tell the reporter where you found the item and how they can arrange pickup.'
                      : 'To prevent false claims, provide a message and specific details that only the true owner would know.',
                  style: TextStyle(
                    fontSize: 12,
                    color: colorScheme.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Verification questions (for found money / wallets)
              _buildVerificationQuestions(),

              // 1. Message Field
              TextFormField(
                controller: _messageController,
                maxLength: 2000,
                textInputAction: _isLost
                    ? TextInputAction.done
                    : TextInputAction.next,
                textCapitalization: TextCapitalization.sentences,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: 'Message to reporter',
                  hintText: _isLost
                      ? 'e.g. Found it near the library entrance and left it at the front desk.'
                      : 'e.g. When and where you lost it, or your contact preference...',
                  alignLabelWithHint: true,
                  prefixIcon: const Padding(
                    padding: EdgeInsets.only(bottom: 40),
                    child: Icon(Icons.chat_bubble_outline_rounded),
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Please enter a brief message.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              if (!_isLost &&
                  widget.item.verificationQuestion != null &&
                  widget.item.verificationQuestion!.trim().isNotEmpty) ...[
                Container(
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
                          Text(
                            'Finder\'s Anti-Fraud Prompt:',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Colors.amber.shade900,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        widget.item.verificationQuestion!,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Colors.brown.shade900,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // 2. Secret Proof Field ("Something only the owner would know")
              if (!_isLost)
                TextFormField(
                  controller: _proofController,
                  maxLength: 2000,
                  textInputAction: TextInputAction.done,
                  textCapitalization: TextCapitalization.sentences,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: 'Ownership proof',
                    helperText: 'Describe a detail only the owner knows.',
                    helperMaxLines: 2,
                    hintText:
                        'e.g. Lock screen photo, specific sticker, item contents, serial number, unique mark...',
                    alignLabelWithHint: true,
                    prefixIcon: const Padding(
                      padding: EdgeInsets.only(bottom: 40),
                      child: Icon(Icons.vpn_key_rounded),
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) {
                      return 'Please describe something only the true owner would know.';
                    }
                    if (val.trim().length < 5) {
                      return 'Please provide more details (at least 5 characters).';
                    }
                    return null;
                  },
                ),
              const SizedBox(height: 12),

              // Error banner
              if (_errorMessage != null) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.errorContainer,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    _errorMessage!,
                    style: TextStyle(
                      fontSize: 12,
                      color: colorScheme.onErrorContainer,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],

              // Submit Button
              FilledButton.icon(
                onPressed: _isSubmitting ? null : _submitClaim,
                icon: _isSubmitting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.send_rounded),
                label: Text(
                  _isLost
                      ? (_isSubmitting ? 'Sending…' : 'Send Finder Response')
                      : (_isSubmitting ? 'Submitting Claim…' : 'Submit Claim'),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
