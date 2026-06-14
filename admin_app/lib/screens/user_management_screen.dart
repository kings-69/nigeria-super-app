import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'package:shared/shared.dart';
import '../theme/admin_theme.dart';
import '../firebase_options.dart';

// ─── ADMIN LOG HELPER ─────────────────────────────────────────
Future<void> _logAction(String action, String targetUid) async {
  final adminUid = FirebaseAuth.instance.currentUser?.uid ?? 'dev_admin';
  try {
    await FirebaseFirestore.instance.collection('admin_logs').add({
      'admin_uid': adminUid,
      'action': action,
      'target_uid': targetUid,
      'timestamp': DateTime.now().toIso8601String(),
    });
  } catch (e) {
    // Log action failed silently — never crash the app for logging
    debugPrint('[WARN] admin_log failed');
  }
}

// ─── FIREBASE AUTH REST API HELPERS ───────────────────────────
// Used because Firebase Auth SDK doesn't support creating users from client
// without signing them in. REST API allows admin-style creation.
// Key is read at runtime from firebase_options (not a const).
String _getApiKey() => DefaultFirebaseOptions.web.apiKey;

Future<String?> _createAuthUser(String email, String password) async {
  final res = await http.post(
    Uri.parse(
        'https://identitytoolkit.googleapis.com/v1/accounts:signUp?key=${_getApiKey()}'),
    headers: {'Content-Type': 'application/json'},
    body: jsonEncode(
        {'email': email, 'password': password, 'returnSecureToken': false}),
  );
  final body = jsonDecode(res.body) as Map<String, dynamic>;
  if (res.statusCode == 200) return body['localId'] as String?;
  throw Exception(body['error']?['message'] ?? 'Auth creation failed');
}

Future<void> _disableAuthUser(String uid) async {
  await http.post(
    Uri.parse(
        'https://identitytoolkit.googleapis.com/v1/accounts:update?key=${_getApiKey()}'),
    headers: {'Content-Type': 'application/json'},
    body: jsonEncode({'localId': uid, 'disableUser': true}),
  );
}

// ─── MAIN SCREEN ──────────────────────────────────────────────
class UserManagementScreen extends StatefulWidget {
  const UserManagementScreen({super.key});
  @override
  State<UserManagementScreen> createState() => _UserManagementScreenState();
}

class _UserManagementScreenState extends State<UserManagementScreen> {
  final _search = TextEditingController();
  String _query = '';
  String _filter = 'all'; // all, customers, drivers, pending, banned
  bool _showCreate = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  // Determine which collections to query based on filter
  List<String> get _collections {
    if (_filter == 'customers') return ['users'];
    if (_filter == 'drivers') return ['drivers'];
    return ['users', 'drivers'];
  }

