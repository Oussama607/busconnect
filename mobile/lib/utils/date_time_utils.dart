import 'package:intl/intl.dart';

/// Extensions utilitaires pour les calculs de date et d'heure
extension DateTimeExtensions on DateTime {
  /// Formater l'heure au format HH:MM
  String formatHHMM() {
    return '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
  }
}

/// Classe utilitaire statique pour les méthodes de date et heure
class DateTimeUtils {
  /// Déterminer le datetime le plus proche entre aujourd'hui, hier et demain pour une heure donnée
  static DateTime findClosestTime(int hour, int minute, DateTime now) {
    // Créer la date pour aujourd'hui
    DateTime today = DateTime(now.year, now.month, now.day, hour, minute);
    
    // Créer la date pour hier et demain
    DateTime yesterday = today.subtract(const Duration(days: 1));
    DateTime tomorrow = today.add(const Duration(days: 1));
    
    // Calculer les différences
    int minutesToday = today.difference(now).inMinutes.abs();
    int minutesYesterday = yesterday.difference(now).inMinutes.abs();
    int minutesTomorrow = tomorrow.difference(now).inMinutes.abs();
    
    // Si nous sommes à moins de 3 heures près de l'heure d'aujourd'hui, la préférer
    if (minutesToday <= 180) {
      return today;
    }
    
    // Sinon, prendre la date la plus proche
    if (minutesToday <= minutesYesterday && minutesToday <= minutesTomorrow) {
      return today;
    } else if (minutesYesterday <= minutesToday && minutesYesterday <= minutesTomorrow) {
      return yesterday;
    } else {
      return tomorrow;
    }
  }

  /// Formater la différence en temps de façon lisible
  static String formatTimeDifference(DateTime departTime, DateTime now) {
    final difference = departTime.difference(now);
    final int minutes = difference.inMinutes;
    
    if (minutes > 0) {
      // Le bus n'est pas encore parti
      if (minutes <= 1) {
        return 'Départ imminent';
      } else if (minutes <= 60) {
        return 'Départ dans $minutes minutes';
      } else {
        final int hours = minutes ~/ 60;
        final int remainingMinutes = minutes % 60;
        return 'Départ dans $hours h ${remainingMinutes.toString().padLeft(2, '0')} min';
      }
    } else {
      // Le bus est déjà parti
      final int minutesAgo = minutes.abs();
      if (minutesAgo > 120) {
        return 'Parti il y a plus de 2 heures';
      } else {
        return 'Parti il y a $minutesAgo minutes';
      }
    }
  }

  /// Vérifier si un bus est déjà parti
  static bool isBusDeparted(DateTime departTime, DateTime now) {
    return departTime.isBefore(now);
  }

  /// Calculer l'heure d'arrivée estimée à une station
  static String calculateEstimatedArrival(DateTime departTime, int totalMinutes) {
    final arrivalTime = departTime.add(Duration(minutes: totalMinutes));
    final String hour = arrivalTime.hour.toString().padLeft(2, '0');
    final String minute = arrivalTime.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  /// Parse une chaîne de temps (heure:minute) en DateTime
  static DateTime? parseTimeString(String timeStr, DateTime referenceDate) {
    try {
      if (timeStr.isEmpty) return null;
      
      final List<String> parts = timeStr.split(':');
      if (parts.length != 2) return null;
      
      final int hour = int.tryParse(parts[0]) ?? -1;
      final int minute = int.tryParse(parts[1]) ?? -1;
      
      if (hour < 0 || hour > 23 || minute < 0 || minute > 59) return null;
      
      return findClosestTime(hour, minute, referenceDate);
    } catch (e) {
      print('Erreur lors du parsing de la chaîne de temps: $e');
      return null;
    }
  }

  /// Formate une date au format jour/mois/année
  static String formatDate(DateTime date) {
    return DateFormat('dd/MM/yyyy').format(date);
  }

  /// Vérifie si deux dates sont le même jour
  static bool isSameDay(DateTime date1, DateTime date2) {
    return date1.year == date2.year &&
           date1.month == date2.month &&
           date1.day == date2.day;
  }

  /// Calcule le temps de trajet estimé en tenant compte de la période de pointe
  static int calculateEstimatedTravelTime(int baseTime, DateTime departTime) {
    // Pendant les heures de pointe, ajouter 30% au temps de trajet estimé
    return isRushHour(departTime) 
        ? (baseTime * 1.3).round() 
        : baseTime;
  }

  /// Vérifie si une heure donnée est dans une période de pointe
  static bool isRushHour(DateTime time) {
    final int hour = time.hour;
    // Période de pointe du matin : 7h-9h
    // Période de pointe du soir : 17h-19h
    return (hour >= 7 && hour < 9) || (hour >= 17 && hour < 19);
  }

  /// Formate une durée en minutes en texte lisible
  static String formatDuration(int minutes) {
    if (minutes < 60) {
      return '$minutes min';
    } else {
      final int hours = minutes ~/ 60;
      final int remainingMinutes = minutes % 60;
      if (remainingMinutes == 0) {
        return '$hours h';
      } else {
        return '$hours h ${remainingMinutes.toString().padLeft(2, '0')} min';
      }
    }
  }
}

/// Ces fonctions globales sont conservées pour maintenir la compatibilité
/// avec le code existant, mais elles délèguent à la classe DateTimeUtils

/// Parse une chaîne de temps au format HH:MM et retourne un DateTime
DateTime? parseTimeString(String timeString, DateTime now) {
  return DateTimeUtils.parseTimeString(timeString, now);
}

/// Formate une date au format jour/mois/année
String formatDate(DateTime date) {
  return DateTimeUtils.formatDate(date);
}

/// Vérifie si deux dates sont le même jour
bool isSameDay(DateTime date1, DateTime date2) {
  return DateTimeUtils.isSameDay(date1, date2);
}