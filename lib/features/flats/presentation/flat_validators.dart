import '../../../l10n/l10n.dart';

const maxFlatTitleLength = 80;
const maxFlatAddressLength = 160;
const maxFlatDescriptionLength = 500;

String? validateFlatTitle(String? value) {
  final title = (value ?? '').trim();
  if (title.isEmpty) return currentL10n.flatsTitleRequired;
  if (title.length > maxFlatTitleLength) {
    return currentL10n.authNameTooLong(maxFlatTitleLength);
  }
  return null;
}

String? validateFlatAddress(String? value) {
  final address = (value ?? '').trim();
  if (address.isEmpty) return currentL10n.flatsAddressRequired;
  if (address.length > maxFlatAddressLength) {
    return currentL10n.flatsAddressTooLong(maxFlatAddressLength);
  }
  return null;
}

String? validateStartDate(DateTime? start) =>
    start == null ? currentL10n.flatsStartDateRequired : null;

String? validateEndDate(DateTime? start, DateTime? end) {
  if (end == null) return currentL10n.flatsEndDateRequired;
  if (start != null && end.isBefore(start)) {
    return currentL10n.coreErrorInvalidDates;
  }
  return null;
}

String? validateFlatDescription(String? value) {
  if ((value ?? '').trim().length > maxFlatDescriptionLength) {
    return currentL10n.flatsDescriptionTooLong(maxFlatDescriptionLength);
  }
  return null;
}
