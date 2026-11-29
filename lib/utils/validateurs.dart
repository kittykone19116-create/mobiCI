String? validerObligatoire(String? valeur, String champ) {
  if (valeur == null || valeur.trim().isEmpty) {
    return '$champ est obligatoire';
  }
  return null;
}

String? validerDifferent(String? valeur, String autre) {
  if (valeur != null &&
      valeur.trim().toLowerCase() == autre.trim().toLowerCase()) {
    return 'Le départ et la destination doivent être différents';
  }
  return null;
}

String? validerLongueurMax(String? valeur, int max, String champ) {
  if (valeur != null && valeur.trim().length > max) {
    return '$champ ne doit pas dépasser $max caractères';
  }
  return null;
}