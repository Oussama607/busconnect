import 'dart:async';
import 'dart:math' show Random, atan2, cos, max, pi, sin, sqrt;
import 'package:flutter/material.dart';
import '../services/station_service.dart';
import '../services/ligne_service.dart';
import '../services/horaire_service.dart';
import '../services/favorites_service.dart';
import '../models/stations.dart';
import '../models/horaire.dart';
import '../models/trajet_details.dart';
import '../models/ligne.dart';
import 'package:intl/intl.dart';
import '../utils/date_time_utils.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../widgets/ticket_purchase_screen.dart'; // Correction du chemin d'import

class StationDetailsScreen extends StatefulWidget {
  final Station station;

  const StationDetailsScreen({super.key, required this.station});

  @override
  State<StationDetailsScreen> createState() => _StationDetailsScreenState();
}

class _StationDetailsScreenState extends State<StationDetailsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final StationService _stationService = StationService();
  final LigneService _ligneService = LigneService();
  final HoraireService _horaireService = HoraireService();
  final FavoritesService _favoritesService = FavoritesService();

  bool _isLoading = true;
  bool _isLoadingHoraires = false;
  bool _isLoadingTrajet = false;
  bool _isFavorite = false;
  Map<String, dynamic>? _ligneInfo;
  List<Horaire> _horaires = [];
  List<TrajetDetails> _trajetsDetails = [];
  Timer? _refreshTimer;
  List<Station> _trajetStations = [];

  Horaire? _selectedHoraire;
  List<LatLng> _routePoints = [];
  bool _isLoadingRoute = false;

  @override
  void initState() {
    super.initState();
    _tabController =
        TabController(length: 3, vsync: this); // Changé de 2 à 3 onglets
    _tabController.addListener(() {
      if (_tabController.index == 1) {
        // Ensure the route data is loaded for the current schedule when switching to Trajet tab
        if (!_isLoadingTrajet &&
            _horaires.isNotEmpty &&
            _trajetsDetails.isNotEmpty) {
          // Check if the current trajet matches the current schedule
          if (_trajetsDetails[0].ligne.numero != _horaires[0].busNumber ||
              _trajetsDetails[0].horaire.depart != _horaires[0].heure) {
            // If they don't match, reload the trajet
            setState(() => _isLoadingTrajet = true);
            _loadTrajetDetails();
          }
        }
      }
      if (_tabController.index == 2) {
        // Onglet Carte
        _loadRoutePoints();
      }
    });
    _loadLigneInfo();
    _checkIfLigneIsFavorite();

    // D'abord charger les horaires
    _loadHoraires().then((_) {
      // Puis charger les détails du trajet
      _loadTrajetDetails();
    });

    // Configurer un timer pour rafraîchir automatiquement les horaires
    _refreshTimer = Timer.periodic(const Duration(minutes: 1), (timer) {
      if (mounted) {
        _loadHoraires().then((_) {
          if (_trajetsDetails.isNotEmpty) {
            _synchronizeData();
          }
        });
      }
    });
  }

  Future<void> _checkIfLigneIsFavorite() async {
    if (_ligneInfo != null) {
      final isFavorite =
          await _favoritesService.isLigneFavorite(_ligneInfo!['id']);
      setState(() {
        _isFavorite = isFavorite;
      });
    }
  }

  Future<void> _toggleFavorite() async {
    // Assurez-vous que _ligneInfo est disponible et que nous avons des horaires pour obtenir le numéro de ligne correct
    if (_ligneInfo != null && _horaires.isNotEmpty) {
      // Utiliser le numéro de bus de l'horaire sélectionné ou du premier horaire
      final String ligneNumero =
          _selectedHoraire?.busNumber ?? _horaires[0].busNumber;

      final Ligne ligne = Ligne(
        id: _ligneInfo![
            'id'], // Utilise l'ID de ligne du _ligneInfo (qui semble être l'ID correct de la ligne)
        numero: ligneNumero, // Utilise le numéro de ligne de l'horaire/fallback
        nom: _ligneInfo!['nom'],
        couleur: _ligneInfo!['couleur'],
        statut: 'active',
      );

      print(
          'Debug - Toggle Favorite: Ligne ID=${ligne.id}, Numero=${ligne.numero}, Nom=${ligne.nom}'); // Log added

      if (_isFavorite) {
        await _favoritesService.removeFavoriteLigne(ligne.id);
        print(
            'Debug - Toggle Favorite: Ligne ${ligne.numero} retirée des favoris.'); // Log added
      } else {
        await _favoritesService.addFavoriteLigne(ligne);
        print(
            'Debug - Toggle Favorite: Ligne ${ligne.numero} ajoutée aux favoris.'); // Log added
      }

      setState(() {
        _isFavorite = !_isFavorite;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isFavorite
                ? 'Ligne ${ligne.nom} ajoutée aux favoris' // Utilise le nom de la ligne pour le message
                : 'Ligne ${ligne.nom} retirée des favoris', // Utilise le nom de la ligne pour le message
          ),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
    } else {
      print(
          '⚠️ Debug - Toggle Favorite: Impossible de basculer les favoris. _ligneInfo ou _horaires manquant.'); // Log added
    }
  }

  String _validerHeureOuCalculer(String? heureBackend, String heureFallback,
      DateTime now, String nomStation) {
    if (heureBackend != null && heureBackend.isNotEmpty) {
      // Vérifier si le format d'heure est valide (ne pas vérifier si c'est dans le passé)
      if (RegExp(r'^([01]\d|2[0-3]):([0-5]\d)$').hasMatch(heureBackend)) {
        print('✅ $nomStation: Utilisation de l\'heure backend: $heureBackend');
        return heureBackend;
      } else {
        print(
            '⛔ $nomStation: Format d\'heure backend invalide ($heureBackend), fallback: $heureFallback');
      }
    } else {
      print('ℹ️ $nomStation: Pas d\'heure backend, fallback: $heureFallback');
    }
    return heureFallback;
  }

// Fonction pour normaliser les formats d'heure (s'assurer qu'ils sont au format HH:MM)
  String normalizeTime(String timeString) {
    if (timeString.isEmpty) return '';

    final parts = timeString.split(':');
    if (parts.length >= 2) {
      final hours = parts[0].padLeft(2, '0');
      final minutes = parts[1].padLeft(2, '0');
      return '$hours:$minutes';
    }

    return timeString;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          // Header avec image et titre (hauteur réduite)
          _buildHeader(),

          // Tabs avec une hauteur réduite
          Container(
            height: 48,
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  offset: const Offset(0, 2),
                  blurRadius: 4,
                ),
              ],
            ),
            child: TabBar(
              controller: _tabController,
              labelColor: Theme.of(context).primaryColor,
              unselectedLabelColor: Colors.grey,
              indicatorColor: Theme.of(context).primaryColor,
              indicatorWeight: 3,
              labelStyle: const TextStyle(fontWeight: FontWeight.bold),
              isScrollable: false,
              tabs: const [
                Tab(icon: Icon(Icons.access_time, size: 20), text: 'Horaires'),
                Tab(icon: Icon(Icons.list, size: 20), text: 'Trajet'),
                Tab(icon: Icon(Icons.map, size: 20), text: 'Carte'),
              ],
            ),
          ),

          // Tab content
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                // Schedules Tab
                SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildHorairesSection(),
                      _buildLignesSection(),
                      // Additional information section
                      Card(
                        margin: const EdgeInsets.all(16),
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.info_outline,
                                    color: Theme.of(context).primaryColor,
                                  ),
                                  const SizedBox(width: 8),
                                  const Text(
                                    'Informations',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              // List of information items
                              _buildInfoItem(
                                Icons.location_on,
                                'Adresse',
                                widget.station.adresse ?? 'Non disponible',
                              ),
                              _buildInfoItem(
                                Icons.info,
                                'Code',
                                widget.station.code ?? 'Non disponible',
                              ),
                              _buildInfoItem(
                                Icons.wheelchair_pickup,
                                'Accessibilité',
                                'Accessible PMR',
                              ),
                            ],
                          ),
                        ),
                      ),
                      // Purchase button
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        child: ElevatedButton.icon(
                          onPressed: () {
                            // Naviguer vers l'écran d'achat de tickets
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => TicketPurchaseScreen(
                                  station: widget
                                      .station, // Passer la station actuelle
                                  // selectedBus: _selectedHoraire != null ? Bus(id: _selectedHoraire!.bus_id, numero: _selectedHoraire!.busNumber, stationDepart: Station(), stationArrivee: Station()) : null, // Optionnel: passer un Bus simplifié si horaire sélectionné
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.confirmation_number),
                          label: const Text('Acheter un ticket'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Theme.of(context).primaryColor,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            minimumSize: const Size(double.infinity, 50),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
                // Trajet (List of Stations) Tab
                _buildStationsList(),
                // Carte Tab
                _buildMapSection(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Méthode améliorée pour synchroniser les données entre horaires et trajets

  void _synchronizeData() {
    if (_horaires.isEmpty || _trajetsDetails.isEmpty) {
      print('⚠️ Impossible de synchroniser: horaires ou trajets vides');
      return;
    }

    final Horaire nextSchedule = _selectedHoraire ?? _horaires[0];
    final String arrivalTime = nextSchedule.heure;
    final now = DateTime.now();

    print('🔄 Synchronisation des données:');
    print('   Bus: ${nextSchedule.busNumber} (ID: ${nextSchedule.bus_id})');
    print('   Heure: $arrivalTime');

    setState(() {
      for (var trajetDetail in _trajetsDetails) {
        // Mettre à jour uniquement les informations de bus, pas les horaires
        trajetDetail.busNumber = nextSchedule.busNumber;
        trajetDetail.ligne.numero = nextSchedule.busNumber;
        trajetDetail.bus_id = nextSchedule.bus_id;

        // IMPORTANT: Ne pas modifier l'heure de départ originale
        // trajetDetail.horaire.depart = arrivalTime;

        // Trouver la station sélectionnée et mettre à jour uniquement son statut
        for (int i = 0; i < trajetDetail.stations.length; i++) {
          StationInfo station = trajetDetail.stations[i];

          if (station.id == widget.station.id) {
            // Ne pas écraser l'heure fournie par le backend
            // Uniquement mettre à jour le statut et le texte de statut
            station.statut = 'selectionnee';

            // Si l'heure d'arrivée est définie, l'utiliser telle quelle
            if (station.heureArrivee != null &&
                station.heureArrivee!.isNotEmpty) {
              try {
                DateTime? arrivalTime =
                    DateTimeUtils.parseTimeString(station.heureArrivee!, now);
                if (arrivalTime != null) {
                  int minutesUntil = arrivalTime.difference(now).inMinutes;
                  if (minutesUntil < 0) {
                    // Si l'heure est passée, considérer que c'est pour demain
                    arrivalTime = arrivalTime.add(const Duration(days: 1));
                    minutesUntil = arrivalTime.difference(now).inMinutes;
                  }
                  station.statutTexte =
                      'Station sélectionnée (Arrivée à ${station.heureArrivee} - dans $minutesUntil min)';
                } else {
                  station.statutTexte =
                      'Station sélectionnée (Arrivée à ${station.heureArrivee})';
                }
              } catch (e) {
                print('Erreur lors du calcul des minutes: $e');
                station.statutTexte =
                    'Station sélectionnée (Arrivée à ${station.heureArrivee})';
              }
            } else {
              station.statutTexte = 'Station sélectionnée';
            }
          }
        }
      }
    });

    print('✅ Synchronisation terminée');
  }

  // Méthode pour formater correctement les heures
  String _formatTimeCorrectly(String timeString) {
    final now = DateTime.now();
    final departTime = DateTimeUtils.parseTimeString(timeString, now);

    if (departTime != null) {
      return departTime.formatHHMM();
    }

    // Vérifier si le format est correct (HH:MM)
    final RegExp timePattern = RegExp(r'^([0-1]?[0-9]|2[0-3]):([0-5][0-9])$');
    if (timePattern.hasMatch(timeString)) {
      // Le format est correct, retourner tel quel
      return timeString;
    }

    // Si le format est incorrect, générer une heure par défaut
    final defaultTime = now.add(const Duration(minutes: 30));
    return '${defaultTime.hour.toString().padLeft(2, '0')}:${defaultTime.minute.toString().padLeft(2, '0')}';
  }

  // Méthode pour calculer le temps entre deux stations
  int calculerTempsEntreLesStations(
    StationInfo stationA,
    StationInfo stationB,
  ) {
    // Extraire les coordonnées
    final latA = stationA.coordonnees.latitude;
    final lngA = stationA.coordonnees.longitude;
    final latB = stationB.coordonnees.latitude;
    final lngB = stationB.coordonnees.longitude;

    // Vérifier si les coordonnées sont valides
    if (latA == 0 || lngA == 0 || latB == 0 || lngB == 0) {
      return 10; // Valeur par défaut si les coordonnées ne sont pas valides
    }

    // Calculer la distance en utilisant la formule de Haversine
    const double earthRadius = 6371; // Rayon de la Terre en km
    final double dLat = (latB - latA) * pi / 180;
    final double dLon = (lngB - lngA) * pi / 180;
    final double a = sin(dLat / 2) * sin(dLat / 2) +
        cos(latA * pi / 180) *
            cos(latB * pi / 180) *
            sin(dLon / 2) *
            sin(dLon / 2);
    final double c = 2 * atan2(sqrt(a), sqrt(1 - a));
    final double distance = earthRadius * c;

    // Calculer le temps en fonction de la distance
    // Vitesse moyenne d'un bus en ville : environ 25 km/h
    // Temps en minutes = (distance / vitesse) * 60
    const double vitesseMoyenne = 25; // km/h
    int tempsEstime = (distance / vitesseMoyenne * 60).ceil();

    // S'assurer que le temps est au moins de 3 minutes
    return tempsEstime < 3 ? 3 : tempsEstime;
  }

  Widget _buildInfoItem(IconData icon, String title, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: Colors.grey[600]),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Colors.grey[700],
                ),
              ),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

// Remplacer la méthode _buildHeader existante par celle-ci (hauteur réduite)
  Widget _buildHeader() {
    return Stack(
      children: [
        // Image de fond avec dégradé - HAUTEUR RÉDUITE à 180px au lieu de 220px
        Container(
          height: 180, // Réduit de 220px à 180px
          width: double.infinity,
          decoration: BoxDecoration(
            color: Theme.of(context).primaryColor,
            image: DecorationImage(
              image: const NetworkImage(
                'https://source.unsplash.com/random/1000x400/?bus,station,transport',
              ),
              fit: BoxFit.cover,
              colorFilter: const ColorFilter.mode(
                Color(0x4D000000),
                BlendMode.darken,
              ),
              onError: (_, __) {},
            ),
          ),
        ),
        // Dégradé pour améliorer la lisibilité du texte
        Container(
          height: 180, // Réduit également ici
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.transparent, Colors.black.withOpacity(0.7)],
            ),
          ),
        ),
        // Bouton de retour
        Positioned(
          top: 40,
          left: 16,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.3),
              borderRadius: BorderRadius.circular(12),
            ),
            child: IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.white),
              onPressed: () {
                Navigator.pop(context);
              },
            ),
          ),
        ),
        // Informations de la station - ajustées pour la hauteur réduite
        Positioned(
          bottom: 16, // Réduit de 20px à 16px
          left: 16,
          right: 16,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Badge de statut
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4, // Réduit de 6px à 4px
                ),
                decoration: BoxDecoration(
                  color: Colors.green,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'ACTIF',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
              const SizedBox(height: 6), // Réduit de 8px à 6px
              // Nom de la station
              Text(
                widget.station.nom,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24, // Réduit de 28px à 24px
                  fontWeight: FontWeight.bold,
                  shadows: [
                    Shadow(
                      offset: Offset(0, 1),
                      blurRadius: 3.0,
                      color: Color.fromARGB(130, 0, 0, 0),
                    ),
                  ],
                ),
              ),
              // Adresse
              Row(
                children: [
                  const Icon(Icons.location_on,
                      color: Colors.white, size: 14), // Réduit de 16px à 14px
                  const SizedBox(width: 4),
                  Text(
                    widget.station.adresse ?? 'Adresse non disponible',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13), // Réduit de 14px à 13px
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

// Remplacer la méthode _buildStationsList existante par celle-ci
  Widget _buildStationsList() {
    if (_isLoadingTrajet) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Chargement du trajet...'),
          ],
        ),
      );
    }

    if (_trajetsDetails.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.directions_bus_outlined,
              size: 48,
              color: Colors.grey,
            ),
            const SizedBox(height: 16),
            const Text(
              'Aucun trajet disponible',
              style: TextStyle(fontSize: 16, color: Colors.grey),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () {
                setState(() {
                  _isLoadingTrajet = true;
                });
                _loadTrajetDetails();
              },
              icon: const Icon(Icons.refresh),
              label: const Text('Réessayer'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      );
    }

    // TRÈS IMPORTANT: Vérifier la cohérence entre l'horaire sélectionné et le trajet affiché
    if (_selectedHoraire != null && _trajetsDetails.isNotEmpty) {
      final trajet = _trajetsDetails[0];
      final bool busNumberMatch =
          trajet.busNumber == _selectedHoraire!.busNumber;
      final bool busIdMatch = trajet.bus_id == _selectedHoraire!.bus_id;

      if (!busNumberMatch && !busIdMatch) {
        print('⚠️ Incohérence détectée entre l\'horaire et le trajet!');
        print(
            '   Horaire: ${_selectedHoraire!.busNumber} (ID: ${_selectedHoraire!.bus_id})');
        print('   Trajet: ${trajet.busNumber} (ID: ${trajet.bus_id})');
        trajet.busNumber = _selectedHoraire!.busNumber;
        trajet.ligne.numero = _selectedHoraire!.busNumber;

        // Resynchroniser les données
        _synchronizeData();

        // Recharger le trajet correct
        setState(() => _isLoadingTrajet = true);
        if (_selectedHoraire!.bus_id.isNotEmpty) {
          _loadTrajetDetailsByHoraire(
            _selectedHoraire!.bus_id,
            _selectedHoraire!.heure,
          );
        } else {
          _loadTrajetDetails(
            busId: _selectedHoraire!.busNumber,
            heureDepart: _selectedHoraire!.heure,
          );
        }

        // Afficher un indicateur de chargement pendant la correction
        return const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Chargement du trajet correct...'),
            ],
          ),
        );
      }
    }

    // Utiliser le premier trajet pour l'exemple
    final trajetDetail = _trajetsDetails[0];

    // Obtenir l'heure actuelle
    final now = DateTime.now();

    // Determine if the bus has departed based on the trajet's departure time
    DateTime? departTime;
    try {
      if (trajetDetail.horaire.depart.isNotEmpty) {
        departTime = DateTimeUtils.parseTimeString(
          trajetDetail.horaire.depart,
          now,
        );
      }
    } catch (e) {
      print('Error parsing depart time for bus departed check: $e');
    }
    final bool busDeparted = departTime != null
        ? DateTimeUtils.isBusDeparted(departTime, now)
        : false;

    // CORRECTION CRITIQUE: Assurer que les temps d'arrivée sont cohérentes avec l'onglet Horaires
    if (_horaires.isNotEmpty) {
      final Horaire nextSchedule = _horaires[0];
      final int waitingMinutes = nextSchedule.minutesUntil;

      // Mettre à jour le temps d'arrivée pour la station actuelle
      for (var station in trajetDetail.stations) {
        if (station.id == widget.station.id) {
          // Calculer l'heure d'arrivée exacte basée sur le temps d'attente de l'horaire
          final arrivalDateTime = now.add(Duration(minutes: waitingMinutes));
          if (station.heureArrivee == null || station.heureArrivee!.isEmpty) {
            station.heureArrivee = DateFormat('HH:mm').format(arrivalDateTime);
          }
          // Mettre à jour le texte de statut
          station.statutTexte =
              'Station sélectionnée (Arrivée à ${station.heureArrivee} - dans $waitingMinutes min)';
          break;
        }
      }
    }

    return SingleChildScrollView(
      child: Column(
        children: [
          // Route header - Déplacé en haut et avec un margin réduit
          Container(
            margin: const EdgeInsets.fromLTRB(16, 8, 16, 8), // Marges réduites
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  _hexToColor(
                    trajetDetail.ligne.couleur ?? '#1976D2',
                  ).withOpacity(0.8),
                  _hexToColor(trajetDetail.ligne.couleur ?? '#1976D2'),
                ],
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: _hexToColor(
                    trajetDetail.ligne.couleur ?? '#1976D2',
                  ).withOpacity(0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'Bus ${trajetDetail.ligne.numero}', // Display Line number
                        style: TextStyle(
                          color: _hexToColor(
                            trajetDetail.ligne.couleur ?? '#1976D2',
                          ),
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Direction ${trajetDetail.destination}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.schedule, color: Colors.white, size: 16),
                      const SizedBox(width: 8),
                      Text(
                        'Départ: ${trajetDetail.horaire.depart ?? "N/A"} - ${trajetDetail.horaire.jour ?? "Aujourd'hui"}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                // Display departure status
                Builder(
                  // Use Builder to access context for time calculation
                  builder: (context) {
                    String departureStatus = '';
                    if (departTime != null) {
                      departureStatus = DateTimeUtils.formatTimeDifference(
                        departTime,
                        now,
                      );
                    }
                    return departureStatus.isNotEmpty
                        ? Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: busDeparted
                                  ? Colors.green.withOpacity(0.3)
                                  : Colors.orange.withOpacity(0.3),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color:
                                    busDeparted ? Colors.green : Colors.orange,
                                width: 1,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  busDeparted
                                      ? Icons.directions_bus
                                      : Icons.access_time,
                                  color: Colors.white,
                                  size: 16,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  departureStatus,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          )
                        : const SizedBox.shrink(); // Hide if no status
                  },
                ),
              ],
            ),
          ),

          // List of stations - Maintenant sous le header et occupe plus d'espace
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: ListView.builder(
              shrinkWrap:
                  true, // Important pour le SingleChildScrollView parent
              physics:
                  const NeverScrollableScrollPhysics(), // Empêche le scrolling de cette ListView
              itemCount: trajetDetail.stations.length,
              itemBuilder: (context, index) {
                final station = trajetDetail.stations[index];
                final bool isCurrentStation = station.id == widget.station.id;

                // Determine color and icon based on status
                Color stationColor;
                IconData stationIcon;
                Color timeColor = Colors.red; // Default color for time/stop
                String stationStatusText =
                    station.statutTexte ?? ''; // Text to display in subtitle

                // Use the status provided by the backend
                switch (station.statut) {
                  case 'visitee':
                    stationColor = Colors.grey;
                    stationIcon = Icons.check_circle;
                    timeColor = Colors.grey; // Grey for visited
                    if (stationStatusText.isEmpty)
                      stationStatusText = 'Déjà desservie';
                    break;
                  case 'actuelle':
                    stationColor = Colors.blue;
                    stationIcon = busDeparted
                        ? Icons.directions_bus
                        : Icons.play_circle_fill;
                    timeColor = Colors.blue; // Blue for current
                    if (stationStatusText.isEmpty) {
                      stationStatusText = busDeparted
                          ? 'Bus actuellement à cette station'
                          : 'Station de départ';
                    }
                    break;
                  case 'selectionnee':
                    stationColor = Colors.green;
                    stationIcon = Icons.place;
                    timeColor = Colors.green; // Green for selected
                    if (stationStatusText.isEmpty)
                      stationStatusText = 'Station sélectionnée';
                    break;
                  case 'prochaine':
                    stationColor = Colors.amber;
                    stationIcon = Icons.arrow_forward;
                    timeColor = Colors.amber; // Amber for next
                    if (stationStatusText.isEmpty)
                      stationStatusText = 'Prochaine station';
                    break;
                  default: // a_venir
                    stationColor = Colors.red;
                    stationIcon = Icons.schedule;
                    timeColor = Colors.red; // Red for upcoming
                    if (stationStatusText.isEmpty)
                      stationStatusText = 'À venir';
                    break;
                }

                // Append estimated arrival time if available from backend and not already in the statutTexte
                if (station.heureArrivee != null &&
                    station.statut != 'visitee' &&
                    !stationStatusText.contains(station.heureArrivee!)) {
                  try {
                    final arrivalDateTime = DateTimeUtils.parseTimeString(
                      station.heureArrivee!,
                      now,
                    );
                    if (arrivalDateTime != null) {
                      final int minutesDifference =
                          arrivalDateTime.difference(now).inMinutes;
                      if (minutesDifference >= 0) {
                        stationStatusText +=
                            ' (Arrivée à ${station.heureArrivee} - dans $minutesDifference min)';
                      } else {
                        // Bus has passed this station
                        stationStatusText +=
                            ' (Passage à ${station.heureArrivee} - il y a ${minutesDifference.abs()} min)';
                      }
                    } else {
                      stationStatusText +=
                          ' (Arrivée à ${station.heureArrivee})';
                    }
                  } catch (e) {
                    print(
                      'Error formatting arrival time: ${station.heureArrivee} - $e',
                    );
                    stationStatusText +=
                        ' (Arrivée: ${station.heureArrivee})'; // Fallback display
                  }
                } else if (station.statut == 'visitee') {
                  // Pour les stations visitées, afficher l'heure de passage passée
                  if (station.heureArrivee != null &&
                      !stationStatusText.contains(station.heureArrivee!)) {
                    stationStatusText += ' (Passage à ${station.heureArrivee})';
                  }
                }

                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: BoxDecoration(
                    color:
                        isCurrentStation ? stationColor.withOpacity(0.1) : null,
                    borderRadius: BorderRadius.circular(12),
                    border: isCurrentStation
                        ? Border.all(color: stationColor)
                        : null,
                  ),
                  child: Column(
                    children: [
                      if (index > 0)
                        Padding(
                          padding: const EdgeInsets.only(left: 36),
                          child: Container(
                            width: 2,
                            height: 24,
                            color: Colors.grey[300],
                          ),
                        ),
                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        leading: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: isCurrentStation
                                ? stationColor
                                : stationColor.withOpacity(0.2),
                            shape: BoxShape.circle,
                            boxShadow: isCurrentStation
                                ? [
                                    BoxShadow(
                                      color: stationColor.withOpacity(0.4),
                                      blurRadius: 8,
                                      offset: const Offset(0, 2),
                                    ),
                                  ]
                                : null,
                          ),
                          child: Icon(
                            stationIcon,
                            color:
                                isCurrentStation ? Colors.white : stationColor,
                            size: 20,
                          ),
                        ),
                        title: Text(
                          station.nom,
                          style: TextStyle(
                            fontWeight: isCurrentStation
                                ? FontWeight.bold
                                : FontWeight.normal,
                            color: isCurrentStation ? stationColor : null,
                            fontSize: 16,
                          ),
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            stationStatusText, // Use the constructed status text
                            style: TextStyle(
                              fontSize: 12,
                              color: isCurrentStation
                                  ? stationColor
                                  : Colors.grey[600],
                              fontWeight: isCurrentStation
                                  ? FontWeight.w500
                                  : FontWeight.normal,
                            ),
                          ),
                        ),
                        // Display +X min or stop time if needed
                        trailing: station.statut != 'visitee' || !busDeparted
                            ? Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: timeColor.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: timeColor.withOpacity(0.5),
                                  ),
                                ),
                                child: Text(
                                  // Display stop time from backend data
                                  '+${station.tempsArret} min',
                                  style: TextStyle(
                                    color: timeColor,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                              )
                            : null, // Hide trailing for visited stations if bus departed
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _getNextSchedule() {
    if (_horaires.isEmpty) {
      return const SizedBox();
    }

    // Prendre le premier horaire (le plus proche)
    final nextSchedule = _horaires[0];

    // IMPORTANT: Utiliser directement la valeur de minutesUntil sans aucun ajustement
    // Si minutesUntil vient d'être modifié par le backend, nous utiliserons cette valeur telle quelle
    final minutesUntil = nextSchedule.minutesUntil;

    // Trouver la prochaine station dans le trajet si disponible
    String destination = nextSchedule.destination;
    int tempsEstime = minutesUntil;

    // Essayer de trouver la prochaine station après cette station dans le trajet
    if (_trajetsDetails.isNotEmpty) {
      final trajetDetail = _trajetsDetails[0];
      int currentStationIndex = -1;

      // Trouver l'index de la station actuelle dans le trajet
      for (int i = 0; i < trajetDetail.stations.length; i++) {
        if (trajetDetail.stations[i].id == widget.station.id) {
          currentStationIndex = i;
          break;
        }
      }

      // Si on a trouvé la station actuelle et qu'il y a une station suivante
      if (currentStationIndex >= 0 &&
          currentStationIndex < trajetDetail.stations.length - 1) {
        // Récupérer le nom de la prochaine station
        final nextStation = trajetDetail.stations[currentStationIndex + 1];
        destination = "Vers ${nextStation.nom}";
        // Utiliser le temps d'arrêt de la station suivante si disponible
        if (nextStation.tempsArret > 0) {
          tempsEstime = nextStation.tempsArret;
        }
      }
    }

    // Déterminer la couleur en fonction du temps d'attente
    Color timeColor;
    String timeIcon;
    String timeMessage;

    if (minutesUntil <= 2) {
      timeColor = Colors.red;
      timeIcon = 'En approche';
      timeMessage = 'Le bus arrive!';
    } else if (minutesUntil <= 5) {
      timeColor = Colors.orange;
      timeIcon = 'Imminent';
      timeMessage = 'Préparez-vous!';
    } else if (minutesUntil <= 15) {
      timeColor = Colors.amber;
      timeIcon = 'Bientôt';
      timeMessage = 'Arrivée imminente';
    } else {
      timeColor = Colors.green;
      timeIcon = 'En attente';
      timeMessage = 'Vous avez le temps';
    }

    // Ajouter un texte spécial pour les horaires longs
    if (minutesUntil > 60) {
      timeMessage = 'Plus d\'une heure d\'attente';
    }

    // Calcul de l'heure précise d'arrivée pour affichage
    final now = DateTime.now();
    final arrivalTime = now.add(Duration(minutes: minutesUntil));
    final formattedArrivalTime = DateFormat('HH:mm').format(arrivalTime);

    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Theme.of(context).primaryColor.withOpacity(0.8),
            Theme.of(context).primaryColor,
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Theme.of(context).primaryColor.withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.directions_bus_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Prochain passage',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.access_time,
                        size: 16,
                        color: Colors.white.withOpacity(0.9),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        nextSchedule
                            .heure, // Heure directement du backend sans ajustement
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.9),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
            child: Row(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      nextSchedule.busNumber,
                      style: TextStyle(
                        color: Theme.of(context).primaryColor,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        destination,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.red.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: Colors.red.withOpacity(0.4),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.timer,
                                  size: 14,
                                  color: Colors.white.withOpacity(0.9),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'Arrêt: ${nextSchedule.tempsArret} min',
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(0.9),
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (nextSchedule.isLate)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.orange.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: Colors.orange.withOpacity(0.4),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.warning,
                                    size: 14,
                                    color: Colors.white.withOpacity(0.9),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Retard: ${nextSchedule.delay} min',
                                    style: TextStyle(
                                      color: Colors.white.withOpacity(0.9),
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: timeColor.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: timeColor.withOpacity(0.4)),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        minutesUntil <= 5
                            ? Icons.directions_run
                            : Icons.directions_walk,
                        color: Colors.white,
                        size: 18,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        // Calculate hours and remaining minutes
                        '${minutesUntil ~/ 60 > 0 ? '${minutesUntil ~/ 60}h ' : ''}${minutesUntil % 60} min',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        timeIcon,
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.9),
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // Add status indicator at the bottom of the card with the precise arrival time
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: timeColor.withOpacity(0.8),
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(20),
                bottomRight: Radius.circular(20),
              ),
            ),
            child: Center(
              child: Text(
                '$timeMessage (Arrivée à $formattedArrivalTime)',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _loadLigneInfo() async {
    try {
      // Essayer d'abord de récupérer la ligne à partir de l'ID de la station
      if (widget.station.ligne != null && widget.station.ligne!.isNotEmpty) {
        final ligne = await _ligneService.getLigneById(widget.station.ligne!);
        if (ligne != null) {
          setState(() {
            _ligneInfo = {
              'id': ligne.id,
              'numero':
                  ligne.numero, // S'assurer d'utiliser le numéro de la ligne
              'nom': ligne.nom,
              'couleur': ligne.couleur ?? '#1976D2',
            };
            _isLoading = false;
          });
          print('✅ Ligne info chargée depuis l\'ID de station: $_ligneInfo');
          print(
              'Debug - ID: ${ligne.id}, Numero: ${ligne.numero}, Nom: ${ligne.nom}, Couleur: ${ligne.couleur}'); // Log added
          return;
        }
      }

      // Si pas d'ID de ligne dans la station ou ligne non trouvée, essayer de récupérer depuis le trajet
      if (_trajetsDetails.isNotEmpty) {
        final trajet = _trajetsDetails[0];
        setState(() {
          _ligneInfo = {
            'id': trajet.ligne.id,
            'numero': trajet
                .ligne.numero, // S'assurer d'utiliser le numéro de la ligne
            'nom': trajet.ligne.nom,
            'couleur': trajet.ligne.couleur ?? '#1976D2',
          };
          _isLoading = false;
        });
        print('✅ Ligne info chargée depuis le trajet: $_ligneInfo');
        print(
            'Debug - ID: ${trajet.ligne.id}, Numero: ${trajet.ligne.numero}, Nom: ${trajet.ligne.nom}, Couleur: ${trajet.ligne.couleur}'); // Log added
        return;
      }

      // Si toujours pas d'info, utiliser les valeurs par défaut
      print('⚠️ Pas d\'informations de ligne disponibles');
      _setDefaultLigneInfo();
    } catch (e) {
      print('🚨 Erreur lors du chargement de la ligne: $e');
      _setDefaultLigneInfo();
    }
  }

  void _setDefaultLigneInfo() {
    setState(() {
      _ligneInfo = {
        'id': '10', // ID par défaut
        'numero': '10', // Numéro de ligne par défaut
        'nom': 'Teboulbou - Cité Izdihar',
        'couleur': '#733131'
      };
      _isLoading = false;
    });
    print('ℹ️ Utilisation des infos de ligne par défaut: $_ligneInfo');
  }

  Future<void> _loadHoraires() async {
    setState(() {
      _isLoadingHoraires = true;
      _horaires = [];
      _trajetStations = [];
      _selectedHoraire = null;
    });

    try {
      final horaires =
          await _horaireService.getHorairesForStation(widget.station.id);

      // Trier les horaires par heure de départ
      horaires.sort((a, b) {
        final timeA = DateTimeUtils.parseTimeString(a.heure, DateTime.now());
        final timeB = DateTimeUtils.parseTimeString(b.heure, DateTime.now());
        return timeA?.compareTo(timeB ?? DateTime.now()) ?? 0;
      });

      setState(() {
        _horaires = horaires;
        _isLoadingHoraires = false;
      });

      // Si nous avons des horaires et des détails de trajet, synchroniser les données
      if (_horaires.isNotEmpty && _trajetsDetails.isNotEmpty) {
        _synchronizeData();
      }

      print("Horaires disponibles:");
      for (var h in _horaires) {
        print(
            "Bus ${h.busNumber} - Départ: ${h.heure} - Minutes jusqu'à l'arrivée: ${h.minutesUntil}");
      }
    } catch (e) {
      print("Erreur lors du chargement des horaires: $e");
      setState(() {
        _isLoadingHoraires = false;
      });
    }
  }

  void _onScheduleSelected(Horaire horaireSelectionne) {
    print(
        "🔄 Horaire sélectionné: Bus ${horaireSelectionne.busNumber}, ID: ${horaireSelectionne.bus_id}, Heure: ${horaireSelectionne.heure}");

    if (horaireSelectionne.bus_id.isEmpty &&
        horaireSelectionne.busNumber.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Impossible de charger ce trajet: aucun identifiant d\'horaire disponible'),
          behavior: SnackBarBehavior.floating,
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    setState(() {
      _selectedHoraire = horaireSelectionne;
      // Mettre l'horaire sélectionné en première position
      _horaires.remove(horaireSelectionne);
      _horaires.insert(0, horaireSelectionne);
      _trajetsDetails = [];
      _isLoadingTrajet = true;
    });

    // Priorité à l'ID MongoDB du bus
    if (horaireSelectionne.bus_id.isNotEmpty &&
        RegExp(r'^[0-9a-fA-F]{24}$').hasMatch(horaireSelectionne.bus_id)) {
      print(
          "📍 Chargement du trajet avec l'ID MongoDB: ${horaireSelectionne.bus_id}");
      _loadTrajetDetailsByHoraire(
        horaireSelectionne.bus_id,
        horaireSelectionne.heure,
      );
    } else {
      print(
          "📍 Chargement du trajet avec le numéro de bus: ${horaireSelectionne.busNumber}");
      _loadTrajetDetails(
        busId: horaireSelectionne.busNumber,
        heureDepart: horaireSelectionne.heure,
      );
    }

    _tabController.animateTo(1); // Passer à l'onglet trajet
  }

  Future<void> _loadTrajetDetailsByHoraire(
    String busId,
    String heureDepart,
  ) async {
    try {
      setState(() => _isLoadingTrajet = true);

      print(
          '🔍 Chargement du trajet pour bus_id=$busId, heure_depart=$heureDepart');

      // IMPORTANT: Vérifier si busId est un ID Mongo ou un numéro de bus
      bool isMongoId = RegExp(r'^[0-9a-fA-F]{24}$').hasMatch(busId);

      if (!isMongoId && _selectedHoraire != null) {
        // Si ce n'est pas un ID MongoDB mais un numéro de bus, utiliser l'ID réel
        busId = _selectedHoraire!.bus_id;
        print('⚠️ Conversion du numéro de bus en ID MongoDB: $busId');
      }

      if (busId.isEmpty) {
        print('⚠️ bus_id est vide, impossible de charger le trajet');
        setState(() => _isLoadingTrajet = false);
        return;
      }

      final trajets = await _stationService.getTrajetDetailsByHoraireId(
        widget.station.id,
        busId,
        heureDepart,
      );

      if (mounted) {
        if (trajets.isNotEmpty) {
          print('✅ Trajet récupéré avec succès: ${trajets.length} trajets');

          // Mettre à jour les informations du trajet avec l'horaire sélectionné
          for (var trajet in trajets) {
            // Assurez-vous que les infos du bus dans le trajet correspondent à l'horaire sélectionné
            trajet.busNumber = _selectedHoraire?.busNumber ??
                busId; // Utilisez busNumber de l'horaire
            trajet.bus_id = _selectedHoraire?.bus_id ??
                busId; // Utilisez bus_id de l'horaire
            // Ne pas écraser trajet.horaire.depart ici, il vient de l'API pour ce trajet
            // --- Ajout pour s'assurer que numero de ligne est correct ---
            if (_selectedHoraire != null) {
              trajet.ligne.numero = _selectedHoraire!
                  .busNumber; // Utiliser le numéro de bus de l'horaire
              print(
                  'Debug: Mis à jour trajet.ligne.numero avec: ${_selectedHoraire!.busNumber}');
            } else {
              print(
                  'Debug: Horaire sélectionné est null, impossible de mettre à jour trajet.ligne.numero');
            }
            // --------------------------------------------------------
          }

          setState(() {
            _trajetsDetails = trajets;
            _isLoadingTrajet = false;
          });

          // Synchroniser les données
          _synchronizeData();
        } else {
          print('❌ Aucun trajet trouvé pour bus_id=$busId à $heureDepart');
          _loadTrajetDetails(busId: busId, heureDepart: heureDepart);
        }
      }
    } catch (e) {
      print('🚨 Erreur lors du chargement du trajet par horaire: $e');
      if (mounted) {
        setState(() => _isLoadingTrajet = false);
        _loadTrajetDetails(busId: busId, heureDepart: heureDepart);
      }
    }
  }

  void _validateAndFixTravelTimes(TrajetDetails trajet) {
    final now = DateTime.now();

    // Vérifier si l'heure de départ est bien définie
    if (trajet.horaire.depart.isEmpty) {
      // Utiliser une heure par défaut
      final defaultTime = now.add(const Duration(minutes: 30));
      trajet.horaire.depart = DateFormat('HH:mm').format(defaultTime);
    }

    // Trouver la station sélectionnée dans le trajet
    int selectedIndex = -1;
    for (int i = 0; i < trajet.stations.length; i++) {
      if (trajet.stations[i].id == widget.station.id) {
        selectedIndex = i;
        break;
      }
    }

    if (selectedIndex == -1) return; // Station non trouvée

    // Si on a un horaire sélectionné, utiliser son temps d'attente
    int waitingMinutes = 30; // Valeur par défaut
    if (_selectedHoraire != null) {
      waitingMinutes = _selectedHoraire!.minutesUntil;
    } else if (_horaires.isNotEmpty) {
      waitingMinutes = _horaires[0].minutesUntil;
    }

    // Calculer l'heure de départ de la première station
    DateTime firstStationTime = now.add(Duration(minutes: waitingMinutes));
    if (selectedIndex > 0) {
      // Si la station sélectionnée n'est pas la première, ajuster l'heure
      int minutesToSelectedStation = 0;

      // Calculer le temps total nécessaire pour atteindre la station sélectionnée
      for (int i = 0; i < selectedIndex; i++) {
        // Ajouter le temps de trajet entre stations + temps d'arrêt
        int travelTime = 5; // Temps par défaut entre stations
        travelTime += trajet.stations[i].tempsArret;
        minutesToSelectedStation += travelTime;
      }

      // Ajuster l'heure de la première station
      firstStationTime =
          now.add(Duration(minutes: waitingMinutes - minutesToSelectedStation));
    }

    // Mettre à jour l'heure de départ du trajet
    trajet.horaire.depart = DateFormat('HH:mm').format(firstStationTime);

    // Recalculer les heures d'arrivée pour toutes les stations
    DateTime stationTime = firstStationTime;
    for (int i = 0; i < trajet.stations.length; i++) {
      StationInfo station = trajet.stations[i];

      // Définir l'heure d'arrivée pour cette station
      station.heureArrivee = DateFormat('HH:mm').format(stationTime);

      // Si ce n'est pas la dernière station, ajouter le temps pour la station suivante
      if (i < trajet.stations.length - 1) {
        // Ajouter le temps d'arrêt à cette station
        int stopTime = station.tempsArret ?? 5;

        // Ajouter le temps de trajet jusqu'à la prochaine station (calcul basé sur la distance)
        int travelTime = 5; // Temps par défaut entre stations
        if (i < trajet.stations.length - 1) {
          double distance = _calculateDistance(
              station.coordonnees.latitude,
              station.coordonnees.longitude,
              trajet.stations[i + 1].coordonnees.latitude,
              trajet.stations[i + 1].coordonnees.longitude);

          // Estimation simple: 1 km prend environ 3 minutes en bus urbain
          travelTime = (distance * 3).ceil();
          if (travelTime < 3) travelTime = 3; // Temps minimum
        }

        // Avancer l'heure pour la prochaine station
        stationTime = stationTime.add(Duration(minutes: stopTime + travelTime));
      }

      // Mettre à jour minutesDepuisDepart
      station.minutesDepuisDepart =
          firstStationTime.difference(stationTime).inMinutes.abs();
    }
  }

// Calcul de distance entre deux points GPS (formule Haversine)
  double _calculateDistance(
      double lat1, double lon1, double lat2, double lon2) {
    const R = 6371.0; // Rayon de la Terre en km
    final dLat = _toRadians(lat2 - lat1);
    final dLon = _toRadians(lon2 - lon1);

    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_toRadians(lat1)) *
            cos(_toRadians(lat2)) *
            sin(dLon / 2) *
            sin(dLon / 2);

    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return R * c; // Distance en km
  }

  double _toRadians(double deg) {
    return deg * (pi / 180.0);
  }

// Normalisation robuste de l'heure (ex: "20:30:00" → "20:30")
  String normalizeHeure(String input) {
    if (input.contains(":")) {
      final parts = input.split(":");
      if (parts.length >= 2) {
        return '${parts[0].padLeft(2, '0')}:${parts[1].padLeft(2, '0')}';
      }
    }
    return input;
  }

  Future<void> _loadTrajetDetails({String? busId, String? heureDepart}) async {
    try {
      setState(() => _isLoadingTrajet = true);

      // Priorité à l'horaire sélectionné
      if (_selectedHoraire != null) {
        busId = _selectedHoraire!.bus_id.isNotEmpty
            ? _selectedHoraire!.bus_id
            : _selectedHoraire!.busNumber;
        heureDepart = _selectedHoraire!.heure;
      } else if (_horaires.isNotEmpty) {
        busId = _horaires[0].bus_id.isNotEmpty
            ? _horaires[0].bus_id
            : _horaires[0].busNumber;
        heureDepart = _horaires[0].heure;
      }

      print('Chargement du trajet: busId=$busId, heureDepart=$heureDepart');

      // Récupérer les détails du trajet sans modification locale des heures
      final trajets = await _stationService.getTrajetDetails(
        widget.station.id,
        busId,
        heureDepart,
      );

      if (mounted) {
        if (trajets.isNotEmpty) {
          setState(() {
            _trajetsDetails = trajets;
            _isLoadingTrajet = false;
          });

          // Mettre à jour les informations de ligne à partir du trajet
          if (_trajetsDetails.isNotEmpty) {
            final trajet = _trajetsDetails[0];
            // --- Ajout pour s'assurer que numero de ligne est correct dans _trajetsDetails[0] ---
            if (_selectedHoraire != null) {
              trajet.ligne.numero = _selectedHoraire!.busNumber;
              print(
                  'Debug: Mis à jour trajet.ligne.numero avec: ${_selectedHoraire!.busNumber}');
            } else if (_horaires.isNotEmpty) {
              trajet.ligne.numero = _horaires[0].busNumber;
              print(
                  'Debug: Mis à jour trajet.ligne.numero avec (fallback): ${_horaires[0].busNumber}');
            }
            // -------------------------------------------------------------------------------------

            // Mettre à jour _ligneInfo APRÈS avoir corrigé le numéro de ligne dans trajet.ligne.numero
            setState(() {
              _ligneInfo = {
                'id': trajet.ligne.id,
                'numero': trajet
                    .ligne.numero, // Maintenant, utilise le numéro corrigé
                'nom': trajet.ligne.nom,
                'couleur': trajet.ligne.couleur ?? '#1976D2',
              };
            });

            print(
                '✅ Ligne info mise à jour depuis le trajet (après correction): $_ligneInfo');
          }

          // Ne pas appeler _synchronizeData pour éviter de recalculer les heures

          _updateBusInfoOnly();

          // Appeler la nouvelle méthode pour mettre à jour _ligneInfo
          _updateLigneInfoFromTrajet();
        } else {
          setState(() => _isLoadingTrajet = false);
        }
      }
    } catch (e) {
      print("Erreur: $e");
      if (mounted) setState(() => _isLoadingTrajet = false);
    }
  }

// Nouvelle méthode qui met à jour uniquement les infos de bus sans toucher aux horaires
  void _updateBusInfoOnly() {
    if (_horaires.isEmpty || _trajetsDetails.isEmpty) return;

    final Horaire horaire = _selectedHoraire ?? _horaires[0];

    setState(() {
      for (var trajet in _trajetsDetails) {
        trajet.busNumber = horaire.busNumber;
        trajet.bus_id = horaire.bus_id;
        // Ne pas écraser le numéro de ligne ici
        // trajet.ligne.numero = horaire.busNumber;

        // Marquer la station actuelle comme "sélectionnée"
        for (var station in trajet.stations) {
          if (station.id == widget.station.id) {
            station.statut = 'selectionnee';
          }
        }
      }
    });
  }

  void _synchronizeDataWithHoraire(Horaire horaire) {
    if (_trajetsDetails.isEmpty || _trajetsDetails[0].stations.isEmpty) {
      return;
    }

    final now = DateTime.now();

    setState(() {
      for (var trajetDetail in _trajetsDetails) {
        for (var station in trajetDetail.stations) {
          // Si c'est la station que nous visualisons
          if (station.id == widget.station.id) {
            // IMPORTANT: Ne PAS recalculer heureArrivee
            // Utiliser l'heure existante du serveur pour calculer les minutes restantes

            if (station.heureArrivee != null &&
                station.heureArrivee!.isNotEmpty) {
              try {
                // Parser l'heure d'arrivée fournie par le serveur
                final parts = station.heureArrivee!.split(':');
                final arrivalTime = DateTime(
                  now.year,
                  now.month,
                  now.day,
                  int.parse(parts[0]),
                  int.parse(parts[1]),
                );

                // Si l'heure est dans le passé, considérer que c'est pour demain
                DateTime targetTime = arrivalTime;
                if (arrivalTime.isBefore(now)) {
                  targetTime = arrivalTime.add(const Duration(days: 1));
                }

                // Calculer les minutes jusqu'à l'arrivée basé sur l'heure du serveur
                final int actualWaitingMinutes =
                    targetTime.difference(now).inMinutes;

                // Mettre à jour SEULEMENT le texte de statut
                station.statutTexte =
                    'Station sélectionnée (Arrivée à ${station.heureArrivee} - dans $actualWaitingMinutes min)';

                print('Synchronisation avec horaire:');
                print('  Station: ${widget.station.nom}');
                print('  Heure serveur conservée: ${station.heureArrivee}');
                print('  Minutes calculées: $actualWaitingMinutes');
                print('  Minutes de l\'horaire: ${horaire.minutesUntil}');
              } catch (e) {
                print('Erreur lors du parsing de l\'heure: $e');
                // En cas d'erreur, utiliser les minutes de l'horaire
                station.statutTexte =
                    'Station sélectionnée (dans ${horaire.minutesUntil} min)';
              }
            } else {
              // Si pas d'heure du serveur, utiliser les données de l'horaire
              final arrivalDateTime =
                  now.add(Duration(minutes: horaire.minutesUntil));
              station.heureArrivee =
                  DateFormat('HH:mm').format(arrivalDateTime);
              station.statutTexte =
                  'Station sélectionnée (Arrivée à ${station.heureArrivee} - dans ${horaire.minutesUntil} min)';

              print(
                  'Pas d\'heure serveur, utilisation de l\'horaire: ${station.heureArrivee}');
            }

            break;
          }
        }
      }
    });
  }

  void _validateAndCorrectStationStatuses(TrajetDetails trajet) {
    // Obtenir l'heure actuelle pour comparer
    final DateTime now = DateTime.now();

    // Déclarer et initialiser departTime
    DateTime? departTime;
    try {
      if (trajet.horaire.depart.isNotEmpty) {
        final parts = trajet.horaire.depart.split(':');
        departTime = DateTime(
          now.year,
          now.month,
          now.day,
          int.parse(parts[0]),
          int.parse(parts[1]),
        );
      }
    } catch (e) {
      print('Erreur parsing depart time: $e');
      departTime = now.add(const Duration(minutes: 30));
    }

    // Déterminer si le bus a déjà quitté la station de départ
    final bool busDeparted = departTime != null && departTime.isBefore(now);
    print(
        'Bus déjà parti: $busDeparted, heure de départ: ${departTime?.toString() ?? "non définie"}');

    // Identifier la station sélectionnée
    int selectedStationIndex = -1;
    for (int i = 0; i < trajet.stations.length; i++) {
      if (trajet.stations[i].id == widget.station.id) {
        selectedStationIndex = i;
        break;
      }
    }

    // Déterminer la position actuelle du bus en fonction des heures d'arrivée
    int currentBusPositionIndex = 0;

    // Si le bus est parti, on détermine sa position actuelle
    if (busDeparted) {
      for (int i = 0; i < trajet.stations.length; i++) {
        final station = trajet.stations[i];
        if (station.heureArrivee != null && station.heureArrivee!.isNotEmpty) {
          try {
            final parts = station.heureArrivee!.split(':');
            final arrivalTime = DateTime(
              now.year,
              now.month,
              now.day,
              int.parse(parts[0]),
              int.parse(parts[1]),
            );

            // Si l'heure d'arrivée est passée, le bus a déjà visité cette station
            if (arrivalTime.isBefore(now)) {
              currentBusPositionIndex = i;
              print(
                  'Station ${station.nom} déjà visitée, heure: ${station.heureArrivee}');
            } else {
              // Dès qu'on trouve une station où le bus n'est pas encore arrivé, on arrête
              print(
                  'Station ${station.nom} pas encore visitée, heure: ${station.heureArrivee}');
              break;
            }
          } catch (e) {
            print('Erreur parsing arrival time pour ${station.nom}: $e');
          }
        }
      }
    }

    print('Position actuelle du bus: station index $currentBusPositionIndex');
    print('Station sélectionnée: index $selectedStationIndex');

    // Mettre à jour le statut de chaque station
    for (int i = 0; i < trajet.stations.length; i++) {
      final station = trajet.stations[i];

      // Si c'est la station sélectionnée
      if (i == selectedStationIndex) {
        station.statut = 'selectionnee';
      }
      // Si le bus est déjà passé par cette station (indépendamment de la station sélectionnée)
      else if (busDeparted && i <= currentBusPositionIndex) {
        station.statut = 'visitee';
        print('Marquage de la station ${station.nom} comme visitée');
      }
      // Si c'est la station où se trouve actuellement le bus
      else if (i == currentBusPositionIndex + 1 && busDeparted) {
        station.statut = 'actuelle';
      }
      // Si c'est la prochaine station après la position actuelle du bus
      else if (i == currentBusPositionIndex + 2 && busDeparted) {
        station.statut = 'prochaine';
      }
      // Si c'est la première station et que le bus n'est pas encore parti
      else if (i == 0 && !busDeparted) {
        station.statut = 'actuelle';
      }
      // Si c'est la deuxième station et que le bus n'est pas encore parti
      else if (i == 1 && !busDeparted) {
        station.statut = 'prochaine';
      }
      // Sinon, c'est une station à venir
      else {
        station.statut = 'a_venir';
      }

      // Calculer et mettre à jour le texte de statut
      DateTime? arrivalTime;
      if (station.heureArrivee != null && station.heureArrivee!.isNotEmpty) {
        try {
          final parts = station.heureArrivee!.split(':');
          arrivalTime = DateTime(
            now.year,
            now.month,
            now.day,
            int.parse(parts[0]),
            int.parse(parts[1]),
          );
        } catch (e) {
          print('Erreur parsing arrival time: $e');
        }
      }

      String statusText = _getStationStatusText(
        station.statut,
        station.tempsArret,
        busDeparted: busDeparted,
      );

      // Ajouter l'heure d'arrivée si disponible
      if (arrivalTime != null) {
        final String formattedTime = DateFormat('HH:mm').format(arrivalTime);
        int minutesDiff = arrivalTime.difference(now).inMinutes;

        if (minutesDiff >= 0) {
          statusText += ' (Arrivée à $formattedTime - dans $minutesDiff min)';
        } else {
          statusText +=
              ' (Passage à $formattedTime - il y a ${minutesDiff.abs()} min)';
        }
      }

      station.statutTexte = statusText;
    }

    // CORRECTION CRITIQUE: Assurer que les temps d'arrivée sont cohérentes avec l'onglet Horaires
    if (_horaires.isNotEmpty) {
      final Horaire nextSchedule = _horaires[0];
      final int waitingMinutes = nextSchedule.minutesUntil;

      // Mettre à jour le temps d'arrivée pour la station actuelle
      for (var station in trajet.stations) {
        if (station.id == widget.station.id) {
          // Calculer l'heure d'arrivée exacte basée sur le temps d'attente de l'horaire
          final arrivalDateTime = now.add(Duration(minutes: waitingMinutes));
          if (station.heureArrivee == null ||
              station.heureArrivee!.isNotEmpty) {
            station.heureArrivee = DateFormat('HH:mm').format(arrivalDateTime);
          }
          // Mettre à jour le texte de statut
          String statusText = _getStationStatusText(
            station.statut,
            station.tempsArret,
            busDeparted: busDeparted,
          );

          statusText +=
              ' (Arrivée à ${station.heureArrivee} - dans $waitingMinutes min)';
          station.statutTexte = statusText;
          break;
        }
      }
    }
  }

// Modifiez également la méthode _getStationStatusText pour améliorer les messages d'état:

  String _getStationStatusText(String statut, int tempsArret,
      {bool? busDeparted}) {
    final bool busIsGone = busDeparted ?? true;

    switch (statut) {
      case 'visitee':
        return 'Déjà desservie'; // Message simplifié pour les stations visitées
      case 'actuelle':
        return busIsGone ? 'Bus actuellement ici' : 'Station de départ';
      case 'prochaine':
        return busIsGone ? 'Prochaine station' : 'Deuxième arrêt';
      case 'selectionnee':
        return 'Station sélectionnée';
      default: // a_venir
        return busIsGone ? 'À venir' : 'Desservie après le départ';
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _refreshTimer?.cancel();
    super.dispose();
  }

  Color _hexToColor(String hexColor) {
    hexColor = hexColor.replaceAll('#', '') ?? '1976D2';
    if (hexColor.length == 6) {
      hexColor = 'FF$hexColor';
    }
    return Color(int.parse(hexColor, radix: 16));
  }

  Widget _buildLignesSection() {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Row(
                  children: [
                    Icon(Icons.route, color: Colors.blue),
                    SizedBox(width: 8),
                    Text(
                      'Lignes desservant cette station',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                IconButton(
                  icon: Icon(
                    _isFavorite ? Icons.favorite : Icons.favorite_border,
                    color: _isFavorite ? Colors.red : Colors.grey,
                  ),
                  onPressed: _toggleFavorite,
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 120,
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _ligneInfo != null
                      ? Container(
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: _hexToColor(
                              _ligneInfo!['couleur'] ?? '#1976D2',
                            ),
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: _hexToColor(
                                  _ligneInfo!['couleur'] ?? '#1976D2',
                                ).withOpacity(0.4),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              const SizedBox(width: 20),
                              const Icon(
                                Icons.directions_bus,
                                color: Colors.white,
                                size: 32,
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Text(
                                  _ligneInfo!['nom'] ?? 'Ligne inconnue',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 20),
                            ],
                          ),
                        )
                      : Center(
                          child: Text(
                            'Aucune ligne disponible',
                            style: TextStyle(color: Colors.grey[600]),
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHorairesSection() {
    if (_isLoadingHoraires) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Chargement des horaires...'),
          ],
        ),
      );
    }

    if (_horaires.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.access_time_outlined,
              size: 48,
              color: Colors.grey,
            ),
            const SizedBox(height: 16),
            const Text(
              'Aucun horaire disponible',
              style: TextStyle(fontSize: 16, color: Colors.grey),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () {
                setState(() {
                  _isLoadingHoraires = true;
                });
                _loadHoraires();
              },
              icon: const Icon(Icons.refresh),
              label: const Text('Réessayer'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section for the next schedule
        _getNextSchedule(),

        // Section for upcoming schedules
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.schedule, color: Colors.blue, size: 20),
                  SizedBox(width: 8),
                  Text(
                    'Prochains passages',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              TextButton.icon(
                onPressed: () {
                  setState(() {
                    _isLoadingHoraires = true;
                  });
                  _loadHoraires();
                },
                icon: const Icon(Icons.refresh, size: 16),
                label: const Text('Actualiser'),
                style: TextButton.styleFrom(foregroundColor: Colors.blue),
              ),
            ],
          ),
        ),

        // Display last updated time
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Text(
            'Dernière mise à jour: ${DateFormat('HH:mm').format(DateTime.now())}',
            style: TextStyle(color: Colors.grey[600], fontSize: 12),
          ),
        ),

        // List of upcoming schedules
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _horaires.length > 1 ? _horaires.length - 1 : 0,
          itemBuilder: (context, index) {
            // +1 because we already displayed the first schedule
            final horaire = _horaires[index + 1];
            return _buildHoraireCard(horaire);
          },
        ),
      ],
    );
  }

  Widget _buildHoraireCard(Horaire horaire) {
    bool isSelected = _selectedHoraire?.id == horaire.id;
    final now = DateTime.now();
    final arrivalTime = DateTimeUtils.parseTimeString(horaire.heure, now);
    final formattedArrivalTime = arrivalTime != null
        ? DateFormat('HH:mm').format(arrivalTime)
        : horaire.heure;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      elevation: isSelected ? 3 : 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: isSelected
            ? BorderSide(color: Theme.of(context).primaryColor, width: 2)
            : BorderSide.none,
      ),
      child: InkWell(
        onTap: () => _onScheduleSelected(horaire),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: Theme.of(context).primaryColor,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color:
                              Theme.of(context).primaryColor.withOpacity(0.3),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Text(
                        horaire.busNumber,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          horaire.destination,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(Icons.access_time,
                                size: 16, color: Colors.grey),
                            const SizedBox(width: 4),
                            Text(
                              formattedArrivalTime,
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey[600],
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.blue[50],
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.blue[200]!),
                    ),
                    child: Text(
                      'Dans ${horaire.minutesUntil} min',
                      style: TextStyle(
                        color: Colors.blue[700],
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.red[50],
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.red[200]!),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.schedule, size: 12, color: Colors.red[700]),
                        const SizedBox(width: 4),
                        Text(
                          'Arrêt: ${horaire.tempsArret} min',
                          style: TextStyle(
                            color: Colors.red[700],
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (horaire.isLate)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.orange[50],
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.orange[200]!),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.warning_amber_rounded,
                            size: 12,
                            color: Colors.orange[700],
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Retard: ${horaire.delay} min',
                            style: TextStyle(
                              color: Colors.orange[700],
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.green[50],
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.green[200]!),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.speed, size: 12, color: Colors.green[700]),
                        const SizedBox(width: 4),
                        Text(
                          'Vitesse: 25 km/h',
                          style: TextStyle(
                            color: Colors.green[700],
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMapSection() {
    if (_isLoadingTrajet) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Chargement de la carte...'),
          ],
        ),
      );
    }

    if (_trajetsDetails.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.map_outlined,
              size: 48,
              color: Colors.grey,
            ),
            const SizedBox(height: 16),
            const Text(
              'Aucun trajet disponible',
              style: TextStyle(fontSize: 16, color: Colors.grey),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () {
                setState(() {
                  _isLoadingTrajet = true;
                });
                _loadTrajetDetails();
              },
              icon: const Icon(Icons.refresh),
              label: const Text('Réessayer'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Stack(
      children: [
        GoogleMap(
          initialCameraPosition: CameraPosition(
            target: LatLng(
              widget.station.coordonnees?.latitude ?? 33.881866,
              widget.station.coordonnees?.longitude ?? 10.095794,
            ),
            zoom: 13,
          ),
          markers: _createMarkers(),
          polylines: _createPolylines(),
          onMapCreated: (GoogleMapController controller) {
            // Charger les points de route une fois la carte créée
            _loadRoutePoints();
          },
          myLocationEnabled: true,
          myLocationButtonEnabled: false, // Désactivé le bouton de localisation
          zoomControlsEnabled: true,
          mapToolbarEnabled: false, // Désactivé la barre d'outils de la carte
        ),
        if (_isLoadingRoute)
          const Positioned(
            top: 16,
            left: 16,
            right: 16,
            child: Card(
              child: Padding(
                padding: EdgeInsets.all(8.0),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    SizedBox(width: 8),
                    Text('Chargement de l\'itinéraire...'),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Set<Marker> _createMarkers() {
    if (_trajetsDetails.isEmpty) return {};

    final Set<Marker> markers = {};
    final trajet = _trajetsDetails[0];

    // Ajouter un marqueur pour chaque station
    for (var station in trajet.stations) {
      final bool isCurrentStation = station.id == widget.station.id;
      markers.add(
        Marker(
          markerId: MarkerId(station.id),
          position: LatLng(
            station.coordonnees.latitude,
            station.coordonnees.longitude,
          ),
          infoWindow: InfoWindow(
            title: station.nom,
            snippet: station.statutTexte ?? station.statut,
          ),
          icon: BitmapDescriptor.defaultMarkerWithHue(
            isCurrentStation
                ? BitmapDescriptor.hueGreen
                : BitmapDescriptor.hueRed,
          ),
        ),
      );
    }

    return markers;
  }

  Set<Polyline> _createPolylines() {
    if (_trajetsDetails.isEmpty) return {};

    final trajet = _trajetsDetails[0];

    return {
      Polyline(
        polylineId: const PolylineId('route'),
        points: _routePoints,
        color: _hexToColor(trajet.ligne.couleur ?? '#1976D2'),
        width: 5,
        patterns: [PatternItem.dash(30), PatternItem.gap(10)],
        geodesic: true,
      ),
    };
  }

  Future<void> _loadRoutePoints() async {
    if (_trajetsDetails.isEmpty) return;

    setState(() {
      _isLoadingRoute = true;
      _routePoints = [];
    });

    final trajet = _trajetsDetails[0];
    List<LatLng> allPoints = [];

    try {
      for (int i = 0; i < trajet.stations.length - 1; i++) {
        final start = trajet.stations[i];
        final end = trajet.stations[i + 1];

        final points = await _getDirections(
          LatLng(start.coordonnees.latitude, start.coordonnees.longitude),
          LatLng(end.coordonnees.latitude, end.coordonnees.longitude),
        );

        allPoints.addAll(points);
      }

      setState(() {
        _routePoints = allPoints;
        _isLoadingRoute = false;
      });
    } catch (e) {
      print('Erreur lors du chargement des points de route: $e');
      setState(() {
        _isLoadingRoute = false;
      });
    }
  }

  // Ajouter une méthode pour obtenir les directions depuis l'API Google Maps
  Future<List<LatLng>> _getDirections(LatLng start, LatLng end) async {
    try {
      final String url = 'https://maps.googleapis.com/maps/api/directions/json'
          '?origin=${start.latitude},${start.longitude}'
          '&destination=${end.latitude},${end.longitude}'
          '&mode=driving'
          '&key=VOTRE_CLE_GOOGLE_MAPS';

      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['status'] == 'OK') {
          final List<LatLng> points = [];
          final List<dynamic> steps = data['routes'][0]['legs'][0]['steps'];

          for (var step in steps) {
            final String polyline = step['polyline']['points'];
            points.addAll(_decodePolyline(polyline));
          }

          return points;
        }
      }
    } catch (e) {
      print('Erreur lors de la récupération des directions: $e');
    }

    // En cas d'erreur, retourner une ligne droite
    return [start, end];
  }

  // Méthode pour décoder la chaîne polyline de Google Maps
  List<LatLng> _decodePolyline(String encoded) {
    List<LatLng> poly = [];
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

      final p = LatLng(lat / 1E5, lng / 1E5);
      poly.add(p);
    }
    return poly;
  }

  // Nouvelle méthode pour mettre à jour _ligneInfo depuis les détails du trajet
  void _updateLigneInfoFromTrajet() {
    if (_trajetsDetails.isNotEmpty) {
      final trajet = _trajetsDetails[0];
      // Utiliser le numéro de ligne de l'horaire sélectionné ou du premier horaire
      final String ligneNumero = _selectedHoraire?.busNumber ??
          (_horaires.isNotEmpty ? _horaires[0].busNumber : trajet.ligne.numero);

      setState(() {
        _ligneInfo = {
          'id': trajet.ligne.id,
          'numero':
              ligneNumero, // Utilise le numéro de ligne de l'horaire/fallback
          'nom': trajet.ligne.nom,
          'couleur': trajet.ligne.couleur ?? '#1976D2',
        };
      });
      print(
          '✅ _ligneInfo mis à jour depuis le trajet (avec numéro corrigé de l\'horaire): $_ligneInfo'); // Log updated
    } else {
      print(
          '⚠️ Impossible de mettre à jour _ligneInfo: _trajetsDetails est vide');
    }
  }
}
