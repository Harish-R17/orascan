import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

Future<void> downloadReportText(String filename, String content) async {
  try {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/$filename');
    await file.writeAsString(content);
    await Share.shareXFiles([XFile(file.path)], text: 'Here is your OraScan Report', subject: 'OraScan Report');
  } catch (e) {
    print('Error sharing file: $e');
  }
}
