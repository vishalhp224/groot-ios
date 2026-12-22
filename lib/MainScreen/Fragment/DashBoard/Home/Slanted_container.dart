import 'package:flutter/material.dart';

class BalanceCardClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final Path path = Path();

    const double cornerRadius = 40;
    const double sideInset = 10;
    const double verticalRadius = 42;

    path.moveTo(cornerRadius, 0);

    path.lineTo(size.width - cornerRadius, 0);

    path.quadraticBezierTo(
      size.width,
      0,
      size.width,
      verticalRadius,
    );
    path.lineTo(
      size.width - sideInset,
      size.height - verticalRadius,
    );

    path.quadraticBezierTo(
      size.width - sideInset,
      size.height,
      size.width - 40,
      size.height,
    );

    path.lineTo(40, size.height);

    path.quadraticBezierTo(
      10,
      size.height,
      10,
      size.height - verticalRadius,
    );

    path.lineTo(0, verticalRadius);

    path.quadraticBezierTo(
      0,
      0,
      cornerRadius,
      0,
    );
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant BalanceCardClipper oldClipper) {
    return false;
  }
}