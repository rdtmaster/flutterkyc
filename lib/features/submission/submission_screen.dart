import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/logger.dart';
import '../../data/kyc_repository.dart';
import '../../data/models/result_request.dart';
import '../../services/device_data_service.dart';
import '../../services/offline_bundle_service.dart';
import '../../state/session_controller.dart';
import '../../state/upload_controller.dart';

class SubmissionScreen extends ConsumerStatefulWidget {
  const SubmissionScreen({super.key});

  @override
  ConsumerState<SubmissionScreen> createState() => _SubmissionScreenState();
}

class _SubmissionScreenState extends ConsumerState<SubmissionScreen> {
  bool _done = false;
  String? _error;
  String _status = 'Preparing…';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _go());
  }

  Future<void> _go() async {
    final session = ref.read(sessionProvider);
    final dds = DeviceDataService();
    setState(() => _status = 'Collecting device data…');
    Map<String, dynamic> deviceData = {};
    try {
      deviceData = await dds.collect();
    } catch (e) {
      logE('dds', e);
    }

    if (session.offline) {
      setState(() {
        _status = 'Bundling and saving…';
      });
      try {
        final media = session.files.values.toList();
        await OfflineBundleService().buildAndShare(
          deviceData: deviceData,
          media: media,
        );
        setState(() {
          _done = true;
          _status = 'Bundle ready';
        });
      } catch (e) {
        logE('bundle', e);
        setState(() => _error = e.toString());
      }
      return;
    }

    setState(() => _status = 'Uploading…');
    final completer = Completer<void>();
    final sub = ref.listenManual<Map<String, UploadEntry>>(
      uploadControllerProvider,
      (prev, next) {
        if (next.isEmpty) return;
        final all = next.values.every((e) =>
            e.status == UploadStatus.succeeded || e.status == UploadStatus.failed);
        if (all && !completer.isCompleted) completer.complete();
      },
      fireImmediately: true,
    );
    if (ref.read(uploadControllerProvider).isEmpty) {
      sub.close();
      setState(() => _error = 'No uploads were enqueued');
      return;
    }
    await completer.future;
    sub.close();

    final ctrl = ref.read(uploadControllerProvider.notifier);
    if (ctrl.anyFailed) {
      setState(() => _error = 'One or more uploads failed');
      return;
    }

    setState(() => _status = 'Finalizing…');
    try {
      await ref.read(kycRepositoryProvider).sendResult(ResultRequest(
            userId: session.userId,
            additionalValue: session.additionalValue,
            deviceData: deviceData,
          ));
      setState(() {
        _done = true;
        _status = 'Done';
      });
    } catch (e) {
      logE('result', e);
      setState(() => _error = 'Final submission failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final uploads = ref.watch(uploadControllerProvider);
    final session = ref.watch(sessionProvider);
    final overall =
        ref.read(uploadControllerProvider.notifier).overall;
    return Scaffold(
      appBar: AppBar(
        title: Text(session.offline ? 'Bundle' : 'Upload'),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: _done
              ? _success(session.offline)
              : _error != null
                  ? _failure()
                  : _progress(uploads, overall, session.offline),
        ),
      ),
    );
  }

  Widget _progress(Map<String, UploadEntry> uploads, double overall, bool offline) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(_status, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 12),
        if (!offline) ...[
          LinearProgressIndicator(value: overall),
          const SizedBox(height: 8),
          Text('${(overall * 100).toStringAsFixed(0)}%',
              textAlign: TextAlign.right),
          const SizedBox(height: 16),
          Expanded(
            child: ListView(
              children: [
                for (final e in uploads.values)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(e.key,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600)),
                            Text(_statusLabel(e.status)),
                          ],
                        ),
                        const SizedBox(height: 4),
                        LinearProgressIndicator(
                          value: e.status == UploadStatus.succeeded
                              ? 1
                              : e.progress,
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ] else
          Expanded(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Preparing your bundle…'),
                ],
              ),
            ),
          ),
      ],
    );
  }

  String _statusLabel(UploadStatus s) {
    switch (s) {
      case UploadStatus.pending:
        return '…';
      case UploadStatus.uploading:
        return 'uploading';
      case UploadStatus.succeeded:
        return 'done';
      case UploadStatus.failed:
        return 'failed';
    }
  }

  Widget _success(bool offline) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 96,
            height: 96,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.green,
            ),
            child: const Icon(Icons.check, color: Colors.white, size: 64),
          ),
          const SizedBox(height: 24),
          Text(
            offline
                ? 'Bundle saved to Downloads.'
                : 'Your data has been submitted.',
            style: Theme.of(context).textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _failure() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline, color: Colors.red, size: 64),
          const SizedBox(height: 16),
          Text(_error ?? 'Unknown error',
              textAlign: TextAlign.center),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: () {
              setState(() {
                _error = null;
                _done = false;
              });
              _go();
            },
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}
