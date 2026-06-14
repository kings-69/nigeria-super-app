import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_places_flutter/google_places_flutter.dart';
import 'package:google_places_flutter/model/prediction.dart';
import 'package:http/http.dart' as http;
import 'package:shared/shared.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_back_button.dart';

const _amber = Color(0xFFF5A623);

class LocationSearchScreen extends StatefulWidget {
  final String title;
  final String? initialValue;
  final String? pickupLocation;
  final double? pickupLat;
  final double? pickupLng;

  const LocationSearchScreen({
    super.key,
    required this.title,
    this.initialValue,
    this.pickupLocation,
    this.pickupLat,
    this.pickupLng,
  });

  @override
  State<LocationSearchScreen> createState() => _LocationSearchScreenState();
}

class _LocationSearchScreenState extends State<LocationSearchScreen> {
  final _searchController = TextEditingController();

  String _activeField = 'destination';
  String? _pickupValue;
  double? _pickedPickupLat;
  double? _pickedPickupLng;
  String? _destinationValue;
  double? _pickedDestLat;
  double? _pickedDestLng;
  bool _scheduleForLater = false;
  DateTime? _scheduledTime;

  List<Map<String, dynamic>> _webSuggestions = [];
  bool _isSearching = false;

  @override
  void initState() {
    super.initState();
    _pickupValue = widget.pickupLocation ?? 'Current location';
    _pickedPickupLat = widget.pickupLat;
    _pickedPickupLng = widget.pickupLng;
    if (widget.initialValue != null) {
      _searchController.text = widget.initialValue!;
    }
    _searchController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onLocationSelected(String description, double lat, double lng) {
    if (_activeField == 'pickup') {
      setState(() {
        _pickupValue = description;
        _pickedPickupLat = lat;
        _pickedPickupLng = lng;
        _activeField = 'destination';
        _searchController.clear();
        _webSuggestions = [];
      });
    } else {
      setState(() {
        _destinationValue = description;
        _pickedDestLat = lat;
        _pickedDestLng = lng;
        _searchController.clear();
        _webSuggestions = [];
      });
      // Auto-confirm if both filled
      if (_pickedPickupLat != null && _pickedPickupLng != null) {
        _confirm();
      }
    }
  }

  void _confirm() {
    if (_pickupValue == null || _destinationValue == null) return;
    Navigator.pop(context, {
      'pickupLocation': _pickupValue,
      'pickupLat': _pickedPickupLat ?? 0.0,
      'pickupLng': _pickedPickupLng ?? 0.0,
      'destination': _destinationValue,
      'destLat': _pickedDestLat ?? 0.0,
      'destLng': _pickedDestLng ?? 0.0,
      'scheduledTime': _scheduledTime,
    });
  }

  Future<void> _pickSchedule() async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(hours: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (date == null || !mounted) return;
    final time =
        await showTimePicker(context: context, initialTime: TimeOfDay.now());
    if (time == null || !mounted) return;
    setState(() {
      _scheduledTime =
          DateTime(date.year, date.month, date.day, time.hour, time.minute);
      _scheduleForLater = true;
    });
  }

  Future<void> _searchPlacesWeb(String input) async {
    if (input.length < 3) {
      setState(() => _webSuggestions = []);
      return;
    }
    setState(() => _isSearching = true);
    try {
      final url = Uri.parse(
        'https://maps.googleapis.com/maps/api/place/autocomplete/json'
        '?input=${Uri.encodeComponent(input)}'
        '&components=country:ng'
        '&key=${AppKeys.googleMapsApiKey}',
      );
      final response = await http.get(url);
      final data = json.decode(response.body);
      if (data['status'] == 'OK') {
        setState(() {
          _webSuggestions = (data['predictions'] as List)
              .map((p) => {
                    'description': p['description'] as String,
                    'place_id': p['place_id'] as String,
                  })
              .toList();
        });
      } else {
        setState(() => _webSuggestions = []);
      }
    } catch (_) {
      setState(() => _webSuggestions = []);
    } finally {
      setState(() => _isSearching = false);
    }
  }

  Future<void> _getPlaceDetailsWeb(String placeId, String description) async {
    try {
      final url = Uri.parse(
        'https://maps.googleapis.com/maps/api/place/details/json'
        '?place_id=$placeId'
        '&fields=geometry'
        '&key=${AppKeys.googleMapsApiKey}',
      );
      final response = await http.get(url);
      final data = json.decode(response.body);
      if (data['status'] == 'OK') {
        final loc = data['result']['geometry']['location'];
        _onLocationSelected(
          description,
          (loc['lat'] as num).toDouble(),
          (loc['lng'] as num).toDouble(),
        );
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF0A0A0F) : const Color(0xFFF0F2F8);
    final cardBg = isDark
        ? Colors.white.withValues(alpha: 0.06)
        : Colors.white.withValues(alpha: 0.80);
    final textPrimary = Theme.of(context).colorScheme.onSurface;
    final textSecondary = isDark
        ? Colors.white.withValues(alpha: 0.55)
        : const Color(0xFF0D0D1A).withValues(alpha: 0.55);

    final bothFilled = _destinationValue != null && _pickupValue != null;

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Title row
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 20, 0),
              child: Row(children: [
                const AppBackButton(),
                Expanded(
                  child: Text(widget.title,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.plusJakartaSans(
                          color: textPrimary,
                          fontSize: 20,
                          fontWeight: FontWeight.w800)),
                ),
                const SizedBox(width: 48),
              ]),
            ),

            // Now / Later toggle
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
              child: Row(children: [
                _TogglePill(
                  label: '🕐  Now',
                  selected: !_scheduleForLater,
                  onTap: () => setState(() {
                    _scheduleForLater = false;
                    _scheduledTime = null;
                  }),
                ),
                const SizedBox(width: 10),
                _TogglePill(
                  label: _scheduledTime != null
                      ? '📅  ${_scheduledTime!.day}/${_scheduledTime!.month} ${_scheduledTime!.hour.toString().padLeft(2, '0')}:${_scheduledTime!.minute.toString().padLeft(2, '0')}'
                      : '📅  Later',
                  selected: _scheduleForLater,
                  onTap: _pickSchedule,
                ),
              ]),
            ),

