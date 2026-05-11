import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

class SafeRouteScreen extends StatefulWidget {
  const SafeRouteScreen({super.key});

  @override
  State<SafeRouteScreen> createState() => _SafeRouteScreenState();
}
bool isRouteRisky = false;
class _SafeRouteScreenState extends State<SafeRouteScreen> {
  LatLng? currentLocation;
  StreamSubscription<Position>? positionStream;
  List<LatLng> routePoints = [];
  final TextEditingController sourceController = TextEditingController();
  final TextEditingController destinationController = TextEditingController();
  final MapController mapController = MapController();
  // 🔴 TEMP TEST ZONES (we will modify later)
  final List<Map<String, dynamic>> redZones = [
  {
    "name": "Risky Area 1",
    "center": const LatLng(27.9613269, 76.402881),
    "radius": 10.0,
  },
  {
    "name": "Risky Area 2",
    "center": const LatLng(27.9621000, 76.4035000),
    "radius": 10.0,
  },
  {
    "name": "Risky Area 3",
    "center": const LatLng(27.9608000, 76.4019000),
    "radius": 10.0,
  },
];

  @override
  void initState() {
    super.initState();
    _initLocation()
    ;
  }

  Future<void> _initLocation() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return;

    LocationPermission permission = await Geolocator.requestPermission();
    if (permission == LocationPermission.denied) return;

    positionStream =
        Geolocator.getPositionStream().listen((Position position) {

      final userLatLng =
          LatLng(position.latitude, position.longitude);

      setState(() {
        currentLocation = userLatLng;
      });

      _checkRedZone(userLatLng);
    });
  }
  Future<LatLng?> geocodeAddress(String address) async {
    final url =
        "https://nominatim.openstreetmap.org/search?q=$address"
        "&format=json"
        "&limit=1"
        "&countrycodes=in";

    final response = await http.get(
      Uri.parse(url),
      headers: {
        "User-Agent": "deadrop-app"
      },
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);

      if (data.isNotEmpty) {
        final lat = double.parse(data[0]['lat']);
        final lon = double.parse(data[0]['lon']);
        return LatLng(lat, lon);
      }
    }

    return null;
  }
  
  bool isInsideRedZone = false;

  Future<void> fetchRoute(LatLng start, LatLng end) async {

    final url =
        "https://router.project-osrm.org/route/v1/foot/"
        "${start.longitude},${start.latitude};"
        "${end.longitude},${end.latitude}"
        "?overview=full&geometries=geojson";

    final response = await http.get(Uri.parse(url));

    print("Status: ${response.statusCode}");
    print(response.body);

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);

      final coords =
          data['routes'][0]['geometry']['coordinates'];

      List<LatLng> tempRoute = [];

      for (var point in coords) {
        tempRoute.add(LatLng(point[1], point[0]));
      }

      if (tempRoute.isNotEmpty) {
        setState(() {
          routePoints = tempRoute;
        });

        final bounds = LatLngBounds.fromPoints(tempRoute);
        mapController.fitBounds(
          bounds,
          options: const FitBoundsOptions(
            padding: EdgeInsets.all(50),
          ),
        );
      }
    } else {
      print("Routing failed");
    }
  }

  void _checkRedZone(LatLng userLocation) {
    const Distance distance = Distance();

    bool insideAnyZone = false;

    for (var zone in redZones) {
      double meters = distance(userLocation, zone["center"]);

      if (meters <= zone["radius"]) {
        insideAnyZone = true;

        if (!isInsideRedZone) {
          isInsideRedZone = true;
          _showAlert(zone["name"]);
        }
        break;
      }
    }

    if (!insideAnyZone) {
      isInsideRedZone = false;
    }
  }

  void _showAlert(String zoneName) {
    if (!mounted) return;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("⚠ RED ZONE ALERT"),
        content: Text("You have entered $zoneName."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("OK"),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    positionStream?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (currentLocation == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
  

  ElevatedButton(
    onPressed: () {
      print("Test Route Button Pressed");
      if (currentLocation != null) {
        final destination = LatLng(
          currentLocation!.latitude + 0.005,
          currentLocation!.longitude + 0.005,
        );

        fetchRoute(currentLocation!, destination);
      }
    },
    child: const Text("Test Route"),
  );

  CircleLayer(
    circles: [
      CircleMarker(
        point: currentLocation!,
        radius: 20,
        useRadiusInMeter: true,
        color: Colors.blue.withOpacity(0.1),
        borderColor: Colors.blue,
        borderStrokeWidth: 1,
      ),
    ],
  );
    return Scaffold(
      appBar: AppBar(title: const Text("Safe Route")),
      body: Column(
        children: [

          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Column(
            children: [

              TextField(
                controller: sourceController,
                decoration: const InputDecoration(
                  labelText: "Source",
                  filled: true,
                ),
              ),

              const SizedBox(height: 8),

              TextField(
                controller: destinationController,
                decoration: const InputDecoration(
                  labelText: "Destination",
                  filled: true,
                ),
              ),

          const SizedBox(height: 8),

          ElevatedButton(
            onPressed: () async {

              final source = await geocodeAddress(sourceController.text);
              final destination = await geocodeAddress(destinationController.text);

              if (source != null && destination != null) {
                fetchRoute(source, destination);
              } else {
                print("Geocoding failed");
              }

            },
            child: const Text("Find Route"),
          ),
        ],
      ),
    ),
    if (routePoints.isNotEmpty)
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(10),
        color: isRouteRisky ? Colors.red : Colors.green,
        child: Text(
          isRouteRisky
              ? "⚠ This route passes through high-risk areas"
              : "✅ This route appears safe",
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white),
        ),
      ),  
      // ✅ MAP
        Expanded(
          child: FlutterMap(
            mapController: mapController,
            options: MapOptions(
              initialCenter: currentLocation!,
              initialZoom: 17.5,
            ),
            children: [
              
              TileLayer(
                urlTemplate:
                    "https://{s}.basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}{r}.png",
                subdomains: const ['a', 'b', 'c', 'd'],
                userAgentPackageName: 'com.example.deadrop',
              ),

              if (routePoints.isNotEmpty)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: routePoints,
                      strokeWidth: 8,
                      color: Colors.black.withOpacity(0.3),
                    ),
                    Polyline(
                      points: routePoints,
                      strokeWidth: 5,
                      color: isRouteRisky ? Colors.red : Colors.green,
                    ) ,
                  ], 
                ),

              MarkerLayer(
                markers: redZones.map((zone) {
                  return Marker(
                    point: zone["center"],
                    width: 40,
                    height: 40,
                    child: const Icon(
                      Icons.warning,
                      color: Colors.red,
                      size: 28,
                    ),
                  );
                }).toList(),
              ),

              MarkerLayer(
                markers: [
                  Marker(
                    point: currentLocation!,
                    width: 40,
                    height: 40,
                    child: const Icon(Icons.my_location,
                        color: Colors.blue, size: 35),
                  ),
                ],
              ),
              CircleLayer(
                circles: [
                  CircleMarker(
                    point: currentLocation!,
                    radius: 20,
                    useRadiusInMeter: true,
                    color: Colors.blue.withOpacity(0.1),
                    borderColor: Colors.blue,
                    borderStrokeWidth: 1,
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  );
  }
}