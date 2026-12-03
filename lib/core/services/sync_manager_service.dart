import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../config/app_config.dart';
import '../storage/local_drafts_database.dart';
import '../../features/inspection/data/inspection_repository.dart';
import '../../features/inspection/data/models/inspection_draft_model.dart';

class SyncManagerService {
  SyncManagerService(this._repository, {LocalDraftsDatabase? database})
      : _database = database ?? LocalDraftsDatabase.instance;

  final InspectionRepository _repository;
  final LocalDraftsDatabase _database;
  final Connectivity _connectivity = Connectivity();
  StreamSubscription<List<ConnectivityResult>>? _subscription;
  bool _syncing = false;
  bool _disposed = false;

  Future<void> start({ValueChanged<int>? onSynced}) async {
    await _subscription?.cancel();
    _subscription = _connectivity.onConnectivityChanged.listen(
      (results) {
        if (results.any((r) => r != ConnectivityResult.none)) {
          syncPending().then((count) {
            if (!_disposed && count > 0) onSynced?.call(count);
          }).catchError((Object _) {});
        }
      },
    );

    try {
      final current = await _connectivity.checkConnectivity();
      if (current.any((r) => r != ConnectivityResult.none)) {
        final count = await syncPending();
        if (!_disposed && count > 0) onSynced?.call(count);
      }
    } catch (_) {
      // Connectivity check may be unsupported on some platforms — ignore.
    }
  }

  Future<void> saveDraft({
    required String imagePath,
    required String batchId,
    required String productType,
  }) async {
    await _database.save(InspectionDraftModel(
      localId: const Uuid().v4(),
      localImagePath: imagePath,
      batchId: batchId,
      productType: productType,
      capturedAt: DateTime.now(),
    ));
  }

  Future<int> pendingCount() => _database.count();

  Future<int> syncPending() async {
    if (_syncing ||
        _disposed ||
        AppConfig.useMockData ||
        !AppConfig.hasConfiguredApiUrl ||
        // Drafts upload through the inspection-create route which v1.0 does
        // not provide yet — queue is kept locally until the flag flips.
        !AppConfig.supportsInspectionUpload) {
      return 0;
    }
    _syncing = true;
    var synced = 0;
    try {
      final drafts = await _database.pending();
      for (final draft in drafts) {
        try {
          await _repository.create(
            imagePath: draft.localImagePath,
            batchId: draft.batchId,
            productType: draft.productType,
            idempotencyKey: draft.localId,
          );
          await _database.delete(draft.localId);
          final localFile = File(draft.localImagePath);
          if (await localFile.exists()) {
            await localFile.delete();
          }
          synced++;
        } catch (error) {
          // A broken draft must not block the remaining queue.
          await _database.recordFailure(draft.localId, _truncate(error));
        }
      }
    } finally {
      _syncing = false;
    }
    return synced;
  }

  String _truncate(Object error) {
    final value = error.toString().replaceAll(RegExp(r'\s+'), ' ');
    return value.length > 240 ? value.substring(0, 240) : value;
  }

  Future<void> dispose() async {
    _disposed = true;
    await _subscription?.cancel();
  }
}
