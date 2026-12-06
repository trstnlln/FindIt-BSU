import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/activity_provider.dart';

import 'package:firebase_auth/firebase_auth.dart';

import '../../models/claim_model.dart';
import '../../models/document_dates.dart';
import '../../widgets/campus_page.dart';
import '../../widgets/empty_state_view.dart';
import '../../services/conversation_service.dart';

class ConversationScreen extends StatefulWidget {
  final ClaimModel claim;
  const ConversationScreen({super.key, required this.claim});
  @override
  State<ConversationScreen> createState() => _ConversationScreenState();
}

class _ConversationScreenState extends State<ConversationScreen> {
  final _text = TextEditingController();
  final _service = ConversationService();
  Future<void>? _ready;
  late final _messages = _service.messages(widget.claim.id);
  bool _sending = false;
  String? _readMessage;
  @override
  void initState() {
    super.initState();
    if (context.read<ActivityProvider?>()?.hasConversation(widget.claim.id) !=
        true) {
      _ready = _service.open(widget.claim);
    }
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_sending || _text.text.trim().isEmpty) return;
    setState(() => _sending = true);
    try {
      await _service.send(widget.claim.id, _text.text);
      if (mounted) _text.clear();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Message not sent. Your text is still here; please retry.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final status =
        context.select(
          (ActivityProvider? activity) =>
              activity?.claim(widget.claim.id)?.status,
        ) ??
        widget.claim.status;
    final returned = status == 'returned';
    return Scaffold(
      appBar: campusPageBar(
        context,
        widget.claim.itemTitle.isEmpty
            ? 'Private conversation'
            : widget.claim.itemTitle,
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: FutureBuilder(
              future: _ready,
              builder: (context, ready) {
                if (ready.hasError) {
                  return EmptyStateView(
                    icon: Icons.chat_bubble_outline_rounded,
                    title: 'Could not open this conversation.',
                    subtitle: 'Check your connection and try again.',
                    actionButton: OutlinedButton(
                      onPressed: () =>
                          setState(() => _ready = _service.open(widget.claim)),
                      child: const Text('Try again'),
                    ),
                  );
                }
                if (_ready != null &&
                    ready.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 2),
                      child: CampusCallout(
                        icon: Icons.lock_outline_rounded,
                        title: 'Private conversation',
                        message: returned
                            ? 'This item was returned. You can still read the conversation here.'
                            : 'Arrange a handover at an agreed campus office. Never send passwords or pay to recover an item.',
                      ),
                    ),
                    Expanded(
                      child: StreamBuilder(
                        stream: _messages,
                        builder: (context, snapshot) {
                          if (snapshot.hasError) {
                            return const EmptyStateView(
                              icon: Icons.chat_bubble_outline_rounded,
                              title: 'Messages are unavailable',
                              subtitle: 'Reopen this conversation to retry.',
                            );
                          }
                          if (!snapshot.hasData) {
                            return const Center(
                              child: CircularProgressIndicator(),
                            );
                          }
                          final docs = snapshot.data!.docs;
                          if (docs.isNotEmpty &&
                              docs.first.data()['senderId'] !=
                                  FirebaseAuth.instance.currentUser?.uid &&
                              _readMessage != docs.first.id) {
                            _readMessage = docs.first.id;
                            WidgetsBinding.instance.addPostFrameCallback((
                              _,
                            ) async {
                              if (!mounted) return;
                              try {
                                await context
                                    .read<ActivityProvider>()
                                    .markMessageRead(
                                      widget.claim.id,
                                      docs.first.id,
                                    );
                              } catch (_) {
                                if (mounted) _readMessage = null;
                              }
                            });
                          }
                          if (docs.isEmpty) {
                            return EmptyStateView(
                              icon: Icons.forum_outlined,
                              title: returned
                                  ? 'No messages'
                                  : 'Start a private conversation',
                              subtitle: returned
                                  ? 'No messages were sent for this claim.'
                                  : 'Use the message box below to discuss this claim.',
                            );
                          }
                          return ListView.builder(
                            reverse: true,
                            padding: const EdgeInsets.all(16),
                            itemCount: docs.length,
                            itemBuilder: (context, index) {
                              final data = docs[index].data();
                              final mine =
                                  data['senderId'] ==
                                  FirebaseAuth.instance.currentUser?.uid;
                              return _MessageBubble(
                                text: data['text'] as String? ?? '',
                                sentAt: parseDocumentDate(data['sentAt']),
                                mine: mine,
                              );
                            },
                          );
                        },
                      ),
                    ),
                    if (!returned) _buildComposer(context),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildComposer(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(top: BorderSide(color: colors.outlineVariant)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: TextField(
              controller: _text,
              enabled: !_sending,
              minLines: 1,
              maxLines: 4,
              maxLength: 2000,
              decoration: InputDecoration(
                hintText: 'Write a message',
                counterText: '',
                fillColor: Theme.of(context).scaffoldBackgroundColor,
              ),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox.square(
            dimension: 50,
            child: IconButton.filled(
              tooltip: 'Send message',
              onPressed: _sending ? null : _send,
              icon: _sending
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.send_rounded),
            ),
          ),
        ],
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    required this.text,
    required this.sentAt,
    required this.mine,
  });

  final String text;
  final DateTime sentAt;
  final bool mine;

  String? _timestampLabel(BuildContext context) {
    if (sentAt.millisecondsSinceEpoch == 0) return null;
    final local = sentAt.toLocal();
    final formats = MaterialLocalizations.of(context);
    final date = formats.formatShortDate(local);
    final time = formats.formatTimeOfDay(
      TimeOfDay.fromDateTime(local),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );
    return '$date · $time';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final ink = mine ? colors.onPrimary : colors.onSurface;
    final timestamp = _timestampLabel(context);
    return LayoutBuilder(
      builder: (context, constraints) => Align(
        alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          constraints: BoxConstraints(maxWidth: constraints.maxWidth * .83),
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: mine ? colors.primary : colors.surface,
            border: mine
                ? null
                : Border.all(
                    color: colors.outlineVariant.withValues(alpha: .65),
                  ),
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(18),
              topRight: const Radius.circular(18),
              bottomLeft: Radius.circular(mine ? 18 : 5),
              bottomRight: Radius.circular(mine ? 5 : 18),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: mine
                ? CrossAxisAlignment.end
                : CrossAxisAlignment.start,
            children: [
              Text(
                text,
                style: theme.textTheme.bodyMedium?.copyWith(color: ink),
              ),
              if (timestamp != null) ...[
                const SizedBox(height: 3),
                Text(
                  timestamp,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: mine
                        ? ink.withValues(alpha: .86)
                        : colors.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
