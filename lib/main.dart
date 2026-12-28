import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart';

import 'package:readme/app/app.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  pdfrxFlutterInitialize();
  runApp(const ReadMeApp());
}
