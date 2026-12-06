import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../services/report_draft_store.dart';

/// Saves the public form fields and photo for one report screen.
class ReportDraftSession {
  ReportDraftSession(this._uid, this._snapshot) {
    _lifecycle = AppLifecycleListener(onHide: _save);
  }

  final String _uid;
  final Map<String, dynamic> Function() _snapshot;
  final _store = ReportDraftStore();
  late final AppLifecycleListener _lifecycle;
  Timer? _timer;
  bool _hasEdits = false;
  bool _submitted = false;

  bool get hasEdits => _hasEdits;

  Future<Map<String, Map<String, dynamic>>> load() async {
    try {
      return await _store.load(_uid);
    } catch (_) {
      return {};
    }
  }

  void scheduleSave() {
    if (_submitted) return;
    _hasEdits = true;
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 500), _save);
  }

  Future<bool> savePhotoChange() async {
    if (_submitted) return true;
    _hasEdits = true;
    try {
      await _persist();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> _persist() {
    _timer?.cancel();
    return _store.save(_uid, _snapshot());
  }

  void _save() {
    if (!_hasEdits || _submitted) return;
    unawaited(_persist().catchError((Object _) {}));
  }

  void finishEditingType() {
    _save();
    _hasEdits = false;
  }

  Future<void> clearAfterSubmission(String type) async {
    _submitted = true;
    _timer?.cancel();
    try {
      await _store.clear(_uid, type);
    } catch (_) {
      // The report is already submitted.
    }
  }

  void dispose() {
    _lifecycle.dispose();
    _save();
  }
}
