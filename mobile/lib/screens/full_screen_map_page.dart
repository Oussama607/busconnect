import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as maps;
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'dart:async';
import 'package:flutter/foundation.dart' show kIsWeb;
// Importation de GeoUtils

class FullScreenMapPage extends StatefulWidget {
  final maps.LatLng initialPosition;
  final Set<maps.Marker> initialMarkers;

  const FullScreenMapPage({
    super.key,
    required this.initialPosition,
    required this.initialMarkers,
  });

  @override
  State<FullScreenMapPage> createState() => _FullScreenMapPageState();
}

class _FullScreenMapPageState extends State<FullScreenMapPage> {
  final Completer<maps.GoogleMapController> _controller = Completer();
  Set<maps.Marker> _markers = {};
  maps.LatLng? _selectedPosition;
  String _selectedAddress = '';
  final TextEditingController _searchController = TextEditingController();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _markers = widget.initialMarkers;
    _selectedPosition = widget.initialPosition;

    // Récupérer l'adresse de la position initiale
    if (_markers.isNotEmpty) {
      _getAddressFromLatLng(widget.initialPosition);
    } else {
      // Si aucun marqueur n'est fourni, essayez d'obtenir la position actuelle
      _getCurrentLocation();
    }
  }

  Future<void> _getCurrentLocation() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Vérifier si le service de localisation est activé
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                "Le service de localisation est désactivé. Veuillez l'activer."),
            duration: Duration(seconds: 3),
          ),
        );
        setState(() {
          _isLoading = false;
        });
        return;
      }

      // Vérifier les permissions
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("La permission de localisation a été refusée"),
              duration: Duration(seconds: 3),
            ),
          );
          setState(() {
            _isLoading = false;
          });
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                "Les permissions de localisation sont définitivement refusées, nous ne pouvons pas demander les permissions."),
            duration: Duration(seconds: 3),
          ),
        );
        setState(() {
          _isLoading = false;
        });
        return;
      }

      // Obtenir la position actuelle
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 15),
      );

      // Vérifier si la position est valide
      if (position.latitude == 0 && position.longitude == 0) {
        throw Exception("Position invalide reçue (0,0)");
      }

      maps.LatLng currentLocation = maps.LatLng(position.latitude, position.longitude);

      setState(() {
        _markers.clear();
        _markers.add(
          maps.Marker(
            markerId: const maps.MarkerId('current_location'),
            position: currentLocation,
            icon: maps.BitmapDescriptor.defaultMarkerWithHue(maps.BitmapDescriptor.hueRed),
            infoWindow: const maps.InfoWindow(title: "Ma position actuelle"),
          ),
        );
        _selectedPosition = currentLocation;
      });

      await _getAddressFromLatLng(currentLocation);

      final maps.GoogleMapController controller = await _controller.future;
      controller.animateCamera(
        maps.CameraUpdate.newLatLngZoom(currentLocation, 14.0),
      );
    } catch (e) {
      print("Erreur de localisation: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Impossible de récupérer la position : $e"),
          duration: const Duration(seconds: 3),
        ),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _getAddressFromLatLng(maps.LatLng position) async {
    try {
      List<Placemark> placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );

      if (placemarks.isNotEmpty) {
        Placemark place = placemarks[0];
        setState(() {
          _selectedAddress = _formatAddress(place);
        });
      }
    } catch (e) {
      print("Erreur lors de la récupération de l'adresse: $e");
      setState(() {
        _selectedAddress = "Adresse introuvable";
      });
    }
  }

  String _formatAddress(Placemark place) {
    // Créer une liste des composants d'adresse non vides
    List<String> addressComponents = [
      place.street ?? '',
      place.locality ?? '',
      place.subLocality ?? '',
      place.administrativeArea ?? '',
      place.country ?? '',
    ].where((component) => component.isNotEmpty).toList();

    // Joindre les composants avec des virgules
    return addressComponents.join(', ');
  }

  void _showCustomSearchDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Rechercher un lieu'),
          content: TextField(
            controller: _searchController,
            decoration: const InputDecoration(
              hintText: 'Entrez une adresse ou un lieu',
            ),
            autofocus: true,
            onSubmitted: (value) {
              if (value.isNotEmpty) {
                _searchLocation(value);
                Navigator.of(context).pop();
              }
            },
          ),
          actions: <Widget>[
            TextButton(
              child: const Text('Annuler'),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            TextButton(
              child: const Text('Rechercher'),
              onPressed: () {
                if (_searchController.text.isNotEmpty) {
                  _searchLocation(_searchController.text);
                  Navigator.of(context).pop();
                }
              },
            ),
          ],
        );
      },
    );
  }

  Future<void> _searchLocation(String query) async {
    setState(() {
      _isLoading = true;
    });

    try {
      List<Location> locations = await locationFromAddress(
        query,
      );

      if (locations.isNotEmpty) {
        Location location = locations.first;
        maps.LatLng searchLocation = maps.LatLng(location.latitude, location.longitude);

        setState(() {
          _markers.clear();
          _markers.add(
            maps.Marker(
              markerId: maps.MarkerId('search_${location.latitude}'),
              position: searchLocation,
              infoWindow: maps.InfoWindow(title: query),
            ),
          );
          _selectedPosition = searchLocation;
        });

        await _getAddressFromLatLng(searchLocation);

        final maps.GoogleMapController controller = await _controller.future;
        controller.animateCamera(
          maps.CameraUpdate.newLatLngZoom(searchLocation, 14.0),
        );
      }
    } catch (e) {
      print("Erreur de recherche: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Lieu non trouvé : $e"),
          duration: const Duration(seconds: 2),
        ),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          maps.GoogleMap(
            initialCameraPosition: maps.CameraPosition(
              target: widget.initialPosition,
              zoom: 14.0,
            ),
            onMapCreated: (maps.GoogleMapController controller) {
              _controller.complete(controller);
            },
            markers: _markers,
            myLocationEnabled:
                !kIsWeb, // Désactiver sur le web car cela peut causer des problèmes
            myLocationButtonEnabled: false,
            zoomControlsEnabled: false,
            mapToolbarEnabled: false,
            onTap: (maps.LatLng position) {
              setState(() {
                _selectedPosition = position;
                _markers.clear();
                _markers.add(
                  maps.Marker(
                    markerId: maps.MarkerId('selected_${position.latitude}'),
                    position: position,
                    infoWindow:
                        const maps.InfoWindow(title: "Position sélectionnée"),
                  ),
                );
              });
              _getAddressFromLatLng(position);
            },
          ),

          // Barre de recherche et bouton retour
          Positioned(
            top: MediaQuery.of(context).padding.top + 10,
            left: 16,
            right: 16,
            child: Row(
              children: [
                Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.2),
                        blurRadius: 5,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.arrow_back, color: Colors.black87),
                    onPressed: () => Navigator.pop(context, _selectedPosition),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Container(
                    height: 50,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.2),
                          blurRadius: 5,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: TextField(
                      decoration: InputDecoration(
                        prefixIcon:
                            const Icon(Icons.search, color: Colors.grey),
                        hintText: "Rechercher un lieu...",
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(30),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding:
                            const EdgeInsets.symmetric(vertical: 15),
                      ),
                      readOnly: true,
                      onTap: _showCustomSearchDialog,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Indicateur de chargement
          if (_isLoading)
            Container(
              color: Colors.black.withOpacity(0.3),
              child: const Center(
                child: CircularProgressIndicator(
                  color: Colors.white,
                ),
              ),
            ),

          // Bouton de position actuelle
          Positioned(
            bottom: 90,
            right: 16,
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.2),
                    blurRadius: 5,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: IconButton(
                icon: const Icon(Icons.my_location, color: Colors.black87),
                onPressed: _getCurrentLocation,
              ),
            ),
          ),

          // Bouton de sélection et affichage adresse
          Positioned(
            bottom: 20,
            left: 16,
            right: 16,
            child: Column(
              children: [
                if (_selectedAddress.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.2),
                          blurRadius: 5,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Text(
                      _selectedAddress,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                Container(
                  height: 50,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.2),
                        blurRadius: 5,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: TextButton(
                    child: const Text(
                      "Sélectionner l'emplacement",
                      style: TextStyle(
                        color: Color(0xFF2D3C7E),
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    onPressed: () {
                      if (_selectedPosition != null) {
                        Navigator.pop(context, {
                          'position': _selectedPosition,
                          'address': _selectedAddress
                        });
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                                "Veuillez sélectionner un emplacement sur la carte"),
                            duration: Duration(seconds: 2),
                          ),
                        );
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}