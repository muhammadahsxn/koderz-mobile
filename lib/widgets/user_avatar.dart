/// Round profile picture, or the first letter of the name without one.
library;

import 'package:material_ui/material_ui.dart';

import '../config/theme.dart';
import '../models/profile.dart';

class UserAvatar extends StatelessWidget {
  const UserAvatar({
    super.key,
    required this.profile,
    this.size = 46,
    this.background = AppColors.lavender,
  });

  final Profile profile;
  final double size;
  final Color background;

  @override
  Widget build(BuildContext context) {
    final letter = Center(
      child: Text(
        profile.initial,
        style: TextStyle(
          color: AppColors.ink,
          fontSize: size * 0.37,
          fontFamily: fontOf(FontWeight.w700),
          fontWeight: FontWeight.w700,
        ),
      ),
    );
    final url = profile.avatarUrl ?? '';

    return ExcludeSemantics(
      child: ClipOval(
        child: Container(
          width: size,
          height: size,
          color: background,
          child: url.startsWith('http')
              ? Image.network(
                  url,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => letter,
                )
              : letter,
        ),
      ),
    );
  }
}
