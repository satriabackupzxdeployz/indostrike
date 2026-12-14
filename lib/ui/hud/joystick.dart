import 'package:flutter/material.dart';

/// Joystick kecil HANYA alternatif kalau pemain tidak bisa jalan fisik.
class MiniJoystick extends StatefulWidget {
  const MiniJoystick({super.key, required this.onChanged});

  final ValueChanged<Offset> onChanged;

  @override
  State<MiniJoystick> createState() => _MiniJoystickState();
}

class _MiniJoystickState extends State<MiniJoystick> {
  Offset _offset = Offset.zero;
  static const double _radius = 42;

  void _update(Offset local) {
    final value = Offset(
      ((local.dx - _radius) / _radius).clamp(-1, 1),
      ((local.dy - _radius) / _radius).clamp(-1, 1),
    );
    setState(() => _offset = value);
    widget.onChanged(value);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onPanUpdate: (details) => _update(details.localPosition),
      onPanEnd: (_) {
        setState(() => _offset = Offset.zero);
        widget.onChanged(Offset.zero);
      },
      onPanCancel: () {
        setState(() => _offset = Offset.zero);
        widget.onChanged(Offset.zero);
      },
      child: Container(
        width: _radius * 2,
        height: _radius * 2,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: const Color(0x55000000),
          border: Border.all(color: Colors.white54, width: 2),
        ),
        child: Align(
          alignment: Alignment(_offset.dx, _offset.dy),
          child: Container(
            width: 34,
            height: 34,
            decoration: const BoxDecoration(
                shape: BoxShape.circle, color: Color(0xFFD62828)),
          ),
        ),
      ),
    );
  }
}
