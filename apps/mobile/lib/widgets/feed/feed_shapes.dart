import 'package:flutter/material.dart';
import 'package:mobile/theme/app_spacing.dart';

/// Canto das fotos do feed: a quina inferior esquerda fica reta, como nos
/// outros cards do app.
const feedPhotoRadius = BorderRadius.only(
  topLeft: Radius.circular(AppRadius.md),
  topRight: Radius.circular(AppRadius.md),
  bottomRight: Radius.circular(AppRadius.md),
);

const feedThumbRadius = BorderRadius.only(
  topLeft: Radius.circular(AppRadius.sm),
  topRight: Radius.circular(AppRadius.sm),
  bottomRight: Radius.circular(AppRadius.sm),
);

/// A foto vai quase até a borda; o texto recua um pouco mais.
const feedPhotoInset = AppSpacing.sm;
const feedTextInset = AppSpacing.lg;
