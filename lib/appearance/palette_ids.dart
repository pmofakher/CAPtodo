// Stable persisted identities; list order is only a presentation detail.
const availableThemeIds = [
  'navy-orange',
  'achaemenid-blue-red',
  'jade-cream',
  'navy-turquoise',
  'crimson-charcoal',
  'coral-charcoal',
  'neon-green',
  'spidey',
  'dark-knight',
];
int restoreThemeIndex(Object? identity, Object? legacyIndex) {
  if (identity is String) {
    final index = availableThemeIds.indexOf(identity);
    return index < 0 ? 0 : index;
  }
  const legacyMapping = [0, 0, 1, 2];
  return legacyIndex is int &&
          legacyIndex >= 0 &&
          legacyIndex < legacyMapping.length
      ? legacyMapping[legacyIndex]
      : 0;
}

String themeIdentity(int index) =>
    availableThemeIds[index >= 0 && index < availableThemeIds.length
        ? index
        : 0];