  Future<void> _setStatus(String collection, String uid, String status) async {
    try {
      await FirebaseFirestore.instance.collection(collection).doc(uid).update({
        'account_status': status,
        if (collection == 'drivers' && status == 'active') 'status': 'active',
        if (collection == 'drivers' && status == 'active')
          'verification_status': 'approved',
      });
      await _logAction('set_status:$status', uid);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('User status set to $status')),
        );
      }
    } catch (e, s) {
      await LoggerService.error('UserManagement', 'set_status_failed',
          userId: uid, errorMessage: e.toString(), stackTrace: s, appName: 'admin');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Something went wrong. Please try again.')));
      }
    }
  }

  Future<void> _approve(String collection, String uid) async {
    final confirmed = await _confirmDialog(
        'Approve User', 'Approve this user? They will be able to use the app.');
    if (!confirmed) return;
    await _setStatus(collection, uid, 'active');
    await _logAction('approve', uid);
  }

  Future<void> _reject(String collection, String uid) async {
    final reason = await _reasonDialog();
    if (reason == null) return;
    try {
      await FirebaseFirestore.instance.collection(collection).doc(uid).update({
        'account_status': 'rejected',
        'rejection_reason': reason,
        if (collection == 'drivers') 'status': 'rejected',
        if (collection == 'drivers') 'verification_status': 'rejected',
      });
      await _logAction('reject', uid);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('User rejected')),
        );
      }
    } catch (e, s) {
      await LoggerService.error('UserManagement', 'reject_failed',
          userId: uid, errorMessage: e.toString(), stackTrace: s, appName: 'admin');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Something went wrong. Please try again.')));
      }
    }
  }

  Future<void> _delete(String collection, String uid) async {
    final confirmed = await _confirmDialog(
      'Delete User',
      'Are you sure? This cannot be undone. The account will be disabled.',
      destructive: true,
    );
    if (!confirmed) return;
    try {
      await FirebaseFirestore.instance.collection(collection).doc(uid).delete();
      await _disableAuthUser(uid);
      await _logAction('delete', uid);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('User deleted and account disabled')),
        );
      }
    } catch (e, s) {
      await LoggerService.error('UserManagement', 'delete_failed',
          userId: uid, errorMessage: e.toString(), stackTrace: s, appName: 'admin');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Something went wrong. Please try again.')));
      }
    }
  }

  Future<bool> _confirmDialog(String title, String message,
      {bool destructive = false}) async {
    return await showDialog<bool>(
          context: context,
          builder: (_) => AlertDialog(
            backgroundColor: kCard,
            title: Text(title, style: const TextStyle(color: Colors.white)),
            content: Text(message, style: const TextStyle(color: kTextSec)),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Cancel')),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                style: ElevatedButton.styleFrom(
                    backgroundColor: destructive ? kRed : kPrimary),
                child: Text(destructive ? 'Delete' : 'Confirm'),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<String?> _reasonDialog() async {
    final ctrl = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: kCard,
        title: const Text('Rejection Reason',
            style: TextStyle(color: Colors.white)),
        content: TextField(
          controller: ctrl,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
              hintText: 'Enter reason...',
              hintStyle: TextStyle(color: kTextSec)),
          maxLines: 3,
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(
                context,
                ctrl.text.trim().isEmpty
                    ? 'Rejected by admin'
                    : ctrl.text.trim()),
            child: const Text('Reject'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    return result;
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
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              const Text('User Management',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold)),
              ElevatedButton.icon(
                onPressed: () => setState(() => _showCreate = !_showCreate),
                icon: Icon(
                    _showCreate ? Icons.close : Icons.person_add_outlined,
                    size: 16),
                label: Text(_showCreate ? 'Cancel' : 'Create User'),
              ),
            ]),
            if (_showCreate) ...[
              const SizedBox(height: 16),
              _CreateUserForm(
                onCreated: () => setState(() => _showCreate = false),
              ),
            ],
            const SizedBox(height: 16),
            // Search + filter
            Row(children: [
              Expanded(
                child: TextField(
                  controller: _search,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    hintText: 'Search by name or phone...',
                    hintStyle: TextStyle(color: kTextSec),
                    prefixIcon: Icon(Icons.search, color: kTextSec, size: 18),
                  ),
                  onChanged: (v) => setState(() => _query = v.toLowerCase()),
                ),
              ),
            ]),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                  children: ['all', 'customers', 'drivers', 'pending', 'banned']
                      .map((f) => Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: FilterChip(
                              label: Text(f.toUpperCase()),
                              selected: _filter == f,
                              onSelected: (_) => setState(() => _filter = f),
                              selectedColor: kPrimary.withValues(alpha: 0.2),
                              checkmarkColor: kPrimary,
                              labelStyle: TextStyle(
                                  color: _filter == f ? kPrimary : kTextSec,
                                  fontSize: 11),
                              backgroundColor: kCard,
                              side: BorderSide(
                                  color: _filter == f ? kPrimary : kBorder,
                                  width: 0.5),
                            ),
                          ))
                      .toList()),
            ),
            const SizedBox(height: 16),
            Expanded(
                child: _UserList(
              collections: _collections,
              query: _query,
              statusFilter: (_filter == 'pending' || _filter == 'banned')
                  ? _filter
                  : null,
              onApprove: _approve,
              onReject: _reject,
              onDelete: _delete,
            )),
          ],
        ),
      ),
    );
  }
}

// ─── USER LIST ────────────────────────────────────────────────
class _UserList extends StatelessWidget {
  final List<String> collections;
  final String query;
  final String? statusFilter;
  final Future<void> Function(String, String) onApprove;
  final Future<void> Function(String, String) onReject;
  final Future<void> Function(String, String) onDelete;

