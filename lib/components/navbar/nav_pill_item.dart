import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

class NavPillItem extends StatefulWidget {
  const NavPillItem({
    super.key,
    required this.label,
    required this.selected,
    required this.style,
    required this.duration,
    required this.onPressed,
  });

  final String label;
  final bool selected;
  final TextStyle style;
  final Duration duration;
  final VoidCallback onPressed;

  @override
  State<NavPillItem> createState() => _NavPillItemState();
}

class _NavPillItemState extends State<NavPillItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    const shape = StadiumBorder();
    return Semantics(
      selected: widget.selected,
      child: Material(
        type: MaterialType.transparency,
        shape: shape,
        child: InkWell(
          customBorder: shape,
          mouseCursor: SystemMouseCursors.click,
          onHover: (hovered) => setState(() => _hovered = hovered),
          onTap: widget.onPressed,
          child: AnimatedContainer(
            duration: widget.duration,
            decoration: ShapeDecoration(
              shape: StadiumBorder(
                side: BorderSide(
                  color: AppColors.corporateBlue.withValues(
                    alpha: _hovered && !widget.selected ? 0.85 : 0,
                  ),
                ),
              ),
            ),
            alignment: Alignment.center,
            child: AnimatedDefaultTextStyle(
              duration: widget.duration,
              style: widget.style.copyWith(
                color: widget.selected ? AppColors.deepBlue : AppColors.white,
              ),
              maxLines: 1,
              child: Text(widget.label),
            ),
          ),
        ),
      ),
    );
  }
}
