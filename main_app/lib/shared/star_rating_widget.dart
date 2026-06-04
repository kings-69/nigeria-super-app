import 'package:flutter/material.dart';
import 'app_colors.dart';

class StarRatingWidget extends StatefulWidget {
  final int initialRating;
  final double size;
  final bool readOnly;
  final void Function(int)? onRatingChanged;

  const StarRatingWidget({
    super.key,
    this.initialRating = 0,
    this.size = 32,
    this.readOnly = false,
    this.onRatingChanged,
  });

  @override
  State<StarRatingWidget> createState() => _StarRatingWidgetState();
}

class _StarRatingWidgetState extends State<StarRatingWidget> {
  late int _rating;

  @override
  void initState() {
    super.initState();
    _rating = widget.initialRating;
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        final filled = i < _rating;
        return GestureDetector(
          onTap: widget.readOnly
              ? null
              : () {
                  setState(() => _rating = i + 1);
                  widget.onRatingChanged?.call(i + 1);
                },
          child: Icon(
            filled ? Icons.star_rounded : Icons.star_outline_rounded,
            color: filled ? AppColors.orange : AppColors.border,
            size: widget.size,
          ),
        );
      }),
    );
  }
}

// Read-only display version
class StarDisplay extends StatelessWidget {
  final double rating;
  final double size;
  const StarDisplay({super.key, required this.rating, this.size = 16});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.star_rounded, color: AppColors.orange, size: size),
        const SizedBox(width: 3),
        Text(rating.toStringAsFixed(1),
            style: TextStyle(
                color: Colors.white,
                fontSize: size * 0.8,
                fontWeight: FontWeight.w600)),
      ],
    );
  }
}
