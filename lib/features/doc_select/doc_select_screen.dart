import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/router.dart';
import '../../state/session_controller.dart';

class DocSelectScreen extends ConsumerWidget {
  const DocSelectScreen({super.key});

  Widget _btn(BuildContext context, String label, VoidCallback onTap) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(16),
            ),
            alignment: Alignment.center,
            padding: const EdgeInsets.all(24),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(sessionProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Select document')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              const SizedBox(height: 8),
              Text(
                'Choose the document you want to use',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 16),
              Expanded(
                child: Row(
                  children: [
                    _btn(context, s.doc1Name, () {
                      ref.read(sessionProvider.notifier).setDocType(1);
                      Navigator.of(context).pushNamed(AppRoutes.docCapture);
                    }),
                    _btn(context, s.doc2Name, () {
                      ref.read(sessionProvider.notifier).setDocType(2);
                      Navigator.of(context).pushNamed(AppRoutes.docCapture);
                    }),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
