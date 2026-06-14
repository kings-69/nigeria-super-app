import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../theme/admin_theme.dart';

// ── App colour palette ────────────────────────────────────────────────────────
const _appColors = {
  'customer': Color(0xFFF5A623),
  'driver':   Color(0xFF00D46A),
  'admin':    Color(0xFF2196F3),
  'main':     Color(0xFF9C27B0),
};

Color _appColor(String? app) =>
    _appColors[app?.toLowerCase()] ?? kTextSec;

// ── Screen ────────────────────────────────────────────────────────────────────
class LogsScreen extends StatefulWidget {
  const LogsScreen({super.key});
  @override
  State<LogsScreen> createState() => _LogsScreenState();
}

class _LogsScreenState extends State<LogsScreen> {
  String _levelFilter    = 'all';
  String _platformFilter = 'all';
  String _appFilter      = 'all';
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Color _levelColor(String level) {
    switch (level) {
      case 'error':   return kRed;
      case 'warning': return kOrange;
      case 'info':    return const Color(0xFF4FC3F7);
      default:        return kTextSec;
    }
  }

  /// Base Firestore query — only server-side filters that have matching indexes.
  /// App and search filtering is done client-side so we don't need composite
  /// indexes for every combination.
  Query _buildQuery() {
    Query q = FirebaseFirestore.instance
        .collection('app_logs')
        .orderBy('timestamp', descending: true)
        .limit(200);
    if (_levelFilter != 'all') {
      q = q.where('level', isEqualTo: _levelFilter);
    }
    if (_platformFilter != 'all') {
      q = q.where('platform', isEqualTo: _platformFilter);
    }
    return q;
  }

