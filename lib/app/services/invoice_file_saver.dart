import 'dart:typed_data';

import 'invoice_file_saver_stub.dart'
    if (dart.library.io) 'invoice_file_saver_io.dart'
    if (dart.library.html) 'invoice_file_saver_web.dart' as impl;

Future<String> saveClientInvoicePdf(Uint8List bytes, String fileName) =>
    impl.saveClientInvoicePdf(bytes, fileName);
