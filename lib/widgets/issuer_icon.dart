import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class IssuerIcon extends StatelessWidget {
  final String issuer;
  final double size;

  const IssuerIcon({
    super.key,
    required this.issuer,
    this.size = 40.0,
  });

  // A predefined list of nice colors to choose from.
  static const List<Color> _colorPalette = [
    Colors.blue, Colors.red, Colors.green, Colors.orange, Colors.purple,
    Colors.teal, Colors.pink, Colors.indigo, Colors.amber, Colors.cyan,
  ];

  // Generates a consistent color from the issuer name.
  Color _getColorForIssuer(String issuer) {
    if (issuer.isEmpty) {
      return Colors.grey;
    }
    final int hashCode = issuer.hashCode;
    final int index = hashCode % _colorPalette.length;
    return _colorPalette[index];
  }

  // Returns a path if a specific SVG exists, otherwise returns null.
  String? _getIconPath(String issuerName) {
    final normalizedIssuer = issuerName.toLowerCase();

    switch (normalizedIssuer) {
      case 'google':
        return 'assets/icons/google.svg';
      case 'github':
        return 'assets/icons/github.svg';
      case 'microsoft':
        return 'assets/icons/microsoft.svg';
      case 'amazon':
      case 'aws':
        return 'assets/icons/amazon.svg';
      // Add more specific icons here
      default:
        // Return null to indicate no specific icon was found.
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final String? iconPath = _getIconPath(issuer);

    // If we have a specific SVG icon, display it.
    if (iconPath != null) {
      return SvgPicture.asset(
        iconPath,
        width: size,
        height: size,
        colorFilter: ColorFilter.mode(
          Theme.of(context).brightness == Brightness.dark ? Colors.white : Colors.black,
          BlendMode.srcIn
        ),
      );
    }

    // --- NEW: Fallback to a CircleAvatar with the first letter ---
    final String firstLetter = issuer.isNotEmpty ? issuer[0].toUpperCase() : '?';
    final Color backgroundColor = _getColorForIssuer(issuer);

    return CircleAvatar(
      radius: size / 2,
      backgroundColor: backgroundColor,
      child: Text(
        firstLetter,
        style: TextStyle(
          color: Colors.white,
          fontSize: size * 0.5,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}