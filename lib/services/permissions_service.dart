import 'package:permission_handler/permission_handler.dart';

class PermissionsService {
  Future<bool> camera() async => (await Permission.camera.request()).isGranted;
  Future<bool> microphone() async => (await Permission.microphone.request()).isGranted;
  Future<bool> location() async {
    final s = await Permission.locationWhenInUse.request();
    return s.isGranted;
  }
  Future<bool> phone() async => (await Permission.phone.request()).isGranted;
}
