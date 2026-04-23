import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:geolocator/geolocator.dart';
import 'package:network_info_plus/network_info_plus.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:permission_handler/permission_handler.dart';

import '../core/logger.dart';

class DeviceDataService {
  Future<Map<String, dynamic>> collect() async {
    final result = <String, dynamic>{
      'device': await _device(),
      'app': await _app(),
      'location': await _location(),
      'network': await _network(),
      'telephony': await _telephony(),
      'collected_at': DateTime.now().toUtc().toIso8601String(),
    };
    return result;
  }

  Future<Map<String, dynamic>> _device() async {
    try {
      final info = DeviceInfoPlugin();
      final a = await info.androidInfo;
      return {
        'model': a.model,
        'manufacturer': a.manufacturer,
        'brand': a.brand,
        'product': a.product,
        'device': a.device,
        'hardware': a.hardware,
        'board': a.board,
        'bootloader': a.bootloader,
        'fingerprint': a.fingerprint,
        'host': a.host,
        'id': a.id,
        'tags': a.tags,
        'type': a.type,
        'is_physical_device': a.isPhysicalDevice,
        'android_version': a.version.release,
        'sdk_int': a.version.sdkInt,
        'security_patch': a.version.securityPatch,
        'supported_abis': a.supportedAbis,
        'system_features_count': a.systemFeatures.length,
        'locale': Platform.localeName,
        'timezone': DateTime.now().timeZoneName,
        'timezone_offset_minutes': DateTime.now().timeZoneOffset.inMinutes,
      };
    } catch (e) {
      logE('device', e);
      return {};
    }
  }

  Future<Map<String, dynamic>> _app() async {
    try {
      final p = await PackageInfo.fromPlatform();
      return {
        'app_name': p.appName,
        'package_name': p.packageName,
        'version': p.version,
        'build_number': p.buildNumber,
        'build_signature': p.buildSignature,
        'installer_store': p.installerStore,
      };
    } catch (e) {
      logE('app', e);
      return {};
    }
  }

  Future<Map<String, dynamic>> _location() async {
    try {
      final perm = await Permission.locationWhenInUse.request();
      if (!perm.isGranted) return {};
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) return {};
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.best),
      );
      return {
        'latitude': pos.latitude,
        'longitude': pos.longitude,
        'accuracy': pos.accuracy,
        'altitude': pos.altitude,
        'altitude_accuracy': pos.altitudeAccuracy,
        'speed': pos.speed,
        'heading': pos.heading,
        'timestamp': pos.timestamp.toIso8601String(),
      };
    } catch (e) {
      logE('location', e);
      return {};
    }
  }

  Future<Map<String, dynamic>> _network() async {
    final out = <String, dynamic>{};
    try {
      final conn = await Connectivity().checkConnectivity();
      out['connectivity'] = conn.map((c) => c.name).toList();
    } catch (_) {}
    try {
      final perm = await Permission.locationWhenInUse.status;
      if (perm.isGranted) {
        final info = NetworkInfo();
        out['wifi_name'] = await info.getWifiName();
        out['wifi_bssid'] = await info.getWifiBSSID();
        out['wifi_ip'] = await info.getWifiIP();
        out['wifi_gateway'] = await info.getWifiGatewayIP();
        out['wifi_submask'] = await info.getWifiSubmask();
      }
    } catch (e) {
      logE('network', e);
    }
    return out;
  }

  Future<Map<String, dynamic>> _telephony() async {
    final out = <String, dynamic>{};
    try {
      final perm = await Permission.phone.request();
      out['phone_permission_granted'] = perm.isGranted;
    } catch (e) {
      out['phone_permission_error'] = e.toString();
    }
    out['note'] =
        'Detailed SIM/cell info requires platform-specific code or privileged permissions; collected best-effort only.';
    return out;
  }
}
