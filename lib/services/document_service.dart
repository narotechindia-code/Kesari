import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import '../models/message_model.dart';

String _encodeBase64(List<int> bytes) => base64Encode(bytes);

class DocumentService {
  final ImagePicker _imagePicker = ImagePicker();

  Future<ChatAttachment?> pickImageFromGallery() async {
    final XFile? image = await _imagePicker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 80,
    );
    if (image == null) return null;
    return _imageToAttachment(image);
  }

  Future<ChatAttachment?> pickImageFromCamera() async {
    final XFile? image = await _imagePicker.pickImage(
      source: ImageSource.camera,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 80,
    );
    if (image == null) return null;
    return _imageToAttachment(image);
  }

  Future<ChatAttachment> _imageToAttachment(XFile image) async {
    final bytes = await image.readAsBytes();
    final base64Str = await compute(_encodeBase64, bytes);
    final extension = image.path.split('.').last.toLowerCase();
    String mimeType = 'image/jpeg';
    if (extension == 'png') mimeType = 'image/png';
    if (extension == 'webp') mimeType = 'image/webp';

    return ChatAttachment(
      fileName: image.name,
      mimeType: mimeType,
      base64Data: base64Str,
      path: image.path,
    );
  }

  Future<ChatAttachment?> pickDocument() async {
    final FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'doc', 'docx', 'txt', 'csv'],
      withData: true,
    );

    if (result == null || result.files.isEmpty) return null;

    final PlatformFile file = result.files.first;
    final extension = file.extension?.toLowerCase() ?? '';

    String mimeType = 'application/octet-stream';
    if (extension == 'pdf') mimeType = 'application/pdf';
    if (extension == 'txt') mimeType = 'text/plain';
    if (extension == 'csv') mimeType = 'text/csv';
    if (extension == 'doc') mimeType = 'application/msword';
    if (extension == 'docx') {
      mimeType = 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
    }

    Uint8List? bytes = file.bytes;
    if (bytes == null && file.path != null) {
      bytes = await File(file.path!).readAsBytes();
    }
    if (bytes == null) return null;

    String? textContext;
    String? base64Str;

    if (extension == 'txt' || extension == 'csv') {
      textContext = utf8.decode(bytes, allowMalformed: true);
    } else {
      base64Str = await compute(_encodeBase64, bytes);
    }

    return ChatAttachment(
      fileName: file.name,
      mimeType: mimeType,
      base64Data: base64Str,
      textContext: textContext,
      path: file.path,
    );
  }
}
