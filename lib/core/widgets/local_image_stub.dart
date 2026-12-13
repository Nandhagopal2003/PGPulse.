import 'package:flutter/material.dart';

Widget buildLocalImage(String path, {double? width, double? height}) =>
    SizedBox(
      width: width,
      height: height,
      child: const Icon(Icons.image_outlined),
    );
