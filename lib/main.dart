import 'package:financial_health_app/core/network/api_client.dart';
import 'package:financial_health_app/data/providers/auth_provider.dart';
import 'package:financial_health_app/data/providers/dashboard_provider.dart';
import 'package:financial_health_app/data/providers/extract_provider.dart';
import 'package:financial_health_app/data/repositories/auth_repository.dart';
import 'package:financial_health_app/data/repositories/category_repository.dart';
import 'package:financial_health_app/data/repositories/transaction_repository.dart';
import 'package:financial_health_app/ui/screens/login_screen.dart';
import 'package:financial_health_app/ui/screens/main_screen.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:intl/date_symbol_data_local.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('pt_BR', null);

  final apiClient = ApiClient();
  final authRepository = AuthRepository(apiClient: apiClient);
  final transactionRepository = TransactionRepository(apiClient: apiClient);
  final categoryRepository = CategoryRepository(apiClient: apiClient);

  runApp(
    MultiProvider(
      providers: [
        Provider<CategoryRepository>(
          create: (_) => categoryRepository,
        ),
        Provider<TransactionRepository>(
          create: (_) => transactionRepository,
        ),
        ChangeNotifierProvider(
          create: (_) => AuthProvider(authRepository: authRepository),
        ),
        ChangeNotifierProxyProvider<AuthProvider, DashboardProvider>(
          create: (context) => DashboardProvider(
            transactionRepository: transactionRepository,
            authProvider: Provider.of<AuthProvider>(context, listen: false),
          ),
          update: (context, auth, dashboard) => DashboardProvider(
            transactionRepository: transactionRepository,
            authProvider: auth,
          ),
        ),
        ChangeNotifierProxyProvider<AuthProvider, ExtractProvider>(
          create: (context) => ExtractProvider(
            transactionRepository: transactionRepository,
            authProvider: Provider.of<AuthProvider>(context, listen: false),
          ),
          update: (context, auth, extract) => ExtractProvider(
            transactionRepository: transactionRepository,
            authProvider: auth,
          ),
        ),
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
      title: 'Financial Health',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: const Color(0xFF0F172A),
        textTheme: GoogleFonts.interTextTheme(Theme.of(context).textTheme)
            .apply(bodyColor: Colors.white, displayColor: Colors.white),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF10B981),
          secondary: Color(0xFF06B6D4),
          background: Color(0xFF0F172A),
          surface: Color(0xFF1E293B),
        ),
        useMaterial3: true,
      ),
      home: const AuthCheck(),
    );
  }
}

class AuthCheck extends StatelessWidget {
  const AuthCheck({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, auth, child) {
        switch (auth.status) {
          case AuthStatus.uninitialized:
          case AuthStatus.authenticating:
            return const Scaffold(
              backgroundColor: Color(0xFF0F172A),
              body: Center(child: CircularProgressIndicator()),
            );
          case AuthStatus.authenticated:
            return const MainScreen();
          case AuthStatus.unauthenticated:
            return const LoginScreen();
        }
      },
    );
  }
}