  const _UserList({
    required this.collections,
    required this.query,
    required this.statusFilter,
    required this.onApprove,
    required this.onReject,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    // Build streams for each collection and merge
    final streams = collections
        .map((col) => FirebaseFirestore.instance
            .collection(col)
            .orderBy('created_at', descending: true)
            .limit(100)
            .snapshots()
            .map((snap) => snap.docs.map((d) => (col, d)).toList()))
        .toList();

    if (streams.length == 1) {
      return StreamBuilder(
        stream: streams[0],
        builder: (context, snap) {
          if (snap.hasError) return _errorState(snap.error);
          if (snap.connectionState == ConnectionState.waiting &&
              !snap.hasData) {
            return const Center(
                child: CircularProgressIndicator(color: kPrimary));
          }
          return _buildList(context, snap.data ?? []);
        },
      );
    }

    // Merge two streams.
    return StreamBuilder(
      stream: streams[0],
      builder: (context, snap0) {
        if (snap0.hasError) return _errorState(snap0.error);
        return StreamBuilder(
          stream: streams[1],
          builder: (context, snap1) {
            if (snap1.hasError) return _errorState(snap1.error);
            final waitingForInitialData =
                (snap0.connectionState == ConnectionState.waiting &&
                        !snap0.hasData) ||
                    (snap1.connectionState == ConnectionState.waiting &&
                        !snap1.hasData);
            if (waitingForInitialData) {
              return const Center(
                  child: CircularProgressIndicator(color: kPrimary));
            }
            final combined = <(String, QueryDocumentSnapshot<Object?>)>[
              ...(snap0.data ?? []),
              ...(snap1.data ?? [])
            ];
            return _buildList(context, combined);
          },
        );
      },
    );
  }

  Widget _errorState(Object? error) => Center(
        child: Text(
          'Could not load users: $error',
          style: const TextStyle(color: kRed),
          textAlign: TextAlign.center,
        ),
      );

  Widget _buildList(
      BuildContext context, List<(String, QueryDocumentSnapshot)> items) {
    var filtered = items.where((item) {
      final d = item.$2.data() as Map<String, dynamic>;
      final name = (d['name'] ?? '').toString().toLowerCase();
      final phone = (d['phone'] ?? '').toString().toLowerCase();
      final matchesQuery =
          query.isEmpty || name.contains(query) || phone.contains(query);

      if (!matchesQuery) return false;
      if (statusFilter != null) {
        final status = d['account_status'] as String? ??
            d['status'] as String? ??
            'active';
        return status == statusFilter;
      }
      return true;
    }).toList();

    if (filtered.isEmpty) {
      return const Center(
          child: Text('No users found', style: TextStyle(color: kTextSec)));
    }

    return ListView.builder(
      itemCount: filtered.length,
      itemBuilder: (_, i) {
        final (col, doc) = filtered[i];
        final d = doc.data() as Map<String, dynamic>;
        final uid = doc.id;
        final isDriver = col == 'drivers';
        final status = d['account_status'] as String? ??
            d['status'] as String? ??
            'active';
        return _UserCard(
          data: d,
          uid: uid,
          collection: col,
          isDriver: isDriver,
          status: status,
          onApprove: () => onApprove(col, uid),
          onReject: () => onReject(col, uid),
          onDelete: () => onDelete(col, uid),
        );
      },
    );
  }
}

// ─── USER CARD ────────────────────────────────────────────────
class _UserCard extends StatelessWidget {
  final Map<String, dynamic> data;
  final String uid, collection, status;
  final bool isDriver;
  final VoidCallback onApprove, onReject, onDelete;

  const _UserCard({
    required this.data,
    required this.uid,
    required this.collection,
    required this.isDriver,
    required this.status,
    required this.onApprove,
    required this.onReject,
    required this.onDelete,
  });

