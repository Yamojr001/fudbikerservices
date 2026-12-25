import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../models/models.dart';
import '../theme/fud_colors.dart';
import 'fud_route_service.dart';

enum CampusMapLayerStyle {
  street,
  satellite,
}

enum CampusRoutePhase {
  none,
  approachingPickup,
  inProgressTrip,
}

/// High-accuracy live GPS map for FUD Dutse and off-campus Nigeria areas:
/// - Street (OpenStreetMap) & Hybrid Satellite (Esri World Imagery + Road & Place Labels)
/// - Automatic live camera follow + blue GPS dot & meter-scale accuracy halo
/// - Admin-managed Campus & Off-Campus Zone polygons/circles + Place pins
/// - Live biker heading markers, demand hotspots, and recorded motion trail polylines
class FudCampusMap extends StatefulWidget {
  const FudCampusMap({
    super.key,
    this.initialCenter = fudCampusCenter,
    this.initialZoom = 15.5,
    this.initialLayer = CampusMapLayerStyle.street,
    this.zones = const [],
    this.places = const [],
    this.nearbyBikes = const [],
    this.candidateRiders = const [],
    this.selectedCandidateBikerId,
    this.onCandidateRiderSelected,
    this.demandZones = const [],
    this.motionTrail = const [],
    this.routePhase = CampusRoutePhase.none,
    this.showUserAsBike = false,
    this.pickupPoint,
    this.dropoffPoint,
    this.liveBikerLocation,
    this.userLocation,
    this.userAccuracyMeters,
    this.isLocatingUser = false,
    this.autoFollowUser = true,
    this.onRequestCurrentLocation,
    this.onPlaceSelected,
    this.onZoneSelected,
    this.onMapTap,
    this.mapController,
    this.showLayerToggle = true,
    this.showRecenterButton = true,
    this.useNetworkTiles = true,
  });

  /// Federal University Dutse (Ibrahim Aliyu Bypass, Jigawa State, Nigeria)
  static const LatLng fudCampusCenter = LatLng(11.7070, 9.3670);

  final LatLng initialCenter;
  final double initialZoom;
  final CampusMapLayerStyle initialLayer;
  final List<CampusZone> zones;
  final List<CampusPlace> places;
  final List<NearbyBikeMarker> nearbyBikes;
  final List<CandidateRider> candidateRiders;
  final String? selectedCandidateBikerId;
  final ValueChanged<CandidateRider>? onCandidateRiderSelected;
  final List<DemandZone> demandZones;
  final List<LatLng> motionTrail;
  final CampusRoutePhase routePhase;
  final bool showUserAsBike;
  final LatLng? pickupPoint;
  final LatLng? dropoffPoint;
  final LiveBikerLocation? liveBikerLocation;
  final LatLng? userLocation;
  final double? userAccuracyMeters;
  final bool isLocatingUser;
  final bool autoFollowUser;
  final VoidCallback? onRequestCurrentLocation;
  final ValueChanged<CampusPlace>? onPlaceSelected;
  final ValueChanged<CampusZone>? onZoneSelected;
  final ValueChanged<LatLng>? onMapTap;
  final MapController? mapController;
  final bool showLayerToggle;
  final bool showRecenterButton;
  final bool useNetworkTiles;

  @override
  State<FudCampusMap> createState() => _FudCampusMapState();
}

class _FudCampusMapState extends State<FudCampusMap> {
  late final MapController _controller;
  late CampusMapLayerStyle _layerStyle;
  bool _hasCenteredOnUser = false;
  bool _followingUser = true;
  bool _mapReady = false;
  List<LatLng> _directionRoute = const [];
  String? _lastRouteSignature;

  @override
  void initState() {
    super.initState();
    _controller = widget.mapController ?? MapController();
    _layerStyle = widget.initialLayer;
    _followingUser = widget.autoFollowUser;
    _syncDirectionRoute();
  }

  ({LatLng from, LatLng to})? _resolveRouteEndpoints() {
    final bikerPos = widget.liveBikerLocation != null
        ? LatLng(widget.liveBikerLocation!.lat, widget.liveBikerLocation!.lng)
        : (widget.showUserAsBike ? widget.userLocation : null);

    switch (widget.routePhase) {
      case CampusRoutePhase.approachingPickup:
        final from = bikerPos ?? widget.pickupPoint;
        final to = widget.pickupPoint;
        if (from == null || to == null) return null;
        return (from: from, to: to);
      case CampusRoutePhase.inProgressTrip:
        final from = bikerPos ?? widget.pickupPoint;
        final to = widget.dropoffPoint;
        if (from == null || to == null) return null;
        return (from: from, to: to);
      case CampusRoutePhase.none:
        return null;
    }
  }

