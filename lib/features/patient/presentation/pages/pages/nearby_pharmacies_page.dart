import 'package:flutter/material.dart';
import 'dart:math';
import 'package:geolocator/geolocator.dart';
import 'package:rx_locator/core/constant/app_color.dart';
import 'package:rx_locator/core/usecase/usecase.dart';
import 'package:rx_locator/features/patient/domain/entity/patient_entity.dart';
import 'package:rx_locator/features/pharmacy/domain/entity/pharmacy_entity.dart';
import 'package:rx_locator/features/pharmacy/domain/usecase/search_nearby_pharmacies.dart';
import 'package:rx_locator/features/pharmacy/domain/usecase/get_all_pharmacies.dart';
import 'package:rx_locator/init_dependence.dart';

class NearbyPharmaciesPage extends StatefulWidget {
  final PatientEntity patient;
  final Position? initialPosition;
  final List<PharmacyEntity>? initialPharmacies;

  const NearbyPharmaciesPage({
    super.key,
    required this.patient,
    this.initialPosition,
    this.initialPharmacies,
  });

  @override
  State<NearbyPharmaciesPage> createState() => _NearbyPharmaciesPageState();
}

enum _PharmacyMode { nearby, all }

class _NearbyPharmaciesPageState extends State<NearbyPharmaciesPage> {
  bool _loading = false;
  String? _error;
  Position? _position;
  List<PharmacyEntity> _pharmacies = [];
  _PharmacyMode _mode = _PharmacyMode.nearby;

  @override
  void initState() {
    super.initState();
    _position = widget.initialPosition;
    _pharmacies = List.from(widget.initialPharmacies ?? []);
    if (_pharmacies.isEmpty || _position == null) {
      _refresh();
    } else {
      _sortByDistance();
    }
  }

  Future<bool> _fetchNearbyWithFallback(double lat, double lon) async {
    final usecase = sl<SearchNearbyPharmacies>();
    // Radii in km to try: nearby, city, regional, country-wide, very wide
    final radii = [10.0, 25.0, 50.0, 200.0, 1000.0, 5000.0, 20000.0]; // last ~whole world
    for (final r in radii) {
      final res = await usecase(SearchNearbyPharmaciesParams(
        latitude: lat,
        longitude: lon,
        radiusInKm: r,
      ));
      final ok = await res.fold((_) async => <PharmacyEntity>[], (list) async => list);
      if (ok.isNotEmpty) {
        _pharmacies = ok;
        _sortByDistance();
        _error = null;
        return true;
      }
    }
    return false;
  }

  Future<bool> _fetchAll() async {
    final usecase = sl<GetAllPharmacies>();
    final res = await usecase(NoParams());
    final ok = await res.fold((_) async => <PharmacyEntity>[], (list) async => list);
    if (ok.isNotEmpty) {
      _pharmacies = ok;
      // If we have a position, show closest first; else sort by name
      if (_position != null) {
        _annotateDistanceForAll();
        _sortByDistance();
      } else {
        _sortByName();
      }
      _error = null;
      return true;
    }
    return false;
  }