  Color get _statusColor {
    switch (status) {
      case 'active':
        return kAccent;
      case 'pending':
        return kOrange;
      case 'rejected':
        return kRed;
      case 'banned':
        return kRed;
      case 'suspended':
        return kOrange;
      default:
        return kTextSec;
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = data['name'] as String? ?? 'Unknown';
    final phone = data['phone'] as String? ?? '';
    final email = data['email'] as String? ?? '';
    final rating = (data['rating'] ?? 0).toDouble();
    final trips = data['total_trips'] as int? ?? 0;
    final verificationStatus =
        data['verification_status'] as String? ?? 'pending';
    final docs = data['documents'] as Map<String, dynamic>? ?? {};
    final govIdUrl = docs['gov_id_url'] as String?;
    final vehicleUrl = docs['vehicle_photo_url'] as String?;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: kCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: kBorder, width: 0.5),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: (isDriver ? kAccent : kPrimary).withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Center(
                child: Text(
              name.isNotEmpty ? name[0].toUpperCase() : 'U',
              style: TextStyle(
                  color: isDriver ? kAccent : kPrimary,
                  fontWeight: FontWeight.bold,
                  fontSize: 16),
            )),
          ),
          const SizedBox(width: 12),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Row(children: [
                  Text(name,
                      style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 14)),
                  const SizedBox(width: 8),
                  statusBadge(isDriver ? 'DRIVER' : 'CUSTOMER',
                      isDriver ? kAccent : kPrimary),
                  const SizedBox(width: 6),
                  statusBadge(status.toUpperCase(), _statusColor),
                  if (isDriver) ...[
                    const SizedBox(width: 6),
                    statusBadge(
                        verificationStatus.toUpperCase(),
                        verificationStatus == 'approved'
                            ? kAccent
                            : verificationStatus == 'rejected'
                                ? kRed
                                : kOrange),
                  ],
                ]),
                const SizedBox(height: 2),
                Text('$phone  •  $email',
                    style: const TextStyle(color: kTextSec, fontSize: 11)),
                Text('⭐ ${rating.toStringAsFixed(1)}  •  $trips trips',
                    style: const TextStyle(color: kTextSec, fontSize: 11)),
              ])),
        ]),
        if (isDriver && (govIdUrl != null || vehicleUrl != null)) ...[
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [
              if (govIdUrl != null) _ReviewImage('Government ID', govIdUrl),
              if (vehicleUrl != null) _ReviewImage('Vehicle Photo', vehicleUrl),
            ]),
          ),
        ],
        const SizedBox(height: 12),
        Row(children: [
          if (status == 'pending' || status == 'rejected')
            _ActionBtn('Approve', kAccent, Icons.check, onApprove),
          if (status != 'rejected')
            _ActionBtn('Reject', kOrange, Icons.block, onReject),
          const Spacer(),
          _ActionBtn('Delete', kRed, Icons.delete_outline, onDelete),
        ]),
      ]),
    );
  }
}

class _ReviewImage extends StatelessWidget {
  final String label;
  final String url;
  const _ReviewImage(this.label, this.url);

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: () => showDialog(
          context: context,
          builder: (_) => Dialog(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Padding(
                padding: const EdgeInsets.all(8),
                child: Text(label,
                    style: const TextStyle(fontWeight: FontWeight.bold)),
              ),
              Image.network(url,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const Padding(
                        padding: EdgeInsets.all(16),
                        child: Text('Could not load image'),
                      )),
            ]),
          ),
        ),
        child: Container(
          margin: const EdgeInsets.only(right: 10),
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            color: kSurface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: kBorder, width: 0.5),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.network(url,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) =>
                    const Icon(Icons.broken_image, color: kTextSec)),
          ),
        ),
      );
}

class _ActionBtn extends StatelessWidget {
  final String label;
  final Color color;
  final IconData icon;
  final VoidCallback onTap;
  const _ActionBtn(this.label, this.color, this.icon, this.onTap);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: OutlinedButton.icon(
          onPressed: onTap,
          icon: Icon(icon, size: 14, color: color),
          label: Text(label, style: TextStyle(color: color, fontSize: 12)),
          style: OutlinedButton.styleFrom(
            side: BorderSide(color: color.withValues(alpha: 0.4)),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            minimumSize: Size.zero,
          ),
        ),
      );
}

// ─── CREATE USER FORM ─────────────────────────────────────────
class _CreateUserForm extends StatefulWidget {
  final VoidCallback onCreated;
  const _CreateUserForm({required this.onCreated});
  @override
  State<_CreateUserForm> createState() => _CreateUserFormState();
}

