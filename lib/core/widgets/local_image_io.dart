import 'dart:io';

import 'package:flutter/material.dart';

Widget buildLocalImage(String path, {double? width, double? height}) =>
    Image.file(
      File(path),
      width: width,
      height: height,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => const Icon(Icons.broken_image_outlined),
    );