  Future<void> _refresh() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      if (_mode == _PharmacyMode.all) {
        // Load all pharmacies; location optional
        final fetched = await _fetchAll();
        setState(() {
          _loading = false;
          if (!fetched) {
            _error = 'No pharmacies found';
          }
        });
      } else {
        // Ensure permission for nearby mode
        LocationPermission permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission();
        }
        if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
          // Try last known position as a fallback if permission not granted
          final last = await Geolocator.getLastKnownPosition();
          if (last != null) {
            _position = last;
            final fetched = await _fetchNearbyWithFallback(last.latitude, last.longitude);
            setState(() {
              _loading = false;
              if (!fetched && widget.initialPharmacies != null && widget.initialPharmacies!.isNotEmpty) {
                _pharmacies = List.from(widget.initialPharmacies!);
                _sortByDistance();
                _error = null;
              } else {
                _error = fetched ? null : 'No pharmacies found';
              }
            });
            return;
          } else {
            setState(() {
              // If we have initial pharmacies, show them even without permission
              if (widget.initialPharmacies != null && widget.initialPharmacies!.isNotEmpty) {
                _pharmacies = List.from(widget.initialPharmacies!);
                _sortByDistance();
                _error = null;
              } else {
                _error = 'Location permission is required';
              }
              _loading = false;
            });
            return;
          }
        }

        final pos = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
        _position = pos;

        // Try fetching with increasing radii until we find some
        final fetched = await _fetchNearbyWithFallback(pos.latitude, pos.longitude);
        if (!fetched && widget.initialPharmacies != null && widget.initialPharmacies!.isNotEmpty) {
          setState(() {
            _pharmacies = List.from(widget.initialPharmacies!);
            _sortByDistance();
            _error = null;
            _loading = false;
          });
        } else if (!fetched) {
          setState(() {
            _error = 'No pharmacies found in your region';
            _loading = false;
          });
        } else {
          setState(() {
            _loading = false;
          });
        }
      }
    } catch (e) {
      setState(() {
        _error = 'Unable to get location';
        _loading = false;
      });
    }
  }

  void _sortByDistance() {
    _pharmacies.sort((a, b) {
      final da = a.distanceFromPatient;
      final db = b.distanceFromPatient;
      if (da == null && db == null) return 0;
      if (da == null) return 1;
      if (db == null) return -1;
      return da.compareTo(db);
    });
  }

  void _sortByName() {
    _pharmacies.sort((a, b) => a.pharmacyName.toLowerCase().compareTo(b.pharmacyName.toLowerCase()));
  }

  void _annotateDistanceForAll() {
    // When in All mode and we have a position, compute distance so sorting/display remains consistent
    if (_position == null) return;
    final lat = _position!.latitude;
    final lon = _position!.longitude;
    _pharmacies = _pharmacies.map((p) {
      // If entity already carries distanceFromPatient from repo, respect it
      if (p.distanceFromPatient != null && p.distanceFromPatient!.isFinite) return p;
      final d = _haversine(lat, lon, p.latitude, p.longitude);
      return p.copyWith(distanceFromPatient: d);
    }).toList();
  }

  double _haversine(double lat1, double lon1, double lat2, double lon2) {
    const r = 6371.0;
    final dLat = (lat2 - lat1) * (3.141592653589793 / 180.0);
    final dLon = (lon2 - lon1) * (3.141592653589793 / 180.0);
    final a =
        (sin(dLat / 2) * sin(dLat / 2)) +
            (cos(lat1 * (3.141592653589793 / 180.0)) * cos(lat2 * (3.141592653589793 / 180.0)) *
                sin(dLon / 2) * sin(dLon / 2));
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return r * c;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Nearby Pharmacies'),
        backgroundColor: AppColor.kPatientPrimary,
        actions: [
          IconButton(
            onPressed: _loading ? null : _refresh,
            icon: _loading
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.location_off, size: 48, color: Colors.redAccent),
              const SizedBox(height: 12),
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: _refresh,
                icon: const Icon(Icons.refresh),
                label: const Text('Try Again'),
              ),
            ],
          ),
        ),
      );
    }
    final list = _pharmacies;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Row(
            children: [
              ChoiceChip(
                label: const Text('Nearby'),
                selected: _mode == _PharmacyMode.nearby,
                onSelected: (v) {
                  if (!v) return;
                  setState(() => _mode = _PharmacyMode.nearby);
                  _refresh();
                },
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: const Text('All'),
                selected: _mode == _PharmacyMode.all,
                onSelected: (v) {
                  if (!v) return;
                  setState(() => _mode = _PharmacyMode.all);
                  _refresh();
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        if (list.isEmpty)
          const Expanded(child: Center(child: Text('No pharmacies found')))
        else
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final p = list[index];
                final distance = p.distanceFromPatient != null ? _formatDistance(p.distanceFromPatient!) : '';
                return Card(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: AppColor.kPatientPrimary.withOpacity(0.1),
                      child: const Icon(Icons.local_pharmacy, color: Colors.teal),
                    ),
                    title: Text(p.pharmacyName, maxLines: 1, overflow: TextOverflow.ellipsis),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p.address, maxLines: 2, overflow: TextOverflow.ellipsis),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(Icons.phone, size: 14, color: Colors.grey),
                            const SizedBox(width: 4),
                            Text(p.phone, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                            const Spacer(),
                            if (distance.isNotEmpty)
                              Row(children: [
                                const Icon(Icons.location_on, size: 14, color: Colors.grey),
                                const SizedBox(width: 2),
                                Text(distance, style: const TextStyle(fontSize: 12)),
                              ]),
                          ],
                        ),
                      ],
                    ),
                    onTap: () {},
                  ),
                );
              },
            ),
          ),
      ],
    );
  }

  String _formatDistance(double km) {
    // km is in kilometers; show as "X km Y m" or just meters if <1 km
    if (km.isNaN || km.isInfinite) return '';
    if (km < 1.0) {
      final m = (km * 1000).round();
      return '$m m';
    }
    final wholeKm = km.floor();
    final meters = ((km - wholeKm) * 1000).round();
    if (meters == 0) return '$wholeKm km';
    return '$wholeKm km ${meters} m';
  }
}
