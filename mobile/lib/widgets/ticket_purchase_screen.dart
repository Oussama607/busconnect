import 'package:flutter/material.dart';
import '../models/bus.dart';
import '../models/utilisateur.dart';
import '../models/stations.dart';
import '../models/ticket.dart';
import '../models/horaire.dart';
import '../services/auth_service.dart';
import '../services/ticket_service.dart';
import '../services/horaire_service.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:intl/intl.dart';
import 'package:app_pfe/models/seat.dart';
import 'dart:io';
import 'dart:typed_data';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

class TicketPurchaseScreen extends StatefulWidget {
  final Bus? selectedBus;
  final Station station;

  const TicketPurchaseScreen({
    super.key,
    this.selectedBus,
    required this.station,
  });

  @override
  State<TicketPurchaseScreen> createState() => _TicketPurchaseScreenState();
}

class _TicketPurchaseScreenState extends State<TicketPurchaseScreen>
    with SingleTickerProviderStateMixin {
  int _quantity = 1;
  String _paymentMethod = 'Carte bancaire';
  bool _isProcessing = false;
  bool _showTicket = false;

  // Animation controller
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  // Informations utilisateur
  Utilisateur? _currentUser;
  final TextEditingController _nomController = TextEditingController();
  final TextEditingController _prenomController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();

  // Informations du ticket
  String _ticketId = '';
  Horaire? _selectedHoraire;
  List<Horaire> _availableHoraires = [];
  bool _isLoadingHoraires = true;

  // Ticket acheté et calcul du prix
  double _calculatedPrice = 0.0;
  Ticket? _purchasedTicket;
  DateTime? _purchaseDate;
  final TicketService _ticketService = TicketService();

  // Bus sélectionné via l'horaire
  Bus? _selectedBusFromHoraire;

  // Couleurs du thème
  final Color _primaryColor = const Color(0xFF4A61DD);
  final Color _secondaryColor = const Color(0xFFEEF1FF);
  final Color _accentColor = const Color(0xFF6C63FF);
  final Color _backgroundGradientStart = const Color(0xFFF9FAFF);
  final Color _backgroundGradientEnd = const Color(0xFFF2F5FF);

  // Informations sur les sièges
  List<Seat> _seats = [];
  bool _isLoadingSeats = false; // Nouvel indicateur de chargement des sièges

  @override
  void initState() {
    super.initState();
    _loadUserData();
    _loadHoraires();
    _calculatePrice();

    // Initialisation de l'animation
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );

    _animationController.forward();
  }

  @override
  void dispose() {
    _nomController.dispose();
    _prenomController.dispose();
    _emailController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  // Vérifier si un bus est valide et sélectionné
  bool get _isBusValid {
    // Check if either the initial selectedBus or the one selected from horaire is valid
    final Bus? currentBus = widget.selectedBus ?? _selectedBusFromHoraire;
    print('Vérification du bus:');
    print('Bus initial: ${widget.selectedBus?.numero}');
    print('Bus depuis horaire: ${_selectedBusFromHoraire?.numero}');
    print('Bus actuel: ${currentBus?.numero}');

    if (currentBus == null) {
      print('Aucun bus sélectionné');
      return false;
    }

    if (currentBus.id.isEmpty) {
      print('ID du bus vide');
      return false;
    }

    if (currentBus.numero.isEmpty) {
      print('Numéro du bus vide');
      return false;
    }

    if (currentBus.distance == null) {
      print('Distance du bus non définie');
      return false;
    }

    print('Bus valide: ${currentBus.numero}');
    return true;
  }

  // Calculer le prix basé sur la distance et la quantité
  void _calculatePrice() {
    // Use the bus selected from horaire if initial selectedBus is null
    final Bus? currentBus = widget.selectedBus ?? _selectedBusFromHoraire;

    if (_isBusValid && currentBus!.distance != null) {
      setState(() {
        _calculatedPrice = _ticketService.calculateTicketPrice(
          currentBus.distance!,
          _quantity,
        );
      });
    } else {
      setState(() {
        _calculatedPrice = 0.0;
      });
    }
  }

  Future<void> _loadUserData() async {
    try {
      final authService = AuthService();
      final user = await authService.getCurrentUser();

      if (user != null) {
        setState(() {
          _currentUser = user;
          _nomController.text = user.nom;
          _prenomController.text = user.prenom;
          _emailController.text = user.email;
        });
      }
    } catch (e) {
      print('Erreur lors du chargement des données utilisateur: $e');
      _showError('Impossible de charger les données utilisateur');
    }
  }

  Future<void> _loadHoraires() async {
    try {
      setState(() {
        _isLoadingHoraires = true;
      });

      final horaireService = HoraireService();
      final horaires =
          await horaireService.getHorairesForStation(widget.station.id);

      setState(() {
        _availableHoraires = horaires;
        _isLoadingHoraires = false;
      });
    } catch (e) {
      print('Erreur lors du chargement des horaires: $e');
      setState(() {
        _isLoadingHoraires = false;
      });
      _showError('Impossible de charger les horaires disponibles');
    }
  }

  // Charger les sièges pour un bus spécifique
  Future<void> _loadBusSeats(String busId) async {
    setState(() {
      _isLoadingSeats = true;
      _seats = []; // Clear current seats
    });

    try {
      // Générer les sièges localement en fonction de la capacité du bus
      final bus = _selectedBusFromHoraire;
      if (bus != null) {
        final List<Seat> generatedSeats = [];
        final int totalSeats = bus.capacite;
        final List<String> columns = ['A', 'B', 'C', 'D'];
        int seatCount = 0;

        // Liste de sièges prédéfinis comme réservés (pour simulation)
        final List<String> reservedSeats = [
          '1A', '2B', '3C', '4D', '5A', // Exemple de sièges réservés
        ];

        // Générer les sièges jusqu'à atteindre la capacité exacte du bus
        for (int row = 1; seatCount < totalSeats; row++) {
          for (String col in columns) {
            if (seatCount >= totalSeats) break;

            final seatNumber = '$row$col';
            final isReserved = reservedSeats.contains(seatNumber);

            generatedSeats.add(Seat(
              id: 'seat_$seatNumber',
              seat_number: seatNumber,
              status: isReserved ? SeatStatus.booked : SeatStatus.available,
              isSelected:
                  false, // S'assurer qu'aucun siège n'est sélectionné initialement
            ));
            seatCount++;
          }
        }

        // Trouver le premier siège disponible et le sélectionner par défaut
        // final firstAvailableSeatIndex = generatedSeats.indexWhere(
        //   (seat) => seat.status == SeatStatus.available,
        // );

        // if (firstAvailableSeatIndex != -1) {
        //   // Sélectionner le premier siège disponible trouvé
        //   generatedSeats[firstAvailableSeatIndex].isSelected = true;
        // } else if (generatedSeats.isNotEmpty) {
        //   // Si aucun siège disponible, sélectionner le tout premier siège (si la liste n'est pas vide)
        //   generatedSeats.first.isSelected = true;
        // }

        setState(() {
          _seats =
              generatedSeats; // Mettre à jour l'état avec la liste modifiée
          _isLoadingSeats = false;
          _quantity =
              0; // Remettre la quantité à 0 car aucun siège n'est sélectionné par défaut
          // _calculatePrice(); // Ne pas calculer le prix ici, attendre la sélection manuelle
          print(
              'Sièges générés avec succès: ${_seats.length} (Capacité du bus: $totalSeats)');
          print(
              'Sièges réservés: ${_seats.where((s) => s.status == SeatStatus.booked).length}');
          // print(
          //     'Siège sélectionné par défaut: ${_seats.first.seat_number}'); // Commenté
        });
      }
    } catch (e) {
      print('Erreur lors de la génération des sièges: $e');
      _showError('Impossible de générer les sièges');
      setState(() {
        _isLoadingSeats = false;
        _seats = [];
      });
    }
  }

  // Méthode pour vérifier si un siège est disponible
  bool _isSeatAvailable(String seatNumber) {
    final seat = _seats.firstWhere(
      (s) => s.seat_number == seatNumber,
      orElse: () => Seat(
        id: '',
        seat_number: seatNumber,
        status: SeatStatus.unavailable,
      ),
    );
    return seat.status == SeatStatus.available;
  }

  // Méthode pour réserver un siège
  void _reserveSeat(String seatNumber) {
    setState(() {
      final seat = _seats.firstWhere(
        (s) => s.seat_number == seatNumber,
        orElse: () => Seat(
          id: '',
          seat_number: seatNumber,
          status: SeatStatus.unavailable,
        ),
      );
      if (seat.status == SeatStatus.available) {
        seat.status = SeatStatus.booked;
      }
    });
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red.shade800,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        action: SnackBarAction(
          label: 'OK',
          textColor: Colors.white,
          onPressed: () {},
        ),
      ),
    );
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white),
            const SizedBox(width: 12),
            Text(message),
          ],
        ),
        backgroundColor: Colors.green.shade700,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Future<void> _purchaseTicket() async {
    // Basic validation: Ensure an horaire is selected
    if (_selectedHoraire == null) {
      _showError('Veuillez sélectionner un horaire.');
      return;
    }

    // Get the currently selected bus
    final Bus? currentBus = widget.selectedBus ?? _selectedBusFromHoraire;

    if (currentBus == null) {
      _showError('Impossible de trouver les détails du bus.');
      return;
    }

    // Vérifier si au moins un siège est sélectionné
    if (_seats.where((s) => s.isSelected).isEmpty) {
      _showError('Veuillez sélectionner au moins un siège.');
      return;
    }

    setState(() {
      _isProcessing = true;
    });

    try {
      // Call the TicketService to create the ticket
      final Ticket newTicket = await _ticketService.createTicket(
        userId: _currentUser!.id,
        type: 'BUS',
        dateValidite: DateTime.now().add(const Duration(days: 1)),
        distance: currentBus.distance!,
        quantity: _quantity,
        horaireId: _selectedHoraire!.id,
      );

      setState(() {
        _isProcessing = false;
        _purchasedTicket = newTicket;
        _showTicket = true;
        _purchaseDate = DateTime.now();
      });

      // Afficher un message de succès
      _showSuccess('Ticket acheté avec succès !');

      // Supprimer la redirection automatique
      // await Future.delayed(const Duration(seconds: 2));
      // if (mounted) {
      //   Navigator.pushReplacementNamed(context, '/tickets');
      // }
    } catch (e) {
      setState(() {
        _isProcessing = false;
      });
      _showError('Échec de l\'achat du ticket: ${e.toString()}');
      print('Erreur lors de l\'achat du ticket: $e');
    }
  }

  String _generateQrData() {
    final dateFormat = DateFormat('dd/MM/yyyy HH:mm');
    final formattedPurchaseDate = dateFormat.format(_purchaseDate!);
    final formattedValidityDate =
        dateFormat.format(_purchasedTicket!.dateValidite);

    // Use the currently selected bus (either from widget or from horaire)
    final Bus? currentBus = widget.selectedBus ?? _selectedBusFromHoraire;

    return 'TICKET DE TRANSPORT\n'
        '-------------------\n'
        '-------------------\n'
        'INFORMATIONS PERSONNELLES\n'
        'Nom: ${_nomController.text}\n'
        'Prénom: ${_prenomController.text}\n'
        'Email: ${_emailController.text}\n'
        '-------------------\n'
        'DÉTAILS DU TRAJET\n'
        'Ligne: ${currentBus?.numero ?? "N/A"}\n'
        'Trajet: ${currentBus?.trajetDescription ?? "N/A"}\n'
        'Heure de départ: ${_selectedHoraire?.heure ?? "N/A"}\n'
        '-------------------\n'
        'VALIDITÉ\n'
        'Date d\'achat: $formattedPurchaseDate\n'
        'Valide jusqu\'au: $formattedValidityDate\n'
        '-------------------\n'
        'DÉTAILS DU TICKET\n'
        'Quantité: $_quantity\n'
        'Prix total: ${_calculatedPrice.toStringAsFixed(2)} DT'
        '\nSièges sélectionnés: ${_seats.where((s) => s.isSelected).map((s) => s.seat_number).join(', ')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      appBar: _showTicket
          ? AppBar(
              backgroundColor: Colors.white,
              elevation: 0,
              leading: IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.black87),
                onPressed: () => Navigator.pop(context),
              ),
            )
          : AppBar(
              backgroundColor: Colors.transparent,
              elevation: 0,
              title: const Text(
                'Acheter un ticket',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 20,
                ),
              ),
              leading: Container(
                margin: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: IconButton(
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: _showTicket
                ? [Colors.white, Colors.white]
                : [_primaryColor, _primaryColor.withOpacity(0.8)],
          ),
        ),
        child: SafeArea(
          child: _showTicket
              ? _buildTicketView()
              : Column(
                  children: [
                    const SizedBox(height: 10),
                    if (_isBusValid) _buildBusInfoCard(),
                    const SizedBox(height: 20),
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(32),
                            topRight: Radius.circular(32),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              blurRadius: 20,
                              offset: const Offset(0, -5),
                            ),
                          ],
                        ),
                        child: FadeTransition(
                          opacity: _fadeAnimation,
                          child: _buildPurchaseForm(),
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildBusInfoCard() {
    // Use the currently selected bus (either from widget or from horaire)
    final Bus? currentBus = widget.selectedBus ?? _selectedBusFromHoraire;

    if (currentBus == null)
      return const SizedBox.shrink(); // Hide if no bus is selected

    final bus = currentBus;
    final distance = bus.distance;
    final hasValidCoords = bus.hasValidCoordinates;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.2),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withOpacity(0.4),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: _primaryColor.withOpacity(0.3),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Center(
              child: Text(
                bus.numero,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: _primaryColor,
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Ligne sélectionnée',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.white,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  bus.trajetDescription,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(
                      hasValidCoords ? Icons.straighten : Icons.warning,
                      color: hasValidCoords ? Colors.white70 : Colors.orange,
                      size: 16,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      distance != null
                          ? '${distance.toStringAsFixed(1)} km'
                          : 'Coordonnées manquantes',
                      style: TextStyle(
                        fontSize: 14,
                        color: hasValidCoords ? Colors.white70 : Colors.orange,
                        fontWeight: FontWeight.w500,
                      ),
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

  Widget _buildPurchaseForm() {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(top: 24, bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Informations personnelles
          _buildSectionHeader('Informations personnelles', Icons.person),
          _buildPersonalInfoCard(),

          // Horaires disponibles
          _buildSectionHeader('Sélectionnez un horaire', Icons.schedule),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: _buildHoraireSelector(),
          ),

          // Section de sélection des sièges (Afficher uniquement si un horaire est sélectionné)
          if (_selectedHoraire != null) ...[
            _buildSectionHeader('Sélectionnez votre siège', Icons.chair),
            _buildSeatSelection(),
          ],

          // Quantité et calcul du prix
          _buildSectionHeader(
              'Quantité et tarification', Icons.shopping_bag_outlined),
          _buildQuantityAndPriceCard(),

          // Méthode de paiement et résumé
          _buildSectionHeader('Méthode de paiement', Icons.payment),
          _buildPaymentMethodCard(),

          // Résumé de la commande
          _buildSectionHeader('Résumé', Icons.receipt_long),
          _buildOrderSummaryCard(),

          // Bouton de paiement
          _buildPaymentButton(),
        ],
      ),
    );
  }

  Widget _buildNoBusSelectedCard() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.red.shade200),
      ),
      child: Column(
        children: [
          Icon(
            Icons.directions_bus_filled,
            size: 48,
            color: Colors.red.shade400,
          ),
          const SizedBox(height: 12),
          Text(
            'Aucun bus sélectionné',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.red.shade700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Veuillez sélectionner un bus pour continuer l\'achat de votre ticket.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: Colors.red.shade600,
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back),
            label: const Text('Retour à la sélection'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade600,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 32, 24, 16),
      child: Row(
        children: [
          Icon(icon, color: _primaryColor, size: 24),
          const SizedBox(width: 12),
          Text(
            title,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: Colors.grey[800],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPersonalInfoCard() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24),
      padding: const EdgeInsets.all(20),
      decoration: _buildCardDecoration(),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                  child: _buildTextField(
                      _prenomController, 'Prénom', Icons.person_outline)),
              const SizedBox(width: 12),
              Expanded(
                  child: _buildTextField(
                      _nomController, 'Nom', Icons.badge_outlined)),
            ],
          ),
          const SizedBox(height: 16),
          _buildTextField(_emailController, 'Email', Icons.email_outlined),
        ],
      ),
    );
  }

  Widget _buildTextField(
      TextEditingController controller, String label, IconData icon) {
    return TextField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: _primaryColor.withOpacity(0.7)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: _primaryColor, width: 2),
        ),
        filled: true,
        fillColor: Colors.grey.shade50,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        prefixIcon: Icon(icon, color: _primaryColor.withOpacity(0.7)),
      ),
      readOnly: false,
      style: const TextStyle(fontWeight: FontWeight.w500),
    );
  }

  Widget _buildQuantityAndPriceCard() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24),
      padding: const EdgeInsets.all(20),
      decoration: _buildCardDecoration(),
      child: Column(
        children: [
          // Sélecteur de quantité
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(Icons.shopping_bag_outlined, color: _primaryColor),
                  const SizedBox(width: 12),
                  const Text(
                    'Quantité',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
              _buildQuantitySelector(),
            ],
          ),

          const SizedBox(height: 20),
          Divider(color: Colors.grey[200], thickness: 1),
          const SizedBox(height: 20),

          // Calcul du prix détaillé
          _buildPriceCalculation(),
        ],
      ),
    );
  }

  Widget _buildQuantitySelector() {
    return Container(
      decoration: BoxDecoration(
        color: _secondaryColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          _buildQuantityButton(
            icon: Icons.remove,
            onTap: _quantity > 1
                ? () {
                    setState(() {
                      _quantity--;
                      _calculatePrice();
                    });
                  }
                : null,
            isEnabled: _quantity > 1,
          ),
          Container(
            width: 50,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              '$_quantity',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
          _buildQuantityButton(
            icon: Icons.add,
            onTap: _quantity < 10
                ? () {
                    setState(() {
                      _quantity++;
                      _calculatePrice();
                    });
                  }
                : null,
            isEnabled: _quantity < 10,
          ),
        ],
      ),
    );
  }

  Widget _buildQuantityButton({
    required IconData icon,
    required VoidCallback? onTap,
    required bool isEnabled,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: isEnabled ? _primaryColor : Colors.grey.withOpacity(0.2),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            icon,
            color: isEnabled ? Colors.white : Colors.grey,
            size: 20,
          ),
        ),
      ),
    );
  }

  Widget _buildPriceCalculation() {
    // Use the currently selected bus (either from widget or from horaire)
    final Bus? currentBus = widget.selectedBus ?? _selectedBusFromHoraire;
    final distance = currentBus?.distance ?? 0.0;
    final unitPrice = distance <= 15.0 ? 0.5 : distance * 0.1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.calculate, color: _primaryColor, size: 20),
            const SizedBox(width: 8),
            Text(
              'Calcul du prix',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: _primaryColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _secondaryColor.withOpacity(0.3),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _primaryColor.withOpacity(0.2)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Distance du trajet:',
                      style: TextStyle(color: Colors.grey[700])),
                  Text('${distance.toStringAsFixed(1)} km',
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Tarif appliqué:',
                      style: TextStyle(color: Colors.grey[700])),
                  Text(
                    distance <= 15.0 ? 'Forfait ≤15km' : '0.1 DT/km',
                    style: TextStyle(
                        fontWeight: FontWeight.w600, color: _primaryColor),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Prix unitaire:',
                      style: TextStyle(color: Colors.grey[700])),
                  Text('${unitPrice.toStringAsFixed(2)} DT',
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Quantité:', style: TextStyle(color: Colors.grey[700])),
                  Text('$_quantity',
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                ],
              ),
              const SizedBox(height: 12),
              Divider(color: Colors.grey[400], thickness: 1),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Total:',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: _primaryColor,
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: _primaryColor,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${_calculatedPrice.toStringAsFixed(2)} DT',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPaymentMethodCard() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24),
      decoration: _buildCardDecoration(),
      child: Column(
        children: [
          _buildPaymentOption('Carte bancaire', Icons.credit_card,
              _paymentMethod == 'Carte bancaire'),
          Divider(height: 1, color: Colors.grey[200]),
          _buildPaymentOption(
              'Portefeuille électronique',
              Icons.account_balance_wallet,
              _paymentMethod == 'Portefeuille électronique'),
        ],
      ),
    );
  }

  Widget _buildPaymentOption(String title, IconData icon, bool isSelected) {
    return InkWell(
      onTap: () {
        setState(() {
          _paymentMethod = title;
        });
      },
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
        decoration: BoxDecoration(
          color: isSelected
              ? _secondaryColor.withOpacity(0.5)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: isSelected ? _primaryColor : _secondaryColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon,
                  color: isSelected ? Colors.white : _primaryColor, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                  color: isSelected ? _primaryColor : Colors.black87,
                ),
              ),
            ),
            Icon(
              Icons.check_circle,
              color: isSelected ? _primaryColor : Colors.transparent,
              size: 24,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOrderSummaryCard() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24),
      padding: const EdgeInsets.all(20),
      decoration: _buildCardDecoration(),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Ticket x $_quantity', style: const TextStyle(fontSize: 16)),
              Text('${_calculatedPrice.toStringAsFixed(2)} DT',
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 16),
          Divider(color: Colors.grey[200], thickness: 1),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Total',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: _secondaryColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${_calculatedPrice.toStringAsFixed(2)} DT',
                  style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: _primaryColor),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentButton() {
    return Container(
      margin: const EdgeInsets.fromLTRB(24, 32, 24, 0),
      width: double.infinity,
      height: 60,
      child: ElevatedButton(
        onPressed: _isProcessing ? null : _purchaseTicket,
        style: ElevatedButton.styleFrom(
          backgroundColor: _primaryColor,
          foregroundColor: Colors.white,
          elevation: 4,
          shadowColor: _primaryColor.withOpacity(0.5),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        child: _isProcessing
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                    color: Colors.white, strokeWidth: 2),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.lock, size: 20),
                  const SizedBox(width: 10),
                  Text(
                    'Payer ${_calculatedPrice.toStringAsFixed(2)} DT',
                    style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5),
                  ),
                ],
              ),
      ),
    );
  }

  BoxDecoration _buildCardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      boxShadow: [
        BoxShadow(
          color: Colors.grey.withOpacity(0.1),
          spreadRadius: 1,
          blurRadius: 10,
          offset: const Offset(0, 4),
        ),
      ],
      border: Border.all(color: Colors.grey.shade100),
    );
  }

  Widget _buildHoraireSelector() {
    if (_isLoadingHoraires) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_availableHoraires.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.red.shade50,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.red.shade200),
        ),
        child: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.red),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                'Aucun horaire disponible pour cette station',
                style: TextStyle(color: Colors.red),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Horaires disponibles',
          style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.grey[800]),
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _availableHoraires.length,
            itemBuilder: (context, index) {
              final horaire = _availableHoraires[index];
              final isSelected =
                  _selectedHoraire?.busNumber == horaire.busNumber &&
                      _selectedHoraire?.heure == horaire.heure;

              return InkWell(
                onTap: () async {
                  print(
                      'Horaire sélectionné: ${horaire.busNumber} - ${horaire.heure}');
                  print('Bus ID from horaire: ${horaire.bus_id}');

                  setState(() {
                    _selectedHoraire = horaire;
                    _selectedBusFromHoraire = null;
                    _seats = []; // Clear seats from previous selection
                    _quantity = 1; // Reset quantity when selecting new horaire
                  });

                  try {
                    print('Tentative de récupération des détails du bus...');
                    final Bus bus =
                        await _ticketService.getBusDetails(horaire.bus_id);
                    print('Bus récupéré avec succès: ${bus.numero}');
                    print('Distance du bus: ${bus.distance}');
                    print('Capacité du bus: ${bus.capacite}');

                    if (bus.id.isEmpty ||
                        bus.numero.isEmpty ||
                        bus.capacite <= 0) {
                      print(
                          'Bus invalide: données manquantes ou capacité <= 0');
                      throw Exception(
                          'Bus invalide: données manquantes ou capacité insuffisante');
                    }

                    setState(() {
                      _selectedBusFromHoraire = bus;
                      _calculatePrice();
                    });

                    // Charger les sièges après avoir obtenu les détails du bus
                    _loadBusSeats(bus.id);

                    print(
                        'État mis à jour avec le nouveau bus et lancement du chargement des sièges');
                  } catch (e) {
                    print('Erreur lors du chargement du bus: $e');
                    _showError(
                        'Impossible de charger les détails du bus pour cet horaire');
                    setState(() {
                      _selectedHoraire = null;
                      _selectedBusFromHoraire = null;
                      _seats = [];
                      _isLoadingSeats = false;
                      _quantity = 1;
                      _calculatePrice();
                    });
                  }
                },
                borderRadius: BorderRadius.circular(12),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.symmetric(vertical: 6),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? _primaryColor.withOpacity(0.08)
                        : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected ? _primaryColor : Colors.grey.shade300,
                      width: 2,
                    ),
                    boxShadow: [
                      if (isSelected)
                        BoxShadow(
                          color: _primaryColor.withOpacity(0.2),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: isSelected ? _primaryColor : _secondaryColor,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Center(
                          child: Text(
                            horaire.busNumber,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: isSelected ? Colors.white : _primaryColor,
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
                              'Départ à ${horaire.heure}',
                              style: const TextStyle(
                                  fontWeight: FontWeight.w600, fontSize: 16),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Arrivée dans ${horaire.minutesUntil} minutes',
                              style: TextStyle(
                                  color: Colors.grey[600], fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                      if (isSelected)
                        Icon(Icons.check_circle,
                            color: _primaryColor, size: 22),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildSeatSelection() {
    // Afficher un indicateur de chargement pendant le chargement des sièges
    if (_isLoadingSeats) {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        padding: const EdgeInsets.all(20),
        decoration: _buildCardDecoration(),
        child: const Center(child: CircularProgressIndicator()),
      );
    }

    // Afficher un message si aucun siège n'est disponible après chargement
    if (_seats.isEmpty) {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.orange.shade50,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.orange.shade200),
        ),
        child: Column(
          children: [
            Icon(Icons.event_seat_outlined,
                size: 48, color: Colors.orange.shade400),
            const SizedBox(height: 12),
            Text(
              'Aucun siège disponible',
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.orange.shade700),
            ),
            const SizedBox(height: 8),
            Text(
              'Aucune information de siège n\'a pu être chargée pour ce bus.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: Colors.orange.shade600),
            ),
          ],
        ),
      );
    }

    // Group seats by row and sort them
    final Map<int, List<Seat>> seatsByRow = _groupSeatsByRow(_seats);
    final List<int> rowNumbers = seatsByRow.keys.toList()..sort();
    final List<String> columns = _getColumnsFromSeats(_seats);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24),
      padding: const EdgeInsets.all(20),
      decoration: _buildCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Sélectionnez vos sièges',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 16),
          // Légende des sièges
          _buildSeatLegend(),
          const SizedBox(height: 16),

          // Seat rows
          ...rowNumbers.map((rowNumber) {
            final List<Seat> rowSeats = seatsByRow[rowNumber]!;

            return Padding(
              padding: const EdgeInsets.symmetric(
                  vertical: 4.0), // Spacing between rows
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  // Seat widgets
                  ...columns.take(2).map((col) {
                    // Find the seat for this row and column
                    final seat = rowSeats.firstWhere(
                      (s) => s.seat_number
                          .endsWith(col), // Find seat by column label
                      // Provide a default seat if not found (shouldn't happen with correct initialization)
                      orElse: () => Seat(
                          id: '',
                          seat_number: '$rowNumber$col', // Use seat_number here
                          status: SeatStatus.unavailable), // Fallback
                    );
                    // Ensure the found seat belongs to this row (extra check)
                    if (!seat.seat_number.startsWith(rowNumber.toString())) {
                      // This indicates an issue with data or logic, treat as unavailable
                      return Expanded(
                          child: Center(
                              child: _buildSeatWidget(Seat(
                                  id: '',
                                  seat_number: '$rowNumber$col',
                                  status: SeatStatus.unavailable))));
                    }

                    return Expanded(
                        child: Center(child: _buildSeatWidget(seat)));
                  }).toList(),

                  // Middle spacing / row number
                  SizedBox(
                      width:
                          40, // Adjust width as needed for spacing and number
                      child: Center(
                          child: Text(rowNumber.toString(),
                              style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.grey[700])))),

                  // Seat widgets for the other side
                  ...columns.skip(2).map((col) {
                    // Find the seat for this row and column
                    final seat = rowSeats.firstWhere(
                      (s) => s.seat_number
                          .endsWith(col), // Find seat by column label
                      // Provide a default seat if not found (shouldn't happen with correct initialization)
                      orElse: () => Seat(
                          id: '',
                          seat_number: '$rowNumber$col', // Use seat_number here
                          status: SeatStatus.unavailable), // Fallback
                    );
                    // Ensure the found seat belongs to this row (extra check)
                    if (!seat.seat_number.startsWith(rowNumber.toString())) {
                      // This indicates an issue with data or logic, treat as unavailable
                      return Expanded(
                          child: Center(
                              child: _buildSeatWidget(Seat(
                                  id: '',
                                  seat_number: '$rowNumber$col',
                                  status: SeatStatus.unavailable))));
                    }
                    return Expanded(
                        child: Center(child: _buildSeatWidget(seat)));
                  }).toList(),
                ],
              ),
            );
          }).toList(),
        ],
      ),
    );
  }

  Widget _buildSeatLegend() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _buildLegendItem(Colors.transparent, _primaryColor, 'Disponible'),
        _buildLegendItem(_primaryColor, Colors.transparent, 'Sélectionné'),
        _buildLegendItem(Colors.grey[400]!, Colors.transparent, 'Indisponible'),
      ],
    );
  }

  Widget _buildLegendItem(Color color, Color borderColor, String label) {
    return Row(
      children: [
        Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(
            color: color,
            border: Border.all(color: borderColor, width: 1.5),
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 8),
        Text(label, style: TextStyle(fontSize: 12, color: Colors.grey[700])),
      ],
    );
  }

  // Helper to get unique column labels (A, B, C, D)
  List<String> _getColumnsFromSeats(List<Seat> seats) {
    if (seats.isEmpty) return [];
    // Assuming column label is the last character of the seat label
    final List<String> columns = seats
        .map((seat) => seat.seat_number.substring(seat.seat_number.length - 1))
        .toSet()
        .toList();
    columns.sort(); // Sort columns alphabetically
    return columns;
  }

  // Helper to group seats by row number
  Map<int, List<Seat>> _groupSeatsByRow(List<Seat> seats) {
    final Map<int, List<Seat>> grouped = {};
    for (final seat in seats) {
      // Assuming row number is the numeric part at the beginning of the label
      final int rowNumber =
          int.parse(seat.seat_number.substring(0, seat.seat_number.length - 1));
      grouped.putIfAbsent(rowNumber, () => []).add(seat);
    }
    // Sort seats within each row by column label
    grouped.values.forEach((rowSeats) {
      rowSeats.sort((a, b) => a.seat_number.compareTo(b.seat_number));
    });
    return grouped;
  }

  // Nouvelle méthode pour construire le widget d'un siège individuel
  Widget _buildSeatWidget(Seat seat) {
    Color color;
    Color borderColor;
    Widget? childWidget;
    Function()? onTap;

    switch (seat.status) {
      case SeatStatus.booked:
        color = Colors.grey.shade300;
        borderColor = Colors.transparent;
        childWidget = Icon(Icons.close, size: 20, color: Colors.grey.shade600);
        onTap = null;
        break;
      case SeatStatus.available:
        color = seat.isSelected ? _primaryColor : Colors.transparent;
        borderColor = _primaryColor;
        childWidget = seat.isSelected
            ? Icon(Icons.check, size: 20, color: Colors.white)
            : null;
        onTap = () {
          setState(() {
            // Désélectionner tous les autres sièges
            for (var s in _seats) {
              if (s != seat) {
                s.isSelected = false;
              }
            }
            // Sélectionner/désélectionner le siège actuel
            seat.isSelected = !seat.isSelected;
            _quantity = seat.isSelected ? 1 : 0;
            _calculatePrice();
          });
        };
        break;
      case SeatStatus.unavailable:
        color = Colors.grey.shade300;
        borderColor = Colors.transparent;
        childWidget = Icon(Icons.close, size: 20, color: Colors.grey.shade600);
        onTap = null;
        break;
    }

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        margin: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: color,
          border: Border.all(
            color: borderColor,
            width: 1.5,
          ),
          borderRadius: BorderRadius.circular(8), // Rounded corners
        ),
        child: Center(child: childWidget), // Use the determined child widget
      ),
    );
  }

  Widget _buildTicketView() {
    final dateFormat = DateFormat('dd/MM/yyyy à HH:mm');
    final formattedPurchaseDate = dateFormat.format(_purchaseDate!);
    final formattedValidityDate =
        dateFormat.format(_purchasedTicket!.dateValidite);

    return Container(
      color: Colors.white,
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.only(top: 24, bottom: 24),
        child: Column(
          children: [
            // Badge succès
            _buildSuccessBadge(),
            const SizedBox(height: 20),

            // Texte de confirmation
            const Text(
              'Achat réussi !',
              style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: Colors.black87),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 40),
              child: Text(
                'Votre ticket a été ajouté à votre portefeuille',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: Colors.grey[600]),
              ),
            ),
            const SizedBox(height: 30),

            // Ticket
            _buildTicketCard(formattedPurchaseDate, formattedValidityDate),
            const SizedBox(height: 30),

            // Bouton de téléchargement
            _buildActionButtons(),
            const SizedBox(height: 20),

            // Bouton retour
            _buildBackButton(),
          ],
        ),
      ),
    );
  }

  Widget _buildSuccessBadge() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Positioned(
            top: -15,
            child: Container(
              width: 110,
              height: 110,
              decoration: BoxDecoration(
                color: _secondaryColor.withOpacity(0.6),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: Colors.green.shade400,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.green.shade200.withOpacity(0.5),
                  blurRadius: 12,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: const Icon(Icons.check, size: 40, color: Colors.white),
          ),
        ],
      ),
    );
  }

  Widget _buildTicketCard(
      String formattedPurchaseDate, String formattedValidityDate) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.2),
              spreadRadius: 1,
              blurRadius: 15,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          children: [
            // En-tête du ticket
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [_primaryColor, _accentColor],
                ),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(24),
                  topRight: Radius.circular(24),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'E-TICKET',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.white70,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'SIMPLE',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text(
                        'MONTANT',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.white70,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${_calculatedPrice.toStringAsFixed(2)} DT',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Ligne dentelée
            Container(
              height: 30,
              width: double.infinity,
              decoration: BoxDecoration(
                  color: Theme.of(context).scaffoldBackgroundColor),
              child: Row(
                children: List.generate(
                  30,
                  (index) => Expanded(
                    child: Center(
                      child: index % 2 == 0
                          ? Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: _backgroundGradientStart,
                                shape: BoxShape.circle,
                              ),
                            )
                          : Container(),
                    ),
                  ),
                ),
              ),
            ),

            // Corps du ticket
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  // Bus info
                  if (_isBusValid) _buildBusInfoInTicket(),
                  const SizedBox(height: 20),

                  // Informations du ticket et code QR
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Informations à gauche
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildTicketInfoItem('Nom', _nomController.text),
                            const SizedBox(height: 12),
                            _buildTicketInfoItem(
                                'Prénom', _prenomController.text),
                            const SizedBox(height: 12),
                            _buildTicketInfoItem(
                                'Date d\'achat', formattedPurchaseDate),
                            const SizedBox(height: 12),
                            _buildTicketInfoItem(
                                'Valide jusqu\'au', formattedValidityDate,
                                isHighlighted: true),
                            const SizedBox(height: 12),
                            _buildTicketInfoItem('Quantité', '$_quantity'),
                            const SizedBox(height: 12),
                            _buildTicketInfoItem('Prix total',
                                '${_calculatedPrice.toStringAsFixed(2)} DT',
                                valueStyle: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.green)),
                            const SizedBox(height: 12),
                            _buildTicketInfoItem(
                                'Siège(s) sélectionné(s)',
                                _seats
                                    .where((s) => s.isSelected)
                                    .map((s) => s.seat_number)
                                    .join(', '),
                                valueStyle: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.black87)),
                          ],
                        ),
                      ),

                      const SizedBox(width: 20),

                      // Code QR à droite
                      _buildQRCode(),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBusInfoInTicket() {
    // Use the currently selected bus (either from widget or from horaire)
    final Bus? currentBus = widget.selectedBus ?? _selectedBusFromHoraire;

    if (currentBus == null)
      return const SizedBox.shrink(); // Hide if no bus is selected

    final bus = currentBus;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _secondaryColor.withOpacity(0.4),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: _primaryColor,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(
              child: Text(
                bus.numero,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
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
                  bus.stationDepart.nom,
                  style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w500),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Row(
                  children: [
                    Expanded(
                        child:
                            Container(height: 2, color: Colors.grey.shade300)),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 4),
                      child: Icon(Icons.arrow_forward,
                          size: 16, color: Colors.grey),
                    ),
                    Expanded(
                        child:
                            Container(height: 2, color: Colors.grey.shade300)),
                  ],
                ),
                Text(
                  bus.stationArrivee.nom,
                  style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w500),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQRCode() {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.shade300),
            boxShadow: [
              BoxShadow(
                color: Colors.grey.withOpacity(0.1),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: QrImageView(
              data: _generateQrData(),
              version: QrVersions.auto,
              size: 130,
              backgroundColor: Colors.white,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: _secondaryColor,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.qr_code_scanner, size: 14, color: _primaryColor),
              const SizedBox(width: 4),
              Text(
                'Scanner pour valider',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: _primaryColor),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildActionButtons() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: () {
            _downloadTicket();
          },
          icon: const Icon(Icons.download_rounded, size: 20),
          label: const Text('Télécharger'),
          style: OutlinedButton.styleFrom(
            foregroundColor: _primaryColor,
            side: BorderSide(color: _primaryColor, width: 1.5),
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
        ),
      ),
    );
  }

  Widget _buildBackButton() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24),
      width: double.infinity,
      child: TextButton.icon(
        onPressed: () => Navigator.pop(context),
        icon: const Icon(Icons.arrow_back_ios, size: 18),
        label: const Text('Retour à l\'écran principal'),
        style: TextButton.styleFrom(
          foregroundColor: _primaryColor,
          padding: const EdgeInsets.symmetric(vertical: 16),
        ),
      ),
    );
  }

  Widget _buildTicketInfoItem(String label, String value,
      {bool isHighlighted = false, TextStyle? valueStyle}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 12, color: Colors.grey[600])),
        const SizedBox(height: 4),
        if (isHighlighted)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: _secondaryColor,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              value,
              style: valueStyle ??
                  const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
          )
        else
          Text(
            value,
            style: valueStyle ??
                const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),
      ],
    );
  }

  Future<void> _downloadTicket() async {
    try {
      // 1. Demander la permission pour accéder aux photos/images
      PermissionStatus status = await Permission.photos.request();

      if (!status.isGranted) {
        // Si la permission n'est pas accordée
        if (status.isPermanentlyDenied) {
          _showError(
              'La permission d\'accès aux photos/médias est nécessaire pour télécharger le ticket. Veuillez l\'activer dans les paramètres de l\'application.');
          openAppSettings();
        } else {
          _showError(
              'Permission d\'accès aux photos/médias non accordée. Impossible de télécharger le ticket.');
        }
        return;
      }

      // 2. Obtenir le répertoire de téléchargement (ceci ne nécessite généralement pas de permission explicite sur les versions récentes)
      final directory = await getDownloadsDirectory();
      if (directory == null) {
        _showError('Impossible de trouver le répertoire de téléchargement.');
        return;
      }

      // 3. Générer les données du code QR
      if (_purchasedTicket == null || _purchaseDate == null) {
        _showError('Ticket non disponible pour le téléchargement.');
        return;
      }

      final qrData = _generateQrData();
      final qrImageBytes = await _ticketService.generateQrCodeImage(qrData);

      // 4. Créer un nom de fichier unique avec la date
      final dateFormat = DateFormat('yyyyMMdd_HHmmss');
      final timestamp = dateFormat.format(DateTime.now());
      final fileName = 'ticket_QR_$timestamp.png';
      final filePath = '${directory.path}/$fileName';

      // 5. Créer le fichier et écrire les octets de l'image
      final file = File(filePath);
      await file.writeAsBytes(qrImageBytes);

      // 6. Afficher un message de succès avec le chemin du fichier
      _showSuccess(
          'Ticket téléchargé avec succès dans le dossier Téléchargements');
    } catch (e) {
      print('Erreur lors du téléchargement du ticket: $e');
      _showError('Échec du téléchargement du ticket. Veuillez réessayer.');
    }
  }
}