            // Pickup + destination card
            Container(
              margin: const EdgeInsets.fromLTRB(20, 14, 20, 0),
              decoration: BoxDecoration(
                  color: cardBg, borderRadius: BorderRadius.circular(16)),
              child: Column(children: [
                // Pickup row
                GestureDetector(
                  onTap: () => setState(() {
                    _activeField = 'pickup';
                    _searchController.clear();
                    _webSuggestions = [];
                  }),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                    child: Row(children: [
                      Container(
                          width: 10,
                          height: 10,
                          decoration: const BoxDecoration(
                              color: Color(0xFF34C759),
                              shape: BoxShape.circle)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _pickupValue ?? 'Set pickup',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.plusJakartaSans(
                            color:
                                _activeField == 'pickup' ? _amber : textPrimary,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ]),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 40),
                  child: Divider(
                      height: 1, color: textSecondary.withValues(alpha: 0.2)),
                ),
                // Destination row
                GestureDetector(
                  onTap: () => setState(() {
                    _activeField = 'destination';
                    _searchController.clear();
                    _webSuggestions = [];
                  }),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                    child: Row(children: [
                      Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                              border:
                                  Border.all(color: textSecondary, width: 1.5),
                              borderRadius: BorderRadius.circular(2))),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _destinationValue ?? 'Where to?',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.plusJakartaSans(
                            color: _destinationValue == null
                                ? textSecondary
                                : (_activeField == 'destination'
                                    ? _amber
                                    : textPrimary),
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ]),
                  ),
                ),
              ]),
            ),

            const SizedBox(height: 14),

            // Search field
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: kIsWeb
                  ? TextField(
                      controller: _searchController,
                      autofocus: true,
                      style: TextStyle(color: textPrimary),
                      decoration: InputDecoration(
                        hintText: _activeField == 'pickup'
                            ? 'Search pickup location'
                            : 'Search destination',
                        hintStyle: TextStyle(color: textSecondary),
                        filled: true,
                        fillColor: const Color(0xFF1E1E35),
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none),
                        prefixIcon:
                            const Icon(Icons.search, color: Colors.grey),
                        suffixIcon: _isSearching
                            ? const Padding(
                                padding: EdgeInsets.all(12),
                                child: SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2, color: _amber)))
                            : null,
                      ),
                      onChanged: _searchPlacesWeb,
                    )
                  : AppKeys.googleMapsApiKey.isEmpty
                      ? TextField(
                          controller: _searchController,
                          style: TextStyle(color: textPrimary),
                          decoration: InputDecoration(
                            hintText: 'Type location (Maps API key not set)',
                            hintStyle: TextStyle(color: textSecondary),
                            filled: true,
                            fillColor: const Color(0xFF1E1E35),
                            border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none),
                            prefixIcon:
                                const Icon(Icons.search, color: Colors.grey),
                          ),
                          onSubmitted: (value) {
                            if (value.isNotEmpty) {
                              _onLocationSelected(value, 6.5244, 3.3792);
                            }
                          },
                        )
                      : GooglePlaceAutoCompleteTextField(
                          textEditingController: _searchController,
                          googleAPIKey: AppKeys.googleMapsApiKey,
                          inputDecoration: InputDecoration(
                            hintText: _activeField == 'pickup'
                                ? 'Search pickup location'
                                : 'Search destination',
                            hintStyle: const TextStyle(color: Colors.grey),
                            filled: true,
                            fillColor: const Color(0xFF1E1E35),
                            border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none),
                            prefixIcon:
                                const Icon(Icons.search, color: Colors.grey),
                          ),
                          textStyle: TextStyle(color: textPrimary),
                          debounceTime: 600,
                          countries: const ['ng'],
                          isLatLngRequired: true,
                          getPlaceDetailWithLatLng: (Prediction prediction) {
                            _onLocationSelected(
                              prediction.description ?? '',
                              double.tryParse(prediction.lat ?? '0') ?? 0,
                              double.tryParse(prediction.lng ?? '0') ?? 0,
                            );
                          },
                          itemClick: (Prediction prediction) {
                            _searchController.text =
                                prediction.description ?? '';
                            _searchController.selection =
                                TextSelection.fromPosition(TextPosition(
                                    offset: _searchController.text.length));
                          },
                          itemBuilder:
                              (context, index, Prediction prediction) =>
                                  _SuggestionTile(
                                      text: prediction.description ?? ''),
                          seperatedBuilder: const Divider(
                              height: 0, color: Color(0xFF222233)),
                          isCrossBtnShown: true,
                        ),
            ),

            // Web suggestions list
            if (kIsWeb && _webSuggestions.isNotEmpty)
              Expanded(
                child: ListView.builder(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  itemCount: _webSuggestions.length,
                  itemBuilder: (context, index) {
                    final s = _webSuggestions[index];
                    return InkWell(
                      onTap: () => _getPlaceDetailsWeb(
                          s['place_id'] as String, s['description'] as String),
                      child: _SuggestionTile(text: s['description'] as String),
                    );
                  },
                ),
              )
            else if (_searchController.text.isEmpty) ...[
              const SizedBox(height: 8),
              _QuickActionRow(
                icon: Icons.my_location_rounded,
                iconColor: _amber,
                title: 'Use current location',
                subtitle: 'Set as pickup point',
                onTap: () {
                  if (_activeField == 'pickup') {
                    setState(() {
                      _pickupValue = 'Current location';
                      _pickedPickupLat = widget.pickupLat ?? 0.0;
                      _pickedPickupLng = widget.pickupLng ?? 0.0;
                      _activeField = 'destination';
                    });
                  }
                },
              ),
              const _QuickActionDivider(),
              _QuickActionRow(
                icon: Icons.map_outlined,
                iconColor: null,
                title: 'Set location on map',
                subtitle: 'Pin your exact location',
                onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Map pin coming soon'))),
              ),
              const _QuickActionDivider(),
              _QuickActionRow(
                icon: Icons.star_outline_rounded,
                iconColor: null,
                title: 'Saved places',
                subtitle: 'Home, Work and more',
                onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Saved places coming soon'))),
              ),
              const Spacer(),
            ] else
              const Spacer(),

            // Confirm button
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: bothFilled ? _confirm : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _amber,
                    foregroundColor: Colors.black,
                    disabledBackgroundColor: Colors.grey.shade700,
                    shape: const StadiumBorder(),
                  ),
                  child: Text('Confirm',
                      style: GoogleFonts.plusJakartaSans(
                          fontSize: 16, fontWeight: FontWeight.w800)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TogglePill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _TogglePill(
      {required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? _amber.withValues(alpha: 0.15) : Colors.transparent,
          borderRadius: BorderRadius.circular(50),
          border: Border.all(
              color: selected
                  ? _amber
                  : Theme.of(context).extension<GlassTheme>()!.glassBorder),
        ),
        child: Text(label,
            style: GoogleFonts.plusJakartaSans(
                color:
                    selected ? _amber : Theme.of(context).colorScheme.onSurface,
                fontSize: 13,
                fontWeight: FontWeight.w700)),
      ),
    );
  }
}

