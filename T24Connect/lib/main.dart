import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';

// Providers
import 'providers/auth_provider.dart';
import 'providers/execution_provider.dart';
import 'providers/operations_provider.dart';

// Screens
import 'screens/login_screen.dart';
import 'screens/home_screen.dart';
import 'screens/operationsManagementDir/operations_list_screen.dart';
import 'screens/operationsScreenDir/operations_screen.dart';
import 'screens/users_screen.dart';
import 'screens/profile_screen.dart'; // تأكد من الاسم (profile_screen.dart)
import 'screens/OtherSetting/settings_screen.dart';

// Operations Management (الإدارة)

void main() {
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => OperationsProvider()),
        ChangeNotifierProvider(create: (_) => ExecutionProvider()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'T24 Connect',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.indigo,
        fontFamily: GoogleFonts.cairo().fontFamily,
        useMaterial3: true,
      ),
      home: const SplashScreen(),
      routes: {
        '/login': (context) => const LoginScreen(),
        '/home': (context) => const HomeScreen(),
        '/users': (context) => const UsersScreen(),
        // 2. شاشة الإدارة (للأدمن - القائمة التي برمجناها أخيراً)
        //تهيئة العمليات
        '/manage_operations': (context) => const OperationsListScreen(),

        // 1. شاشة التنفيذ (للموظف)
        // عمليات التنفيذ
        '/operations': (context) => const OperationsScreen(),
        '/profile': (context) => const ProfileScreen(),
        // '/settings': (context) => const SettingsScreen(),


      },
    );
  }
}

// ... كلاس SplashScreen كما هو (ممتاز ولا يحتاج تعديل) ...
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _checkSavedSession();
  }

  void _checkSavedSession() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final success = await auth.tryAutoLogin();

    if (!mounted) return;

    if (success) {
      Navigator.pushReplacementNamed(context, '/home');
    } else {
      Navigator.pushReplacementNamed(context, '/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }
}