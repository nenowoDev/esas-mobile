import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geocoding/geocoding.dart'
    as geo;

class PlaceSuggestion {
  final String description;
  final LatLng coordinates;

  const PlaceSuggestion({required this.description, required this.coordinates});
}

class MapPickerDialog extends StatefulWidget {
  final LatLng initialPosition;

  const MapPickerDialog({super.key, required this.initialPosition});

  @override
  State<MapPickerDialog> createState() => _MapPickerDialogState();
}

class _MapPickerDialogState extends State<MapPickerDialog> {
  GoogleMapController? _mapController;
  late LatLng _targetPosition;
  final Set<Marker> _markers = {};

  final TextEditingController _inputBarController = TextEditingController();
  String _selectedDescription = "";
  bool _isSearchingAddress = false;

  @override
  void initState() {
    super.initState();
    _targetPosition = widget.initialPosition;
    _selectedDescription =
        "Lat: ${_targetPosition.latitude.toStringAsFixed(5)}, Lng: ${_targetPosition.longitude.toStringAsFixed(5)}";
    _inputBarController.text = _selectedDescription;
    _updateMarker(_targetPosition, _selectedDescription);

    _reverseGeocodePosition(_targetPosition);
  }

  @override
  void dispose() {
    _mapController?.dispose();
    _inputBarController.dispose();
    super.dispose();
  }

  Future<void> _reverseGeocodePosition(LatLng position) async {
    setState(() {
      _isSearchingAddress = true;
    });

    try {
      debugPrint("--- [GEOCODING] Querying coordinates: $position ---");
      List<geo.Placemark> placemarks = await geo.placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );

      if (!mounted) return;

      if (placemarks.isNotEmpty) {
        final geo.Placemark place = placemarks.first;

        final String readableAddress = [
          if (place.name != null && place.name != place.street) place.name,
          if (place.street != null) place.street,
          if (place.subLocality != null && place.subLocality!.isNotEmpty)
            place.subLocality,
          if (place.locality != null && place.locality!.isNotEmpty)
            place.locality,
          if (place.postalCode != null && place.postalCode!.isNotEmpty)
            place.postalCode,
          if (place.country != null && place.country!.isNotEmpty) place.country,
        ].join(', ');

        debugPrint(
          "--- [GEOCODING] Successfully decoded address: $readableAddress ---",
        );

        setState(() {
          _selectedDescription = readableAddress.isEmpty
              ? "Unknown Address Location"
              : readableAddress;
          _inputBarController.text = _selectedDescription;
        });
      }
    } catch (e) {
      debugPrint("--- [GEOCODING ERROR] Could not resolve address: $e ---");
      
      if (!mounted) return;

      setState(() {
        _selectedDescription =
            "Lat: ${position.latitude.toStringAsFixed(5)}, Lng: ${position.longitude.toStringAsFixed(5)}";
        _inputBarController.text = _selectedDescription;
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSearchingAddress = false;
        });
      }
    }
  }

  Future<void> _searchAddressFromText(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;

    FocusScope.of(context).unfocus();

    setState(() => _isSearchingAddress = true);
    try {
      debugPrint("--- [GEOCODING] Searching address: $trimmed ---");
      final List<geo.Location> results = await geo.locationFromAddress(trimmed);

      if (!mounted) return;

      if (results.isEmpty) {
        _showSnack('No location found for "$trimmed".');
        return;
      }

      final geo.Location loc = results.first;
      final LatLng newPosition = LatLng(loc.latitude, loc.longitude);

      _selectedDescription = trimmed;
      _updateMarker(newPosition, trimmed);
      _mapController?.animateCamera(
        CameraUpdate.newLatLngZoom(newPosition, 16),
      );

      await _reverseGeocodePosition(newPosition);
    } catch (e) {
      debugPrint("--- [GEOCODING ERROR] Forward lookup failed: $e ---");
      if (!mounted) return;
      _showSnack('Could not find that address. Try a more specific query.');
    } finally {
      if (mounted) setState(() => _isSearchingAddress = false);
    }
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  void _updateMarker(LatLng position, String description) {
    setState(() {
      _targetPosition = position;
      _markers.clear();
      _markers.add(
        Marker(
          markerId: const MarkerId('picked_location'),
          position: position,
          infoWindow: InfoWindow(title: description),
        ),
      );
    });
    _mapController?.animateCamera(CameraUpdate.newLatLng(position));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pick GPS Pinpoint'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Stack(
        children: [
          GoogleMap(
            initialCameraPosition: CameraPosition(
              target: _targetPosition,
              zoom: 15.0,
            ),
            onMapCreated: (controller) => _mapController = controller,
            markers: _markers,
            onTap: (latLng) {
              _updateMarker(latLng, "Searching address details...");
              _reverseGeocodePosition(latLng);
            },
            myLocationButtonEnabled: false,
            myLocationEnabled: false,
          ),

          Positioned(
            top: 16,
            left: 16,
            right: 16,
            child: Material(
              elevation: 6.0,
              borderRadius: BorderRadius.circular(30),
              child: TextField(
                controller: _inputBarController,
                textInputAction: TextInputAction.search,
                onChanged: (text) {
                  _selectedDescription = text;
                },
                onSubmitted: _searchAddressFromText,
                decoration: InputDecoration(
                  hintText: "Type an address, then tap search…",
                  prefixIcon: const Icon(
                    Icons.location_on,
                    color: Colors.redAccent,
                  ),
                  suffixIcon: _isSearchingAddress
                      ? const Padding(
                          padding: EdgeInsets.all(12.0),
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : IconButton(
                          icon: const Icon(Icons.search),
                          tooltip: 'Search address',
                          onPressed: () =>
                              _searchAddressFromText(_inputBarController.text),
                        ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 15,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),

      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: ElevatedButton.icon(
            icon: const Icon(Icons.check_circle, size: 22),
            label: const Text(
              'CONFIRM SELECTION',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blueAccent,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(56),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 4,
            ),
            onPressed: () {
              Navigator.of(context).pop<PlaceSuggestion>(
                PlaceSuggestion(
                  description: _selectedDescription,
                  coordinates: _targetPosition,
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
