import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/auth_provider.dart';
import 'providers/materials_provider.dart';
import 'providers/schedule_provider.dart';
import 'providers/tasks_provider.dart';
import 'providers/books_provider.dart';
import 'screens/auth_gate.dart';
import 'services/auth_service.dart';
import 'services/firebase_setup.dart';

const Color lavender = Color(0xFF6C63FF);
const Color skyBlue = Color(0xFF56CCF2);
const Color lightLavender = Color(0xFFEEF2FF);
const Color lightSkyBlue = Color(0xFFE0F2FE);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeStudentFirebase();
  runApp(const StudentApp());
}

class StudentApp extends StatelessWidget {
  const StudentApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>(
          create: (_) => AuthProvider.live(AuthService()),
        ),
        ChangeNotifierProvider(create: (_) => MaterialsProvider()),
        ChangeNotifierProvider(create: (_) => TasksProvider()),
        ChangeNotifierProvider(create: (_) => ScheduleProvider()),
        ChangeNotifierProvider(create: (_) => BooksProvider()),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Student Companion',
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(seedColor: lavender).copyWith(
            primary: lavender,
            secondary: skyBlue,
            surface: lightLavender,
          ),
          scaffoldBackgroundColor: lightLavender,
          appBarTheme: const AppBarTheme(
            backgroundColor: lavender,
            foregroundColor: Colors.white,
            centerTitle: true,
          ),
          cardTheme: CardThemeData(color: Colors.white, elevation: 1),
        ),
        home: const AuthGate(),
      ),
    );
  }
}
