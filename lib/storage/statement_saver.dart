/// Saving a statement PDF onto the person's device, behind a small interface so tests need no real file system.
///
/// What "save" means depends on the platform: the browser downloads it, Android and iOS use the system's file saver,
/// Windows, macOS and Linux save to the user's files. We only ever save what the bank sent, under a name we make.
library;

import 'dart:typed_data';

import 'package:file_saver/file_saver.dart';

abstract class StatementSaver {
  /// Save [bytes] as `<name>.pdf`. Returns where it went (a path, or the file name on the web), or null if saving is not
  /// possible here or the person cancelled.
  Future<String?> savePdf(String name, Uint8List bytes);
}

class FileSaverStatementSaver implements StatementSaver {
  const FileSaverStatementSaver();

  @override
  Future<String?> savePdf(String name, Uint8List bytes) async {
    try {
      return await FileSaver.instance.saveFile(
          name: name,
          bytes: bytes,
          fileExtension: 'pdf',
          mimeType: MimeType.pdf);
    } on Object {
      return null; // a failed save is reported to the person, never a crash
    }
  }
}

/// Used in tests and anywhere saving is not wanted.
class NoStatementSaver implements StatementSaver {
  const NoStatementSaver();

  @override
  Future<String?> savePdf(String name, Uint8List bytes) async => null;
}