  void _syncDirectionRoute() {
    final endpoints = _resolveRouteEndpoints();
    if (endpoints == null) {
      if (_directionRoute.isNotEmpty) {
        setState(() {
          _directionRoute = const [];
          _lastRouteSignature = null;
        });
      }
      return;
    }

    String q(double v) => (v * 2500).round().toString();
    final sig =
        '${widget.routePhase.name}:${q(endpoints.from.latitude)},${q(endpoints.from.longitude)}->${q(endpoints.to.latitude)},${q(endpoints.to.longitude)}';
    if (sig == _lastRouteSignature) return;
    _lastRouteSignature = sig;

    // Immediately show direct segment while OSRM road route resolves
    if (_directionRoute.isEmpty) {
      _directionRoute = [endpoints.from, endpoints.to];
    }

    unawaited(
      FudRouteService.fetchRoadRoute(
        endpoints.from,
        endpoints.to,
        allowNetwork: widget.useNetworkTiles,
      ).then((pts) {
        if (!mounted || _lastRouteSignature != sig) return;
        setState(() => _directionRoute = pts);
      }),
    );
  }

  double _bearingRadians(LatLng a, LatLng b) {
    final lat1 = a.latitude * math.pi / 180.0;
    final lat2 = b.latitude * math.pi / 180.0;
    final dLng = (b.longitude - a.longitude) * math.pi / 180.0;
    final y = math.sin(dLng) * math.cos(lat2);
    final x = math.cos(lat1) * math.sin(lat2) - math.sin(lat1) * math.cos(lat2) * math.cos(dLng);
    return math.atan2(y, x);
  }

  double _zoomForAccuracy(double? accuracyMeters) {
    if (accuracyMeters == null || accuracyMeters <= 60) return 16.8;
    if (accuracyMeters <= 300) return 15.2;
    if (accuracyMeters <= 1500) return 13.8;
    return 12.5;
  }