class _SuggestionTile extends StatelessWidget {
  final String text;
  const _SuggestionTile({required this.text});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: const BoxDecoration(
            border: Border(
                bottom: BorderSide(color: Color(0xFF222233), width: 0.5))),
        child: Row(children: [
          const Icon(Icons.location_on, color: _amber, size: 20),
          const SizedBox(width: 12),
          Expanded(
              child: Text(text,
                  style: const TextStyle(color: Colors.white, fontSize: 14))),
        ]),
      );
}

class _QuickActionRow extends StatelessWidget {
  final IconData icon;
  final Color? iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _QuickActionRow({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = Theme.of(context).colorScheme.onSurface;
    final textSecondary = isDark
        ? Colors.white.withValues(alpha: 0.55)
        : const Color(0xFF0D0D1A).withValues(alpha: 0.55);
    final iconBg = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.black.withValues(alpha: 0.06);

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: Row(children: [
          Container(
            width: 44,
            height: 44,
            decoration:
                BoxDecoration(color: iconBg, shape: BoxShape.circle),
            child: Icon(icon, color: iconColor ?? textSecondary, size: 20),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: GoogleFonts.plusJakartaSans(
                        color: textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(subtitle,
                    style: GoogleFonts.plusJakartaSans(
                        color: textSecondary, fontSize: 12)),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: textSecondary, size: 20),
        ]),
      ),
    );
  }
}

class _QuickActionDivider extends StatelessWidget {
  const _QuickActionDivider();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.only(left: 80),
      child: Divider(
        height: 1,
        color: isDark
            ? Colors.white.withValues(alpha: 0.08)
            : Colors.black.withValues(alpha: 0.08),
      ),
    );
  }
}
