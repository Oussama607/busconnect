// Enum pour l'état du siège
enum SeatStatus {
  booked, // Réservé
  available, // Disponible
  unavailable, // Indisponible (par exemple, hors service)
}

// Modèle de siège (ajusté pour correspondre potentiellement au backend)
class Seat {
  final String id; // L'ID du siège retourné par le backend
  final String seat_number; // Le numéro du siège (ex: '1A', '2B')
  SeatStatus status; // État du siège (booked, available, unavailable)
  bool isSelected; // État de sélection par l'utilisateur (frontend only)

  Seat({
    required this.id,
    required this.seat_number,
    required this.status,
    this.isSelected = false,
  });

  // Factory pour créer un siège à partir des données du backend
  factory Seat.fromJson(Map<String, dynamic> json) {
    SeatStatus status;
    switch (json['statusSeat']) {
      // Assurez-vous que le nom du champ correspond à votre backend
      case 'booked':
        status = SeatStatus.booked;
        break;
      case 'available':
        status = SeatStatus.available;
        break;
      case 'unavailable':
        status = SeatStatus.unavailable;
        break;
      default:
        status =
            SeatStatus.unavailable; // Par défaut si l'état n'est pas reconnu
    }

    return Seat(
      id: json['_id'] ?? json['id'], // Utiliser _id ou id selon votre backend
      seat_number: json[
          'seat_number'], // Assurez-vous que le nom du champ correspond à votre backend
      status: status,
      isSelected: false, // Toujours false lors du chargement initial
    );
  }
}
