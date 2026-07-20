import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path/path.dart' as path;

class FileUploadService {
  final String uploadEndpoint;

  FileUploadService({required this.uploadEndpoint});

  Future<String> uploadFile(File file, {String fieldName = 'file'}) async {
    final uri = Uri.parse(uploadEndpoint);
    final request = http.MultipartRequest('POST', uri);
    final fileName = path.basename(file.path);

    request.files.add(
      await http.MultipartFile.fromPath(
        fieldName,
        file.path,
        filename: fileName,
      ),
    );

    final response = await request.send();
    final responseBody = await response.stream.bytesToString();

    if (response.statusCode != 200) {
      throw HttpException(
        'Upload gagal (${response.statusCode}): $responseBody',
      );
    }

    try {
      final jsonBody = json.decode(responseBody) as Map<String, dynamic>;
      final fileUrl = jsonBody['fileUrl'] as String?;
      if (fileUrl == null || fileUrl.isEmpty) {
        throw FormatException('Response tidak berisi fileUrl');
      }
      return fileUrl;
    } catch (_) {
      if (responseBody.startsWith('http')) {
        return responseBody.trim();
      }
      rethrow;
    }
  }
}
