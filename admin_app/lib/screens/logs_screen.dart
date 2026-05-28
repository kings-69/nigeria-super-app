import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../theme/admin_theme.dart';

class LogsScreen extends StatefulWidget {
  const LogsScreen({super.key});
  @override
  State<LogsScreen> createState() => _LogsScreenState();
}

class _LogsScreenState extends State<LogsScreen> {
  String _levelFilter = 'all';
  String _platformFilter = 'all';
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Color _levelColor(String level) {
    switch (level) {
      case 'error':
        return kRed;
      case 'warning':
        return kOrange;
      case 'info':
        return const Color(0xFF4FC3F7);
      default:
        return kTextSec;
    }
  }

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('App Logs',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            const Text('Real-time error and warning logs from all apps',
                style: TextStyle(color: kTextSec, fontSize: 13)),
            const SizedBox(height: 16),

            // Search
            TextField(
              controller: _searchCtrl,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                hintText: 'Search by userId or screen...',
                hintStyle: TextStyle(color: kTextSec),
                prefixIcon: Icon(Icons.search, color: kTextSec, size: 18),
              ),
              onChanged: (v) => setState(() => _query = v.toLowerCase()),
            ),
            const SizedBox(height: 10),

            // Filters
            Row(children: [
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
                      onSelected: (_) => setState(() => _platformFilter = f),
                      selectedColor: kPrimary.withValues(alpha: 0.2),
                      checkmarkColor: kPrimary,
                      labelStyle: TextStyle(
                        color: _platformFilter == f ? kPrimary : kTextSec,
                        fontSize: 11,
                      ),
                      backgroundColor: kCard,
                      side: BorderSide(
                        color: _platformFilter == f ? kPrimary : kBorder,
                        width: 0.5,
                      ),
                    ),
                  )),
            ]),
            const SizedBox(height: 12),

            // Log list
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: _buildQuery().snapshots(),
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Center(
                        child: CircularProgressIndicator(color: kPrimary));
                  }
                  if (snap.hasError) {
                    return Center(
                      child: Text('Error loading logs: ${snap.error}',
                          style: const TextStyle(color: kRed)),
                    );
                  }
                  var docs = snap.data?.docs ?? [];

                  // Client-side search filter
                  if (_query.isNotEmpty) {
                    docs = docs.where((d) {
                      final data = d.data() as Map<String, dynamic>;
                      final userId =
                          (data['userId'] ?? '').toString().toLowerCase();
                      final screen =
                          (data['screen'] ?? '').toString().toLowerCase();
                      final action =
                          (data['action'] ?? '').toString().toLowerCase();
                      return userId.contains(_query) ||
                          screen.contains(_query) ||
                          action.contains(_query);
                    }).toList();
                  }

                  if (docs.isEmpty) {
                    return const Center(
                      child: Text('No logs found',
                          style: TextStyle(color: kTextSec)),
                    );
                  }

                  return ListView.builder(
                    itemCount: docs.length,
                    itemBuilder: (_, i) {
                      final data = docs[i].data() as Map<String, dynamic>;
                      return _LogTile(data: data);
                    },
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

class _LogTile extends StatefulWidget {
  final Map<String, dynamic> data;
  const _LogTile({required this.data});
  @override
  State<_LogTile> createState() => _LogTileState();
}

class _LogTileState extends State<_LogTile> {
  bool _expanded = false;

  Color get _color {
    switch (widget.data['level'] as String? ?? 'info') {
      case 'error':
        return kRed;
      case 'warning':
        return kOrange;
      case 'info':
        return const Color(0xFF4FC3F7);
      default:
        return kTextSec;
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.data;
    final level = d['level'] as String? ?? 'info';
    final screen = d['screen'] as String? ?? '';
    final action = d['action'] as String? ?? '';
    final userId = d['userId'] as String? ?? '';
    final platform = d['platform'] as String? ?? '';
    final errorMsg = d['errorMessage'] as String?;
    final stackTrace = d['stackTrace'] as String?;
    final ts = d['timestamp'];
    final timeStr = ts != null
        ? (ts as dynamic).toDate?.call()?.toString().substring(0, 19) ?? ''
        : '';

    return GestureDetector(
      onTap: () => setState(() => _expanded = !_expanded),
      child: Container(
        margin: const EdgeInsets.only(bottom: 6),
        decoration: BoxDecoration(
          color: kCard,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: _color.withValues(alpha: 0.3), width: 0.5),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(children: [
                statusBadge(level.toUpperCase(), _color),
                const SizedBox(width: 10),
                Expanded(
                  child: Text('$screen → $action',
                      style: const TextStyle(color: Colors.white, fontSize: 13),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                ),
                const SizedBox(width: 8),
                Text(platform,
                    style: const TextStyle(color: kTextSec, fontSize: 11)),
                const SizedBox(width: 8),
                Text(timeStr,
                    style: const TextStyle(color: kTextSec, fontSize: 11)),
                const SizedBox(width: 4),
                Icon(_expanded ? Icons.expand_less : Icons.expand_more,
                    color: kTextSec, size: 16),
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
