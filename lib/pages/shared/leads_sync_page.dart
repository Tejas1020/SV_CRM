// File: lib/pages/leads_sync_page.dart
// Purpose: Fetch new Facebook leads every 15 minutes (via your backend),
// store them in local SQL (SQLite), dedupe by lead_id, and show them in a list.
// Also registers a background task (Android) using workmanager so polling can
// continue when the app is in background. iOS background fetch is best-effort.
//
// IMPORTANT SECURITY NOTE:
// Do NOT call the Facebook Graph API directly from Flutter. Keep Page tokens on
// your server. This client calls a secure backend endpoint that returns new leads
// since a timestamp.
//
// ─────────────────────────────────────────────────────────────────────────────
// Add to pubspec.yaml:
// dependencies:
//   http: ^1.2.2
//   sqflite: ^2.3.3
//   path_provider: ^2.1.3
//   workmanager: ^0.5.2
//   shared_preferences: ^2.2.3
//   intl: ^0.19.0
//   google_fonts: ^6.2.1
//
// Android setup (android/app/src/main/AndroidManifest.xml):
// <uses-permission android:name="android.permission.WAKE_LOCK"/>
// <application ...>
//   <!-- WorkManager auto-initializes via AndroidX Startup. No custom provider required
//        in most modern projects; if you already added one, keep exactly one provider. -->
// </application>
//
// iOS setup (Runner/Info.plist):
// <key>UIBackgroundModes</key>
// <array>
//   <string>fetch</string>
// </array>
//
// Note: iOS background fetch interval is opportunistic; 15-min exact cadence is not guaranteed.
// Android minimum periodic interval is ~15 minutes.

import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'package:workmanager/workmanager.dart';
import 'package:google_fonts/google_fonts.dart';

// ╭──────────────────────────────────────────────────────────────────────────╮
// │ Config                                                                   │
// ╰──────────────────────────────────────────────────────────────────────────╯
const String backendBaseUrl =
    "https://www.housenotch.com/"; // <- CHANGE if needed
const String leadsEndpoint = "/api/fb/leads"; // expects: GET ?since=ISO8601
const String workTag = "fb_leads_poll";
const Duration pollInterval = Duration(minutes: 15);

// Local, built-in gradient so no external utils are required
const LinearGradient _bgGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF3A7BD5), Color(0xFF00D2FF)],
);

// ╭──────────────────────────────────────────────────────────────────────────╮
// │ Model                                                                     │
// ╰──────────────────────────────────────────────────────────────────────────╯
class FacebookLead {
  final String id; // Facebook leadgen_id
  final String? formId;
  final String? pageId;
  final DateTime createdAt;
  final Map<String, dynamic> fields; // answers keyed by field name

  FacebookLead({
    required this.id,
    this.formId,
    this.pageId,
    required this.createdAt,
    required this.fields,
  });

  factory FacebookLead.fromJson(Map<String, dynamic> json) => FacebookLead(
    id: json['id'] as String,
    formId: json['form_id'] as String?,
    pageId: json['page_id'] as String?,
    createdAt: DateTime.parse(json['created_at'] as String),
    fields: (json['fields'] as Map<String, dynamic>? ?? {}),
  );

  Map<String, dynamic> toMap() => {
    'lead_id': id,
    'form_id': formId,
    'page_id': pageId,
    'created_at': createdAt.toIso8601String(),
    'fields_json': jsonEncode(fields),
  };
}

// ╭──────────────────────────────────────────────────────────────────────────╮
// │ Database (SQLite via sqflite)                                            │
// ╰──────────────────────────────────────────────────────────────────────────╯
class FacebookLeadsDb {
  static final FacebookLeadsDb _instance = FacebookLeadsDb._internal();
  factory FacebookLeadsDb() => _instance;
  FacebookLeadsDb._internal();

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;

