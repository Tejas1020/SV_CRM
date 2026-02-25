import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kDebugMode, kIsWeb;
import 'dart:ui' show PlatformDispatcher;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:provider/provider.dart';
import 'config/supabase_config.dart';
import 'providers/auth_provider.dart';
import 'pages/auth/login_page.dart';
import 'pages/admin/admin_home_page.dart';
import 'pages/user/user_home_page.dart';
import 'pages/auth/registration_page.dart';

void main() async {
  // Log startup for debugging
  if (kIsWeb) {
    print('🌐 Web platform detected');
    print('🚀 Starting Flutter app initialization...');
  }

  try {
    WidgetsFlutterBinding.ensureInitialized();
    if (kIsWeb) {
      print('✅ WidgetsFlutterBinding initialized');
    }
  } catch (e, stackTrace) {
    // print('❌ CRITICAL: Failed to initialize WidgetsFlutterBinding: $e');
    print('Stack: $stackTrace');
    _showErrorScreen('Flutter initialization failed: $e');
    return;
  }

  // Global error handler for better debugging
  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
    print('🚨 Flutter Error: ${details.exception}');
    print('📍 Where: ${details.library} - ${details.context}');
    if (details.stack != null) {
      print('📚 Stack: ${details.stack}');
    }

    // On web, also try to show in console more clearly
    if (kIsWeb) {
      print('💥 Unhandled Flutter Error - Check details above');
    }
  };

  // Handle async errors (for web)
  PlatformDispatcher.instance.onError = (error, stack) {
    print('💥 Uncaught async error: $error');
    print('📚 Stack: $stack');
    return true;
  };

  // Initialize Supabase
  bool supabaseInitialized = false;
  String? supabaseError;

  try {
    if (kIsWeb) {
      print('🔗 Initializing Supabase...');
    }

    await Supabase.initialize(
      url: SupabaseConfig.supabaseUrl,
      anonKey: SupabaseConfig.supabaseAnonKey,
    );

    supabaseInitialized = true;
    if (kIsWeb) {
      print('✅ Supabase initialized successfully');
      print('🔗 Supabase URL: ${SupabaseConfig.supabaseUrl}');
    }
  } catch (e, stackTrace) {
    supabaseError = e.toString();
    print('⚠️ Error initializing Supabase: $e');
    if (kDebugMode) {
      print('Stack: $stackTrace');
    }
    // Continue anyway - login page will handle auth
    if (kIsWeb) {
      print('⚠️ Continuing without Supabase - login will handle auth errors');
    }
  }

  // Run the app
  try {
    if (kIsWeb) {
      print('🎨 Starting MaterialApp...');
    }
    runApp(
      MyApp(
        supabaseInitialized: supabaseInitialized,
        supabaseError: supabaseError,
      ),
    );

    if (kIsWeb) {
      print('✅ App started successfully');
      // Delay to ensure everything is loaded
      Future.delayed(const Duration(seconds: 2), () {
        print('✅ App should be visible now');
      });
    }
  } catch (e, stackTrace) {
    print('💥 CRITICAL: Failed to run app: $e');
    print('Stack: $stackTrace');
    _showErrorScreen('Failed to start app: $e\n\nStack: $stackTrace');
  }
}

void _showErrorScreen(String error) {
  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 64,
                      color: Colors.red,
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'Application Error',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.red,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        error,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.black87,
                          fontSize: 14,
                          fontFamily: 'monospace',
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'Please check the browser console (F12) for more details.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class MyApp extends StatelessWidget {
  final bool supabaseInitialized;
  final String? supabaseError;

  const MyApp({super.key, this.supabaseInitialized = true, this.supabaseError});

  @override
  Widget build(BuildContext context) {
    // Log app build
    if (kIsWeb) {
      print('🎨 Building MyApp widget...');
      if (supabaseError != null) {
        print('⚠️ Supabase had initialization error: $supabaseError');
      }
    }

    return ChangeNotifierProvider(
      create: (_) {
        final authProvider = AuthProvider();
        // Start listening to auth state changes
        authProvider.startAuthListener();
        return authProvider;
      },
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Real Estate CRM',
        theme: ThemeData(primarySwatch: Colors.blue, useMaterial3: true),
        home: const AuthWrapper(),
        routes: {
          '/login': (context) => const LoginPage(),
          '/register': (context) => const RegistrationPage(),
          '/admin': (context) => const AdminHomePage(),
          '/user': (context) => const UserHomePage(),
        },
        onGenerateRoute: (settings) {
          // Fallback to login page if route not found
          if (kIsWeb) {
            print('📍 Route not found: ${settings.name}, falling back to login');
          }
          return MaterialPageRoute(builder: (context) => const LoginPage());
        },
        builder: (context, child) {
          return MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(1.0)),
            child:
                child ??
                const Scaffold(body: Center(child: CircularProgressIndicator())),
          );
        },
      ),
    );
  }
}

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, authProvider, _) {
        // Show loading screen while checking auth state
        if (authProvider.isLoading) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        // If authenticated, navigate to appropriate page
        if (authProvider.isAuthenticated) {
          if (authProvider.isAdmin) {
            return const AdminHomePage();
          } else {
            return const UserHomePage();
          }
        }

        // Not authenticated, show login page
        return const LoginPage();
      },
    );
  }
}
