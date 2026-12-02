import 'package:flutter/material.dart';

class BrandStyle {
  final String label;
  final Color backgroundColor;
  final Color textColor;

  const BrandStyle({
    required this.label,
    required this.backgroundColor,
    this.textColor = Colors.white,
  });
}

class BrandBadgeUtils {
  static BrandStyle getBrandStyle(String? rawName) {
    if (rawName == null || rawName.trim().isEmpty) {
      return const BrandStyle(
        label: '—',
        backgroundColor: Colors.grey,
        textColor: Colors.white,
      );
    }

    final clean = rawName.trim().toUpperCase();

    if (clean.contains('ITAÚ') || clean.contains('ITAU')) {
      return const BrandStyle(
        label: 'IT',
        backgroundColor: Color(0xFFEC7000),
        textColor: Colors.white,
      );
    }
    if (clean.contains('SANTANDER')) {
      return const BrandStyle(
        label: 'SAN',
        backgroundColor: Color(0xFFEC0000),
        textColor: Colors.white,
      );
    }
    if (clean.contains('BROU')) {
      return const BrandStyle(
        label: 'BROU',
        backgroundColor: Color(0xFF003B70),
        textColor: Color(0xFFFFD700),
      );
    }
    if (clean.contains('BBVA')) {
      return const BrandStyle(
        label: 'BBVA',
        backgroundColor: Color(0xFF004481),
        textColor: Colors.white,
      );
    }
    if (clean.contains('SCOTIA') || clean.contains('SCOTIABANK')) {
      return const BrandStyle(
        label: 'SCO',
        backgroundColor: Color(0xFFED1C24),
        textColor: Colors.white,
      );
    }
    if (clean.contains('OCA')) {
      return const BrandStyle(
        label: 'OCA',
        backgroundColor: Color(0xFF00529C),
        textColor: Colors.white,
      );
    }
    if (clean.contains('VISA')) {
      return const BrandStyle(
        label: 'VISA',
        backgroundColor: Color(0xFF1A1F71),
        textColor: Color(0xFFF7B600),
      );
    }
    if (clean.contains('CABAL')) {
      return const BrandStyle(
        label: 'CBL',
        backgroundColor: Color(0xFF00838F),
        textColor: Colors.white,
      );
    }
    if (clean.contains('MASTER') || clean.contains('MASTERCARD')) {
      return const BrandStyle(
        label: 'MC',
        backgroundColor: Color(0xFFEB001B),
        textColor: Colors.white,
      );
    }
    if (clean.contains('PREX')) {
      return const BrandStyle(
        label: 'PRX',
        backgroundColor: Color(0xFF6200EE),
        textColor: Colors.white,
      );
    }
    if (clean.contains('MIDINERO')) {
      return const BrandStyle(
        label: 'MD',
        backgroundColor: Color(0xFF388E3C),
        textColor: Colors.white,
      );
    }
    if (clean.contains('PASSCARD')) {
      return const BrandStyle(
        label: 'PASS',
        backgroundColor: Color(0xFFD81B60),
        textColor: Colors.white,
      );
    }
    if (clean.contains('CREDITEL')) {
      return const BrandStyle(
        label: 'CRD',
        backgroundColor: Color(0xFFFF9800),
        textColor: Colors.white,
      );
    }
    if (clean.contains('ANTEL')) {
      return const BrandStyle(
        label: 'ANT',
        backgroundColor: Color(0xFF00A3E0),
        textColor: Colors.white,
      );
    }
    if (clean.contains('UTE')) {
      return const BrandStyle(
        label: 'UTE',
        backgroundColor: Color(0xFF009639),
        textColor: Colors.white,
      );
    }
    if (clean.contains('OSE')) {
      return const BrandStyle(
        label: 'OSE',
        backgroundColor: Color(0xFF0066B2),
        textColor: Colors.white,
      );
    }

    // Dynamic fallback for any other custom card or service name
    final words = clean.split(' ').where((w) => w.isNotEmpty).toList();
    String initials = '';
    if (words.length >= 2) {
      initials = '${words[0][0]}${words[1][0]}';
    } else if (clean.length >= 3) {
      initials = clean.substring(0, 3);
    } else {
      initials = clean;
    }

    return BrandStyle(
      label: initials,
      backgroundColor: Colors.teal.shade700,
      textColor: Colors.white,
    );
  }
}
