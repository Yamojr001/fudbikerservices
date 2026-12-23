import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../models/models.dart';
import '../theme/fud_colors.dart';

enum CampusMapLayerStyle {
  street,
  satellite,
}

/// High-accuracy FUD Dutse & off-campus map supporting Street (OSM) & Satellite (Esri World Imagery)
/// layers up to zoom 20, Admin-managed Campus & Off-Campus Zone polygons/circles, Place pins,
/// live biker heading markers, demand hotspots, and recorded motion trail polylines.
class FudCampusMap extends StatefulWidget {
  const FudCampusMap({
    super.key,
    this.initialCenter = fudCampusCenter,
    this.initialZoom = 15.5,
    this.initialLayer = CampusMapLayerStyle.street,
    this.zones = const [],
    this.places = const [],
    this.nearbyBikes = const [],
    this.demandZones = const [],
    this.motionTrail = const [],
    this.pickupPoint,
    this.dropoffPoint,
    this.liveBikerLocation,
    this.userLocation,
    this.onPlaceSelected,
    this.onMapTap,
    this.mapController,
    this.showLayerToggle = true,
    this.showRecenterButton = true,
    this.useNetworkTiles = true,
  });

  /// Federal University Dutse (Ibrahim Aliyu Bypass, Jigawa State)
  static const LatLng fudCampusCenter = LatLng(11.7070, 9.3670);

  final LatLng initialCenter;
  final double initialZoom;
  final CampusMapLayerStyle initialLayer;
  final List<CampusZone> zones;
  final List<CampusPlace> places;
  final List<NearbyBikeMarker> nearbyBikes;
  final List<DemandZone> demandZones;
  final List<LatLng> motionTrail;
  final LatLng? pickupPoint;
  final LatLng? dropoffPoint;
  final LiveBikerLocation? liveBikerLocation;
  final LatLng? userLocation;
  final ValueChanged<CampusPlace>? onPlaceSelected;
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

  @override
  void initState() {
    super.initState();
    _controller = widget.mapController ?? MapController();
    _layerStyle = widget.initialLayer;
  }

  void _recenter() {
    final target = widget.userLocation ??
        widget.pickupPoint ??
        (widget.liveBikerLocation != null
            ? LatLng(widget.liveBikerLocation!.lat, widget.liveBikerLocation!.lng)
            : widget.initialCenter);
    _controller.move(target, 17.0);
  }

  @override
  Widget build(BuildContext context) {
    final markers = <Marker>[
      // Admin-managed FUD campus place pins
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

      // Nearby anonymized online bikes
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

      // Pickup marker
      if (widget.pickupPoint != null)
        Marker(
          point: widget.pickupPoint!,
          width: 28,
          height: 28,
          child: Container(
            decoration: BoxDecoration(
              color: FudColors.primary.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            padding: const EdgeInsets.all(6),
            child: Container(
              decoration: BoxDecoration(
                color: FudColors.primary,
                shape: BoxShape.circle,
                border: Border.all(color: FudColors.surface, width: 2.5),
              ),
            ),
          ),
        ),

      // Drop-off marker
      if (widget.dropoffPoint != null)
        Marker(
          point: widget.dropoffPoint!,
          width: 32,
          height: 32,
          child: const Icon(Icons.location_on, size: 30, color: FudColors.accent),
        ),

      // Active matched biker marker with live heading rotation
      if (widget.liveBikerLocation != null)
        Marker(
          point: LatLng(widget.liveBikerLocation!.lat, widget.liveBikerLocation!.lng),
          width: 36,
          height: 36,
          child: Transform.rotate(
            angle: widget.liveBikerLocation!.headingDeg * math.pi / 180.0,
            child: Container(
              decoration: BoxDecoration(
                color: FudColors.accent,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: FudColors.onAccent, width: 2),
              ),
              child: const Icon(Icons.navigation, size: 20, color: FudColors.onAccent),
            ),
          ),
        ),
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
    ];

    final polylines = <Polyline>[
      if (widget.motionTrail.length >= 2)
        Polyline(
          points: widget.motionTrail,
          strokeWidth: 4.5,
          color: FudColors.primary,
        ),
    ];

    return Stack(
      children: [
        ColoredBox(
          color: FudColors.surfaceVariant,
          child: FlutterMap(
            mapController: _controller,
            options: MapOptions(
              initialCenter: widget.initialCenter,
              initialZoom: widget.initialZoom,
              // minZoom 10.5 allows seamless panning between FUD Campus and Dutse off-campus residences
              minZoom: 10.5,
              maxZoom: 20.0,
              onTap: widget.onMapTap == null ? null : (_, latLng) => widget.onMapTap!(latLng),
            ),
            children: [
              if (widget.useNetworkTiles)
                TileLayer(
                  urlTemplate: _layerStyle == CampusMapLayerStyle.satellite
                      ? 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}'
                      : 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'ng.edu.fud.bike',
                  maxNativeZoom: _layerStyle == CampusMapLayerStyle.satellite ? 18 : 19,
                  maxZoom: 20,
                ),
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
                        ? 'Switch to Satellite view'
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
                if (widget.showLayerToggle && widget.showRecenterButton) const SizedBox(height: 8),
                if (widget.showRecenterButton)
                  _MapControlButton(
                    tooltip: 'Center map on location',
                    icon: Icons.my_location,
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
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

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
              border: Border.all(color: FudColors.outlineVariant),
            ),
            child: Icon(icon, size: 20, color: FudColors.onSurface),
          ),
        ),
      ),
    );
  }
}