class _CreateUserFormState extends State<_CreateUserForm> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  final _plate = TextEditingController();
  String _role = 'customer';
  String _vehicleType = 'car';
  bool _loading = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _email.dispose();
    _pass.dispose();
    _plate.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _loading = true);

    try {
      // Create Firebase Auth account via REST API
      final uid = await _createAuthUser(_email.text.trim(), _pass.text);
      if (uid == null) throw Exception('Failed to create auth account');

      final now = DateTime.now().toIso8601String();

      if (_role == 'driver') {
        await FirebaseFirestore.instance.collection('drivers').doc(uid).set({
          'id': uid,
          'uid': uid,
          'name': _name.text.trim(),
          'phone': _phone.text.trim(),
          'email': _email.text.trim(),
          'role': 'driver',
          'vehicle_type': _vehicleType,
          'vehicle_plate': _plate.text.trim().toUpperCase(),
          'status': 'pending',
          'account_status': 'pending',
          'verification_status': 'pending',
          'rating': 0.0,
          'total_trips': 0,
          'createdAt': now,
          'created_at': now,
        });
      } else {
        await FirebaseFirestore.instance.collection('users').doc(uid).set({
          'id': uid,
          'uid': uid,
          'name': _name.text.trim(),
          'phone': _phone.text.trim(),
          'email': _email.text.trim(),
          'role': 'customer',
          'account_status': 'active',
          'wallet_balance': 0.0,
          'referral_code': uid.substring(0, 8).toUpperCase(),
          'rating': 0.0,
          'total_trips': 0,
          'createdAt': now,
          'created_at': now,
        });
      }

      await _logAction('create_user:$_role', uid);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${_name.text.trim()} created successfully!')),
        );
        widget.onCreated();
      }
    } catch (e, s) {
      await LoggerService.error('UserManagement', 'create_user_failed',
          errorMessage: e.toString(), stackTrace: s, appName: 'admin');
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Something went wrong. Please try again.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: kCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: kPrimary.withValues(alpha: 0.3)),
      ),
      child: Form(
        key: _form,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Create New User',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(
                child: _Field(_name, 'Full Name',
                    validator: (v) => v!.isEmpty ? 'Required' : null)),
            const SizedBox(width: 12),
            Expanded(
                child: _Field(_phone, 'Phone Number',
                    keyboard: TextInputType.phone, validator: (v) {
              final phone = v?.trim().replaceAll(RegExp(r'[\s()-]'), '') ?? '';
              if (phone.isEmpty) return 'Required';
              return RegExp(r'^(?:\+234[0-9]{10}|0[0-9]{10})$').hasMatch(phone)
                  ? null
                  : 'Invalid Nigerian phone';
            })),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
                child: _Field(_email, 'Email',
                    keyboard: TextInputType.emailAddress, validator: (v) {
              final email = v?.trim() ?? '';
              if (email.isEmpty) return 'Required';
              return RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)
                  ? null
                  : 'Invalid email';
            })),
            const SizedBox(width: 12),
            Expanded(
                child: _Field(_pass, 'Password',
                    obscure: true,
                    validator: (v) =>
                        (v?.length ?? 0) < 8 ? 'Min 8 characters' : null)),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
                child: DropdownButtonFormField<String>(
              initialValue: _role,
              dropdownColor: kCard,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(labelText: 'Role'),
              items: const [
                DropdownMenuItem(value: 'customer', child: Text('Customer')),
                DropdownMenuItem(value: 'driver', child: Text('Driver')),
              ],
              onChanged: (v) => setState(() => _role = v!),
            )),
            if (_role == 'driver') ...[
              const SizedBox(width: 12),
              Expanded(
                  child: DropdownButtonFormField<String>(
                initialValue: _vehicleType,
                dropdownColor: kCard,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(labelText: 'Vehicle Type'),
                items: const [
                  DropdownMenuItem(value: 'car', child: Text('🚗 Car')),
                  DropdownMenuItem(value: 'bike', child: Text('🏍 Bike')),
                  DropdownMenuItem(value: 'keke', child: Text('🛺 Keke')),
                ],
                onChanged: (v) => setState(() => _vehicleType = v!),
              )),
              const SizedBox(width: 12),
              Expanded(
                  child: _Field(_plate, 'Plate Number',
                      validator: _role == 'driver'
                          ? (v) => v!.isEmpty ? 'Required' : null
                          : null)),
            ],
          ]),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _loading ? null : _submit,
              child: _loading
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : const Text('Create User',
                      style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
        ]),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  final TextEditingController ctrl;
  final String label;
  final TextInputType? keyboard;
  final bool obscure;
  final String? Function(String?)? validator;
  const _Field(this.ctrl, this.label,
      {this.keyboard, this.obscure = false, this.validator});

  @override
  Widget build(BuildContext context) => TextFormField(
        controller: ctrl,
        restorationId:
            'admin_create_${label.toLowerCase().replaceAll(' ', '_')}',
        keyboardType: keyboard,
        obscureText: obscure,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(labelText: label),
        validator: validator,
      );
}