    String dbPath;
    try {
      final dir = await getApplicationDocumentsDirectory();
      dbPath = p.join(dir.path, 'facebook_leads.db');
    } catch (_) {
      dbPath = p.join(await getDatabasesPath(), 'facebook_leads.db');
    }
    _db = await openDatabase(
      dbPath,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE facebook_leads (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            lead_id TEXT NOT NULL UNIQUE,
            form_id TEXT,
            page_id TEXT,
            created_at TEXT NOT NULL,
            fields_json TEXT NOT NULL
          );
        ''');
        await db.execute('''
          CREATE INDEX IF NOT EXISTS idx_facebook_leads_created_at ON facebook_leads(created_at);
        ''');
      },
    );
    return _db!;
  }

  Future<int> upsertLead(FacebookLead lead) async {
    final db = await database;
    return db.insert(
      'facebook_leads',
      lead.toMap(),
      conflictAlgorithm: ConflictAlgorithm.ignore, // dedupe by UNIQUE(lead_id)
    );
  }

  Future<List<FacebookLead>> getLeads({int limit = 100}) async {
    final db = await database;
    final rows = await db.query(
      'facebook_leads',
      orderBy: 'datetime(created_at) DESC',
      limit: limit,
    );
    return rows
        .map(
          (r) => FacebookLead(
            id: r['lead_id'] as String,
            formId: r['form_id'] as String?,
            pageId: r['page_id'] as String?,
            createdAt: DateTime.parse(r['created_at'] as String),
            fields:
                jsonDecode(r['fields_json'] as String) as Map<String, dynamic>,
          ),
        )
        .toList();
  }
}

// ╭──────────────────────────────────────────────────────────────────────────╮
// │ API client (your backend)                                                │
// ╰──────────────────────────────────────────────────────────────────────────╯
class FacebookLeadsApi {
  final http.Client _client;
  FacebookLeadsApi([http.Client? client]) : _client = client ?? http.Client();

  Uri _buildLeadsUri(DateTime since) {
    final base = Uri.parse(backendBaseUrl);
    final resolved = base.resolve(leadsEndpoint);
    return resolved.replace(
      queryParameters: {'since': since.toUtc().toIso8601String()},
    );
  }

  Future<List<FacebookLead>> fetchSince(DateTime since) async {
    final uri = _buildLeadsUri(since);

    http.Response res;
    try {
      res = await _client.get(
        uri,
        headers: const {'Accept': 'application/json'},
      );
    } catch (e) {
      throw Exception('Network error contacting $uri: $e');
    }

    if (res.statusCode != 200) {
      // Surface a short error when server returns HTML pages (e.g., WordPress 404)
      final ct = res.headers['content-type'] ?? '';
      if (!ct.contains('application/json')) {
        final snippet = res.body.substring(0, res.body.length.clamp(0, 280));
        throw Exception(
          'HTTP ${res.statusCode} from $uri (non-JSON). Check that your backend route exists and returns JSON. Body starts with: ${snippet.replaceAll('\n', ' ')}',
        );
      }
      throw Exception('HTTP ${res.statusCode} from $uri: ${res.body}');
    }

    final ct = res.headers['content-type'] ?? '';
    if (!ct.contains('application/json')) {
      final snippet = res.body.substring(0, res.body.length.clamp(0, 280));
      throw Exception(
        'Expected JSON from $uri but got "$ct". Body starts with: ${snippet.replaceAll('\n', ' ')}',
      );
    }

    final body = jsonDecode(res.body);
    if (body is! List) {
      throw Exception(
        'Unexpected response shape from $uri (expected JSON array).',
      );
    }
    return body
        .map<FacebookLead>(
          (e) => FacebookLead.fromJson(e as Map<String, dynamic>),
        )
        .toList();
  }
}

// ╭──────────────────────────────────────────────────────────────────────────╮
// │ Background worker (Workmanager)                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯
@pragma('vm:entry-point')
void facebookLeadsCallbackDispatcher() {
  Workmanager().executeTask((taskName, inputData) async {
    WidgetsFlutterBinding.ensureInitialized();

    final prefs = await SharedPreferences.getInstance();
    final db = FacebookLeadsDb();
    final api = FacebookLeadsApi();

    final lastSyncIso = prefs.getString('facebook_last_sync_iso');
    final fallbackSince = DateTime.now().toUtc().subtract(
      const Duration(hours: 24),
    );
    final since = lastSyncIso != null
        ? (DateTime.tryParse(lastSyncIso) ?? fallbackSince)
        : fallbackSince;

    try {
      final leads = await api.fetchSince(since);
      var inserted = 0;
      for (final lead in leads) {
        final rows = await db.upsertLead(lead);
        if (rows > 0) inserted++;
      }
      await prefs.setString(
        'facebook_last_sync_iso',
        DateTime.now().toUtc().toIso8601String(),
      );
      debugPrint(
        '[Workmanager] Synced ${leads.length} Facebook leads (inserted: $inserted)',
      );
      return Future.value(true);
    } catch (e) {
      debugPrint('[Workmanager] Facebook sync error: $e');
      return Future.value(false);
    }
  });
}

// ╭──────────────────────────────────────────────────────────────────────────╮
// │ UI Page + Foreground 15-min polling                                      │
// ╰──────────────────────────────────────────────────────────────────────────╯
class LeadsSyncPage extends StatefulWidget {
  const LeadsSyncPage({super.key});

  @override
  State<LeadsSyncPage> createState() => _LeadsSyncPageState();
}

class _LeadsSyncPageState extends State<LeadsSyncPage> {
  final _db = FacebookLeadsDb();
  final _api = FacebookLeadsApi();
  Timer? _timer;
  List<FacebookLead> _leads = [];
  String _status = 'Idle';
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _initBackgroundWorker();
    _loadLeads();
    _syncOnce();
    _timer = Timer.periodic(pollInterval, (_) => _syncOnce());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _initBackgroundWorker() async {
    await Workmanager().initialize(
      facebookLeadsCallbackDispatcher,
      isInDebugMode: false,
    );
    await Workmanager().cancelByUniqueName(workTag);
    await Workmanager().registerPeriodicTask(
      workTag,
      workTag,
      frequency: pollInterval, // Android enforces >= 15m
      initialDelay:  Duration(minutes: 1),
      constraints:  Constraints(networkType: NetworkType.connected),
      backoffPolicy: BackoffPolicy.exponential,
      backoffPolicyDelay: const Duration(minutes: 2),
    );
  }

  Future<void> _loadLeads() async {
    final leads = await _db.getLeads(limit: 200);
    if (mounted) setState(() => _leads = leads);
  }

  Future<void> _syncOnce() async {
    if (_isLoading) return;
    setState(() {
      _status = 'Syncing…';
      _isLoading = true;
    });

    final prefs = await SharedPreferences.getInstance();
    final lastSyncIso = prefs.getString('facebook_last_sync_iso');
    final fallbackSince = DateTime.now().toUtc().subtract(
      const Duration(hours: 24),
    );
    final since = lastSyncIso != null
        ? (DateTime.tryParse(lastSyncIso) ?? fallbackSince)
        : fallbackSince;

    try {
      final leads = await _api.fetchSince(since);
      var inserted = 0;
      for (final lead in leads) {
        final rows = await _db.upsertLead(lead);
        if (rows > 0) inserted++;
      }
      await prefs.setString(
        'facebook_last_sync_iso',
        DateTime.now().toUtc().toIso8601String(),
      );
      await _loadLeads();
      if (mounted)
        setState(() {
          _status = inserted > 0
              ? 'Inserted $inserted new lead(s)'
              : 'No new leads';
          _isLoading = false;
        });
    } catch (e) {
      if (mounted)
        setState(() {
          _status = 'Sync failed: $e';
          _isLoading = false;
        });
    }
  }

  String _fmt(DateTime dt) =>
      DateFormat('dd MMM yyyy, HH:mm').format(dt.toLocal());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: _bgGradient),
        child: SafeArea(
          child: Column(
            children: [
              // Custom App Bar
              Container(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                      onPressed: () => Navigator.maybePop(context),
                    ),
                    Expanded(
                      child: Text(
                        'Facebook Leads Sync',
                        style: GoogleFonts.poppins(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: Icon(
                        _isLoading ? Icons.sync : Icons.refresh,
                        color: Colors.white,
                      ),
                      onPressed: _isLoading ? null : _syncOnce,
                      tooltip: 'Sync now',
                    ),
                  ],
                ),
              ),

              // Status Bar
              Container(
                width: double.infinity,
                margin: const EdgeInsets.symmetric(horizontal: 16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.9),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 10,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Icon(
                      _isLoading ? Icons.sync : Icons.sync_alt,
                      color: _isLoading ? Colors.blue : Colors.green,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _status,
                        style: GoogleFonts.poppins(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    if (!_isLoading)
                      TextButton(
                        onPressed: _syncOnce,
                        child: Text(
                          'Run now',
                          style: GoogleFonts.poppins(
                            fontWeight: FontWeight.w600,
                            color: Colors.blue,
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Leads List
              Expanded(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 10,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: _leads.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.people_outline,
                                size: 64,
                                color: Colors.grey[400],
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'No Facebook leads yet',
                                style: GoogleFonts.poppins(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.grey[600],
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Leads will appear here when synced',
                                style: GoogleFonts.poppins(
                                  fontSize: 14,
                                  color: Colors.grey[500],
                                ),
                              ),
                            ],
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: _leads.length,
                          separatorBuilder: (_, __) => const Divider(height: 1),
                          itemBuilder: (ctx, i) {
                            final lead = _leads[i];
                            final name =
                                (lead.fields['full_name'] ??
                                        lead.fields['name'] ??
                                        '')
                                    .toString();
                            final email = (lead.fields['email'] ?? '')
                                .toString();
                            final phone = (lead.fields['phone'] ?? '')
                                .toString();
                            return Container(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: const Color(
                                    0xFF3A7BD5,
                                  ).withOpacity(0.1),
                                  child: const Icon(
                                    Icons.person_outline,
                                    color: Color(0xFF3A7BD5),
                                  ),
                                ),
                                title: Text(
                                  name.isEmpty ? 'Lead ${lead.id}' : name,
                                  style: GoogleFonts.poppins(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 16,
                                  ),
                                ),
                                subtitle: Text(
                                  [
                                    if (email.isNotEmpty) email,
                                    if (phone.isNotEmpty) phone,
                                    'Created: ${_fmt(lead.createdAt)}',
                                  ].join('  •  '),
                                  style: GoogleFonts.poppins(
                                    fontSize: 12,
                                    color: Colors.grey[600],
                                  ),
                                ),
                                trailing: const Icon(Icons.chevron_right),
                                onTap: () => _showLead(context, lead),
                              ),
                            );
                          },
                        ),
                ),
              ),

              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _isLoading ? null : _syncOnce,
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF3A7BD5),
        icon: Icon(_isLoading ? Icons.sync : Icons.download),
        label: Text(
          _isLoading ? 'Syncing...' : 'Sync Now',
          style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  void _showLead(BuildContext context, FacebookLead lead) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Lead ${lead.id}',
                style: GoogleFonts.poppins(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Created: ${_fmt(lead.createdAt)}',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  color: Colors.grey[600],
                ),
              ),
              if (lead.formId != null) ...[
                const SizedBox(height: 4),
                Text(
                  'Form: ${lead.formId}',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    color: Colors.grey[600],
                  ),
                ),
              ],
              if (lead.pageId != null) ...[
                const SizedBox(height: 4),
                Text(
                  'Page: ${lead.pageId}',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    color: Colors.grey[600],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Text(
                'Fields:',
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              ...lead.fields.entries.map(
                (e) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Text(
                    '• ${e.key}: ${e.value}',
                    style: GoogleFonts.poppins(fontSize: 14),
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }
}
