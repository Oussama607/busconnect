import 'dart:math';

import 'package:flutter/material.dart';
import 'package:app_pfe/models/stations.dart';
import 'package:app_pfe/models/bus.dart';
import 'package:app_pfe/services/station_service.dart';
import 'package:app_pfe/services/bus_service.dart';
import 'package:app_pfe/services/location_service.dart';
import 'package:app_pfe/screens/map_screen.dart';
import 'package:app_pfe/widgets/bus_route_view.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:app_pfe/screens/station_details_screen.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' show LatLng;

class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final StationService _stationService = StationService();
  final BusService _busService = BusService();
  final LocationService _locationService = LocationService();
  List<Station> _stations = [];
  List<Station> _filteredStations = [];
  bool _isLoading = true;
  final String _currentCity = 'Gabes';
  String _currentAddress = 'Recherche...';
  bool _locationError = false;
  final TextEditingController _searchController = TextEditingController();

  // Variables pour la recherche de bus
  bool _isBusSearch = false;
  Bus? _selectedBus;
  bool _isSearchingBus = false;
  String _searchedTerm = '';
  Position? userLocation;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _initializeLocation();
    _searchController.addListener(_handleSearchChange);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _handleSearchChange() {
    final query = _searchController.text.toLowerCase();

    // Mise à jour du terme recherché
    setState(() {
      _searchedTerm = query;
    });

    // Vérifier si la recherche est un numéro de bus
    if (_isBusNumber(query) && query.isNotEmpty) {
      _searchBus(query);
    } else {
      setState(() {
        _isBusSearch = false;
        _selectedBus = null;
        _filterStations();
      });
    }
  }

  bool _isBusNumber(String query) {
    return RegExp(r'^[0-9]{1,3}[A-Za-z]?$').hasMatch(query);
  }

  Future<void> _searchBus(String busNumber) async {
    setState(() {
      _isSearchingBus = true;
    });

    try {
      final bus = await _busService.getBusByNumber(busNumber);

      setState(() {
        _isSearchingBus = false;
        _isBusSearch = true;
        _selectedBus = bus;
      });
    } catch (e) {
      print('Erreur lors de la recherche du bus: $e');
      setState(() {
        _isSearchingBus = false;
        _isBusSearch = false;
        _selectedBus = null;
      });
      _showError('Bus non trouvé');
    }
  }

  void _filterStations() {
    final query = _searchController.text.toLowerCase();

    // Mise à jour du terme recherché
    setState(() {
      _searchedTerm = query;
    });

    // Si la recherche est un numéro de bus, ne pas filtrer les stations ici.
    // Le traitement du bus est géré séparément dans _handleSearchChange.
    if (_isBusNumber(query) && query.isNotEmpty) {
      return;
    }

    setState(() {
      _filteredStations = _stations.where((station) {
        // Filtrer par texte (nom, code, adresse, localisation)
        final textMatch = station.nom.toLowerCase().contains(query) ||
            station.code.toLowerCase().contains(query) ||
            station.adresse.toLowerCase().contains(query) ||
            (station.localisation != null &&
                station.localisation!.toLowerCase().contains(query));

        // Filtrer par distance UNIQUEMENT si la barre de recherche est vide
        final distanceMatch = query.isEmpty
            ? userLocation == null ||
                station.distance == null ||
                station.distance! <= 2.0
            : true; // Ne pas filtrer par distance si la recherche est active

        // Inclure la station si elle correspond au filtre texte ET (si recherche vide) au filtre distance
        return textMatch && distanceMatch;
      }).toList();
    });
  }

  Future<void> _initializeLocation() async {
    bool hasPermission = await _locationService.checkAndRequestPermission();

    if (hasPermission) {
      setState(() {
        _currentAddress = 'Localisation en cours...';
        _locationError = false;
      });

      _loadStationsWithLocation();
    } else {
      setState(() {
        _currentAddress = 'Erreur de localisation';
        _locationError = true;
      });

      _loadStationsWithoutLocation();
    }
  }

  Future<void> _loadStationsWithLocation() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final position = await _locationService.getCurrentPosition();

      if (position != null) {
        print('Position obtenue: ${position.latitude}, ${position.longitude}');
        setState(() {
          _currentAddress = 'Position trouvée';
          _locationError = false;
          userLocation = position;
        });

        final stations = await _stationService.getNearbyStations(position);
        setState(() {
          _stations = stations;
          _filterStations();
          _isLoading = false;
        });
      } else {
        print('Position non disponible');
        setState(() {
          _currentAddress = 'Position non disponible';
          _locationError = true;
        });

        _loadStationsWithoutLocation();
      }
    } catch (e) {
      print(
          'Erreur détaillée lors du chargement des stations avec localisation: $e');
      setState(() {
        _currentAddress = 'Erreur de localisation';
        _locationError = true;
      });

      _loadStationsWithoutLocation();
    }
  }

  Future<void> _loadStationsWithoutLocation() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final stations = await _stationService.getStations();

      // Si les stations ont déjà des distances, les conserver
      // Sinon, générer des distances aléatoires réalistes
      List<Station> stationsWithDistance = stations.map((station) {
        double distanceValue =
            station.distance ?? (0.5 + Random().nextDouble() * 4.5);
        distanceValue = double.parse(distanceValue.toStringAsFixed(1));

        return Station(
          id: station.id,
          nom: station.nom,
          adresse: station.adresse,
          code: station.code,
          distance: distanceValue,
          position: station.position,
          statut: station.statut,
          ligne: station.ligne,
          type: station.type,
          busNumbers: station.busNumbers,
          localisation: station.localisation,
        );
      }).toList();

      // Trier par distance
      stationsWithDistance.sort(
        (a, b) => (a.distance ?? 0.0).compareTo(b.distance ?? 0.0),
      );

      setState(() {
        _stations = stationsWithDistance;
        _filterStations();
        _isLoading = false;
      });
    } catch (e) {
      print('Erreur lors du chargement des stations sans localisation: $e');
      setState(() {
        _isLoading = false;
      });
      _showError('Erreur lors du chargement des stations');
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red.shade800,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  void _openMap() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const MapScreen()),
    );
  }

  void _openGoogleMaps(Station station) async {
    if (station.position != null) {
      final url =
          'https://www.google.com/maps/search/?api=1&query=${station.position!['lat']},${station.position!['lng']}';
      if (await canLaunch(url)) {
        await launch(url);
      } else {
        _showError('Impossible d\'ouvrir Google Maps');
      }
    } else {
      _showError('Coordonnées de la station non disponibles');
    }
  }

  void _retryLocation() {
    _initializeLocation();
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final currentTime =
        '${now.hour}:${now.minute < 10 ? '0${now.minute}' : now.minute}';

    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // En-tête élégant avec bouton retour et titre
            AppBar(
              backgroundColor: Colors.transparent,
              elevation: 0,
              leading: null,
              title: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: _isBusSearch && _selectedBus != null
                    ? Text(
                        'Bus ${_selectedBus!.numero}',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF4A61DD),
                        ),
                      )
                    : Text(
                        _searchedTerm.isEmpty ? '' : '"$_searchedTerm"',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
                        ),
                      ),
              ),
              actions: [
                // IconButton(
                //   icon: Icon(
                //     Icons.notifications_none_outlined,
                //     color: Colors.grey[700],
                //   ),
                //   onPressed: () {},
                // ),
              ],
            ),

            // Nouvelle barre de recherche et boutons de navigation dans un cadre unique
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Column(
                children: [
                  // Barre de recherche
                  Container(
                    height: 50,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        const SizedBox(width: 12),
                        const Icon(
                          Icons.search,
                          color: Color(0xFF4A61DD),
                          size: 22,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: _searchController,
                            decoration: InputDecoration(
                              hintText: 'Stations, Routes, Services...',
                              hintStyle: TextStyle(
                                color: Colors.grey[400],
                                fontSize: 15,
                              ),
                              border: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(
                                vertical: 15,
                              ),
                            ),
                          ),
                        ),
                        if (_searchController.text.isNotEmpty)
                          IconButton(
                            icon: const Icon(
                              Icons.clear,
                              color: Colors.grey,
                              size: 20,
                            ),
                            onPressed: () => _searchController.clear(),
                          ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Nouveau cadre unique pour les deux boutons de navigation
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey.shade200, width: 1),
                    ),
                    child: Row(
                      children: [
                        // Bouton Liste des stations
                        Expanded(
                          child: InkWell(
                            onTap: () {
                              _tabController.animateTo(0);
                              setState(() {});
                            },
                            child: Container(
                              height: 45,
                              decoration: BoxDecoration(
                                color: _tabController.index == 0
                                    ? const Color(0xFF4A61DD)
                                    : Colors.transparent,
                                borderRadius: _tabController.index == 0
                                    ? BorderRadius.circular(8)
                                    : null,
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.directions_bus_outlined,
                                    color: _tabController.index == 0
                                        ? Colors.white
                                        : Colors.grey[600],
                                    size: 20,
                                  ),
                                  // Alternative avec l'image si nécessaire
                                  // Image.asset(
                                  //   'images/list.png',
                                  //   width: 20,
                                  //   height: 20,
                                  //   color: _tabController.index == 0
                                  //       ? Colors.white
                                  //       : Colors.grey[600],
                                  // ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Liste des stations',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                      color: _tabController.index == 0
                                          ? Colors.white
                                          : Colors.grey[600],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),

                        // Bouton Ouvrir Map
                        Expanded(
                          child: InkWell(
                            onTap: _openMap,
                            child: Container(
                              height: 45,
                              decoration: BoxDecoration(
                                color: _tabController.index == 1
                                    ? const Color(0xFF4A61DD)
                                    : Colors.transparent,
                                borderRadius: _tabController.index == 1
                                    ? BorderRadius.circular(8)
                                    : null,
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.place_outlined,
                                    color: _tabController.index == 1
                                        ? Colors.white
                                        : Colors.grey[600],
                                    size: 20,
                                  ),
                                  // Alternative avec l'image si nécessaire
                                  // Image.asset(
                                  //   'images/map.png',
                                  //   width: 20,
                                  //   height: 20,
                                  //   color: _tabController.index == 1
                                  //       ? Colors.white
                                  //       : Colors.grey[600],
                                  // ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Ouvrir Map',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                      color: _tabController.index == 1
                                          ? Colors.white
                                          : Colors.grey[600],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // En-tête de section moderne
            if (!_isBusSearch)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Stations disponibles',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF6A81ED), Color(0xFF4A61DD)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF4A61DD).withOpacity(0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.access_time_rounded,
                            color: Colors.white,
                            size: 16,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Maintenant $currentTime',
                            style: const TextStyle(
                              fontSize: 14,
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

            // Contenu principal avec design élégant
            Expanded(
              child: _isSearchingBus
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: Color(0xFF4A61DD),
                      ),
                    )
                  : _isBusSearch
                      ? _selectedBus != null
                          ? BusRouteView(bus: _selectedBus!)
                          : Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(20),
                                    decoration: BoxDecoration(
                                      color: Colors.grey[200],
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      Icons.directions_bus_outlined,
                                      size: 60,
                                      color: Colors.grey[400],
                                    ),
                                  ),
                                  const SizedBox(height: 20),
                                  Text(
                                    'Bus non trouvé',
                                    style: TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.grey[600],
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Essayez avec un autre numéro de bus',
                                    style: TextStyle(
                                      fontSize: 16,
                                      color: Colors.grey[500],
                                    ),
                                  ),
                                ],
                              ),
                            )
                      : _isLoading
                          ? Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const CircularProgressIndicator(
                                    color: Color(0xFF4A61DD),
                                  ),
                                  const SizedBox(height: 20),
                                  Text(
                                    'Chargement des stations...',
                                    style: TextStyle(
                                      fontSize: 16,
                                      color: Colors.grey[600],
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          : _filteredStations.isEmpty
                              ? Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(24),
                                        decoration: BoxDecoration(
                                          color: Colors.grey[100],
                                          shape: BoxShape.circle,
                                        ),
                                        child: Icon(
                                          Icons.location_off_rounded,
                                          size: 60,
                                          color: Colors.grey[400],
                                        ),
                                      ),
                                      const SizedBox(height: 24),
                                      Text(
                                        'Aucune station trouvée',
                                        style: TextStyle(
                                          fontSize: 22,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.grey[700],
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                      Text(
                                        'Essayez une autre recherche',
                                        style: TextStyle(
                                          fontSize: 16,
                                          color: Colors.grey[500],
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    ],
                                  ),
                                )
                              : ListView.builder(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16),
                                  itemCount: _filteredStations.length,
                                  itemBuilder: (context, index) {
                                    final station = _filteredStations[index];
                                    return _buildStationItem(station);
                                  },
                                ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStationItem(Station station) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => StationDetailsScreen(station: station),
              ),
            ).then((selectedBus) {
              // Si un bus est sélectionné depuis l'écran de détails de la station
              if (selectedBus != null && selectedBus is Bus) {
                setState(() {
                  _isBusSearch = true;
                  _selectedBus = selectedBus;
                });
              }
            });
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // Icône de la station avec gradient
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF6A81ED), Color(0xFF4A61DD)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF4A61DD).withOpacity(0.25),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.directions_bus_rounded,
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
                ),
                const SizedBox(width: 16),

                // Informations détaillées de la station
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        station.nom,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 17,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF4A61DD).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              station.code,
                              style: const TextStyle(
                                fontSize: 13,
                                color: Color(0xFF4A61DD),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              station.adresse,
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.grey[600],
                                fontWeight: FontWeight.w500,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          // Badge pour les lignes de bus
                          if (station.ligne != null &&
                              station.ligne!.isNotEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.amber[700]!.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '${station.ligne!.length} lignes',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.amber[800],
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Distance élégante
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            const Color(0xFF4A61DD).withOpacity(0.7),
                            const Color(0xFF4A61DD),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF4A61DD).withOpacity(0.2),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.directions_walk_rounded,
                            color: Colors.white,
                            size: 16,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${station.distance!.toStringAsFixed(1)} km',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    // Options button
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: IconButton(
                        icon: const Icon(Icons.more_horiz, size: 20),
                        color: Colors.grey[600],
                        padding: EdgeInsets.zero,
                        onPressed: () {
                          // Menu options pour la station
                          showModalBottomSheet(
                            context: context,
                            shape: const RoundedRectangleBorder(
                              borderRadius: BorderRadius.vertical(
                                top: Radius.circular(20),
                              ),
                            ),
                            builder: (context) => _buildStationOptions(station),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStationOptions(Station station) {
    return Container(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 50,
            height: 5,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            station.nom,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 24),
          ListTile(
            leading: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFF4A61DD).withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.directions_rounded,
                color: Color(0xFF4A61DD),
              ),
            ),
            title: const Text('Obtenir l\'itinéraire'),
            onTap: () {
              Navigator.pop(context);
              if (station.coordonnees != null) {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => MapScreen(
                        initialStationPosition: LatLng(
                            station.coordonnees!.latitude,
                            station.coordonnees!.longitude)),
                  ),
                );
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                        'Coordonnées de la station non disponibles pour l\'itinéraire'),
                    backgroundColor: Colors.orangeAccent,
                    behavior: SnackBarBehavior.floating,
                    margin: const EdgeInsets.all(16),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                );
              }
            },
          ),
          ListTile(
            leading: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFF4A61DD).withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.info_outline_rounded,
                color: Color(0xFF4A61DD),
              ),
            ),
            title: const Text('Détails de la station'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => StationDetailsScreen(station: station),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