  /// Client-side filter applied to the already-streamed docs.
  List<QueryDocumentSnapshot> _applyClientFilters(
      List<QueryDocumentSnapshot> docs) {
    return docs.where((d) {
      final data = d.data() as Map<String, dynamic>;

      // App filter
      if (_appFilter != 'all') {
        final app = (data['appName'] as String? ?? '').toLowerCase();
        if (app != _appFilter) return false;
      }

      // Text search
      if (_query.isNotEmpty) {
        final userId = (data['userId'] ?? '').toString().toLowerCase();
        final screen = (data['screen'] ?? '').toString().toLowerCase();
        final action = (data['action'] ?? '').toString().toLowerCase();
        final appName = (data['appName'] ?? '').toString().toLowerCase();
        if (!userId.contains(_query) &&
            !screen.contains(_query) &&
            !action.contains(_query) &&
            !appName.contains(_query)) {
          return false;
        }
      }

      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header ──────────────────────────────────────────────────────
            const Text('App Logs',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            const Text('Real-time error and warning logs from all apps',
                style: TextStyle(color: kTextSec, fontSize: 13)),
            const SizedBox(height: 12),

            // ── Search ───────────────────────────────────────────────────────
            TextField(
              controller: _searchCtrl,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                hintText: 'Search by userId, screen, or app...',
                hintStyle: TextStyle(color: kTextSec),
                prefixIcon: Icon(Icons.search, color: kTextSec, size: 18),
              ),
              onChanged: (v) => setState(() => _query = v.toLowerCase()),
            ),
            const SizedBox(height: 10),

            // ── Level + Platform filters (original, unchanged) ───────────────
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                const Text('Level:',
                    style: TextStyle(color: kTextSec, fontSize: 12)),
                const SizedBox(width: 8),
                ...['all', 'error', 'warning', 'info'].map((f) => Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: FilterChip(
                        label: Text(f.toUpperCase()),
                        selected: _levelFilter == f,
                        onSelected: (_) => setState(() => _levelFilter = f),
                        selectedColor: _levelFilter == f
                            ? _levelColor(f).withValues(alpha: 0.2)
                            : null,
                        checkmarkColor: _levelColor(f),
                        labelStyle: TextStyle(
                          color: _levelFilter == f ? _levelColor(f) : kTextSec,
                          fontSize: 11,
                        ),
                        backgroundColor: kCard,
                        side: BorderSide(
                          color: _levelFilter == f ? _levelColor(f) : kBorder,
                          width: 0.5,
                        ),
                      ),
                    )),
                const SizedBox(width: 16),
                const Text('Platform:',
                    style: TextStyle(color: kTextSec, fontSize: 12)),
                const SizedBox(width: 8),
                ...['all', 'web', 'android', 'ios'].map((f) => Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: FilterChip(
                        label: Text(f.toUpperCase()),
                        selected: _platformFilter == f,
                        onSelected: (_) =>
                            setState(() => _platformFilter = f),
                        selectedColor: kPrimary.withValues(alpha: 0.2),
                        checkmarkColor: kPrimary,
                        labelStyle: TextStyle(
                          color:
                              _platformFilter == f ? kPrimary : kTextSec,
                          fontSize: 11,
                        ),
                        backgroundColor: kCard,
                        side: BorderSide(
                          color:
                              _platformFilter == f ? kPrimary : kBorder,
                          width: 0.5,
                        ),
                      ),
                    )),
              ]),
            ),
            const SizedBox(height: 8),

            // ── App filter (new) ─────────────────────────────────────────────
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                const Text('App:',
                    style: TextStyle(color: kTextSec, fontSize: 12)),
                const SizedBox(width: 8),
                ...[
                  ('all',      kTextSec),
                  ('customer', const Color(0xFFF5A623)),
                  ('driver',   const Color(0xFF00D46A)),
                  ('admin',    const Color(0xFF2196F3)),
                  ('main',     const Color(0xFF9C27B0)),
                ].map(((String, Color) entry) {
                  final f = entry.$1;
                  final c = entry.$2;
                  final selected = _appFilter == f;
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: FilterChip(
                      label: Text(f.toUpperCase()),
                      selected: selected,
                      onSelected: (_) => setState(() => _appFilter = f),
                      selectedColor: c.withValues(alpha: 0.2),
                      checkmarkColor: c,
                      labelStyle: TextStyle(
                          color: selected ? c : kTextSec, fontSize: 11),
                      backgroundColor: kCard,
                      side: BorderSide(
                          color: selected ? c : kBorder, width: 0.5),
                    ),
                  );
                }),
              ]),
            ),
            const SizedBox(height: 12),

            // ── Log list (real-time stream) ──────────────────────────────────
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: _buildQuery().snapshots(),
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting &&
                      !snap.hasData) {
                    return const Center(
                        child: CircularProgressIndicator(color: kPrimary));
                  }
                  if (snap.hasError) {
                    return Center(
                      child: Text('Error loading logs: ${snap.error}',
                          style: const TextStyle(color: kRed)),
                    );
                  }

                  final allDocs = snap.data?.docs ?? [];
                  final docs = _applyClientFilters(allDocs);

                  // ── Summary counts (derived from loaded docs, no extra query)
                  final now = DateTime.now();
                  final todayStart =
                      DateTime(now.year, now.month, now.day);
                  int todayErrors = 0;
                  int todayWarnings = 0;
                  for (final d in allDocs) {
                    final data = d.data() as Map<String, dynamic>;
                    final ts = data['timestamp'];
                    DateTime? dt;
                    if (ts != null) {
                      try {
                        dt = (ts as Timestamp).toDate();
                      } catch (_) {}
                    }
                    final isToday =
                        dt != null && dt.isAfter(todayStart);
                    final level = data['level'] as String? ?? '';
                    if (isToday && level == 'error') todayErrors++;
                    if (isToday && level == 'warning') todayWarnings++;
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ── Summary strip ──────────────────────────────────
                      Row(children: [
                        _SummaryPill(
                          label: '$todayErrors errors today',
                          color: kRed,
                        ),
                        const SizedBox(width: 8),
                        _SummaryPill(
                          label: '$todayWarnings warnings today',
                          color: kOrange,
                        ),
                        const SizedBox(width: 8),
                        _SummaryPill(
                          label: '${allDocs.length} total loaded',
                          color: kTextSec,
                        ),
                      ]),
                      const SizedBox(height: 12),

                      // ── Log entries ────────────────────────────────────
                      if (docs.isEmpty)
                        const Expanded(
                          child: Center(
                            child: Text('No logs found',
                                style: TextStyle(color: kTextSec)),
                          ),
                        )
                      else
                        Expanded(
                          child: ListView.builder(
                            itemCount: docs.length,
                            itemBuilder: (_, i) {
                              final data =
                                  docs[i].data() as Map<String, dynamic>;
                              return _LogTile(data: data);
                            },
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Summary pill ──────────────────────────────────────────────────────────────
class _SummaryPill extends StatelessWidget {
  final String label;
  final Color color;
  const _SummaryPill({required this.label, required this.color});

  @override
  Widget build(BuildContext context) => Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(50),
          border: Border.all(color: color.withValues(alpha: 0.35)),
        ),
        child: Text(label,
            style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: FontWeight.w600)),
      );
}

