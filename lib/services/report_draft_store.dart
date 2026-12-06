import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:hive_ce/hive.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'photo_upload.dart';

/// Stores public report fields and the selected photo on the device.
class ReportDraftStore {
  ReportDraftStore({this._photoDirectory});

  static Future<void> _pendingWrite = Future.value();
  static const _photoBoxName = 'findit_report_draft_photos';
  static const _hasPhoto = 'hasPhoto';
  final String? _photoDirectory;
  final _savedPhotos = <String, Uint8List>{};

  String _key(String uid, String type) => 'report-draft-v2:$type:$uid';
  String _legacyKey(String uid) => 'report-draft-v1:$uid';

  Map<String, dynamic>? _decode(String? text) {
    if (text == null) return null;
    try {
      return Map<String, dynamic>.from(jsonDecode(text) as Map);
    } catch (_) {
      return null;
    }
  }

  String _legacyType(Map<String, dynamic> draft) =>
      draft['type'] == 'found' ? 'found' : 'lost';

  Future<Map<String, Map<String, dynamic>>> load(String uid) async {
    await _pendingWrite;
    final prefs = await SharedPreferences.getInstance();
    final legacy = _decode(prefs.getString(_legacyKey(uid)));
    final legacyType = legacy == null ? null : _legacyType(legacy);
    final drafts = {
      for (final type in ['lost', 'found'])
        type:
            ?(_decode(prefs.getString(_key(uid, type))) ??
            (type == legacyType ? legacy : null)),
    };
    for (final entry in drafts.entries) {
      if (entry.value.remove(_hasPhoto) != true) continue;
      final key = _key(uid, entry.key);
      try {
        final bytes = await (await _openPhotos()).get(key);
        if (bytes != null) {
          validateReportPhoto(bytes);
          _savedPhotos[key] = bytes;
          entry.value['photoBytes'] = bytes;
        }
      } catch (_) {
        // Restore the text fields if the photo is missing or unreadable.
      }
    }
    return drafts;
  }

  Future<void> save(String uid, Map<String, dynamic> draft) async {
    final type = draft['type'];
    if (type != 'lost' && type != 'found') return;
    final allowed = <String, dynamic>{};
    for (final key in [
      'type',
      'title',
      'description',
      'category',
      'location',
      'specificLocation',
      'custodyLocation',
      'date',
    ]) {
      if (draft.containsKey(key)) allowed[key] = draft[key];
    }
    final key = _key(uid, type as String);
    final photo = draft['photoBytes'];
    await _write(() async {
      final prefs = await SharedPreferences.getInstance();
      if (_decode(prefs.getString(key))?[_hasPhoto] == true) {
        allowed[_hasPhoto] = true;
      }
      try {
        if (photo is Uint8List &&
            (allowed[_hasPhoto] != true ||
                !identical(_savedPhotos[key], photo))) {
          validateReportPhoto(photo);
          await (await _openPhotos()).put(key, photo);
          _savedPhotos[key] = photo;
          allowed[_hasPhoto] = true;
        } else if (photo == null &&
            draft.containsKey('photoBytes') &&
            allowed[_hasPhoto] == true) {
          await _deletePhoto(key);
          allowed.remove(_hasPhoto);
        }
      } finally {
        if (!await prefs.setString(key, jsonEncode(allowed))) {
          throw StateError('Could not save the report draft.');
        }
      }
    });
  }

  Future<void> clear(String uid, String type) => _write(() async {
    final prefs = await SharedPreferences.getInstance();
    final legacy = _decode(prefs.getString(_legacyKey(uid)));
    if (legacy != null && _legacyType(legacy) == type) {
      await prefs.remove(_legacyKey(uid));
    }
    final key = _key(uid, type);
    if (_decode(prefs.getString(key))?[_hasPhoto] == true) {
      await _deletePhoto(key);
    }
    await prefs.remove(key);
  });

  Future<void> _deletePhoto(String key) async {
    await (await _openPhotos()).delete(key);
    _savedPhotos.remove(key);
  }

  Future<LazyBox<Uint8List>> _openPhotos() async {
    if (Hive.isBoxOpen(_photoBoxName)) {
      return Hive.lazyBox<Uint8List>(_photoBoxName);
    }
    final path = kIsWeb
        ? null
        : _photoDirectory ?? (await getApplicationSupportDirectory()).path;
    return Hive.openLazyBox<Uint8List>(_photoBoxName, path: path);
  }

  Future<void> _write(Future<void> Function() operation) {
    final write = _pendingWrite.then((_) => operation());
    _pendingWrite = write.catchError((Object _) {});
    return write;
  }
}
