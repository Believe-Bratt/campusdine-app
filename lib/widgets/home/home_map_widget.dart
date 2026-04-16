import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../models/vendor.dart';

class HomeMapWidget extends StatelessWidget {
  final MapController mapController;
  final LatLng currentCenter;
  final List<Marker> markers;
  final Function(Vendor) onVendorSelected;

  const HomeMapWidget({
    super.key,
    required this.mapController,
    required this.currentCenter,
    required this.markers,
    required this.onVendorSelected,
  });

  @override
  Widget build(BuildContext context) {
    return FlutterMap(
      mapController: mapController,
      options: MapOptions(
        center: currentCenter,
        zoom: 15.0,
        maxZoom: 18.0,
        minZoom: 13.0,
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.campus_dine.app',
        ),
        MarkerLayer(markers: markers),
      ],
    );
  }
}
