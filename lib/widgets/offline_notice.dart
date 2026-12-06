import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';

/// Shows the device's offline state without replacing the active screen.
class OfflineNotice extends StatefulWidget {
  const OfflineNotice({super.key, required this.child, this.connectivity});

  final Widget child;
  final Connectivity? connectivity;

  @override
  State<OfflineNotice> createState() => _OfflineNoticeState();
}

class _OfflineNoticeState extends State<OfflineNotice> {
  late final _connectivity = widget.connectivity ?? Connectivity();
  late final StreamSubscription<List<ConnectivityResult>> _subscription;
  late final AppLifecycleListener _lifecycle;
  int _revision = 0;
  bool _offline = false;

  @override
  void initState() {
    super.initState();
    _subscription = _connectivity.onConnectivityChanged.listen((results) {
      _revision++;
      _update(results);
    }, onError: (Object _) {});
    _lifecycle = AppLifecycleListener(onResume: _check);
    unawaited(_check());
  }

  Future<void> _check() async {
    final revision = ++_revision;
    try {
      final results = await _connectivity.checkConnectivity();
      if (revision == _revision) _update(results);
    } catch (_) {
      // Keep the last reported state if the platform check is unavailable.
    }
  }

  void _update(List<ConnectivityResult> results) {
    final offline = results.contains(ConnectivityResult.none);
    if (mounted && _offline != offline) setState(() => _offline = offline);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    unawaited(_subscription.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_offline)
          Material(
            color: colors.errorContainer,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Semantics(
                  container: true,
                  label: 'No internet connection',
                  liveRegion: true,
                  excludeSemantics: true,
                  child: Row(
                    children: [
                      Icon(
                        Icons.wifi_off_rounded,
                        color: colors.onErrorContainer,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'No internet connection',
                          style: TextStyle(color: colors.onErrorContainer),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        Expanded(
          child: MediaQuery.removePadding(
            context: context,
            removeTop: _offline,
            child: widget.child,
          ),
        ),
      ],
    );
  }
}
