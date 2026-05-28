import 'package:flutter/material.dart';

const kBg = Color(0xFF0D0D1A);
const kSurface = Color(0xFF111122);
const kCard = Color(0xFF1A1A2E);
const kPrimary = Color(0xFF6C63FF);
const kAccent = Color(0xFF3ECF8E);
const kBorder = Color(0xFF2D2D3D);
const kTextSec = Color(0xFF888888);
const kRed = Color(0xFFFF4D4D);

Widget screenBody(Widget child) => SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: child,
        ),
      ),
    );
