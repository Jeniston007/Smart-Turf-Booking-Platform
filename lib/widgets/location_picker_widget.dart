import 'dart:async';
import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:turf/services/ola_maps_service.dart';
import 'package:turf/services/location_service.dart';

class LocationPickerWidget extends StatefulWidget {
  final String? initialAddress;
  final double? initialLat;
  final double? initialLng;
  final Function(double lat, double lng, String address) onLocationSelected;

  const LocationPickerWidget({
    super.key,
    this.initialAddress,
    this.initialLat,
    this.initialLng,
    required this.onLocationSelected,
  });

  @override
  State<LocationPickerWidget> createState() => _LocationPickerWidgetState();
}

class _LocationPickerWidgetState extends State<LocationPickerWidget>
    with SingleTickerProviderStateMixin {
  final TextEditingController _addressController = TextEditingController();
  final OlaMapsService _olaMapsService = OlaMapsService();
  final LocationService _locationService = LocationService();

  double? _latitude;
  double? _longitude;
  String? _selectedAddress;
  bool _isLoading = false;
  String? _errorMessage;
  bool _locationServiceAvailable = true;

  // Animation controllers
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();

    // Initialize animations but DON'T start them yet
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    _scaleAnimation = Tween<double>(
      begin: 0.9,
      end: 1.1,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, -0.02),
      end: const Offset(0, 0.02),
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeLocation();
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _initializeLocation() async {
    try {
      _locationServiceAvailable = await _locationService.checkLocationService();

      if (!_locationServiceAvailable && mounted) {
        setState(() {
          _errorMessage =
              'Location services are disabled. Please enable them in device settings.';
        });
      }

      if (widget.initialAddress != null) {
        _addressController.text = widget.initialAddress!;
        _selectedAddress = widget.initialAddress;
      }
      if (widget.initialLat != null && widget.initialLng != null) {
        _latitude = widget.initialLat;
        _longitude = widget.initialLng;
      }
    } catch (e) {
      log('Error initializing location: $e');
      if (mounted) {
        setState(() {
          _errorMessage = 'Error initializing location service';
        });
      }
    }
  }

  Future<void> _getCurrentLocation() async {
    if (!mounted) return;

    if (!_locationServiceAvailable) {
      setState(() {
        _errorMessage =
            'Location services unavailable. Please enable location services.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _selectedAddress = null;
      _latitude = null;
      _longitude = null;
    });

    // START THE ANIMATION when loading begins
    _animationController.repeat(reverse: true);

    try {
      log('Starting location request...');
      final position = await _locationService.getCurrentLocation();

      if (position != null && mounted) {
        log('Location obtained: ${position.latitude}, ${position.longitude}');
        setState(() {
          _latitude = position.latitude;
          _longitude = position.longitude;
        });

        await _reverseGeocodePosition(position);

        if (_latitude != null &&
            _longitude != null &&
            _selectedAddress != null &&
            mounted) {
          widget.onLocationSelected(_latitude!, _longitude!, _selectedAddress!);
        }
      }
    } on TimeoutException catch (e) {
      log('Location timeout: $e');
      if (mounted) {
        setState(() {
          _errorMessage = 'Location request timed out. Please try again.';
        });
      }
    } on Exception catch (e) {
      log('Location error: $e');
      if (mounted) {
        setState(() {
          _errorMessage = _getUserFriendlyErrorMessage(e);
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        // STOP THE ANIMATION when loading ends
        _animationController.stop();
        _animationController.reset();
      }
    }
  }

  Future<void> _reverseGeocodePosition(Position position) async {
    try {
      log('Starting reverse geocoding for position: ${position.latitude}, ${position.longitude}');

      if (_olaMapsService.isApiKeyConfigured()) {
        final address = await _olaMapsService.reverseGeocode(
          position.latitude,
          position.longitude,
        );

        log('Reverse geocode result: $address');

        if (address != null && mounted) {
          setState(() {
            _selectedAddress = address;
            _addressController.text = address;
          });
        } else if (mounted) {
          setState(() {
            _selectedAddress =
                '${position.latitude.toStringAsFixed(6)}, ${position.longitude.toStringAsFixed(6)}';
            _addressController.text = _selectedAddress!;
          });
        }
      } else {
        log('Ola Maps API key not configured, using coordinates as address');
        if (mounted) {
          setState(() {
            _selectedAddress =
                '${position.latitude.toStringAsFixed(6)}, ${position.longitude.toStringAsFixed(6)}';
            _addressController.text = _selectedAddress!;
          });
        }
      }
    } catch (e, stackTrace) {
      log('Reverse geocoding error: $e', stackTrace: stackTrace);
      if (mounted) {
        setState(() {
          _selectedAddress =
              '${position.latitude.toStringAsFixed(6)}, ${position.longitude.toStringAsFixed(6)}';
          _addressController.text = _selectedAddress!;
        });
      }
    }
  }

  String _getUserFriendlyErrorMessage(Exception e) {
    final message = e.toString().toLowerCase();

    if (message.contains('denied')) {
      return 'Location permission denied. Please enable location permissions in app settings.';
    } else if (message.contains('disabled')) {
      return 'Location services are disabled. Please enable them in device settings.';
    } else if (message.contains('timeout')) {
      return 'Location request timed out. Please try again.';
    } else if (message.contains('network')) {
      return 'Network error. Please check your internet connection.';
    } else {
      return 'Unable to get current location. Please try again.';
    }
  }

  Future<void> _geocodeAddress() async {
    if (!mounted) return;

    final address = _addressController.text.trim();

    if (address.isEmpty) {
      setState(() {
        _errorMessage = 'Please enter an address';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _selectedAddress = null;
      _latitude = null;
      _longitude = null;
    });

    try {
      log('Starting address geocoding for: $address');

      if (!_olaMapsService.isApiKeyConfigured()) {
        setState(() {
          _errorMessage = 'Map service not available';
          _isLoading = false;
        });
        return;
      }

      final coordinates = await _olaMapsService.geocodeAddress(address);

      log('Geocoding result: $coordinates');

      if (coordinates != null && mounted) {
        setState(() {
          _latitude = coordinates['lat'];
          _longitude = coordinates['lng'];
          _selectedAddress = address;
        });

        if (_latitude != null && _longitude != null) {
          widget.onLocationSelected(_latitude!, _longitude!, _selectedAddress!);

          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Location found successfully!'),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 2),
            ),
          );
        }
      } else {
        setState(() {
          _errorMessage = 'Could not find location for this address';
        });
      }
    } catch (e, stackTrace) {
      log('Geocoding error: $e', stackTrace: stackTrace);
      setState(() {
        _errorMessage = 'Failed to find address. Please try again.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _openLocationSettings() async {
    try {
      await Geolocator.openLocationSettings();
      await _initializeLocation();
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Cannot open location settings';
        });
      }
    }
  }

  Widget _buildLoadingAnimation() {
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        children: [
          SlideTransition(
            position: _slideAnimation,
            child: ScaleTransition(
              scale: _scaleAnimation,
              child: Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.blue.shade400,
                      Colors.purple.shade400,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.blue.withOpacity(0.3),
                      blurRadius: 10,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Pulsing circle
                    AnimatedBuilder(
                      animation: _animationController,
                      builder: (context, child) {
                        return Container(
                          width: 60 + (_animationController.value * 10),
                          height: 60 + (_animationController.value * 10),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withOpacity(0.5),
                              width: 2,
                            ),
                          ),
                        );
                      },
                    ),
                    // Location icon
                    const Icon(
                      Icons.my_location,
                      color: Colors.white,
                      size: 30,
                    ),
                    // Rotating progress indicator
                    SizedBox(
                      width: 70,
                      height: 70,
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation(
                            Colors.white.withOpacity(0.7)),
                        strokeWidth: 2,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          AnimatedBuilder(
            animation: _animationController,
            builder: (context, child) {
              return Opacity(
                opacity: 0.7 + (_animationController.value * 0.3),
                child: Column(
                  children: [
                    Text(
                      'Finding your location',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Searching for GPS signal...',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withOpacity(0.7),
                          ),
                    ),
                    const SizedBox(height: 8),
                    // Animated dots
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(3, (index) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 500),
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: Theme.of(context)
                                  .colorScheme
                                  .primary
                                  .withOpacity(
                                    _animationController.value > index * 0.33
                                        ? 1.0
                                        : 0.3,
                                  ),
                              shape: BoxShape.circle,
                            ),
                          ),
                        );
                      }),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    final colors = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: colors.outline.withOpacity(0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Turf Location',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colors.onSurface,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            'Set the precise location of your turf for better discovery',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: colors.onSurface,
                ),
          ),
          const SizedBox(height: 16),

          // Address input field
          TextField(
            controller: _addressController,
            style: TextStyle(color: colors.onSurface),
            decoration: InputDecoration(
              labelText: 'Turf Address',
              hintText: 'Enter complete address',
              prefixIcon: Icon(Icons.location_on, color: colors.primary),
              suffixIcon: _isLoading
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : IconButton(
                      icon: Icon(Icons.search, color: colors.primary),
                      onPressed: _geocodeAddress,
                    ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              filled: true,
              fillColor: colors.surfaceContainerHighest.withOpacity(0.3),
            ),
            maxLines: 2,
            enabled: !_isLoading,
            onSubmitted: (_) => _geocodeAddress(),
          ),

          const SizedBox(height: 12),

          // OR divider
          Row(
            children: [
              Expanded(child: Divider(color: colors.outline.withOpacity(0.3))),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  'OR',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: colors.onSurface.withOpacity(0.5),
                      ),
                ),
              ),
              Expanded(child: Divider(color: colors.outline.withOpacity(0.3))),
            ],
          ),

          const SizedBox(height: 12),

          // Use current location button
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _isLoading ? null : _getCurrentLocation,
              icon: Icon(
                Icons.my_location,
                color: _isLoading
                    ? colors.onSurface.withOpacity(0.3)
                    : colors.primary,
              ),
              label: Text(
                _isLoading ? 'Getting Location...' : 'Use Current Location',
                style: TextStyle(
                  color: _isLoading
                      ? colors.onSurface.withOpacity(0.3)
                      : colors.primary,
                ),
              ),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
                side: BorderSide(color: colors.primary),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),

          // Enable location services button (if disabled)
          if (!_locationServiceAvailable)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _openLocationSettings,
                  icon: const Icon(Icons.settings, size: 20),
                  label: const Text('Enable Location Services'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ),

          // Loading animation
          if (_isLoading) _buildLoadingAnimation(),

          // Error message
          if (_errorMessage != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.red.withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline,
                        color: Colors.red, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _errorMessage!,
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(color: Colors.red),
                      ),
                    ),
                    if (_errorMessage!.contains('permission'))
                      IconButton(
                        icon: const Icon(Icons.settings, size: 18),
                        onPressed: _openLocationSettings,
                        color: Colors.red,
                      ),
                  ],
                ),
              ),
            ),

          // Success message with coordinates
          if (_latitude != null && _longitude != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.green.withOpacity(0.3)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.check_circle,
                            color: Colors.green, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Location Set Successfully',
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(
                                  color: Colors.green,
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Coordinates: ${_latitude!.toStringAsFixed(6)}, ${_longitude!.toStringAsFixed(6)}',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: colors.onSurface.withOpacity(0.7),
                          ),
                    ),
                    if (_selectedAddress != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Address: $_selectedAddress',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: colors.onSurface.withOpacity(0.7),
                            ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      child: _buildContent(),
    );
  }
}
