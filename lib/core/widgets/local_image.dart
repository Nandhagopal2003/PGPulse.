import 'package:flutter/widgets.dart';
import 'package:pgpulse/core/widgets/local_image_stub.dart'
    if (dart.library.io) 'package:pgpulse/core/widgets/local_image_io.dart';

Widget localImage(String path, {double? width, double? height}) =>
    buildLocalImage(path, width: width, height: height);
