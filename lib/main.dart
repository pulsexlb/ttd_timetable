import 'package:flutter/material.dart';
import 'package:ttd_timetable/src/rust/api/read_sav.dart';
import 'package:ttd_timetable/src/rust/frb_generated.dart';

Future<void> main() async {
  await RustLib.init();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    var sav = readSav(filename: "test.sav");
    return MaterialApp(
      home: Scaffold(body: Center(child: Text('Hello world'))),
    );
  }
}
