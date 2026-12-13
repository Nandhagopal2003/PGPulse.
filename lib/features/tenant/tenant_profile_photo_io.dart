import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

Future<String?> saveTenantProfilePhoto(XFile image, String userId) async {
  final directory = await getApplicationSupportDirectory();
  final safeUserId = userId.replaceAll(RegExp(r'[^0-9]'), '');
  final destination = File(
    '${directory.path}${Platform.pathSeparator}tenant_profile_$safeUserId.jpg',
  );
  final saved = await File(image.path).copy(destination.path);
  return saved.path;
}

ImageProvider? tenantProfilePhotoImage(String? path) {
  if (path == null || !File(path).existsSync()) return null;
  return FileImage(File(path));
}
