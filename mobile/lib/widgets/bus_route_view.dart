import 'package:flutter/material.dart';
import '../models/bus.dart';
import '../models/stations.dart';

class BusRouteView extends StatefulWidget {
  final Bus bus;

  const BusRouteView({
    super.key,
    required this.bus,
  });

  @override
  State<BusRouteView> createState() => _BusRouteViewState();
}

class _BusRouteViewState extends State<BusRouteView>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      setState(() {}); // Pour mettre à jour le titre quand l'onglet change
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Utiliser les nouvelles propriétés du modèle Bus
    final departName = widget.bus.stationDepart.nom.isNotEmpty
        ? widget.bus.stationDepart.nom
        : 'Départ';
    final arriveeName = widget.bus.stationArrivee.nom.isNotEmpty
        ? widget.bus.stationArrivee.nom
        : 'Arrivée';

    return Column(
      children: [
        // En-tête avec numéro de bus et informations de distance
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            children: [
              Text(
                widget.bus.numero,
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              // Afficher la distance si disponible
              if (widget.bus.distance != null)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFF4A61DD).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.straighten,
                        size: 16,
                        color: const Color(0xFF4A61DD),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${widget.bus.distance!.toStringAsFixed(1)} km',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF4A61DD),
                        ),
                      ),
                    ],
                  ),
                )
              else if (!widget.bus.hasValidCoordinates)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.orange.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.warning,
                        size: 16,
                        color: Colors.orange,
                      ),
                      SizedBox(width: 4),
                      Text(
                        'Coordonnées manquantes',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: Colors.orange,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),

        // Tabs pour choisir la direction
        Container(
          decoration: const BoxDecoration(
            border: Border(
              bottom: BorderSide(color: Colors.grey, width: 0.5),
            ),
          ),
          child: TabBar(
            controller: _tabController,
            labelColor: const Color(0xFF4A61DD),
            unselectedLabelColor: Colors.grey,
            indicatorColor: const Color(0xFF4A61DD),
            tabs: [
              Tab(text: 'À $departName'),
              Tab(text: 'À $arriveeName'),
            ],
          ),
        ),

        // Titre du trajet
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              _tabController.index == 0 ? departName : arriveeName,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Colors.grey[800],
              ),
            ),
          ),
        ),

        // Liste des stations ou message si pas de trajet
        Expanded(
          child: (widget.bus.trajet == null || widget.bus.trajet!.isEmpty)
              ? _buildNoRouteView()
              : TabBarView(
                  controller: _tabController,
                  children: [
                    // Vue pour la direction "À station de départ"
                    _buildRouteTimeline(widget.bus.trajet!.reversed.toList()),

                    // Vue pour la direction "À station d'arrivée"
                    _buildRouteTimeline(widget.bus.trajet!),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _buildNoRouteView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.directions_bus_outlined,
            size: 80,
            color: Colors.grey[300],
          ),
          const SizedBox(height: 16),
          Text(
            'Trajet direct',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.grey[700],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            widget.bus.trajetDescription,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 16),
          // Afficher les stations de départ et d'arrivée
          _buildDirectRoute(),
        ],
      ),
    );
  }

  Widget _buildDirectRoute() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 32),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Column(
        children: [
          _buildStationItem(
            widget.bus.stationDepart,
            isFirst: true,
            isLast: false,
          ),
          Container(
            width: 2,
            height: 40,
            color: const Color(0xFF4A61DD),
            margin: const EdgeInsets.symmetric(vertical: 8),
          ),
          _buildStationItem(
            widget.bus.stationArrivee,
            isFirst: false,
            isLast: true,
          ),
        ],
      ),
    );
  }

  Widget _buildStationItem(Station station,
      {required bool isFirst, required bool isLast}) {
    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: isFirst
                ? Colors.green
                : (isLast ? Colors.red : const Color(0xFF4A61DD)),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Icon(
            isFirst
                ? Icons.play_arrow
                : (isLast ? Icons.stop : Icons.directions_bus),
            size: 18,
            color: Colors.white,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                station.nom,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
              if (station.code.isNotEmpty)
                Text(
                  station.code,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRouteTimeline(List<Station> stations) {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: stations.length,
      itemBuilder: (context, index) {
        final station = stations[index];
        final isFirst = index == 0;
        final isLast = index == stations.length - 1;

        // Calculer la distance entre les stations si possible
        double? distance;
        if (index > 0 &&
            stations[index - 1].coordonnees != null &&
            station.coordonnees != null) {
          final prevCoords = stations[index - 1].coordonnees!;
          final currentCoords = station.coordonnees!;

          // Utiliser la méthode publique de calcul de distance du modèle Bus
          distance = Bus.calculateHaversineDistance(
            prevCoords.latitude,
            prevCoords.longitude,
            currentCoords.latitude,
            currentCoords.longitude,
          );
        } else if (index > 0) {
          // Distance approximative si pas de coordonnées
          distance = (index * 0.5).toDouble();
        }

        return Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Colonne pour les indicateurs et la ligne verticale
              SizedBox(
                width: 60,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Distance (sauf pour la première station)
                    if (!isFirst && distance != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                          '${distance.toStringAsFixed(1)} km',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                      ),

                    // Icône de la station
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: isFirst
                            ? Colors.green
                            : (isLast ? Colors.red : Colors.white),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isFirst
                              ? Colors.green
                              : (isLast ? Colors.red : const Color(0xFF4A61DD)),
                          width: 1.5,
                        ),
                      ),
                      child: Icon(
                        isFirst
                            ? Icons.play_arrow
                            : (isLast ? Icons.stop : Icons.directions_bus),
                        size: 18,
                        color: isFirst
                            ? Colors.white
                            : (isLast ? Colors.white : const Color(0xFF4A61DD)),
                      ),
                    ),

                    // Ligne verticale (sauf pour le dernier élément)
                    if (!isLast)
                      Container(
                        width: 1.5,
                        height: 50,
                        color: Colors.grey[300],
                      ),
                  ],
                ),
              ),

              // Informations de la station
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(left: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Nom de la station
                      Text(
                        station.nom,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),

                      // Code de la station
                      if (station.code.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            station.code,
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey[600],
                            ),
                          ),
                        ),

                      // Informations supplémentaires (comme l'adresse)
                      if (station.adresse.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            station.adresse,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[500],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
