import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../services/report_draft_store.dart';

/// Saves the public form fields for one report screen.
class ReportDraftSession {
  ReportDraftSession(this._uid, this._snapshot) {
    _lifecycle = AppLifecycleListener(onHide: _save);
  }

  final String _uid;
  final Map<String, dynamic> Function() _snapshot;
  final _store = ReportDraftStore();
  late final AppLifecycleListener _lifecycle;
  Timer? _timer;
  Future<void> _pendingWrite = Future.value();
  bool _hasEdits = false;
  bool _submitted = false;

  bool get hasEdits => _hasEdits;

  Future<Map<String, dynamic>?> load() async {
    try {
      return await _store.load(_uid);
    } catch (_) {
      return null;
    }
  }

  void scheduleSave() {
    if (_submitted) return;
    _hasEdits = true;
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 500), _save);
  }

  void _save() {
    if (!_hasEdits || _submitted) return;
    _timer?.cancel();
    final draft = _snapshot();
    _pendingWrite = _pendingWrite.then((_) async {
      try {
        await _store.save(_uid, draft);
      } catch (_) {
        // The form remains usable even if local draft storage fails.
      }
    });
  }

  Future<void> clearAfterSubmission() async {
    _submitted = true;
    _timer?.cancel();
    await _pendingWrite;
    try {
      await _store.clear(_uid);
    } catch (_) {
      // The report is already submitted.
    }
  }

  void dispose() {
    _lifecycle.dispose();
    _save();
  }
}
