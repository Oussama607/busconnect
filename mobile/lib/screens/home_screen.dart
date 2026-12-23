import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as maps;
import 'package:geolocator/geolocator.dart';
import 'dart:async';
import 'search_screen.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'full_screen_map_page.dart';
import 'package:app_pfe/utils/geo_utils.dart';
import 'package:app_pfe/utils/google_maps_web.dart';
import 'package:app_pfe/services/auth_service.dart';
import 'package:app_pfe/screens/LoginScreen.dart';
import 'package:app_pfe/services/notification_service.dart';
import 'package:app_pfe/screens/notifications_screen.dart';
import 'package:app_pfe/services/favorites_service.dart';
import '../models/ligne.dart';
import 'package:app_pfe/models/stations.dart';
import 'dart:math';
import 'package:app_pfe/services/station_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final Completer<maps.GoogleMapController> _controller = Completer();
  // Position par défaut en Tunisie (centre approximatif)
  maps.LatLng _initialPosition = const maps.LatLng(34.0, 9.0);
  final Set<maps.Marker> _markers = {};
  bool _mapLoaded = false;
  bool _loadingMap = true;
  bool _mapError = false;
  String _errorMessage = "";
  bool _showDefaultLocation = false;
  final AuthService _authService = AuthService();
  final NotificationService _notificationService = NotificationService();
  int _unreadNotificationsCount = 0;
  bool _isLoading = true;
  List<Station> _stations = [];
  final StationService _stationService = StationService();

  @override
  void initState() {
    super.initState();
    // Initialiser la configuration de Google Maps pour le web
    if (kIsWeb) {
      GoogleMapsWebConfig.initialize();
    }
    _initializeMap();
    _loadUnreadNotifications();
    _loadStations();
  }

  Future<void> _loadUnreadNotifications() async {
    try {
      final count = await _notificationService.getUnreadCount();
      if (mounted) {
        setState(() {
          _unreadNotificationsCount = count;
        });
      }
    } catch (e) {
      print('Erreur lors du chargement des notifications non lues: $e');
    }
  }

  Future<void> _initializeMap() async {
    try {
      await _getCurrentLocation();
    } catch (e) {
      print("Erreur lors de l'initialisation de la carte: $e");
      await _useDefaultLocation();
    }
  }

  Future<void> _getCurrentLocation() async {
    try {
      setState(() {
        _loadingMap = true;
        _mapError = false;
        _errorMessage = "";
      });

      // Vérifier si le service de localisation est activé
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        setState(() {
          _errorMessage = "Le service de localisation est désactivé";
          _mapError = true;
        });
        await _useDefaultLocation();
        return;
      }

      // Vérifier les permissions
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          setState(() {
            _errorMessage = "La permission de localisation a été refusée";
            _mapError = true;
          });
          await _useDefaultLocation();
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        setState(() {
          _errorMessage =
              "Les permissions de localisation sont définitivement refusées";
          _mapError = true;
        });
        await _useDefaultLocation();
        return;
      }

      // Obtenir la position actuelle avec un timeout
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 15),
      );

      // Vérifier si la position est valide
      if (position.latitude == 0 && position.longitude == 0) {
        throw Exception("Position invalide reçue (0,0)");
      }

      setState(() {
        _initialPosition = maps.LatLng(position.latitude, position.longitude);
        _markers.clear();
        _markers.add(
          maps.Marker(
            markerId: const maps.MarkerId('current_location'),
            position: _initialPosition,
            icon: maps.BitmapDescriptor.defaultMarkerWithHue(
              maps.BitmapDescriptor.hueBlue,
            ),
            infoWindow: const maps.InfoWindow(title: "Votre position actuelle"),
          ),
        );
        _loadingMap = false;
        _showDefaultLocation = false;
        _mapError = false;
      });

      if (_mapLoaded && _controller.isCompleted) {
        final controller = await _controller.future;
        await controller.animateCamera(
          maps.CameraUpdate.newLatLngZoom(_initialPosition, 14),
        );
      }
    } on PlatformException catch (e) {
      setState(() {
        _errorMessage = "Erreur de plateforme: ${e.message}";
        _mapError = true;
      });
      await _useDefaultLocation();
    } on TimeoutException {
      setState(() {
        _errorMessage = "La localisation a pris trop de temps";
        _mapError = true;
      });
      await _useDefaultLocation();
    } catch (e) {
      setState(() {
        _errorMessage = "Erreur inattendue: $e";
        _mapError = true;
      });
      await _useDefaultLocation();
    } finally {
      setState(() {
        _loadingMap = false;
      });
    }
  }

  Future<void> _useDefaultLocation() async {
    // Position par défaut en Tunisie (Tunis)
    const defaultPosition = maps.LatLng(36.8065, 10.1815);
    setState(() {
      _initialPosition = defaultPosition;
      _markers.clear();
      _markers.add(
        const maps.Marker(
          markerId: maps.MarkerId('default_location'),
          position: defaultPosition,
          infoWindow: maps.InfoWindow(title: "Tunis (Position par défaut)"),
        ),
      );
      _loadingMap = false;
      _showDefaultLocation = true;
    });

    if (_mapLoaded && _controller.isCompleted) {
      final controller = await _controller.future;
      await controller.animateCamera(
        maps.CameraUpdate.newLatLngZoom(defaultPosition, 14),
      );
    }
  }

  Future<void> _addToFavorites(
      maps.LatLng position, String name, String address) async {
    // Ici, vous implémenteriez la logique pour sauvegarder le favori
    // Par exemple, en utilisant SharedPreferences ou une base de données

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$name ajouté aux favoris'),
        action: SnackBarAction(
          label: 'Voir',
          onPressed: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const FavoritesScreen(),
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _loadStations() async {
    setState(() {
      _isLoading = true;
    });
    try {
      final stations = await _stationService.getStations();
      setState(() {
        _stations = stations;
        _isLoading = false;
      });
    } catch (e) {
      print('Erreur lors du chargement des stations: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF2D3C7E),
      appBar: AppBar(
        backgroundColor: const Color(0xFF2D3C7E),
        elevation: 0,
        leading: Builder(
          builder: (context) => Padding(
            padding: const EdgeInsets.all(8.0),
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.2),
              ),
              child: IconButton(
                icon: const Icon(Icons.menu, color: Colors.white),
                onPressed: () {
                  Scaffold.of(context).openDrawer();
                },
              ),
            ),
          ),
        ),
        title: const Text(
          "THNYITI",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w500),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 10),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withOpacity(0.2),
            ),
            child: Stack(
              children: [
                IconButton(
                  icon: const Icon(Icons.notifications, color: Colors.white),
                  onPressed: () async {
                    final result = await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const NotificationsScreen(),
                      ),
                    );

                    // Recharger le nombre de notifications non lues après retour
                    _loadUnreadNotifications();
                  },
                ),
                if (_unreadNotificationsCount > 0)
                  Positioned(
                    right: 8,
                    top: 8,
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        color: Colors.red,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 16,
                        minHeight: 16,
                      ),
                      child: Text(
                        _unreadNotificationsCount > 9
                            ? '9+'
                            : _unreadNotificationsCount.toString(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 15.0),
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.2),
              ),
              child: Stack(
                children: [
                  IconButton(
                    icon: const Icon(Icons.favorite, color: Colors.white),
                    onPressed: () async {
                      final selectedFavorite = await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const FavoritesScreen(),
                        ),
                      );

                      if (selectedFavorite != null && _controller.isCompleted) {
                        final maps.LatLng favoritePosition =
                            selectedFavorite['position'];

                        setState(() {
                          _markers.clear();
                          _markers.add(
                            maps.Marker(
                              markerId: maps.MarkerId('favorite_location'),
                              position: favoritePosition,
                              infoWindow: maps.InfoWindow(
                                title: selectedFavorite['name'],
                                snippet: selectedFavorite['address'],
                              ),
                            ),
                          );
                          _initialPosition = favoritePosition;
                        });

                        final controller = await _controller.future;
                        controller.animateCamera(
                          maps.CameraUpdate.newLatLngZoom(favoritePosition, 15),
                        );
                      }
                    },
                  ),
                  Positioned(
                    right: 8,
                    top: 8,
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        color: Colors.red,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 16,
                        minHeight: 16,
                      ),
                      child: const Text(
                        "2",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      // Ajout du drawer avec le bouton de déconnexion
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: const BoxDecoration(color: Color(0xFF2D3C7E)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const CircleAvatar(
                    radius: 30,
                    backgroundColor: Colors.white,
                    child: Icon(
                      Icons.person,
                      size: 40,
                      color: Color(0xFF2D3C7E),
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'THNYITI',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 5),
                  FutureBuilder(
                    future: _authService.getCurrentUser(),
                    builder: (context, snapshot) {
                      if (snapshot.hasData && snapshot.data != null) {
                        return Text(
                          snapshot.data!.email,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 14,
                          ),
                        );
                      }
                      return const Text(
                        'Utilisateur',
                        style: TextStyle(color: Colors.white70, fontSize: 14),
                      );
                    },
                  ),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.home),
              title: const Text('Accueil'),
              onTap: () {
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.schedule),
              title: const Text('Horaires'),
              onTap: () {
                Navigator.pop(context);
                Navigator.pushNamed(context, '/schedule');
              },
            ),
            ListTile(
              leading: const Icon(Icons.confirmation_number),
              title: const Text('Tickets'),
              onTap: () {
                Navigator.pop(context);
                Navigator.pushNamed(context, '/tickets');
              },
            ),
            ListTile(
              leading: const Icon(Icons.account_circle),
              title: const Text('Mon compte'),
              onTap: () {
                Navigator.pop(context);
                Navigator.pushNamed(context, '/account');
              },
            ),
            ListTile(
              leading: Stack(
                children: [
                  const Icon(Icons.notifications),
                  if (_unreadNotificationsCount > 0)
                    Positioned(
                      right: 0,
                      top: 0,
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: const BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                        ),
                        constraints: const BoxConstraints(
                          minWidth: 12,
                          minHeight: 12,
                        ),
                        child: Text(
                          _unreadNotificationsCount.toString(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 8,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                ],
              ),
              title: Text(
                'Notifications ${_unreadNotificationsCount > 0 ? '($_unreadNotificationsCount)' : ''}',
              ),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const NotificationsScreen(),
                  ),
                ).then((_) => _loadUnreadNotifications());
              },
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(30),
              ),
              child: TextField(
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search, color: Colors.white70),
                  hintText: "Rechercher des stations ici...",
                  hintStyle: const TextStyle(color: Colors.white70),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(30),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(vertical: 15),
                ),
                style: const TextStyle(color: Colors.white),
                enabled: !_isLoading,
                onTap: () async {
                  if (!_isLoading) {
                    final selectedStation = await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            SearchScreen(allStations: _stations),
                      ),
                    );

                    if (selectedStation != null) {
                      maps.LatLng? stationPosition;

                      if (selectedStation.position != null) {
                        stationPosition = GeoUtils.geoJsonToLatLng(
                              selectedStation.position!,
                            ) ??
                            (selectedStation.position!['lat'] != null &&
                                    selectedStation.position!['lng'] != null
                                ? maps.LatLng(selectedStation.position!['lat'],
                                    selectedStation.position!['lng'])
                                : null);
                      }

                      if (stationPosition != null &&
                          _mapLoaded &&
                          _controller.isCompleted) {
                        final maps.GoogleMapController controller =
                            await _controller.future;
                        controller.animateCamera(
                          maps.CameraUpdate.newLatLng(stationPosition!),
                        );

                        setState(() {
                          _markers.clear();
                          _markers.add(
                            maps.Marker(
                              markerId: const maps.MarkerId("selected_station"),
                              position: stationPosition!,
                              infoWindow: maps.InfoWindow(
                                title: selectedStation.nom,
                              ),
                            ),
                          );
                          _initialPosition = stationPosition!;
                        });
                      }
                    }
                  }
                },
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Statistiques :",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    vertical: 12,
                    horizontal: 10,
                  ),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF3F51B5), Color(0xFF1A237E)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(15),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.25),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                        spreadRadius: 0.5,
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _CompactStatItem(
                        icon: Icons.people,
                        value: "5000+",
                        label: "Utilisateurs",
                        color: Colors.amber.shade300,
                      ),
                      Container(height: 50, width: 1, color: Colors.white24),
                      _CompactStatItem(
                        icon: Icons.directions_bus,
                        value: "20+",
                        label: "Bus",
                        color: Colors.greenAccent.shade200,
                      ),
                      Container(height: 50, width: 1, color: Colors.white24),
                      _CompactStatItem(
                        icon: Icons.route,
                        value: "120+",
                        label: "Itinéraires",
                        color: Colors.pinkAccent.shade100,
                      ),
                      Container(height: 50, width: 1, color: Colors.white24),
                      _CompactStatItem(
                        icon: Icons.location_on,
                        value: "150+",
                        label: "Stations",
                        color: Colors.lightBlueAccent.shade200,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 15),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 15),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                _showDefaultLocation
                    ? "Position par défaut affichée. Activez la localisation pour voir votre position actuelle."
                    : "Vous pouvez sélectionner votre emplacement en tapant sur la carte :",
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
          const SizedBox(height: 15),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(15),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.2),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(15),
                  child: Stack(
                    children: [
                      if (!_loadingMap && !_mapError)
                        GestureDetector(
                          onTap: () async {
                            final result = await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => FullScreenMapPage(
                                  initialPosition: _initialPosition,
                                  initialMarkers: _markers,
                                ),
                              ),
                            );

                            if (result != null && result is Map) {
                              maps.LatLng selectedPosition = result['position'];
                              String selectedAddress = result['address'];

                              setState(() {
                                _markers.clear();
                                _markers.add(
                                  maps.Marker(
                                    markerId: maps.MarkerId(
                                      'selected_${selectedPosition.latitude}',
                                    ),
                                    position: selectedPosition,
                                    infoWindow: maps.InfoWindow(
                                      title: "Position sélectionnée",
                                      snippet: selectedAddress,
                                    ),
                                  ),
                                );
                                _initialPosition = selectedPosition;
                              });

                              if (_controller.isCompleted) {
                                final controller = await _controller.future;
                                controller.animateCamera(
                                  maps.CameraUpdate.newLatLng(selectedPosition),
                                );
                              }
                            }
                          },
                          child: AbsorbPointer(
                            child: maps.GoogleMap(
                              initialCameraPosition: maps.CameraPosition(
                                target: _initialPosition,
                                zoom: 14.0,
                              ),
                              onMapCreated:
                                  (maps.GoogleMapController controller) {
                                if (!_controller.isCompleted) {
                                  _controller.complete(controller);
                                  setState(() {
                                    _mapLoaded = true;
                                  });
                                }
                              },
                              markers: _markers,
                              myLocationEnabled:
                                  !kIsWeb && !_showDefaultLocation,
                              myLocationButtonEnabled: false,
                              zoomControlsEnabled: false,
                              mapToolbarEnabled: false,
                            ),
                          ),
                        ),
                      if (_loadingMap)
                        Container(
                          color: Colors.grey[300],
                          child: const Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                CircularProgressIndicator(),
                                SizedBox(height: 16),
                                Text("Chargement de la carte..."),
                              ],
                            ),
                          ),
                        ),
                      if (_mapError)
                        Container(
                          color: Colors.grey[300],
                          child: Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.error_outline,
                                  color: Colors.red,
                                  size: 48,
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  _errorMessage,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(color: Colors.red),
                                ),
                                const SizedBox(height: 16),
                                ElevatedButton(
                                  onPressed: _getCurrentLocation,
                                  child: const Text("Réessayer"),
                                ),
                              ],
                            ),
                          ),
                        ),
                      if (!_loadingMap && !_mapError && _showDefaultLocation)
                        Positioned(
                          bottom: 20,
                          right: 20,
                          child: FloatingActionButton(
                            mini: true,
                            backgroundColor: Colors.blue,
                            onPressed: _getCurrentLocation,
                            child: const Icon(
                              Icons.gps_fixed,
                              color: Colors.white,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Nouveau widget compact pour les statistiques
class _CompactStatItem extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color color;

  const _CompactStatItem({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: color.withOpacity(0.2),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(height: 5),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
        ),
        Text(
          label,
          style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 10),
        ),
      ],
    );
  }
}

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({Key? key}) : super(key: key);

  @override
  _FavoritesScreenState createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  final FavoritesService _favoritesService = FavoritesService();
  List<Ligne> _favoriteLignes = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadFavorites();
  }

  Future<void> _loadFavorites() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final lignes = await _favoritesService.getFavoriteLignes();
      print('Chargement des favoris: ${lignes.length} lignes trouvées');
      for (var ligne in lignes) {
        print('   - Ligne ${ligne.numero}: ${ligne.nom}');
      }

      setState(() {
        _favoriteLignes = lignes;
        _isLoading = false;
      });
    } catch (e) {
      print('❌ Erreur lors du chargement des favoris: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_favoriteLignes.isEmpty) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Favoris'),
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.favorite_border, size: 64, color: Colors.grey[400]),
              const SizedBox(height: 16),
              Text(
                'Aucune ligne favorite',
                style: TextStyle(
                  fontSize: 18,
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Favoris'),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _favoriteLignes.length,
        itemBuilder: (context, index) {
          final ligne = _favoriteLignes[index];
          return Card(
            margin: const EdgeInsets.only(bottom: 16),
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: ListTile(
              contentPadding: const EdgeInsets.all(12),
              leading: CircleAvatar(
                backgroundColor: Color(int.parse(
                    (ligne.couleur ?? '#000000').replaceAll('#', '0xFF'))),
                child: Text(
                  ligne.numero,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              title: Text(
                ligne.nom,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                ),
              ),
              subtitle: Text('Statut: ${ligne.statut}'),
              trailing: IconButton(
                icon: const Icon(Icons.favorite, color: Colors.red),
                onPressed: () async {
                  await _favoritesService.removeFavoriteLigne(ligne.id);
                  _loadFavorites();
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content:
                            Text('Ligne ${ligne.numero} retirée des favoris'),
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  }
                },
              ),
            ),
          );
        },
      ),
    );
  }
}
