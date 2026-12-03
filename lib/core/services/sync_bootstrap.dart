import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'sync_manager_service.dart';

class SyncBootstrap extends StatefulWidget {
  const SyncBootstrap({super.key, required this.child});
  final Widget child;
  @override
  State<SyncBootstrap> createState() => _SyncBootstrapState();
}

class _SyncBootstrapState extends State<SyncBootstrap> {
  bool _started = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    unawaited(
        context.read<SyncManagerService>().start().catchError((Object _) {}));
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
