import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'app/app.dart';
import 'features/students/data/datasources/student_local_ds.dart';
import 'features/students/data/models/student_model.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Hive offline cache for Module 15 Student CRUD.
  await Hive.initFlutter();
  Hive.registerAdapter(StudentModelAdapter());
  await Hive.openBox<StudentModel>(StudentLocalDataSource.boxName);

  runApp(
    const ProviderScope(
      child: CampusConnectApp(),
    ),
  );
}
