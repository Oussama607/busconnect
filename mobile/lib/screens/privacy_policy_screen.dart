import 'package:flutter/material.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Politique de confidentialité'),
        backgroundColor: const Color(0xFF1E3A8A),
        foregroundColor: Colors.white,
      ),
      body: const SingleChildScrollView(
        padding: EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Politique de confidentialité de Thnyiti',
              style: TextStyle(
                fontSize: 24.0,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 16.0),
            Text(
              'Date d\'entrée en vigueur : 28 Mai 2024',
              style: TextStyle(
                fontSize: 16.0,
                fontStyle: FontStyle.italic,
              ),
            ),
            SizedBox(height: 24.0),
            Text(
              'Introduction',
              style: TextStyle(
                fontSize: 20.0,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 8.0),
            Text(
              'Bienvenue sur Thnyiti. Nous nous engageons à protéger votre vie privée. Cette politique de confidentialité explique comment nous collectons, utilisons, divulguons et protégeons vos informations lorsque vous utilisez notre application mobile. Veuillez lire attentivement cette politique.',
              style: TextStyle(
                fontSize: 16.0,
              ),
            ),
            SizedBox(height: 16.0),
            Text(
              'Informations que nous collectons',
              style: TextStyle(
                fontSize: 20.0,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 8.0),
            Text(
              'Nous pouvons collecter des informations à votre sujet de diverses manières. Les informations que nous pouvons collecter via l\'application incluent :\n\n*   Informations personnelles : telles que votre nom, adresse, adresse e-mail, numéro de téléphone, et d\'autres informations de contact que vous nous fournissez volontairement.\n*   Informations de localisation : nous pouvons demander l\'accès aux informations de localisation de votre appareil mobile pour fournir des services basés sur la localisation, tels que la recherche de stations à proximité et les calculs de distance. Vous pouvez désactiver cela à tout moment dans les paramètres de votre appareil.\n*   Données d\'utilisation : informations sur la façon dont vous utilisez l\'application, y compris les fonctionnalités que vous utilisez et les actions que vous entreprenez.',
              style: TextStyle(
                fontSize: 16.0,
              ),
            ),
            SizedBox(height: 16.0),
            Text(
              'Utilisation de vos informations',
              style: TextStyle(
                fontSize: 20.0,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 8.0),
            Text(
              'Nous pouvons utiliser les informations collectées à votre sujet pour :\n\n*   Fournir, exploiter et maintenir l\'application.\n*   Améliorer, personnaliser et étendre l\'application.\n*   Comprendre et analyser comment vous utilisez l\'application.\n*   Développer de nouveaux produits, services, fonctionnalités et fonctionnalités.\n*   Communiquer avec vous, soit directement, soit par l\'intermédiaire de l\'un de nos partenaires, y compris pour le service client, pour vous fournir des mises à jour et d\'autres informations relatives à l\'application, et à des fins de marketing et de promotion.',
              style: TextStyle(
                fontSize: 16.0,
              ),
            ),
            SizedBox(height: 16.0),
            Text(
              'Divulgation de vos informations',
              style: TextStyle(
                fontSize: 20.0,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 8.0),
            Text(
              'Nous ne vendons, n\'échangeons ni ne louons vos informations personnelles à des tiers sans votre consentement, sauf dans les cas décrits dans la présente politique de confidentialité.',
              style: TextStyle(
                fontSize: 16.0,
              ),
            ),
            SizedBox(height: 16.0),
            Text(
              'Sécurité de vos informations',
              style: TextStyle(
                fontSize: 20.0,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 8.0),
            Text(
              'Nous utilisons des mesures de sécurité administratives, techniques et physiques pour aider à protéger vos informations personnelles. Bien que nous ayons pris des mesures raisonnables pour sécuriser les informations personnelles que vous nous fournissez, veuillez noter qu\'aucune mesure de sécurité n\'est parfaite ou impénétrable, et aucune méthode de transmission de données ne peut être garantie contre toute interception ou autre type d\'utilisation abusive. Toute information divulguée en ligne est sujette à l\'interception et à l\'utilisation abusive par des tiers non autorisés.',
              style: TextStyle(
                fontSize: 16.0,
              ),
            ),
            SizedBox(height: 16.0),
            Text(
              'Vos choix concernant vos informations',
              style: TextStyle(
                fontSize: 20.0,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 8.0),
            Text(
              'Vous pouvez à tout moment consulter ou modifier les informations de votre compte ou désactiver votre compte en nous contactant en utilisant les informations de contact fournies ci-dessous.',
              style: TextStyle(
                fontSize: 16.0,
              ),
            ),
            SizedBox(height: 16.0),
            Text(
              'Modifications de cette politique de confidentialité',
              style: TextStyle(
                fontSize: 20.0,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 8.0),
            Text(
              'Nous pouvons mettre à jour cette politique de confidentialité de temps à autre. Nous vous informerons de toute modification en publiant la nouvelle politique de confidentialité sur cette page. Il vous est conseillé de consulter cette politique de confidentialité périodiquement pour toute modification. Les modifications apportées à cette politique de confidentialité entrent en vigueur lorsqu\'elles sont publiées sur cette page.',
              style: TextStyle(
                fontSize: 16.0,
              ),
            ),
            SizedBox(height: 16.0),
            Text(
              'Nous contacter',
              style: TextStyle(
                fontSize: 20.0,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 8.0),
            Text(
              'Si vous avez des questions ou des suggestions concernant notre politique de confidentialité, n\'hésitez pas à nous contacter à : thnyiti_thnyiti@gmail.com',
              style: TextStyle(
                fontSize: 16.0,
              ),
            ),
            SizedBox(height: 24.0),
          ],
        ),
      ),
    );
  }
}
