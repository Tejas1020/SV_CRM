import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/auth_service.dart';
import '../config/supabase_config.dart';

class AuthProvider with ChangeNotifier {
  User? _user;
  bool _isLoading = true;
  bool _isAuthenticated = false;
  String? _userEmail;
  bool _isAdmin = false;

  User? get user => _user;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _isAuthenticated;
  String? get userEmail => _userEmail;
  bool get isAdmin => _isAdmin;

  AuthProvider() {
    _initializeAuth();
  }

  Future<void> _initializeAuth() async {
    _isLoading = true;
    notifyListeners();

    try {
      // Check if there's an existing session in Supabase
      final currentUser = SupabaseConfig.client.auth.currentUser;
      
      if (currentUser != null) {
        // Verify session is still valid
        try {
          final session = SupabaseConfig.client.auth.currentSession;
          if (session != null) {
            _user = currentUser;
            _userEmail = currentUser.email;
            _isAuthenticated = true;
            _isAdmin = _checkIfAdmin(_userEmail ?? '');
            
            // Load saved preferences
            await _loadSavedPreferences();
          } else {
            // Session expired, try to restore from saved credentials
            await _restoreSession();
          }
        } catch (e) {
          print('Session check failed: $e');
          // Try to restore from saved credentials
          await _restoreSession();
        }
      } else {
        // No current user, try to restore from saved credentials
        await _restoreSession();
      }
    } catch (e) {
      print('Error initializing auth: $e');
      _isAuthenticated = false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _restoreSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedEmail = prefs.getString('saved_email');
      final savedPassword = prefs.getString('saved_password');

      if (savedEmail != null && savedPassword != null) {
        // Try to sign in with saved credentials
        try {
          final response = await AuthService.signIn(
            email: savedEmail,
            password: savedPassword,
          );

          if (response.user != null) {
            // Check if account is active
            final isActive = await _checkAccountStatus(savedEmail);
            if (!isActive) {
              await _clearSavedCredentials();
              return;
            }

            _user = response.user;
            _userEmail = response.user?.email;
            _isAuthenticated = true;
            _isAdmin = _checkIfAdmin(_userEmail ?? '');
          }
        } catch (e) {
          print('Auto-login failed: $e');
          // Clear invalid credentials
          await _clearSavedCredentials();
        }
      }
    } catch (e) {
      print('Error restoring session: $e');
    }
  }

  Future<bool> _checkAccountStatus(String email) async {
    try {
      final staffData = await Supabase.instance.client
          .from('tblstaff')
          .select('active')
          .eq('email', email)
          .limit(1);

      if (staffData.isNotEmpty) {
        final active = staffData[0]['active'];
        final activeValue = active is int
            ? active
            : active is bool
                ? (active ? 1 : 0)
                : int.tryParse(active.toString()) ?? 1;
        
        return activeValue != 0;
      }
      // If not in tblstaff, allow (might be admin)
      return true;
    } catch (e) {
      print('Error checking account status: $e');
      return true; // Default to allowing if check fails
    }
  }

  Future<void> _loadSavedPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _userEmail = prefs.getString('saved_email') ?? _userEmail;
    } catch (e) {
      print('Error loading preferences: $e');
    }
  }

  Future<void> signIn(String email, String password) async {
    _isLoading = true;
    notifyListeners();

    try {
      final response = await AuthService.signIn(
        email: email,
        password: password,
      );

      if (response.user != null) {
        // Check if account is active
        final isActive = await _checkAccountStatus(email);
        if (!isActive) {
          await _clearSavedCredentials();
          throw Exception(
            'Your account has been deactivated. Please contact your administrator.',
          );
        }

        _user = response.user;
        _userEmail = response.user?.email;
        _isAuthenticated = true;
        _isAdmin = _checkIfAdmin(_userEmail ?? '');

        // Save credentials for auto-login
        await _saveCredentials(email, password);
      }
    } catch (e) {
      _isAuthenticated = false;
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    try {
      await AuthService.signOut();
      await _clearSavedCredentials();
      
      _user = null;
      _userEmail = null;
      _isAuthenticated = false;
      _isAdmin = false;
      
      notifyListeners();
    } catch (e) {
      print('Error signing out: $e');
      rethrow;
    }
  }

  Future<void> _saveCredentials(String email, String password) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('saved_email', email);
      await prefs.setString('saved_password', password);
    } catch (e) {
      print('Error saving credentials: $e');
    }
  }

  Future<void> _clearSavedCredentials() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('saved_email');
      await prefs.remove('saved_password');
    } catch (e) {
      print('Error clearing credentials: $e');
    }
  }

  bool _checkIfAdmin(String email) {
    return email == 'admin@admin.com' || email == 'tejas@admin.com';
  }

  // Listen to auth state changes from Supabase
  void startAuthListener() {
    SupabaseConfig.client.auth.onAuthStateChange.listen((data) {
      final AuthChangeEvent event = data.event;
      final Session? session = data.session;

      if (event == AuthChangeEvent.signedIn && session != null) {
        _user = session.user;
        _userEmail = session.user.email;
        _isAuthenticated = true;
        _isAdmin = _checkIfAdmin(_userEmail ?? '');
        notifyListeners();
      } else if (event == AuthChangeEvent.signedOut) {
        _user = null;
        _userEmail = null;
        _isAuthenticated = false;
        _isAdmin = false;
        notifyListeners();
      }
    });
  }
}





