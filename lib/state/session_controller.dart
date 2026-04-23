import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants.dart';

@immutable
class SessionState {
  final bool offline;
  final String userId;
  final String doc1Name;
  final String doc2Name;
  final String frontCaptureMsg;
  final String backCaptureMsg;
  final String additionalField;
  final String? additionalValue;
  final List<String> livenessColors;
  final Map<String, String> uplUrls;

  final int selectedDocType;

  final Map<String, File> files;

  const SessionState({
    this.offline = false,
    this.userId = '',
    this.doc1Name = K.defaultDoc1Name,
    this.doc2Name = K.defaultDoc2Name,
    this.frontCaptureMsg = '',
    this.backCaptureMsg = '',
    this.additionalField = '',
    this.additionalValue,
    this.livenessColors = K.defaultLivenessColors,
    this.uplUrls = const {},
    this.selectedDocType = 1,
    this.files = const {},
  });

  SessionState copyWith({
    bool? offline,
    String? userId,
    String? doc1Name,
    String? doc2Name,
    String? frontCaptureMsg,
    String? backCaptureMsg,
    String? additionalField,
    String? additionalValue,
    List<String>? livenessColors,
    Map<String, String>? uplUrls,
    int? selectedDocType,
    Map<String, File>? files,
  }) {
    return SessionState(
      offline: offline ?? this.offline,
      userId: userId ?? this.userId,
      doc1Name: doc1Name ?? this.doc1Name,
      doc2Name: doc2Name ?? this.doc2Name,
      frontCaptureMsg: frontCaptureMsg ?? this.frontCaptureMsg,
      backCaptureMsg: backCaptureMsg ?? this.backCaptureMsg,
      additionalField: additionalField ?? this.additionalField,
      additionalValue: additionalValue ?? this.additionalValue,
      livenessColors: livenessColors ?? this.livenessColors,
      uplUrls: uplUrls ?? this.uplUrls,
      selectedDocType: selectedDocType ?? this.selectedDocType,
      files: files ?? this.files,
    );
  }
}

class SessionController extends StateNotifier<SessionState> {
  SessionController() : super(const SessionState());

  void setOfflineDefaults() {
    state = state.copyWith(
      offline: true,
      userId: '',
      doc1Name: K.defaultDoc1Name,
      doc2Name: K.defaultDoc2Name,
      frontCaptureMsg: '',
      backCaptureMsg: '',
      additionalField: '',
      livenessColors: K.defaultLivenessColors,
      uplUrls: const {},
    );
  }

  void setOnlineData({
    required String userId,
    required String doc1Name,
    required String doc2Name,
    required String frontMsg,
    required String backMsg,
    required String additionalField,
    required List<String> colors,
    required Map<String, String> uplUrls,
  }) {
    state = state.copyWith(
      offline: false,
      userId: userId,
      doc1Name: doc1Name.isEmpty ? K.defaultDoc1Name : doc1Name,
      doc2Name: doc2Name.isEmpty ? K.defaultDoc2Name : doc2Name,
      frontCaptureMsg: frontMsg,
      backCaptureMsg: backMsg,
      additionalField: additionalField,
      livenessColors: colors,
      uplUrls: uplUrls,
    );
  }

  void setDocType(int t) => state = state.copyWith(selectedDocType: t);

  void setAdditionalValue(String? v) =>
      state = state.copyWith(additionalValue: v);

  void addFile(String key, File f) {
    final m = Map<String, File>.from(state.files);
    m[key] = f;
    state = state.copyWith(files: m);
  }
}

final sessionProvider =
    StateNotifierProvider<SessionController, SessionState>((ref) {
  return SessionController();
});
