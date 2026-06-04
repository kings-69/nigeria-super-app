import 'package:flutter/material.dart';
import 'package:google_places_flutter/google_places_flutter.dart';
import 'package:google_places_flutter/model/prediction.dart';
import 'package:shared/shared.dart';

class LocationSearchScreen extends StatefulWidget {
  final String title;
  final String? initialValue;

  const LocationSearchScreen({
    super.key,
    required this.title,
    this.initialValue,
  });

  @override
  State<LocationSearchScreen> createState() => _LocationSearchScreenState();
}

class _LocationSearchScreenState extends State<LocationSearchScreen> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.initialValue != null) {
      _searchController.text = widget.initialValue!;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.arrow_back, color: Colors.white)),
              Expanded(
                  child: Text(widget.title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold))),
              const SizedBox(width: 48)
            ]),
            const SizedBox(height: 20),
            if (AppKeys.googleMapsApiKey.isEmpty)
              // No API key — show plain text field as fallback
              TextField(
                controller: _searchController,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Type location (Maps API key not set)',
                  hintStyle: const TextStyle(color: Colors.grey),
                  filled: true,
                  fillColor: const Color(0xFF1E1E35),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  prefixIcon: const Icon(Icons.search, color: Colors.grey),
                ),
                onSubmitted: (value) {
                  if (value.isNotEmpty) {
                    Navigator.pop(context, {
                      'description': value,
                      'lat': 6.5244,
                      'lng': 3.3792,
                    });
                  }
                },
              )
            else
              GooglePlaceAutoCompleteTextField(
                textEditingController: _searchController,
                googleAPIKey: AppKeys.googleMapsApiKey,
                inputDecoration: InputDecoration(
                  hintText: 'Search location',
                  hintStyle: const TextStyle(color: Colors.grey),
                  filled: true,
                  fillColor: const Color(0xFF1E1E35),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  prefixIcon: const Icon(Icons.search, color: Colors.grey),
                ),
                textStyle: const TextStyle(color: Colors.white),
                debounceTime: 600,
                countries: const ["ng"],
                isLatLngRequired: true,
                getPlaceDetailWithLatLng: (Prediction prediction) {
                  Navigator.pop(context, {
                    'description': prediction.description ?? '',
                    'lat': double.tryParse(prediction.lat ?? '0') ?? 0,
                    'lng': double.tryParse(prediction.lng ?? '0') ?? 0,
                  });
                },
                itemClick: (Prediction prediction) {
                  _searchController.text = prediction.description ?? '';
                  _searchController.selection = TextSelection.fromPosition(
                    TextPosition(offset: _searchController.text.length),
                  );
                },
                itemBuilder: (context, index, Prediction prediction) {
                  return Container(
                    padding: const EdgeInsets.all(16),
                    decoration: const BoxDecoration(
                      border: Border(
                        bottom:
                            BorderSide(color: Color(0xFF222233), width: 0.5),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.location_on,
                            color: Color(0xFFF5A623), size: 20),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            prediction.description ?? '',
                            style: const TextStyle(
                                color: Colors.white, fontSize: 14),
                          ),
                        ),
                      ],
                    ),
                  );
                },
                seperatedBuilder:
                    const Divider(height: 0, color: Color(0xFF222233)),
                isCrossBtnShown: true,
              ),
          ],
        ),
      ),
    );
  }
}
