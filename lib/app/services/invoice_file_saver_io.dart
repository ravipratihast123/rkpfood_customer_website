import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

Future<String> saveClientInvoicePdf(Uint8List bytes, String fileName) async {
  Directory target;
  if (Platform.isAndroid || Platform.isIOS) {
    final base = await getApplicationDocumentsDirectory();
    target = Directory('${base.path}${Platform.pathSeparator}invoices');
    await target.create(recursive: true);
  } else {
    final home = Platform.environment['USERPROFILE'] ?? Platform.environment['HOME'];
    final downloads = home == null ? null : Directory('$home${Platform.pathSeparator}Downloads');
    if (downloads != null && await downloads.exists()) {
      target = downloads;
    } else {
      target = await getApplicationDocumentsDirectory();
    }
  }

  final file = File('${target.path}${Platform.pathSeparator}$fileName');
  if (await file.exists() && await file.length() == bytes.length) {
    return file.path;
  }
  await file.writeAsBytes(bytes, flush: true);
  return file.path;
}
