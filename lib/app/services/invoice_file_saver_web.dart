import 'dart:convert';
import 'dart:typed_data';

import 'package:url_launcher/url_launcher.dart';

Future<String> saveClientInvoicePdf(Uint8List bytes, String fileName) async {
  final encoded = base64Encode(bytes);
  final dataUri = Uri.parse('data:application/pdf;base64,$encoded');
  await launchUrl(dataUri, mode: LaunchMode.externalApplication);
  return fileName;
}
