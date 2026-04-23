import 'package:flutter/material.dart';

import '../features/additional/additional_field_screen.dart';
import '../features/doc_capture/doc_capture_screen.dart';
import '../features/doc_select/doc_select_screen.dart';
import '../features/liveness/liveness_screen.dart';
import '../features/submission/submission_screen.dart';
import '../features/user_form/user_form_screen.dart';
import '../features/welcome/welcome_screen.dart';

class AppRoutes {
  static const welcome = '/';
  static const userForm = '/user-form';
  static const docSelect = '/doc-select';
  static const docCapture = '/doc-capture';
  static const liveness = '/liveness';
  static const additional = '/additional';
  static const submission = '/submission';

  static final Map<String, WidgetBuilder> map = {
    welcome: (_) => const WelcomeScreen(),
    userForm: (_) => const UserFormScreen(),
    docSelect: (_) => const DocSelectScreen(),
    docCapture: (_) => const DocCaptureScreen(),
    liveness: (_) => const LivenessScreen(),
    additional: (_) => const AdditionalFieldScreen(),
    submission: (_) => const SubmissionScreen(),
  };
}
