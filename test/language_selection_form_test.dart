import 'package:dnd_ficha_app/features/character/domain/services/language_resolver.dart';
import 'package:dnd_ficha_app/features/character/presentation/widgets/language_selection_form.dart';
import 'package:dnd_ficha_app/features/compendium/domain/entities/language_entry.dart';
import 'package:dnd_ficha_app/features/compendium/domain/entities/language_grant.dart';
import 'package:dnd_ficha_app/features/compendium/domain/services/language_catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _slot = LanguageSlot(
  id: 'background.sage.languages#1',
  kind: LanguageSourceKind.background,
  sourceId: 'sage',
  sourceLabel: 'antecedente Sábio',
  grant: LanguageGrant(id: 'background.sage.languages', choose: 1),
  ordinal: 1,
);

const _resolved = ResolvedLanguages(
  automatic: [],
  chosen: [],
  slots: [_slot],
  filledSlots: {},
  droppedSelections: [],
);

final _catalog = LanguageCatalog.from(const [
  LanguageEntry(
    id: 'common',
    name: 'Comum',
    category: LanguageCategory.standard,
    availability: LanguageAvailability.standard,
  ),
  LanguageEntry(
    id: 'chondathan',
    name: 'Chondathano',
    category: LanguageCategory.faerunRegional,
    availability: LanguageAvailability.settingGated,
  ),
]);

void main() {
  testWidgets('repassa o filtro de cenário ao escolher um idioma regional', (
    tester,
  ) async {
    String? chosenId;
    bool? includedGated;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LanguageSelectionForm(
            catalog: _catalog,
            resolved: _resolved,
            showAutomatic: false,
            onChoose: (slot, languageId, includeGated) {
              chosenId = languageId;
              includedGated = includeGated;
            },
            onClear: (_) {},
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(const ValueKey('language-include-gated')));
    await tester.pump();
    await tester.tap(
      find.byKey(const ValueKey('language-slot-background.sage.languages#1')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('language-option-chondathan')));
    await tester.pumpAndSettle();

    expect(chosenId, 'chondathan');
    expect(includedGated, isTrue);
  });
}
