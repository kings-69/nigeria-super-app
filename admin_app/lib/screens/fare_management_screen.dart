import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared/shared.dart';
import '../theme/admin_theme.dart';

class FareManagementScreen extends StatefulWidget {
  const FareManagementScreen({super.key});
  @override
  State<FareManagementScreen> createState() => _FareManagementScreenState();
}

class _FareManagementScreenState extends State<FareManagementScreen> {
  bool _showAdd = false;
  final _cityCtrl = TextEditingController();
  final _stateCtrl = TextEditingController();
  final _carCtrl = TextEditingController();
  final _bikeCtrl = TextEditingController();
  final _kekeCtrl = TextEditingController();

  @override
  void dispose() {
    _cityCtrl.dispose();
    _stateCtrl.dispose();
    _carCtrl.dispose();
    _bikeCtrl.dispose();
    _kekeCtrl.dispose();
    super.dispose();
  }

  Future<void> _addCity() async {
    if (_cityCtrl.text.isEmpty) return;
    try {
      await FirebaseFirestore.instance.collection('cities').add({
        'name': _cityCtrl.text.trim(),
        'state': _stateCtrl.text.trim(),
        'fare_per_km_car': double.tryParse(_carCtrl.text) ?? 150,
        'fare_per_km_bike': double.tryParse(_bikeCtrl.text) ?? 80,
        'fare_per_km_keke': double.tryParse(_kekeCtrl.text) ?? 100,
        'is_active': true,
      });
      if (mounted) {
        setState(() => _showAdd = false);
        _cityCtrl.clear();
        _stateCtrl.clear();
        _carCtrl.clear();
        _bikeCtrl.clear();
        _kekeCtrl.clear();
      }
    } catch (e, s) {
      await LoggerService.error('FareManagement', 'add_city_failed',
          errorMessage: e.toString(), stackTrace: s, appName: 'admin');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Something went wrong. Please try again.')));
      }
    }
  }

  Future<void> _updateFare(String docId, String field, double value) async {
    try {
      await FirebaseFirestore.instance
          .collection('cities')
          .doc(docId)
          .update({field: value});
    } catch (e, s) {
      await LoggerService.error('FareManagement', 'update_fare_failed',
          errorMessage: e.toString(), stackTrace: s, appName: 'admin');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Something went wrong. Please try again.')));
      }
    }
  }

  Future<void> _toggleActive(String docId, bool current) async {
    try {
      await FirebaseFirestore.instance
          .collection('cities')
          .doc(docId)
          .update({'is_active': !current});
    } catch (e, s) {
      await LoggerService.error('FareManagement', 'toggle_active_failed',
          errorMessage: e.toString(), stackTrace: s, appName: 'admin');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Something went wrong. Please try again.')));
      }
    }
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
              const Text('Fare Management',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold)),
              ElevatedButton.icon(
                onPressed: () => setState(() => _showAdd = !_showAdd),
                icon: Icon(_showAdd ? Icons.close : Icons.add, size: 16),
                label: Text(_showAdd ? 'Cancel' : 'Add City'),
              ),
            ]),
            if (_showAdd) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                    color: kCard,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: kBorder, width: 0.5)),
                child: Column(children: [
                  Row(children: [
                    Expanded(
                        child: TextField(
                            controller: _cityCtrl,
                            style: const TextStyle(color: Colors.white),
                            decoration:
                                const InputDecoration(labelText: 'City'))),
                    const SizedBox(width: 12),
                    Expanded(
                        child: TextField(
                            controller: _stateCtrl,
                            style: const TextStyle(color: Colors.white),
                            decoration:
                                const InputDecoration(labelText: 'State'))),
                  ]),
                  const SizedBox(height: 12),
                  Row(children: [
                    Expanded(
                        child: TextField(
                            controller: _carCtrl,
                            keyboardType: TextInputType.number,
                            style: const TextStyle(color: Colors.white),
                            decoration:
                                const InputDecoration(labelText: 'Car ₦/km'))),
                    const SizedBox(width: 8),
                    Expanded(
                        child: TextField(
                            controller: _bikeCtrl,
                            keyboardType: TextInputType.number,
                            style: const TextStyle(color: Colors.white),
                            decoration:
                                const InputDecoration(labelText: 'Bike ₦/km'))),
                    const SizedBox(width: 8),
                    Expanded(
                        child: TextField(
                            controller: _kekeCtrl,
                            keyboardType: TextInputType.number,
                            style: const TextStyle(color: Colors.white),
                            decoration:
                                const InputDecoration(labelText: 'Keke ₦/km'))),
                    const SizedBox(width: 12),
                    ElevatedButton(
                        onPressed: _addCity, child: const Text('Save')),
                  ]),
                ]),
              ),
            ],
            const SizedBox(height: 16),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream:
                    FirebaseFirestore.instance.collection('cities').snapshots(),
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Center(
                        child: CircularProgressIndicator(color: kPrimary));
                  }
                  final docs = snap.data?.docs ?? [];
                  if (docs.isEmpty) {
                    return const Center(
                        child: Text('No cities yet',
                            style: TextStyle(color: kTextSec)));
                  }
                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      columns: const [
                        DataColumn(label: Text('City')),
                        DataColumn(label: Text('State')),
                        DataColumn(label: Text('Car ₦/km')),
                        DataColumn(label: Text('Bike ₦/km')),
                        DataColumn(label: Text('Keke ₦/km')),
                        DataColumn(label: Text('Active')),
                      ],
                      rows: docs.map((doc) {
                        final d = doc.data() as Map<String, dynamic>;
                        final isActive = d['is_active'] as bool? ?? true;
                        return DataRow(cells: [
                          DataCell(Text(d['name'] ?? '')),
                          DataCell(Text(d['state'] ?? '')),
                          DataCell(_EditableCell(
                            value: (d['fare_per_km_car'] ?? 150).toDouble(),
                            onSave: (v) =>
                                _updateFare(doc.id, 'fare_per_km_car', v),
                          )),
                          DataCell(_EditableCell(
                            value: (d['fare_per_km_bike'] ?? 80).toDouble(),
                            onSave: (v) =>
                                _updateFare(doc.id, 'fare_per_km_bike', v),
                          )),
                          DataCell(_EditableCell(
                            value: (d['fare_per_km_keke'] ?? 100).toDouble(),
                            onSave: (v) =>
                                _updateFare(doc.id, 'fare_per_km_keke', v),
                          )),
                          DataCell(Switch(
                            value: isActive,
                            onChanged: (_) => _toggleActive(doc.id, isActive),
                            activeThumbColor: kAccent,
                          )),
                        ]);
                      }).toList(),
                    ),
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

class _EditableCell extends StatefulWidget {
  final double value;
  final void Function(double) onSave;
  const _EditableCell({required this.value, required this.onSave});
  @override
  State<_EditableCell> createState() => _EditableCellState();
}

class _EditableCellState extends State<_EditableCell> {
  bool _editing = false;
  late TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.value.toStringAsFixed(0));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_editing) {
      return GestureDetector(
        onTap: () => setState(() => _editing = true),
        child: Text('₦${widget.value.toStringAsFixed(0)}',
            style: const TextStyle(
                color: kPrimary, decoration: TextDecoration.underline)),
      );
    }
    return SizedBox(
      width: 80,
      child: TextField(
        controller: _ctrl,
        autofocus: true,
        keyboardType: TextInputType.number,
        style: const TextStyle(color: Colors.white, fontSize: 13),
        decoration: const InputDecoration(
            contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 4)),
        onSubmitted: (v) {
          final val = double.tryParse(v);
          if (val != null) widget.onSave(val);
          setState(() => _editing = false);
        },
      ),
    );
  }
}