  List<Marker> _buildDirectionArrows() {
    if (_directionRoute.length < 2) return const [];
    final isApproaching = widget.routePhase == CampusRoutePhase.approachingPickup;
    final arrows = <Marker>[];
    for (final frac in const [0.28, 0.52, 0.76]) {
      final idx = ((_directionRoute.length - 1) * frac)
          .floor()
          .clamp(0, _directionRoute.length - 2);
      final a = _directionRoute[idx];
      final b = _directionRoute[idx + 1];
      if (a.latitude == b.latitude && a.longitude == b.longitude) continue;
      final mid = LatLng(
        (a.latitude + b.latitude) / 2,
        (a.longitude + b.longitude) / 2,
      );
      arrows.add(
        Marker(
          point: mid,
          width: 22,
          height: 22,
          child: Transform.rotate(
            angle: _bearingRadians(a, b),
            child: Container(
              decoration: BoxDecoration(
                color: isApproaching ? const Color(0xFFB45309) : const Color(0xFF0B5D1E),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 1.5),
              ),
              child: const Icon(Icons.navigation, size: 12, color: Colors.white),
            ),
          ),
        ),
      );
    }
    return arrows;
  }

  @override
  void didUpdateWidget(covariant FudCampusMap oldWidget) {
    super.didUpdateWidget(oldWidget);

    final nextUser = widget.userLocation;
    if (nextUser != null && _mapReady) {
      final userMoved = oldWidget.userLocation == null ||
          oldWidget.userLocation!.latitude != nextUser.latitude ||
          oldWidget.userLocation!.longitude != nextUser.longitude;

      if (!_hasCenteredOnUser) {
        _hasCenteredOnUser = true;
        _moveCameraSafely(nextUser, _zoomForAccuracy(widget.userAccuracyMeters));
      } else if (widget.autoFollowUser && _followingUser && userMoved) {
        final currentZoom = _controller.camera.zoom;
        final targetZoom = _zoomForAccuracy(widget.userAccuracyMeters);
        _moveCameraSafely(nextUser, currentZoom < 11.0 ? targetZoom : currentZoom);
      }
    }

    _syncDirectionRoute();
  }

  void _moveCameraSafely(LatLng target, double zoom) {
    try {
      _controller.move(target, zoom);
    } catch (_) {
      // Ignore if controller is not yet attached in headless widget tests
    }
  }

  void _recenter() {
    setState(() => _followingUser = true);
    widget.onRequestCurrentLocation?.call();

    final target = widget.userLocation ??
        widget.pickupPoint ??
        (widget.liveBikerLocation != null
            ? LatLng(widget.liveBikerLocation!.lat, widget.liveBikerLocation!.lng)
            : widget.initialCenter);
    _moveCameraSafely(target, _zoomForAccuracy(widget.userAccuracyMeters));
  }

  @override
  Widget build(BuildContext context) {
    final placeNamesLower = widget.places.map((p) => p.name.trim().toLowerCase()).toSet();

    final markers = <Marker>[
      // Admin-managed Circle/Polygon Zone center labels (so drawn areas appear even without Place pins)
      for (final zone in widget.zones)
        if (!placeNamesLower.contains(zone.name.trim().toLowerCase()))
          Marker(
            point: LatLng(zone.centerLat, zone.centerLng),
            width: 150,
            height: 36,
            alignment: Alignment.center,
            child: GestureDetector(
              onTap: widget.onZoneSelected == null ? null : () => widget.onZoneSelected!(zone),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: FudColors.surface,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: FudColors.primary, width: 1.2),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x1F10201A),
                      blurRadius: 6,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.map_outlined, size: 14, color: FudColors.primary),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        zone.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: FudColors.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

      // Admin-managed Campus & Off-Campus place pins
      for (final place in widget.places)
        Marker(
          point: LatLng(place.lat, place.lng),
          width: 140,
          height: 36,
          alignment: Alignment.center,
          child: GestureDetector(
            onTap: widget.onPlaceSelected == null ? null : () => widget.onPlaceSelected!(place),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: FudColors.surface,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: FudColors.outlineVariant),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x1F10201A),
                    blurRadius: 6,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.location_on, size: 14, color: FudColors.primary),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      place.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: FudColors.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

      // Selectable top-5 candidate riders (with live movement, rating & ETA)
      for (final rider in widget.candidateRiders)
        Marker(
          point: LatLng(rider.lat, rider.lng),
          width: 78,
          height: 44,
          alignment: Alignment.center,
          child: GestureDetector(
            onTap: widget.onCandidateRiderSelected == null
                ? null
                : () => widget.onCandidateRiderSelected!(rider),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                  decoration: BoxDecoration(
                    color: rider.bikerId == widget.selectedCandidateBikerId
                        ? FudColors.accent
                        : FudColors.primaryDark,
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: Colors.white, width: 1.2),
                  ),
                  child: Text(
                    '★${rider.ratingAvg.toStringAsFixed(1)} · ${rider.etaMinutes}m',
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                      color: rider.bikerId == widget.selectedCandidateBikerId
                          ? FudColors.onAccent
                          : Colors.white,
                    ),
                  ),
                ),
                Transform.rotate(
                  angle: rider.headingDeg * math.pi / 180.0,
                  child: Icon(
                    Icons.two_wheeler,
                    size: 18,
                    color: rider.bikerId == widget.selectedCandidateBikerId
                        ? FudColors.accent
                        : FudColors.primary,
                  ),
                ),
              ],
            ),
          ),
        ),

      // Nearby anonymized online bikes (hidden when detailed candidate riders are shown)
      if (widget.candidateRiders.isEmpty)
        for (final bike in widget.nearbyBikes)
        Marker(
          point: LatLng(bike.lat, bike.lng),
          width: 28,
          height: 28,
          child: Transform.rotate(
            angle: bike.headingDeg * math.pi / 180.0,
            child: Container(
              decoration: BoxDecoration(
                color: FudColors.onSurface,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: FudColors.surface, width: 1.5),
              ),
              child: const Icon(Icons.two_wheeler, size: 16, color: FudColors.accent),
            ),
          ),
        ),

      // Pickup / Passenger marker (Human head icon)
      if (widget.pickupPoint != null)
        Marker(
          point: widget.pickupPoint!,
          width: 36,
          height: 36,
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xFF1A73E8),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2.5),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x33000000),
                  blurRadius: 6,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: const Icon(Icons.face_rounded, size: 20, color: Colors.white),
          ),
        ),

      // Drop-off destination marker
      if (widget.dropoffPoint != null)
        Marker(
          point: widget.dropoffPoint!,
          width: 34,
          height: 34,
          child: Container(
            decoration: BoxDecoration(
              color: FudColors.primary,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2.5),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x33000000),
                  blurRadius: 6,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: const Icon(Icons.flag_rounded, size: 18, color: Colors.white),
          ),
        ),

      // Live User GPS Marker (Human head icon for student, Bike icon for biker)
      if (widget.userLocation != null)
        Marker(
          point: widget.userLocation!,
          width: 34,
          height: 34,
          child: Container(
            decoration: BoxDecoration(
              color: widget.showUserAsBike ? FudColors.primaryDark : const Color(0xFF1A73E8),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2.5),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x4D1A73E8),
                  blurRadius: 8,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: Icon(
              widget.showUserAsBike ? Icons.two_wheeler : Icons.face_rounded,
              size: 18,
              color: widget.showUserAsBike ? FudColors.accent : Colors.white,
            ),
          ),
        ),

      // Active matched biker marker (Bike icon)
      if (widget.liveBikerLocation != null)
        Marker(
          point: LatLng(widget.liveBikerLocation!.lat, widget.liveBikerLocation!.lng),
          width: 40,
          height: 40,
          child: Container(
            decoration: BoxDecoration(
              color: widget.routePhase == CampusRoutePhase.inProgressTrip
                  ? const Color(0xFF16A34A)
                  : const Color(0xFFF59E0B),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2.5),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x40000000),
                  blurRadius: 8,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: const Icon(Icons.two_wheeler, size: 22, color: Colors.white),
          ),
        ),

      // Marked directional arrows along the active road route (like Google Maps)
      ..._buildDirectionArrows(),
    ];

    final zonePolygons = <Polygon>[
      for (final zone in widget.zones)
        if (zone.polygon != null && zone.polygon!.length >= 3)
          Polygon(
            points: zone.polygon!.map((p) => LatLng(p.lat, p.lng)).toList(),
            color: FudColors.primary.withValues(alpha: 0.09),
            borderColor: FudColors.primary.withValues(alpha: 0.65),
            borderStrokeWidth: 1.5,
          ),
    ];

    final circles = <CircleMarker>[
      // Admin-marked circular Campus & Off-Campus zones (zones without a custom polygon)
      for (final zone in widget.zones)
        if (zone.polygon == null || zone.polygon!.length < 3)
          CircleMarker(
            point: LatLng(zone.centerLat, zone.centerLng),
            radius: zone.radiusMeters.toDouble(),
            useRadiusInMeter: true,
            color: FudColors.primary.withValues(alpha: 0.06),
            borderStrokeWidth: 1.2,
            borderColor: FudColors.primary.withValues(alpha: 0.45),
          ),
      for (final dz in widget.demandZones.where((d) => d.demandLevel != 'NORMAL'))
        CircleMarker(
          point: LatLng(dz.lat, dz.lng),
          radius: dz.demandLevel == 'HIGH' ? 160 : 110,
          useRadiusInMeter: true,
          color: (dz.demandLevel == 'HIGH' ? FudColors.accent : FudColors.warning)
              .withValues(alpha: 0.28),
          borderStrokeWidth: 1.5,
          borderColor: dz.demandLevel == 'HIGH' ? FudColors.accent : FudColors.warning,
        ),
      // Live GPS / coarse network accuracy halo around the user's real position (supports up to 5km)
      if (widget.userLocation != null)
        CircleMarker(
          point: widget.userLocation!,
          radius: (widget.userAccuracyMeters ?? 18.0).clamp(5.0, 5000.0),
          useRadiusInMeter: true,
          color: const Color(0xFF1A73E8).withValues(alpha: 0.14),
          borderStrokeWidth: 1.2,
          borderColor: const Color(0xFF1A73E8).withValues(alpha: 0.45),
        ),
    ];

    final isApproaching = widget.routePhase == CampusRoutePhase.approachingPickup;
    final polylines = <Polyline>[
      if (widget.motionTrail.length >= 2)
        Polyline(
          points: widget.motionTrail,
          strokeWidth: 4.0,
          color: FudColors.primary.withValues(alpha: 0.45),
        ),
      if (_directionRoute.length >= 2)
        Polyline(
          points: _directionRoute,
          strokeWidth: 6.0,
          color: isApproaching ? const Color(0xFFF59E0B) : const Color(0xFF16A34A),
          borderStrokeWidth: 2.5,
          borderColor: isApproaching ? const Color(0xFFB45309) : const Color(0xFF0B5D1E),
        ),
    ];

    final startCenter = widget.userLocation ?? widget.initialCenter;
    final startZoom = widget.userLocation != null
        ? _zoomForAccuracy(widget.userAccuracyMeters)
        : widget.initialZoom;

    return Stack(
      children: [
        ColoredBox(
          color: FudColors.surfaceVariant,
          child: FlutterMap(
            mapController: _controller,
            options: MapOptions(
              initialCenter: startCenter,
              initialZoom: startZoom,
              // Free zoom across Dutse, Jigawa, and all of Nigeria (3.0 to 20.0)
              minZoom: 3.0,
              maxZoom: 20.0,
              onMapReady: () {
                _mapReady = true;
                if (widget.userLocation != null && !_hasCenteredOnUser) {
                  _hasCenteredOnUser = true;
                  _moveCameraSafely(
                    widget.userLocation!,
                    _zoomForAccuracy(widget.userAccuracyMeters),
                  );
                }
              },
              onPositionChanged: (_, hasGesture) {
                if (hasGesture && _followingUser) {
                  setState(() => _followingUser = false);
                }
              },
              onTap: widget.onMapTap == null ? null : (_, latLng) => widget.onMapTap!(latLng),
            ),
            children: [
              if (widget.useNetworkTiles && _layerStyle == CampusMapLayerStyle.street)
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'ng.edu.fud.bike',
                  maxNativeZoom: 19,
                  maxZoom: 20,
                ),
              if (widget.useNetworkTiles && _layerStyle == CampusMapLayerStyle.satellite) ...[
                TileLayer(
                  urlTemplate:
                      'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}',
                  userAgentPackageName: 'ng.edu.fud.bike',
                  maxNativeZoom: 18,
                  maxZoom: 20,
                ),
                // Hybrid road lines & Nigerian city/street/landmark labels over Satellite imagery
                TileLayer(
                  urlTemplate:
                      'https://services.arcgisonline.com/ArcGIS/rest/services/Reference/World_Transportation/MapServer/tile/{z}/{y}/{x}',
                  userAgentPackageName: 'ng.edu.fud.bike',
                  maxNativeZoom: 18,
                  maxZoom: 20,
                ),
                TileLayer(
                  urlTemplate:
                      'https://services.arcgisonline.com/ArcGIS/rest/services/Reference/World_Boundaries_and_Places/MapServer/tile/{z}/{y}/{x}',
                  userAgentPackageName: 'ng.edu.fud.bike',
                  maxNativeZoom: 18,
                  maxZoom: 20,
                ),
              ],
              if (zonePolygons.isNotEmpty) PolygonLayer(polygons: zonePolygons),
              if (circles.isNotEmpty) CircleLayer(circles: circles),
              if (polylines.isNotEmpty) PolylineLayer(polylines: polylines),
              MarkerLayer(markers: markers),
            ],
          ),
        ),
        if (widget.showLayerToggle || widget.showRecenterButton)
          Positioned(
            right: 12,
            bottom: 12,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.showLayerToggle)
                  _MapControlButton(
                    tooltip: _layerStyle == CampusMapLayerStyle.street
                        ? 'Switch to Satellite + Labels'
                        : 'Switch to Street map',
                    icon: _layerStyle == CampusMapLayerStyle.street
                        ? Icons.satellite_alt
                        : Icons.map,
                    onPressed: () {
                      setState(() {
                        _layerStyle = _layerStyle == CampusMapLayerStyle.street
                            ? CampusMapLayerStyle.satellite
                            : CampusMapLayerStyle.street;
                      });
                    },
                  ),
                if (widget.showLayerToggle && widget.showRecenterButton)
                  const SizedBox(height: 8),
                if (widget.showRecenterButton)
                  _MapControlButton(
                    tooltip: 'Center on my live GPS location',
                    icon: Icons.my_location,
                    isActive: _followingUser && widget.userLocation != null,
                    isLoading: widget.isLocatingUser,
                    onPressed: _recenter,
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _MapControlButton extends StatelessWidget {
  const _MapControlButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
    this.isActive = false,
    this.isLoading = false,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;
  final bool isActive;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: FudColors.surface,
      borderRadius: BorderRadius.circular(6),
      elevation: 2,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(6),
        child: Tooltip(
          message: tooltip,
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: isActive ? const Color(0xFF1A73E8) : FudColors.outlineVariant,
              ),
            ),
            child: isLoading
                ? const Padding(
                    padding: EdgeInsets.all(10),
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Color(0xFF1A73E8),
                    ),
                  )
                : Icon(
                    icon,
                    size: 20,
                    color: isActive ? const Color(0xFF1A73E8) : FudColors.onSurface,
                  ),
          ),
        ),
      ),
    );
  }
}