// ── Log tile ──────────────────────────────────────────────────────────────────
class _LogTile extends StatefulWidget {
  final Map<String, dynamic> data;
  const _LogTile({required this.data});
  @override
  State<_LogTile> createState() => _LogTileState();
}

class _LogTileState extends State<_LogTile> {
  bool _expanded = false;

  Color get _levelColor {
    switch (widget.data['level'] as String? ?? 'info') {
      case 'error':   return kRed;
      case 'warning': return kOrange;
      case 'info':    return const Color(0xFF4FC3F7);
      default:        return kTextSec;
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.data;
    final level      = d['level']        as String? ?? 'info';
    final screen     = d['screen']       as String? ?? '';
    final action     = d['action']       as String? ?? '';
    final userId     = d['userId']       as String? ?? '';
    final platform   = d['platform']     as String? ?? '';
    final appName    = d['appName']      as String?;
    final errorMsg   = d['errorMessage'] as String?;
    final stackTrace = d['stackTrace']   as String?;
    final ts         = d['timestamp'];
    final timeStr = ts != null
        ? () {
            try {
              return (ts as Timestamp).toDate().toString().substring(0, 19);
            } catch (_) {
              return '';
            }
          }()
        : '';

    return GestureDetector(
      onTap: () => setState(() => _expanded = !_expanded),
      child: Container(
        margin: const EdgeInsets.only(bottom: 6),
        decoration: BoxDecoration(
          color: kCard,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
              color: _levelColor.withValues(alpha: 0.3), width: 0.5),
        ),
        child: Column(
          children: [
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(children: [
                // Level badge
                statusBadge(level.toUpperCase(), _levelColor),
                const SizedBox(width: 6),
                // App badge
                _AppBadge(appName: appName),
                const SizedBox(width: 8),
                // Screen → action
                Expanded(
                  child: Text('$screen → $action',
                      style: const TextStyle(
                          color: Colors.white, fontSize: 13),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                ),
                const SizedBox(width: 8),
                Text(platform,
                    style:
                        const TextStyle(color: kTextSec, fontSize: 11)),
                const SizedBox(width: 8),
                Text(timeStr,
                    style:
                        const TextStyle(color: kTextSec, fontSize: 11)),
                const SizedBox(width: 4),
                Icon(
                    _expanded
                        ? Icons.expand_less
                        : Icons.expand_more,
                    color: kTextSec,
                    size: 16),
              ]),
            ),
            if (_expanded) ...[
              const Divider(height: 0, color: kBorder),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _DetailRow('User ID', userId),
                    if (appName != null)
                      _DetailRow('App', appName,
                          color: _appColor(appName)),
                    if (errorMsg != null)
                      _DetailRow('Error', errorMsg, color: kRed),
                    if (stackTrace != null)
                      _DetailRow('Stack Trace', stackTrace, mono: true),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ── App badge pill ────────────────────────────────────────────────────────────
class _AppBadge extends StatelessWidget {
  final String? appName;
  const _AppBadge({this.appName});

  @override
  Widget build(BuildContext context) {
    final label = appName?.toUpperCase() ?? 'UNKNOWN';
    final color = _appColor(appName);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(50),
        border: Border.all(color: color.withValues(alpha: 0.4), width: 0.5),
      ),
      child: Text(label,
          style: TextStyle(
              color: color,
              fontSize: 9,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.5)),
    );
  }
}

// ── Detail row ────────────────────────────────────────────────────────────────
class _DetailRow extends StatelessWidget {
  final String label, value;
  final Color? color;
  final bool mono;
  const _DetailRow(this.label, this.value, {this.color, this.mono = false});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(
            width: 90,
            child: Text(label,
                style: const TextStyle(color: kTextSec, fontSize: 11)),
          ),
          Expanded(
            child: Text(value,
                style: TextStyle(
                  color: color ?? Colors.white,
                  fontSize: 11,
                  fontFamily: mono ? 'monospace' : null,
                )),
          ),
        ]),
      );
}
