import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

Future<void> _downloadCertificate(BuildContext context, String url, String fileName) async {
  try {
    final dio = Dio();

    
    final dir = await getApplicationDocumentsDirectory();
    final filePath = "${dir.path}/$fileName.pdf";

    await dio.download(url, filePath);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("Downloaded to $filePath")),
    );
  } catch (e) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("Download failed: $e")),
    );
  }
}
