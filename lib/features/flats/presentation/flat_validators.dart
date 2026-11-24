const maxFlatTitleLength = 80;
const maxFlatAddressLength = 160;
const maxFlatDescriptionLength = 500;

String? validateFlatTitle(String? value) {
  final title = (value ?? '').trim();
  if (title.isEmpty) return 'Introduce el nombre del piso o periodo.';
  if (title.length > maxFlatTitleLength) {
    return 'El nombre no puede superar los $maxFlatTitleLength caracteres.';
  }
  return null;
}

String? validateFlatAddress(String? value) {
  final address = (value ?? '').trim();
  if (address.isEmpty) return 'Introduce la dirección.';
  if (address.length > maxFlatAddressLength) {
    return 'La dirección no puede superar los $maxFlatAddressLength caracteres.';
  }
  return null;
}

String? validateStartDate(DateTime? start) =>
    start == null ? 'Elige la fecha de inicio.' : null;

String? validateEndDate(DateTime? start, DateTime? end) {
  if (end == null) return 'Elige la fecha de fin.';
  if (start != null && end.isBefore(start)) {
    return 'La fecha de fin no puede ser anterior a la de inicio.';
  }
  return null;
}

String? validateFlatDescription(String? value) {
  if ((value ?? '').trim().length > maxFlatDescriptionLength) {
    return 'La descripción no puede superar los $maxFlatDescriptionLength '
        'caracteres.';
  }
  return null;
}
