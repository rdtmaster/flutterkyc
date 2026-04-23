import 'dart:io';

import 'package:country_picker/country_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/router.dart';
import '../../core/logger.dart';
import '../../data/kyc_repository.dart';
import '../../data/models/start_request.dart';
import '../../state/session_controller.dart';
import '../../widgets/primary_button.dart';

class UserFormScreen extends ConsumerStatefulWidget {
  const UserFormScreen({super.key});

  @override
  ConsumerState<UserFormScreen> createState() => _UserFormScreenState();
}

class _UserFormScreenState extends ConsumerState<UserFormScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _refCode = TextEditingController();
  Country? _country;
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _refCode.dispose();
    super.dispose();
  }

  String _langCode() {
    final l = Platform.localeName;
    return l.split(RegExp(r'[_-]')).first.toLowerCase();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    if (_country == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a country')),
      );
      return;
    }
    setState(() => _busy = true);
    final repo = ref.read(kycRepositoryProvider);
    final session = ref.read(sessionProvider.notifier);
    try {
      final resp = await repo.start(StartRequest(
        email: _email.text.trim(),
        refCode: _refCode.text.trim(),
        countryCode: _country!.countryCode,
        langCode: _langCode(),
      ));
      session.setOnlineData(
        userId: resp.userId,
        doc1Name: resp.doc1Name,
        doc2Name: resp.doc2Name,
        frontMsg: resp.frontCaptureMsg,
        backMsg: resp.backCaptureMsg,
        additionalField: resp.additionalField,
        colors: resp.livenessColors,
        uplUrls: resp.uplUrls,
      );
    } catch (e) {
      logE('start', e);
      session.setOfflineDefaults();
    }
    if (mounted) {
      Navigator.of(context).pushNamed(AppRoutes.docSelect);
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Your details')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) {
                    final t = (v ?? '').trim();
                    if (t.isEmpty) return 'Required';
                    final re = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
                    if (!re.hasMatch(t)) return 'Invalid email';
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _refCode,
                  decoration: const InputDecoration(
                    labelText: 'Reference code',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) {
                    final t = (v ?? '').trim();
                    if (t.isEmpty) return 'Required';
                    if (!RegExp(r'^[A-Za-z0-9]+$').hasMatch(t)) {
                      return 'Letters and digits only';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                InkWell(
                  onTap: () {
                    showCountryPicker(
                      context: context,
                      showPhoneCode: false,
                      onSelect: (c) => setState(() => _country = c),
                    );
                  },
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Country',
                      border: OutlineInputBorder(),
                    ),
                    child: Text(
                      _country == null
                          ? 'Tap to select'
                          : '${_country!.flagEmoji}  ${_country!.name} (${_country!.countryCode})',
                    ),
                  ),
                ),
                const Spacer(),
                PrimaryButton(
                    label: 'Continue', onPressed: _submit, loading: _busy),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
