import 'package:app_pfe/models/stations.dart';
import 'package:flutter/material.dart';
import 'package:app_pfe/models/ticket.dart';
import 'package:app_pfe/models/utilisateur.dart';
import 'package:app_pfe/services/auth_service.dart';
import 'package:app_pfe/services/ticket_service.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../utils/date_time_utils.dart';
import '../widgets/ticket_purchase_screen.dart';
import 'package:app_pfe/models/bus.dart';
import 'package:app_pfe/models/horaire.dart';

class TicketsScreen extends StatefulWidget {
  final Station? station;
  const TicketsScreen({super.key, this.station});

  @override
  State<TicketsScreen> createState() => _TicketsScreenState();
}

class _TicketsScreenState extends State<TicketsScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final AuthService _authService = AuthService();
  final TicketService _ticketService = TicketService();

  late TabController _tabController;
  Utilisateur? _currentUser;
  List<Ticket> _allTickets = [];
  bool _isLoading = true;
  String _errorMessage = '';
  bool _showTicketDetails = false;
  Ticket? _selectedTicket;

  // Couleurs du thème (s'inspirer de TicketPurchaseScreen)
  final Color _primaryColor = const Color(0xFF2D3C7E); // Bleu foncé
  final Color _secondaryColor = const Color(0xFFEEF1FF); // Bleu très clair
  final Color _accentColor = const Color(0xFF4A90E2); // Bleu vif
  final Color _backgroundGradientStart = const Color(0xFFF9FAFF);
  final Color _backgroundGradientEnd = const Color(0xFFF2F5FF);

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    // Initialiser le formatage des dates avec la locale française pour la Tunisie
    initializeDateFormatting('fr_TN', null).then((_) {
      _loadUserAndTickets();
    });
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _loadUserAndTickets();
    }
  }

  @override
  void didPushNext() {/* ... */}

  @override
  void didPopNext() {
    _loadUserAndTickets();
  }

  @override
  void didPush() {/* ... */}

  @override
  void didPop() {/* ... */}

  Future<void> _loadUserAndTickets() async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      final user = await _authService.getCurrentUser();

      if (user == null) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Vous devez être connecté pour voir vos tickets';
        });
        return;
      }

      setState(() {
        _currentUser = user as Utilisateur;
      });

      final tickets = await _ticketService.getUserTickets(user.id);

      // Trier les tickets par date d'achat (les plus récents en premier)
      tickets.sort((a, b) => b.dateAchat.compareTo(a.dateAchat));

      setState(() {
        _allTickets = tickets;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Erreur lors du chargement des tickets: $e';
      });
    }
  }

  List<Ticket> get _validTickets {
    final now = DateTime.now();
    return _allTickets
        .where((ticket) => ticket.estValide && ticket.dateValidite.isAfter(now))
        .toList()
      ..sort((a, b) =>
          b.dateAchat.compareTo(a.dateAchat)); // Trier par date d'achat
  }

  List<Ticket> get _expiredTickets {
    final now = DateTime.now();
    return _allTickets
        .where(
          (ticket) => !ticket.estValide || ticket.dateValidite.isBefore(now),
        )
        .toList()
      ..sort((a, b) =>
          b.dateAchat.compareTo(a.dateAchat)); // Trier par date d'achat
  }

  void _showTicketDetailsView(Ticket ticket) {
    setState(() {
      _selectedTicket = ticket;
      _showTicketDetails = true;
    });
  }

  void _hideTicketDetailsView() {
    setState(() {
      _showTicketDetails = false;
      _selectedTicket = null;
    });
  }

  String _generateQrData(Ticket ticket) {
    // Générer les données pour le code QR
    final dateFormat = DateFormat('dd/MM/yyyy HH:mm');
    final formattedPurchaseDate = dateFormat.format(ticket.dateAchat);
    final formattedValidityDate = dateFormat.format(ticket.dateValidite);

    return 'ID: ${ticket.id}\n'
        'Date d\'achat: $formattedPurchaseDate\n'
        'Date de validité: $formattedValidityDate\n'
        'Ligne: ${ticket.busNumber ?? "N/A"}\n'
        'Type: ${ticket.type}\n'
        'Prix: ${ticket.prix.toStringAsFixed(2)} DT';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _showTicketDetails ? Colors.white : _primaryColor,
      appBar: AppBar(
        title: const Text('Mes Tickets'),
        backgroundColor: _primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          indicatorWeight: 3,
          labelStyle: const TextStyle(fontWeight: FontWeight.bold),
          tabs: const [
            Tab(text: 'Tous'),
            Tab(text: 'Validés'),
            Tab(text: 'Expirés'),
          ],
        ),
      ),
      body:
          _showTicketDetails ? _buildTicketDetailsView() : _buildTicketsView(),
    );
  }

  Widget _buildTicketsView() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.white),
      );
    }

    if (_errorMessage.isNotEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.error_outline,
                size: 64,
                color: Colors.redAccent[100],
              ),
              const SizedBox(height: 16),
              Text(
                _errorMessage,
                style: TextStyle(
                    color: Colors.redAccent[100],
                    fontSize: 16,
                    fontWeight: FontWeight.w500),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _loadUserAndTickets,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: _primaryColor,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text('Réessayer'),
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            _primaryColor,
            _primaryColor.withOpacity(0.8),
          ],
        ),
      ),
      child: TabBarView(
        controller: _tabController,
        children: [
          _buildTicketList(_allTickets),
          _buildTicketList(_validTickets),
          _buildTicketList(_expiredTickets),
        ],
      ),
    );
  }

  Widget _buildTicketList(List<Ticket> tickets) {
    if (tickets.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.confirmation_number_outlined,
              size: 64,
              color: _secondaryColor.withOpacity(0.8), // Couleur claire
            ),
            const SizedBox(height: 16),
            Text(
              'Aucun ticket trouvé',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: _secondaryColor, // Couleur claire
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Achetez un ticket pour commencer',
              style: TextStyle(
                  fontSize: 14,
                  color: _secondaryColor.withOpacity(0.8)), // Couleur claire
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadUserAndTickets,
      color: _accentColor, // Couleur accent pour l'indicateur
      backgroundColor:
          _secondaryColor, // Couleur secondaire pour le fond de l'indicateur
      child: ListView.builder(
        padding: const EdgeInsets.all(16), // Ajouter un peu de padding
        itemCount: tickets.length,
        itemBuilder: (context, index) {
          final ticket = tickets[index];
          return Padding(
            padding: const EdgeInsets.symmetric(
                vertical: 8.0), // Espacement entre les cartes
            child: _buildTicketCardForDetails(
                ticket), // Utiliser la carte détaillée
          );
        },
      ),
    );
  }

  Widget _buildTicketCard(Ticket ticket) {
    final now = DateTime.now();
    final isExpired = ticket.dateValidite.isBefore(now) || !ticket.estValide;
    final dateFormat = DateFormat('dd/MM/yyyy');

    // Déterminer le type de ticket pour l'affichage
    String ticketTypeDisplay;
    Color ticketColor;
    if (ticket.type == 'simple') {
      ticketTypeDisplay = 'Ticket Simple';
      ticketColor = Colors.green; // Vert pour simple
    } else {
      ticketTypeDisplay = ticket.type;
      ticketColor = _accentColor; // Couleur accent pour les autres types
    }

    // Utiliser les couleurs du thème pour l'expiration
    final Color expiredColor = Colors.redAccent; // Couleur pour expiré
    final Color validColor = Colors.green; // Couleur pour valide

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      decoration: BoxDecoration(
        color: Colors.white, // Fond blanc pour la carte
        borderRadius: BorderRadius.circular(16), // Bords arrondis
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1), // Ombre subtile
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: InkWell(
        onTap: () {
          _showTicketDetailsView(ticket);
        },
        borderRadius: BorderRadius.circular(16), // Bords arrondis pour le tap
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start, // Alignement à gauche
          children: [
            // En-tête du ticket avec le type et la validité
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 16, vertical: 12), // Padding
              decoration: BoxDecoration(
                color: isExpired
                    ? expiredColor.withOpacity(0.2)
                    : validColor.withOpacity(0.2), // Fond coloré selon validité
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(16),
                  topRight: Radius.circular(16),
                ), // Bords arrondis en haut
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween, // Espacement
                children: [
                  Text(
                    ticketTypeDisplay,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: isExpired
                          ? expiredColor
                          : validColor, // Couleur du texte selon validité
                    ),
                  ),
                  Text(
                    isExpired ? 'Expiré' : 'Valide',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: isExpired
                          ? expiredColor
                          : validColor, // Couleur du texte selon validité
                    ),
                  ),
                ],
              ),
            ),

            // Corps du ticket
            Padding(
              padding: const EdgeInsets.all(16.0), // Padding interne
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start, // Alignement à gauche
                children: [
                  // Ligne de bus
                  if (ticket.busNumber != null && ticket.busRoute != null)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Ligne ${ticket.busNumber}',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 18,
                            color: Colors.blueGrey[
                                800], // Couleur plus foncée pour le numéro de ligne
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          ticket.busRoute!,
                          style: TextStyle(
                            fontSize: 14,
                            color:
                                Colors.grey[700], // Couleur pour la description
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                    )
                  else if (ticket.busNumber != null)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Ligne ${ticket.busNumber}',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 18,
                            color: Colors.blueGrey[
                                800], // Couleur plus foncée pour le numéro de ligne
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                    ),

                  // Date d'achat et de validité
                  Row(
                    mainAxisAlignment:
                        MainAxisAlignment.spaceBetween, // Espacement
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Achat le:',
                                style: TextStyle(
                                    fontSize: 12, color: Colors.grey[600])),
                            const SizedBox(height: 4),
                            Text(dateFormat.format(ticket.dateAchat),
                                style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.blueGrey[800])),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text('Valide jusqu\'au:',
                                style: TextStyle(
                                    fontSize: 12, color: Colors.grey[600])),
                            const SizedBox(height: 4),
                            Text(dateFormat.format(ticket.dateValidite),
                                style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: isExpired
                                        ? expiredColor
                                        : validColor)), // Couleur selon validité
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16), // Espacement

                  // Prix et quantité (optionnel si non toujours présents dans Ticket)
                  if (ticket.prix != null || ticket.quantity > 0) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        if (ticket.quantity > 0)
                          Expanded(
                            // Afficher la quantité si > 0
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Quantité:',
                                    style: TextStyle(
                                        fontSize: 12, color: Colors.grey[600])),
                                const SizedBox(height: 4),
                                Text('${ticket.quantity}',
                                    style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.blueGrey[800])),
                              ],
                            ),
                          ),
                        Expanded(
                          // Afficher le prix si présent
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text('Prix:',
                                  style: TextStyle(
                                      fontSize: 12, color: Colors.grey[600])),
                              const SizedBox(height: 4),
                              Text('${ticket.prix.toStringAsFixed(2)} DT',
                                  style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: Colors
                                          .green)), // Couleur verte pour le prix
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(
                        height: 16), // Espacement après prix/quantité
                  ],

                  // Optionnel: ajouter un indicateur visuel de la ligne dentelée comme dans l'écran d'achat
                  _buildDividerWithDots(),

                  const SizedBox(height: 16), // Espacement

                  // Afficher le code QR (peut être déplacé ici ou dans les détails)
                  Center(
                    child: QrImageView(
                      data: _generateQrData(
                          ticket), // Utiliser la méthode existante
                      version: QrVersions.auto,
                      size: 150, // Taille ajustée
                      backgroundColor: Colors.white,
                      padding: EdgeInsets.zero,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDividerWithDots() {
    return Container(
      height: 20, // Hauteur réduite
      child: LayoutBuilder(
        builder: (context, constraints) {
          final dotSize = 6.0;
          final numDots = (constraints.maxWidth / (dotSize * 2)).floor();
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(
              numDots,
              (index) => Container(
                width: dotSize,
                height: dotSize,
                decoration: BoxDecoration(
                  color: Colors.grey[300], // Couleur des points
                  shape: BoxShape.circle,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildTicketDetailsView() {
    // Afficher le ticket sélectionné en grand
    if (_selectedTicket == null) {
      return const Center(child: Text('Aucun ticket sélectionné'));
    }

    // Réutiliser la logique de buildTicketCard mais peut-être l'afficher différemment
    // ou simplement appeler _buildTicketCard avec le ticket sélectionné
    return SingleChildScrollView(
      padding:
          const EdgeInsets.all(24.0), // Plus de padding pour la vue détaillée
      child: Center(
          child: _buildTicketDetailsContent(
              _selectedTicket!)), // Call a new method for detailed content
    );
  }

  Widget _buildTicketDetailsContent(Ticket ticket) {
    // Receive Ticket object
    final dateFormat = DateFormat('dd/MM/yyyy à HH:mm');
    final formattedPurchaseDate =
        dateFormat.format(ticket.dateAchat); // Use ticket.dateAchat
    final formattedValidityDate =
        dateFormat.format(ticket.dateValidite); // Use ticket.dateValidite

    return Column(
      children: [
        // Badge succès
        _buildSuccessBadge(),
        const SizedBox(height: 20),

        // Texte de confirmation
        const Text(
          'Achat réussi !', // This text might need adjustment as it's not always after purchase
          style: TextStyle(
              fontSize: 24, fontWeight: FontWeight.w700, color: Colors.black87),
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40),
          child: Text(
            'Ce ticket est dans votre portefeuille', // Adjusted text for viewing
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, color: Colors.grey[600]),
          ),
        ),
        const SizedBox(height: 30),

        // Ticket Card (reusing the existing _buildTicketCard structure)
        Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: 0), // No horizontal padding here
          child: _buildTicketCard(ticket), // Pass the ticket object
        ),
        const SizedBox(height: 30),

        // Action Buttons (reusing the existing _buildActionButtons)
        _buildActionButtons(), // Action buttons specific to the detailed view if needed
        const SizedBox(height: 20),

        // Back Button (reusing the existing _buildBackButton)
        _buildBackButton(),
      ],
    );
  }

  Widget _buildSuccessBadge() {
    // Reusing this method, ensure it's compatible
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
                color: _secondaryColor.withOpacity(0.6), // Use theme color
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

  Widget _buildTicketCardForDetails(Ticket ticket) {
    // Utiliser le fuseau horaire tunisien avec format français
    final dateFormat = DateFormat('dd/MM/yyyy à HH:mm', 'fr_TN');
    final localPurchaseDate = DateTime.fromMillisecondsSinceEpoch(
        ticket.dateAchat.millisecondsSinceEpoch,
        isUtc: false);
    final localValidityDate = DateTime.fromMillisecondsSinceEpoch(
        ticket.dateValidite.millisecondsSinceEpoch,
        isUtc: false);

    final formattedPurchaseDate = dateFormat.format(localPurchaseDate);
    final formattedValidityDate = dateFormat.format(localValidityDate);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            // Add shadow for card effect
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
                  colors: [_primaryColor, _accentColor], // Use theme colors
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
                        'SIMPLE', // This might need to be dynamic based on ticket type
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
                        '${ticket.prix.toStringAsFixed(2) ?? "N/A"} DT', // Use ticket.prix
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
            _buildDividerWithDots(), // Reuse the divider with dots

            // Corps du ticket
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  // Bus info (if available in Ticket model)
                  if (ticket.busNumber != null || ticket.busRoute != null)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Ligne ${ticket.busNumber ?? "N/A"}', // Use ticket.busNumber
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 18,
                            color: Colors.blueGrey[800],
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          ticket.busRoute ?? "N/A", // Use ticket.busRoute
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[700],
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                    ),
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
                            _buildTicketInfoItem('Nom',
                                _currentUser?.nom ?? 'N/A'), // Use _currentUser
                            const SizedBox(height: 12),
                            _buildTicketInfoItem(
                                'Prénom',
                                _currentUser?.prenom ??
                                    'N/A'), // Use _currentUser
                            const SizedBox(height: 12),
                            _buildTicketInfoItem(
                                'Date d\'achat', formattedPurchaseDate),
                            const SizedBox(height: 12),
                            _buildTicketInfoItem(
                                'Valide jusqu\'au', formattedValidityDate,
                                isHighlighted: true),
                            const SizedBox(height: 12),
                            _buildTicketInfoItem('Quantité',
                                '${ticket.quantity}'), // Use ticket.quantity
                            const SizedBox(height: 12),
                          ],
                        ),
                      ),

                      const SizedBox(width: 20),

                      // Code QR à droite
                      _buildQRCodeForDetails(
                          ticket), // Call a new method for QR code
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

  Widget _buildQRCodeForDetails(Ticket ticket) {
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
              data: _generateQrDataForDetails(ticket),
              version: QrVersions.auto,
              size: 130,
              backgroundColor: Colors.white,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActionButtons() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () {
                // TODO: Implement download functionality
                // Get QR code data: _generateQrData(_selectedTicket!)
                // Use packages like 'path_provider' and 'permission_handler' to get directory and manage permissions.
                // Use a package like 'qr_flutter' to generate the image from QR data.
                // Save the image file to the chosen directory.
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content:
                        Text('Fonctionnalité de téléchargement à implémenter'),
                    backgroundColor: Colors.orange,
                  ),
                );
              },
              icon: const Icon(Icons.download_rounded, size: 20),
              label: const Text('Télécharger'),
              style: OutlinedButton.styleFrom(
                foregroundColor: _primaryColor, // Use theme color
                side: BorderSide(
                    color: _primaryColor, width: 1.5), // Use theme color
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBackButton() {
    // Implementation of _buildBackButton method
    // This method should return a Widget representing the back button
    // For now, we'll return a placeholder
    return Container(); // Placeholder, actual implementation needed
  }

  String _generateQrDataForDetails(Ticket ticket) {
    // Utiliser le fuseau horaire tunisien avec format français
    final dateFormat = DateFormat('dd/MM/yyyy HH:mm', 'fr_TN');
    final localPurchaseDate = DateTime.fromMillisecondsSinceEpoch(
        ticket.dateAchat.millisecondsSinceEpoch,
        isUtc: false);
    final localValidityDate = DateTime.fromMillisecondsSinceEpoch(
        ticket.dateValidite.millisecondsSinceEpoch,
        isUtc: false);

    final formattedPurchaseDate = dateFormat.format(localPurchaseDate);
    final formattedValidityDate = dateFormat.format(localValidityDate);

    return 'TICKET DE TRANSPORT\n'
        '-------------------'
        '-------------------\n'
        'ID: ${ticket.id}\n'
        'Date d\'achat: $formattedPurchaseDate\n'
        'Valide jusqu\'au: $formattedValidityDate\n'
        'Type: ${ticket.type}\n'
        'Prix: ${ticket.prix.toStringAsFixed(2) ?? "N/A"} DT';
  }

  Widget _buildActionButtonsForDetails() {
    // Adjusted method name
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () {
                // TODO: Implement download functionality for detailed ticket
                // Access ticket data from _selectedTicket
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                        'Fonctionnalité de téléchargement à implémenter pour les détails'),
                    backgroundColor: Colors.orange,
                  ),
                );
              },
              icon: const Icon(Icons.download_rounded, size: 20),
              label: const Text('Télécharger'),
              style: OutlinedButton.styleFrom(
                foregroundColor: _primaryColor, // Use theme color
                side: BorderSide(
                    color: _primaryColor, width: 1.5), // Use theme color
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBackButtonForDetails() {
    // Adjusted method name
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24),
      width: double.infinity,
      child: TextButton.icon(
        onPressed: _hideTicketDetailsView, // Call the method to hide details
        icon: const Icon(Icons.arrow_back_ios, size: 18),
        label: const Text('Retour à la liste des tickets'), // Adjusted text
        style: TextButton.styleFrom(
          foregroundColor: _primaryColor, // Use theme color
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
              color: _secondaryColor, // Use theme color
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
}
