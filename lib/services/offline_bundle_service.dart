import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

class OfflineBundleService {
  Future<File> buildAndShare({
    required Map<String, dynamic> deviceData,
    required List<File> media,
  }) async {
    final tmp = await getTemporaryDirectory();
    final dataFile = File('${tmp.path}/data.json');
    await dataFile.writeAsString(const JsonEncoder.withIndent('  ').convert(deviceData));

    final ts = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final zipName = 'kyc_$ts.zip';

    Directory? outDir;
    try {
      outDir = await getDownloadsDirectory();
    } catch (_) {}
    outDir ??= await getExternalStorageDirectory();
    outDir ??= tmp;

    final zipPath = '${outDir.path}/$zipName';
    final encoder = ZipFileEncoder();
    encoder.create(zipPath);
    try {
      for (final f in media) {
        if (await f.exists()) {
          await encoder.addFile(f);
        }
      }
      await encoder.addFile(dataFile);
    } finally {
      encoder.close();
    }

    final zipFile = File(zipPath);
    await Share.shareXFiles(
      [XFile(zipFile.path)],
      text: 'KYC bundle',
    );
    return zipFile;
  }
}
