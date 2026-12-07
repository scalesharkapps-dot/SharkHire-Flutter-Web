import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/storage/device_prefs.dart';

/// Jobs the user swiped away ("Hide"). Kept on this device only; the
/// server never hears about it, so they still exist for everyone else.
class HiddenJobIdsNotifier extends Notifier<Set<String>> {
  static const _key = 'hidden_jobs';

  /// Keeps the newest hides only, so the list can't grow forever.
  static const _max = 300;

  @override
  Set<String> build() {
    _load();
    return <String>{};
  }

  Future<void> _load() async {
    final raw = await ref.read(devicePrefsProvider).read(_key);
    if (raw == null || !ref.mounted) return;
    try {
      final ids = (jsonDecode(raw) as List).cast<String>();
      state = {...ids, ...state};
    } catch (_) {}
  }

  void hide(String jobId) => _set({...state, jobId});

  void unhide(String jobId) => _set({...state}..remove(jobId));

  void _set(Set<String> ids) {
    final list = ids.toList();
    state = list.length > _max ? list.sublist(list.length - _max).toSet() : ids;
    ref.read(devicePrefsProvider).write(_key, jsonEncode(state.toList()));
  }
}

final hiddenJobIdsProvider =
    NotifierProvider<HiddenJobIdsNotifier, Set<String>>(
      HiddenJobIdsNotifier.new,
    );
