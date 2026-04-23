import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/router.dart';
import '../../state/session_controller.dart';
import '../../widgets/primary_button.dart';

class AdditionalFieldScreen extends ConsumerStatefulWidget {
  const AdditionalFieldScreen({super.key});

  @override
  ConsumerState<AdditionalFieldScreen> createState() =>
      _AdditionalFieldScreenState();
}

class _AdditionalFieldScreenState
    extends ConsumerState<AdditionalFieldScreen> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(sessionProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Enter additional data')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _ctrl,
                decoration: InputDecoration(
                  labelText: s.additionalField,
                  border: const OutlineInputBorder(),
                ),
              ),
              const Spacer(),
              PrimaryButton(
                label: 'Continue',
                onPressed: () {
                  ref
                      .read(sessionProvider.notifier)
                      .setAdditionalValue(_ctrl.text.trim());
                  Navigator.of(context)
                      .pushReplacementNamed(AppRoutes.submission);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
