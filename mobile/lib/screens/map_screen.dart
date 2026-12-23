import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as maps;
import 'package:app_pfe/services/station_service.dart';
import 'package:app_pfe/services/location_service.dart';
import 'package:app_pfe/models/stations.dart';
import 'package:app_pfe/widgets/mainnavigator.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class MapScreen extends StatefulWidget {
  final maps.LatLng? initialStationPosition;

  const MapScreen({super.key, this.initialStationPosition});

  @override
  _MapScreenState createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen>
    with SingleTickerProviderStateMixin {
  maps.GoogleMapController? _mapController;
  final Set<maps.Marker> _markers = {};
  final Set<maps.Polyline> _polylines = {};
  bool _isLoading = true;
  late TabController _tabController;
  final StationService _stationService = StationService();
  final LocationService _locationService = LocationService();
  List<Station> _stations = [];

  // Nouveaux états pour la gestion de la position actuelle
  maps.LatLng? _currentLocation;
  bool _showCurrentLocation = false;
  static const maps.LatLng _defaultLocation = maps.LatLng(33.8881, 10.0975);
  maps.LatLng _currentPosition = _defaultLocation;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _initializeMap();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _mapController?.dispose();
    super.dispose();
  }

  Future<void> _initializeMap() async {
    setState(() => _isLoading = true);

    try {
      // Obtenir la position actuelle
      final position = await _locationService.getCurrentPosition();
      if (position != null) {
        setState(() {
          // Convertir Position en maps.LatLng
          _currentLocation = maps.LatLng(position.latitude, position.longitude);
          _currentPosition = _currentLocation!;
          _showCurrentLocation = true;
        });
      }

      // Charger les stations
      await _fetchStations();

      // Si une position de station initiale est fournie, afficher l'itinéraire
      if (widget.initialStationPosition != null && _currentLocation != null) {
        print('Affichage de l\'itinéraire vers la station...');
        _displayRouteToStation(widget.initialStationPosition!);
      } else if (widget.initialStationPosition != null) {
        // Si la position de la station est fournie mais pas la position actuelle, centrer sur la station
        setState(() {
          _currentPosition = widget.initialStationPosition!;
          _markers
              .clear(); // Optionnel: Supprimer les marqueurs existants pour ne montrer que la destination
          // Ajouter un marqueur pour la station de destination
          _markers.add(
            maps.Marker(
              markerId: maps.MarkerId(widget.initialStationPosition
                  .toString()), // Utiliser un ID unique
              position: widget.initialStationPosition!,
              icon: maps.BitmapDescriptor.defaultMarkerWithHue(maps
                  .BitmapDescriptor
                  .hueGreen), // Marqueur vert pour la destination
              infoWindow: const maps.InfoWindow(
                  title: 'Destination'), // InfoWindow simple
            ),
          );
        });
        // Animer la caméra pour centrer sur la station
        if (_mapController != null) {
          _mapController!.animateCamera(
            maps.CameraUpdate.newLatLngZoom(widget.initialStationPosition!, 14),
          );
        }
      } else if (_currentLocation != null) {
        // Si la position actuelle est disponible mais pas de station initiale, centrer sur la position actuelle
        setState(() {
          _currentPosition = _currentLocation!;
        });
        if (_mapController != null) {
          _mapController!.animateCamera(
            maps.CameraUpdate.newLatLngZoom(_currentLocation!, 14),
          );
        }
      }

      // Si ni station initiale ni position actuelle, rester sur la position par défaut et ajouter les marqueurs de station
      if (widget.initialStationPosition == null && _currentLocation == null) {
        _addStationMarkers(); // Ajouter les marqueurs de station par défaut
        // La caméra reste sur la position par défaut
      }

      setState(() => _isLoading = false);
    } catch (e) {
      print('Erreur initialisation carte: $e');
      setState(() => _isLoading = false);
      _showError('Erreur lors du chargement de la carte.');
    }
  }

  Future<void> _fetchStations() async {
    try {
      final stations = await _stationService.getStations();
      setState(() {
        _stations = stations.where((s) => s.coordonnees != null).toList();
      });
      _addStationMarkers();
      setState(() => _isLoading = false);
    } catch (e) {
      print('Erreur chargement stations: $e');
      setState(() => _isLoading = false);
      _showError('Erreur chargement stations');
    }
  }

  void _addStationMarkers() {
    _markers.clear();

    // Ajouter marqueur position actuelle (bleu)
    if (_currentLocation != null && _showCurrentLocation) {
      _markers.add(
        maps.Marker(
          markerId: const maps.MarkerId('currentLocation'),
          position: _currentLocation!,
          icon: maps.BitmapDescriptor.defaultMarkerWithHue(
              maps.BitmapDescriptor.hueBlue),
          infoWindow: const maps.InfoWindow(title: 'Ma position'),
        ),
      );
    }

    // Ajouter marqueurs stations (rouges)
    for (var station in _stations) {
      final coordinates = station.coordonnees;
      if (coordinates != null) {
        final position =
            maps.LatLng(coordinates.latitude, coordinates.longitude);

        _markers.add(
          maps.Marker(
            markerId: maps.MarkerId(station.id),
            position: position,
            infoWindow: maps.InfoWindow(
              title: station.nom,
              snippet: '${station.code} - ${station.adresse}',
            ),
            icon: maps.BitmapDescriptor.defaultMarkerWithHue(
              maps.BitmapDescriptor.hueRed,
            ),
          ),
        );
      }
    }

    // Ajuster la caméra pour montrer tous les marqueurs
    if (_markers.isNotEmpty && _mapController != null) {
      final bounds = _boundsFromLatLngList(
        _markers.map((m) => m.position).toList(),
      );
      _mapController!
          .animateCamera(maps.CameraUpdate.newLatLngBounds(bounds, 50));
    }
  }

  maps.LatLngBounds _boundsFromLatLngList(List<maps.LatLng> list) {
    double? x0, x1, y0, y1;
    for (maps.LatLng latLng in list) {
      if (x0 == null) {
        x0 = x1 = latLng.latitude;
        y0 = y1 = latLng.longitude;
      } else {
        if (latLng.latitude > x1!) x1 = latLng.latitude;
        if (latLng.latitude < x0) x0 = latLng.latitude;
        if (latLng.longitude > y1!) y1 = latLng.longitude;
        if (latLng.longitude < y0!) y0 = latLng.longitude;
      }
    }
    return maps.LatLngBounds(
      northeast: maps.LatLng(x1!, y1!),
      southwest: maps.LatLng(x0!, y0!),
    );
  }

  void _centerOnCurrentLocation() async {
    final position = await _locationService.getCurrentPosition();
    if (position != null && _mapController != null) {
      // Convertir Position en maps.LatLng
      final newLocation = maps.LatLng(position.latitude, position.longitude);
      setState(() {
        _currentLocation = newLocation;
        _showCurrentLocation = true;
      });
      _addStationMarkers(); // Rafraîchir les marqueurs, y compris la position actuelle
      _mapController!.animateCamera(
        maps.CameraUpdate.newLatLngZoom(newLocation, 14),
      );
      // Si une station de destination est déjà définie, redessiner l'itinéraire vers celle-ci
      if (widget.initialStationPosition != null) {
        _displayRouteToStation(widget.initialStationPosition!);
      }
    }
  }

  // Nouvelle méthode pour afficher l'itinéraire vers une station
  Future<void> _displayRouteToStation(maps.LatLng destination) async {
    if (_currentLocation == null) {
      print(
          'Impossible d\'afficher l\'itinéraire : position actuelle non disponible.');
      _showError('Impossible d\'obtenir votre position pour l\'itinéraire.');
      return;
    }

    setState(() => _isLoading = true);

    try {
      // Obtenir les points de l'itinéraire de la position actuelle à la destination
      final routePoints = await _getDirections(_currentLocation!, destination);

      setState(() {
        _polylines.clear(); // Supprimer les anciens itinéraires
        _polylines.add(
          maps.Polyline(
            polylineId: const maps.PolylineId('route_to_station'),
            points: routePoints,
            color: Colors.blue, // Couleur de l'itinéraire
            width: 5,
          ),
        );

        // Mettre à jour les marqueurs : position actuelle et destination
        _markers.clear();
        if (_currentLocation != null) {
          _markers.add(
            maps.Marker(
              markerId: const maps.MarkerId('currentLocation'),
              position: _currentLocation!,
              icon: maps.BitmapDescriptor.defaultMarkerWithHue(maps
                  .BitmapDescriptor
                  .hueBlue), // Marqueur bleu pour la position actuelle
              infoWindow: const maps.InfoWindow(title: 'Ma position'),
            ),
          );
        }
        _markers.add(
          maps.Marker(
            markerId: maps.MarkerId(
                destination.toString()), // ID basé sur la destination
            position: destination,
            icon: maps.BitmapDescriptor.defaultMarkerWithHue(maps
                .BitmapDescriptor
                .hueGreen), // Marqueur vert pour la destination
            infoWindow: const maps.InfoWindow(
                title: 'Destination'), // InfoWindow simple
          ),
        );

        _isLoading = false;
      });

      // Ajuster la caméra pour montrer tout l'itinéraire
      if (routePoints.isNotEmpty && _mapController != null) {
        final bounds = _boundsFromLatLngList([_currentLocation!, destination]);
        _mapController!.animateCamera(
          maps.CameraUpdate.newLatLngBounds(bounds, 50), // Padding de 50
        );
      }

      print('✅ Itinéraire vers la station affiché.');
    } catch (e) {
      print('🚨 Erreur lors de l\'affichage de l\'itinéraire: $e');
      setState(() => _isLoading = false);
      _showError('Erreur lors du calcul de l\'itinéraire.');
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  void _navigateToMainNavigator(int index) {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (context) => MainNavigator(initialIndex: index),
      ),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Carte Google Maps
          maps.GoogleMap(
            initialCameraPosition: maps.CameraPosition(
              target: _currentPosition,
              zoom: 14.0,
            ),
            onMapCreated: (maps.GoogleMapController controller) {
              setState(() => _mapController = controller);
            },
            markers: _markers,
            polylines: _polylines,
            myLocationEnabled: true,
            myLocationButtonEnabled: false,
            zoomControlsEnabled: true,
            onTap: (maps.LatLng position) {
              // Masquer les infoWindows si nécessaire
            },
          ),

          // Indicateur de chargement
          if (_isLoading) const Center(child: CircularProgressIndicator()),

          // Nouvelle structure pour la barre de recherche et les boutons de navigation
          Positioned(
            top: 0.0, // Positionné au maximum en haut de l'écran
            left: 16, // Aligner avec le contenu principal
            right: 16, // Aligner avec le contenu principal
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Bouton retour (directement dans la Positioned)
                Container(
                  decoration: BoxDecoration(
                    color:
                        Colors.white.withOpacity(0.8), // Fond semi-transparent
                    shape: BoxShape.circle,
                    boxShadow: [
                      // Ombre légère
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: IconButton(
                    icon: const Icon(
                      Icons.arrow_back_ios,
                      color: Color(0xFF4A61DD),
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                ),

                const SizedBox(height: 16), // Espacement

                // Cadre unique pour la barre de recherche et les boutons de navigation
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white, // Fond blanc
                    borderRadius: BorderRadius.circular(12), // Coins arrondis
                    boxShadow: [
                      // Ombre plus prononcée
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      // Barre de recherche
                      Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 4), // Padding interne
                        child: Row(
                          children: [
                            const Icon(
                              Icons.search,
                              color: Color(0xFF4A61DD),
                              size: 22,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextField(
                                decoration: InputDecoration(
                                  hintText: 'Stations, Routes, Services...',
                                  hintStyle: TextStyle(
                                    color: Colors.grey[400],
                                    fontSize: 15,
                                  ),
                                  border: InputBorder.none,
                                  contentPadding: const EdgeInsets.symmetric(
                                      vertical: 15), // Ajuster si nécessaire
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Séparateur
                      const Divider(
                          height: 1, color: Colors.grey), // Ligne séparatrice

                      // Boutons de navigation (Liste et Map)
                      Row(
                        children: [
                          // Bouton Liste des stations
                          Expanded(
                            child: InkWell(
                              onTap: () => Navigator.pop(
                                  context), // Retourne à ScheduleScreen
                              child: Container(
                                height: 45, // Hauteur fixée
                                decoration: BoxDecoration(
                                  // Pas de couleur de fond ici, gérée par le parent InkWell
                                  borderRadius: BorderRadius.circular(
                                      12), // Coins arrondis
                                ),
                                child: const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.directions_bus_outlined,
                                      color: Colors.grey,
                                      size: 20,
                                    ),
                                    SizedBox(width: 8),
                                    Text(
                                      'Liste des stations',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w500,
                                        color: Colors.grey,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),

                          // Bouton Ouvrir Map (actif)
                          Expanded(
                            child: InkWell(
                              onTap:
                                  () {}, // Déjà sur cette page, désactiver le onTap ou laisser vide
                              child: Container(
                                height: 45, // Hauteur fixée
                                decoration: BoxDecoration(
                                  color: const Color(
                                      0xFF4A61DD), // Couleur de fond pour l'onglet actif
                                  borderRadius: BorderRadius.circular(
                                      12), // Coins arrondis
                                ),
                                child: const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.place_outlined,
                                      color: Colors.white,
                                      size: 20,
                                    ),
                                    SizedBox(width: 8),
                                    Text(
                                      'Ouvrir Map',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w500,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Bouton de localisation
          Positioned(
            bottom: 100,
            right: 16,
            child: FloatingActionButton(
              backgroundColor: Colors.white,
              foregroundColor: const Color(0xFF4A61DD),
              onPressed: _centerOnCurrentLocation,
              child: const Icon(Icons.my_location),
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black12,
              blurRadius: 5,
              spreadRadius: 1,
              offset: Offset(0, -2),
            ),
          ],
        ),
        height: 60 + MediaQuery.of(context).padding.bottom,
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).padding.bottom),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _buildNavItem(0, "images/home.png", "Accueil", iconSize: 30),
            _buildNavItem(
              1,
              "images/horaires.png",
              "Horaires",
              iconSize: 40,
              isSelected: true,
            ),
            _buildNavItem(2, "images/ticket.png", "Tickets"),
            _buildNavIconItem(3, Icons.person, "Compte"),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem(
    int index,
    String imagePath,
    String label, {
    double iconSize = 30,
    bool isSelected = false,
  }) {
    return GestureDetector(
      onTap: () => _navigateToMainNavigator(index),
      child: Container(
        width: 70,
        color: Colors.transparent,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(
              imagePath,
              width: iconSize,
              height: iconSize,
              color: isSelected ? const Color(0xFF1B0A9D) : Colors.black,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? const Color(0xFF1B0A9D) : Colors.black,
                fontSize: 11.5,
                fontWeight: isSelected ? FontWeight.w500 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavIconItem(
    int index,
    IconData icon,
    String label, {
    bool isSelected = false,
  }) {
    return GestureDetector(
      onTap: () => _navigateToMainNavigator(index),
      child: Container(
        width: 70,
        color: Colors.transparent,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 35,
              color: isSelected ? const Color(0xFF1B0A9D) : Colors.black,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? const Color(0xFF1B0A9D) : Colors.black,
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w500 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Méthode pour obtenir les directions depuis l'API Google Maps (copiée depuis station_details_screen.dart)
  Future<List<maps.LatLng>> _getDirections(
      maps.LatLng start, maps.LatLng end) async {
    try {
      // NOTE: La clé API est exposée ici pour l'exemple. Dans une application de production,
      // elle devrait être gérée de manière plus sécurisée (par exemple, via des variables d'environnement ou un backend).
      final String url = 'https://maps.googleapis.com/maps/api/directions/json'
          '?origin=${start.latitude},${start.longitude}'
          '&destination=${end.latitude},${end.longitude}'
          '&mode=driving' // On utilise le mode conduite car l'API Transit est plus complexe
          '&key=VOTRE_CLE_GOOGLE_MAPS'; // Clé API Google Maps

      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['status'] == 'OK') {
          final List<maps.LatLng> points = [];
          final List<dynamic> steps = data['routes'][0]['legs'][0]['steps'];

          for (var step in steps) {
            final String polyline = step['polyline']['points'];
            points.addAll(_decodePolyline(polyline));
          }

          return points;
        }
      } else {
        print('Erreur API Google Directions - Statut: ${response.statusCode}');
        print('Corps de la réponse: ${response.body}');
      }
    } catch (e) {
      print('Erreur lors de la récupération des directions: $e');
    }

    // En cas d'erreur ou si l'API ne renvoie pas de résultat valide, retourner une ligne droite
    print(
        '⚠️ Impossible d\'obtenir l\'itinéraire de Google Directions. Tracé d\'une ligne droite.');
    return [start, end];
  }

  // Méthode pour décoder la chaîne polyline de Google Maps (copiée depuis station_details_screen.dart)
  List<maps.LatLng> _decodePolyline(String encoded) {
    List<maps.LatLng> poly = [];
    int index = 0, len = encoded.length;
    int lat = 0, lng = 0;

    while (index < len) {
      int b, shift = 0, result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1F) << shift;
        shift += 5;
      } while (b >= 0x20);
      int dlat = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lat += dlat;

      shift = 0;
      result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1F) << shift;
        shift += 5;
      } while (b >= 0x20);
      int dlng = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lng += dlng;

      final p = maps.LatLng(lat / 1E5, lng / 1E5);
      poly.add(p);
    }
    return poly;
  }

  // Méthode optionnelle pour ajouter des polylignes entre les stations
  void _addStationRoutes() {
    _polylines.clear();

    if (_stations.length > 1) {
      final points = _stations
          .where((s) => s.coordonnees != null)
          .map(
            (s) =>
                maps.LatLng(s.coordonnees!.latitude, s.coordonnees!.longitude),
          )
          .toList();

      _polylines.add(
        maps.Polyline(
          polylineId: const maps.PolylineId('stations_route'),
          points: points,
          color: Colors.blue,
          width: 4,
        ),
      );
    }
  }

  // Méthode optionnelle pour charger un marqueur personnalisé
  Future<void> _loadCustomMarker() async {
    final icon = await maps.BitmapDescriptor.fromAssetImage(
      const ImageConfiguration(size: Size(48, 48)),
      'images/bus-station.png',
    );
    // Stockez icon dans une variable d'état et utilisez-le dans _addStationMarkers()
  }
}
