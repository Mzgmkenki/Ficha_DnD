import 'dart:typed_data';

import 'package:dnd_ficha_app/core/di/providers.dart';
import 'package:dnd_ficha_app/core/extensions/context_extensions.dart';
import 'package:dnd_ficha_app/core/extensions/int_extensions.dart';
import 'package:dnd_ficha_app/core/routing/app_navigator.dart';
import 'package:dnd_ficha_app/core/storage/portrait_storage.dart';
import 'package:dnd_ficha_app/core/theme/app_colors.dart';
import 'package:dnd_ficha_app/core/utils/distance_format.dart';
import 'package:dnd_ficha_app/features/character/application/providers/character_providers.dart';
import 'package:dnd_ficha_app/features/character/application/providers/class_mechanic_providers.dart';
import 'package:dnd_ficha_app/features/character/domain/entities/ability_scores.dart';
import 'package:dnd_ficha_app/features/character/domain/entities/background_personality_choice.dart';
import 'package:dnd_ficha_app/features/character/domain/entities/character.dart';
import 'package:dnd_ficha_app/features/character/domain/entities/character_language.dart';
import 'package:dnd_ficha_app/features/character/domain/entities/character_weapon.dart';
import 'package:dnd_ficha_app/features/character/domain/entities/class_equipment_selection.dart';
import 'package:dnd_ficha_app/features/character/domain/entities/class_level.dart';
import 'package:dnd_ficha_app/features/character/domain/entities/combat_stats.dart';
import 'package:dnd_ficha_app/features/character/domain/entities/currency.dart';
import 'package:dnd_ficha_app/features/character/domain/entities/currency_grant.dart';
import 'package:dnd_ficha_app/features/character/domain/entities/custom_background.dart';
import 'package:dnd_ficha_app/features/character/domain/entities/hit_points.dart';
import 'package:dnd_ficha_app/features/character/domain/entities/inventory_item.dart';
import 'package:dnd_ficha_app/features/character/domain/entities/saving_throw_proficiencies.dart';
import 'package:dnd_ficha_app/features/character/domain/entities/skill_proficiency_grant.dart';
import 'package:dnd_ficha_app/features/character/domain/services/background_grants.dart';
import 'package:dnd_ficha_app/features/character/domain/services/class_equipment_grants.dart';
import 'package:dnd_ficha_app/features/character/domain/services/class_mechanic_resolver.dart';
import 'package:dnd_ficha_app/features/character/domain/services/language_resolver.dart';
import 'package:dnd_ficha_app/features/character/domain/services/language_selection.dart';
import 'package:dnd_ficha_app/features/character/domain/services/language_sources.dart';
import 'package:dnd_ficha_app/features/character/domain/services/owned_armor.dart';
import 'package:dnd_ficha_app/features/character/domain/services/standard_array.dart';
import 'package:dnd_ficha_app/features/character/domain/value_objects/ability.dart';
import 'package:dnd_ficha_app/features/character/domain/value_objects/alignment.dart';
import 'package:dnd_ficha_app/features/character/domain/value_objects/skill.dart';
import 'package:dnd_ficha_app/features/character/domain/value_objects/spellcasting_type.dart';
import 'package:dnd_ficha_app/features/character/presentation/pages/portrait_crop_page.dart';
import 'package:dnd_ficha_app/features/character/presentation/widgets/alignment_field.dart';
import 'package:dnd_ficha_app/features/character/presentation/widgets/background_personality_form.dart';
import 'package:dnd_ficha_app/features/character/presentation/widgets/class_equipment_form.dart';
import 'package:dnd_ficha_app/features/character/presentation/widgets/custom_background_form.dart';
import 'package:dnd_ficha_app/features/character/presentation/widgets/language_selection_form.dart';
import 'package:dnd_ficha_app/features/character/presentation/widgets/portrait_avatar.dart';
import 'package:dnd_ficha_app/features/character/presentation/widgets/subclass_summary.dart';
import 'package:dnd_ficha_app/features/compendium/application/providers/class_providers.dart'
    as compendium_providers;
import 'package:dnd_ficha_app/features/compendium/application/providers/weapon_providers.dart'
    as weapon_providers;
import 'package:dnd_ficha_app/features/compendium/domain/entities/ability_bonus_mode.dart';
import 'package:dnd_ficha_app/features/compendium/domain/entities/background_entry.dart';
import 'package:dnd_ficha_app/features/compendium/domain/entities/class_entry.dart';
import 'package:dnd_ficha_app/features/compendium/domain/entities/class_equipment.dart';
import 'package:dnd_ficha_app/features/compendium/domain/entities/class_feature_entry.dart';
import 'package:dnd_ficha_app/features/compendium/domain/entities/race_entry.dart';
import 'package:dnd_ficha_app/features/compendium/domain/entities/race_skill_choice.dart';
import 'package:dnd_ficha_app/features/compendium/domain/entities/subclass_entry.dart';
import 'package:dnd_ficha_app/features/compendium/domain/entities/weapon_entry.dart';
import 'package:dnd_ficha_app/features/compendium/domain/services/language_catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class CharacterCreationPage extends ConsumerStatefulWidget {
  const CharacterCreationPage({super.key});

  @override
  ConsumerState<CharacterCreationPage> createState() =>
      _CharacterCreationPageState();
}

class _CharacterCreationPageState extends ConsumerState<CharacterCreationPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _playerController = TextEditingController();
  final _customBackgroundNameController = TextEditingController();
  final _customBackgroundFeaturesController = TextEditingController();

  String? _selectedClassId;
  String? _selectedRaceId;
  String? _selectedSubraceId;
  String? _selectedSubclassId;
  String? _selectedBackgroundId;

  /// Alinhamento escolhido. Nulo é "não definido", e é o padrão: o campo é
  /// opcional, e assumir neutro seria decidir pelo jogador.
  CharacterAlignment? _selectedAlignment;

  /// Perícias do antecedente customizável (um antecedente concede duas).
  String? _customBackgroundSkillOne;
  String? _customBackgroundSkillTwo;

  /// Substituições explícitas quando uma perícia fixa do antecedente já foi
  /// adquirida em outra etapa. A chave é a perícia original do antecedente.
  final Map<String, String> _backgroundSkillReplacements = {};

  /// Traço, ideal, vínculo e defeito escolhidos no antecedente.
  ///
  /// Começa vazio: nenhuma opção é pré-selecionada, porque escolher a primeira
  /// linha da tabela decidiria a personagem pelo jogador. Mora no State, então
  /// sobrevive a cada reconstrução do formulário.
  BackgroundPersonalitySelection _personalitySelection =
      BackgroundPersonalitySelection.empty;

  /// Equipamento concedido pelo antecedente, já com a origem registrada.
  ///
  /// É calculado na troca de antecedente e não na gravação para a tela poder
  /// mostrar o que o jogador vai receber antes de concluir.
  List<InventoryItem> _grantedInventory = const [];

  /// Dinheiro concedido pelo antecedente, com a origem registrada.
  List<CurrencyGrant> _grantedCurrency = const [];

  /// Armas concedidas pela classe, com a origem registrada.
  ///
  /// Lista separada do inventário porque arma mora na seção de Armas, que
  /// resolve ataque e dano pelo compêndio. Munição não entra aqui: ela vai
  /// para o inventário, como item com quantidade.
  List<CharacterWeapon> _grantedWeapons = const [];

  /// O que o jogador escolheu no equipamento inicial da classe.
  ///
  /// Começa vazio: nenhuma alternativa é pré-selecionada, pelo mesmo motivo da
  /// personalidade — escolher a primeira decidiria pelo jogador.
  ClassEquipmentSelection _classEquipment = ClassEquipmentSelection.empty;

  /// Classe para a qual o equipamento já foi aplicado.
  ///
  /// A classe é auto-selecionada no primeiro build (o dropdown cai na
  /// primeira da lista) e nesse caso não existe evento de troca para disparar
  /// a concessão. Este campo é o que permite aplicar uma única vez, sem
  /// reaplicar a cada reconstrução.
  String? _classEquipmentSyncedFor;

  /// Carteira montada a partir das concessões.
  Currency _wallet = const Currency();

  /// Recorte confirmado, ainda não copiado para o diretório do app.
  ///
  /// A cópia só acontece no [_save], porque o nome do arquivo usa o id do
  /// personagem — que só existe depois. Guardar só a escolha aqui também
  /// evita deixar arquivo órfão se o jogador desistir da criação.
  Uint8List? _portraitBytes;

  /// Escolhas manuais separadas por fonte. A separação é necessária para uma
  /// perícia não ser contabilizada duas vezes e para a tela explicar a origem.
  final Set<String> _classSkillIds = {};
  final Set<String> _additionalSkillIds = {};

  /// Perícias escolhidas dentro das opções que a raça oferece.
  final Set<String> _raceSkillPicks = {};

  /// Idiomas escolhidos nas vagas abertas pelas origens.
  ///
  /// Guarda a vaga junto com o idioma, e é isso que permite trocar de raça sem
  /// perder a escolha do antecedente: o resolvedor mantém o que ainda tem vaga
  /// e descarta só o que ficou sem apoio.
  List<CharacterLanguage> _languagePicks = const [];

  /// Valores base do conjunto padrão. Começa vazio: a criação só conclui
  /// depois que cada valor 15, 14, 13, 12, 10 e 8 for usado uma vez.
  final Map<Ability, int> _baseAbilityValues = {};

  /// Atributo escolhido para cada bônus que o jogador distribui, por posição.
  ///
  /// Guardar por índice em vez de uma lista fixa evita ter que sincronizar
  /// estado quando a raça muda e o número de bônus muda com ela: posição sem
  /// escolha cai num atributo livre, resolvido no [_resolveBonusAbilities].
  final Map<int, String> _bonusPicks = {};

  /// No padrão flexível, alterna entre +2/+1 e +1/+1/+1.
  bool _flexibleTriple = false;

  bool _useCustomOrigin = false;
  bool _saving = false;

  static const List<String> _abilityKeys = [
    'strength',
    'dexterity',
    'constitution',
    'intelligence',
    'wisdom',
    'charisma',
  ];

  static const Map<String, String> _abilityLabels = {
    'strength': 'Força',
    'dexterity': 'Destreza',
    'constitution': 'Constituição',
    'intelligence': 'Inteligência',
    'wisdom': 'Sabedoria',
    'charisma': 'Carisma',
  };

  @override
  void dispose() {
    _nameController.dispose();
    _playerController.dispose();
    _customBackgroundNameController.dispose();
    _customBackgroundFeaturesController.dispose();
    super.dispose();
  }

  bool get _isCustomBackground =>
      _selectedBackgroundId == BackgroundEntry.customId;

  Future<void> _pickPortrait() async {
    try {
      final storage = ref.read(portraitStorageProvider);
      final picked = await storage.pick();
      if (picked == null || !mounted) return;

      final prepared = await storage.prepareForCropping(picked);
      if (!mounted) return;

      final cropped = await PortraitCropPage.open(
        context,
        imageBytes: prepared,
      );
      if (cropped == null || !mounted) return;

      setState(() => _portraitBytes = cropped);
    } on PortraitException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro ao escolher a imagem: $error')),
      );
    }
  }

  /// Copia a imagem escolhida para o diretório do app.
  ///
  /// Devolve `null` e apenas avisa se falhar: perder a criação inteira do
  /// personagem por causa da imagem seria um péssimo negócio, e o retrato
  /// pode ser posto depois pela ficha.
  Future<String?> _storePortrait(String characterId) async {
    final cropped = _portraitBytes;
    if (cropped == null) return null;

    try {
      final storage = ref.read(portraitStorageProvider);
      final optimized = await storage.optimizeCropped(cropped);
      return await storage.saveCropped(
        characterId: characterId,
        bytes: optimized,
      );
    } catch (error) {
      debugPrint('Falha ao salvar o retrato na criacao: $error');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Personagem criado, mas a imagem não pôde ser salva. '
              'Escolha novamente na ficha.',
            ),
          ),
        );
      }

      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final classesAsync = ref.watch(compendium_providers.classEntriesProvider);
    final racesAsync = ref.watch(compendium_providers.raceEntriesProvider);
    // Não bloqueia o formulário: se ainda estiver carregando, o dropdown de
    // antecedente simplesmente não aparece.
    final backgrounds =
        ref.watch(compendium_providers.backgroundEntriesProvider).value ??
        const <BackgroundEntry>[];

    // As listas acima ficam na ordem do compêndio, e as de baixo são as
    // ordenadas que vão para os dropdowns.
    //
    // A separação é necessária: `_resolveSelectedBaseRaceId` e
    // `_resolveSelectedClassId` usam a PRIMEIRA entrada como padrão da tela, e
    // no compêndio a primeira raça é Humano e a primeira classe é Bárbaro.
    // Ordenar a lista canônica trocaria o padrão por Aarakocra sem ninguém ter
    // pedido.
    //
    // Vêm de provider, e não de um `sort` aqui, porque este `build` roda a cada
    // tecla digitada no nome do personagem.
    final sortedClasses =
        ref.watch(compendium_providers.sortedClassEntriesProvider).value ??
        const <ClassEntry>[];
    final sortedRaces =
        ref.watch(compendium_providers.sortedRaceEntriesProvider).value ??
        const <RaceEntry>[];
    final sortedBackgrounds =
        ref.watch(compendium_providers.sortedBackgroundEntriesProvider).value ??
        backgrounds;

    // Mesma tolerância: enquanto as subclasses carregam, o seletor não aparece
    // e o resto do formulário segue utilizável.
    final subclasses =
        ref.watch(compendium_providers.subclassEntriesProvider).value ??
        const <SubclassEntry>[];

    // Equipamento inicial e catálogo de armas, também tolerantes: enquanto
    // não carregam, a seção de equipamentos não aparece e a criação continua
    // possível. Classe sem equipamento cadastrado passa pelo mesmo caminho.
    final classEquipment =
        ref.watch(compendium_providers.classEquipmentProvider).value ??
        const <ClassStartingEquipment>[];
    final weaponCatalog =
        ref.watch(weapon_providers.weaponEntriesProvider).value ??
        const <WeaponEntry>[];

    // Busca tolerante: enquanto os antecedentes carregam (ou se o id salvo
    // sumir da lista) o formulário continua funcionando.
    final selectedBackground = _findBackground(backgrounds);

    return Scaffold(
      appBar: AppBar(title: const Text('Criar Personagem')),
      body: classesAsync.when(
        data: (classes) {
          return racesAsync.when(
            data: (races) {
              if (classes.isEmpty) {
                return const Center(
                  child: Text('Nenhuma classe encontrada no compêndio.'),
                );
              }

              if (races.isEmpty) {
                return const Center(
                  child: Text('Nenhuma raça encontrada no compêndio.'),
                );
              }

              final baseRaces = races
                  .where((race) => !race.shouldBeTreatedAsSubrace)
                  .toList(growable: false);

              if (baseRaces.isEmpty) {
                return const Center(
                  child: Text('Nenhuma raça base encontrada no compêndio.'),
                );
              }

              // As mesmas raças base, em ordem alfabética, só para o dropdown.
              // Cai na lista canônica enquanto a ordenada não carregou, para o
              // seletor nunca ficar vazio.
              final baseRaceOptions =
                  sortedRaces.isEmpty
                      ? baseRaces
                      : sortedRaces
                          .where((race) => !race.shouldBeTreatedAsSubrace)
                          .toList(growable: false);

              final classOptions =
                  sortedClasses.isEmpty ? classes : sortedClasses;

              final effectiveClassId = _resolveSelectedClassId(classes);
              final effectiveRaceId = _resolveSelectedBaseRaceId(baseRaces);

              final selectedClass = classes.firstWhere(
                (item) => item.id == effectiveClassId,
              );

              final selectedRace = baseRaces.firstWhere(
                (item) => item.id == effectiveRaceId,
              );

              final subraces = races
                  .where((race) => race.parentRaceId == selectedRace.id)
                  .toList(growable: false);

              // Sub-raças ordenadas, só para o dropdown. A lista `subraces`
              // acima continua resolvendo o padrão e o lookup por id.
              final subraceOptions =
                  sortedRaces.isEmpty
                      ? subraces
                      : sortedRaces
                          .where((race) => race.parentRaceId == selectedRace.id)
                          .toList(growable: false);

              final effectiveSubraceId = _resolveSelectedSubraceId(subraces);
              final selectedSubrace =
                  effectiveSubraceId == null
                      ? null
                      : subraces.firstWhere(
                        (item) => item.id == effectiveSubraceId,
                      );

              final combinedRace = _combineRaceAndSubrace(
                selectedRace,
                selectedSubrace,
              );

              final classSubclasses = subclasses
                  .where((item) => item.classId == selectedClass.id)
                  .toList(growable: false);

              // As mesmas subclasses em ordem alfabética, só para o dropdown.
              // A lista acima continua decidindo o padrão, pela mesma razão de
              // raça e classe: o padrão é o do compêndio, e ordenar a
              // apresentação não pode trocá-lo.
              final classSubclassOptions =
                  ref
                      .watch(
                        compendium_providers.sortedSubclassesByClassProvider(
                          selectedClass.id,
                        ),
                      )
                      .value ??
                  classSubclasses;

              // O dropdown auto-seleciona a primeira opção, então o id que vai
              // para o personagem tem que ser o resolvido, não o que está no
              // estado (que fica nulo até o jogador tocar no campo).
              final effectiveSubclassId =
                  selectedClass.subclassUnlockedAt(1)
                      ? _resolveSelectedSubclassId(classSubclasses)
                      : null;

              final creationSkills = _buildCreationSkillSelection(
                selectedClass,
                combinedRace,
                selectedBackground,
              );

              // Idiomas: as fontes são raça, sub-raça, antecedente, classe e
              // as características de classe já liberadas no 1º nível. O
              // catálogo é tolerante como o resto do compêndio — se ainda
              // estiver carregando, a seção simplesmente não aparece e a
              // criação segue utilizável.
              final languageCatalog =
                  ref.watch(compendium_providers.languageCatalogProvider).value;
              final resolvedLanguages = _resolveLanguages(
                catalog: languageCatalog,
                baseRace: selectedRace,
                subrace: selectedSubrace,
                background: selectedBackground,
                classEntry: selectedClass,
                subclass: _findSubclass(classSubclasses, effectiveSubclassId),
              );

              if (!combinedRace.allowsCustomOrigin && _useCustomOrigin) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (!mounted) return;
                  setState(() {
                    _useCustomOrigin = false;
                  });
                });
              }

              final selectedEquipment = _findClassEquipment(
                classEquipment,
                effectiveClassId,
              );

              // A classe é auto-selecionada no primeiro build, quando ainda
              // não houve evento de troca: sem isto o equipamento fixo da
              // primeira classe da lista nunca seria concedido. Roda uma vez
              // por classe — e o serviço é idempotente, então rolar a tela ou
              // reconstruir não concede nada de novo.
              if (classEquipment.isNotEmpty &&
                  weaponCatalog.isNotEmpty &&
                  _classEquipmentSyncedFor != effectiveClassId) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (!mounted) return;
                  _applyClassEquipment(
                    classId: effectiveClassId,
                    className: selectedClass.name,
                    equipment: selectedEquipment,
                    weaponCatalog: weaponCatalog,
                    selection: _classEquipment.forClass(effectiveClassId),
                  );
                });
              }

              return Form(
                key: _formKey,
                child: ListView(
                  // A folga da barra de navegação entra aqui: o botão de criar
                  // é o último filho, e sem ela ficava atrás dos controles do
                  // sistema no fim da rolagem.
                  padding: context.scrollContentPadding(),
                  children: [
                    // A ordem destes filhos É a ordem da criação:
                    //
                    //   informações básicas -> raça -> sub-raça -> antecedente
                    //   -> classe -> subclasse -> atributos -> demais escolhas
                    //
                    // Duas dependências mandam na sequência: o antecedente vem
                    // antes da classe, e os atributos vêm depois da classe,
                    // para o conjunto padrão ser distribuído já sabendo o que a
                    // classe pede.
                    //
                    // A tela é um formulário único e rolável, não um assistente
                    // por etapas. Isso é o que mantém o estado: todas as
                    // seções leem o mesmo `State`, nada é desmontado ao
                    // "voltar", e cada mudança recalcula só o que depende dela.
                    // Reordenar aqui não mexe em regra, em modelo nem no
                    // formato do personagem salvo.
                    //
                    // Seção que não tem pendência devolve lista vazia e
                    // simplesmente não aparece.

                    // ------------------------------------ informações básicas
                    TextFormField(
                      controller: _nameController,
                      decoration: const InputDecoration(
                        labelText: 'Nome do personagem',
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Informe um nome.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _playerController,
                      decoration: const InputDecoration(
                        labelText: 'Jogador (opcional)',
                      ),
                    ),
                    const SizedBox(height: 12),
                    AlignmentField(
                      value: _selectedAlignment,
                      onChanged:
                          (value) => setState(() => _selectedAlignment = value),
                    ),
                    const SizedBox(height: 16),
                    _PortraitField(
                      imageBytes: _portraitBytes,
                      onPick: _pickPortrait,
                      onClear: () => setState(() => _portraitBytes = null),
                    ),
                    const SizedBox(height: 12),

                    // ---------------------------------------------------- raça
                    DropdownButtonFormField<String>(
                      initialValue: effectiveRaceId,
                      decoration: const InputDecoration(labelText: 'Raça base'),
                      items:
                          baseRaceOptions
                              .map(
                                (item) => DropdownMenuItem<String>(
                                  value: item.id,
                                  child: Text(item.name),
                                ),
                              )
                              .toList(),
                      onChanged: (value) {
                        setState(() {
                          _selectedRaceId = value;
                          _selectedSubraceId = null;
                          // Bônus e perícias são da raça anterior: manter faria
                          // o Anão herdar a escolha feita para o Elfo.
                          _bonusPicks.clear();
                        });
                      },
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Selecione uma raça.';
                        }
                        return null;
                      },
                    ),
                    if (subraces.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: effectiveSubraceId,
                        decoration: const InputDecoration(
                          labelText: 'Sub-raça / linhagem',
                        ),
                        items:
                            subraceOptions
                                .map(
                                  (item) => DropdownMenuItem<String>(
                                    value: item.id,
                                    child: Text(item.name),
                                  ),
                                )
                                .toList(),
                        onChanged: (value) {
                          setState(() {
                            _selectedSubraceId = value;
                            _bonusPicks.clear();
                          });
                        },
                        validator: (value) {
                          if (subraces.isNotEmpty &&
                              (value == null || value.isEmpty)) {
                            return 'Selecione uma sub-raça.';
                          }
                          return null;
                        },
                      ),
                    ],
                    const SizedBox(height: 12),
                    _RaceSummaryCard(
                      race: combinedRace,
                      bonuses: _allBonusesOf(combinedRace),
                    ),
                    const SizedBox(height: 12),
                    // Fecham a etapa racial, porque são concessões da raça: o
                    // bônus de atributo à escolha (padrão flexível, Meio-Elfo,
                    // origem personalizada) e a perícia que a raça dá. A
                    // DISTRIBUIÇÃO do conjunto padrão é outra etapa, depois da
                    // classe.
                    ..._buildAbilityBonusSection(combinedRace),
                    ..._buildRaceSkillSection(combinedRace, creationSkills),
                    const SizedBox(height: 12),

                    // --------------------------------------------- antecedente
                    // Depois da raça e antes da classe.
                    //
                    // A perícia repetida entre antecedente e raça continua
                    // pedindo substituição explícita. A sobreposição com a
                    // classe não precisa do antecedente vir depois: o
                    // formulário é único e recalcula `creationSkills` a cada
                    // mudança, então a escolha da classe reavalia o conjunto
                    // inteiro de qualquer ordem.
                    if (backgrounds.isNotEmpty) ...[
                      DropdownButtonFormField<String>(
                        initialValue: _selectedBackgroundId,
                        decoration: const InputDecoration(
                          labelText: 'Antecedente',
                        ),
                        items:
                            sortedBackgrounds
                                .map(
                                  (item) => DropdownMenuItem<String>(
                                    value: item.id,
                                    child: Text(item.name),
                                  ),
                                )
                                .toList(),
                        onChanged: (value) {
                          _onBackgroundChanged(value, backgrounds);
                        },
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Selecione um antecedente.';
                          }
                          return null;
                        },
                      ),
                      if (selectedBackground != null &&
                          !selectedBackground.isCustom) ...[
                        _BackgroundSummary(background: selectedBackground),
                        ..._buildBackgroundReplacementSection(
                          selectedBackground,
                          creationSkills,
                        ),
                        BackgroundPersonalityForm(
                          personality: selectedBackground.personality,
                          selection: _personalitySelection,
                          onChanged:
                              (value) =>
                                  setState(() => _personalitySelection = value),
                        ),
                      ],
                      if (_isCustomBackground)
                        CustomBackgroundForm(
                          nameController: _customBackgroundNameController,
                          featuresController:
                              _customBackgroundFeaturesController,
                          skillOneId: _customBackgroundSkillOne,
                          skillTwoId: _customBackgroundSkillTwo,
                          onSkillsChanged: (one, two) {
                            setState(() {
                              _customBackgroundSkillOne = one;
                              _customBackgroundSkillTwo = two;
                            });
                          },
                          blockedSkillReasons: _blockedSkillReasons(
                            creationSkills,
                            excluding: SkillGrantSource.backgroundChoice,
                          ),
                        ),
                      const SizedBox(height: 12),
                    ],

                    // -------------------------------------------------- classe
                    DropdownButtonFormField<String>(
                      initialValue: effectiveClassId,
                      decoration: const InputDecoration(labelText: 'Classe'),
                      items:
                          classOptions
                              .map(
                                (item) => DropdownMenuItem<String>(
                                  value: item.id,
                                  child: Text('${item.name} (${item.hitDie})'),
                                ),
                              )
                              .toList(),
                      onChanged: (value) {
                        setState(() {
                          final previous = selectedClass;
                          _selectedClassId = value;
                          // A subclasse pertence à classe anterior.
                          _selectedSubclassId = null;
                          // As perícias marcadas dentro da lista da classe
                          // anterior também: manter faria um Ladino nascer com
                          // as quatro escolhas de um Bardo já gastas.
                          final next = classes.firstWhere(
                            (item) => item.id == value,
                            orElse: () => previous,
                          );
                          _classSkillIds.retainWhere(
                            next.skillOptions.contains,
                          );
                        });
                      },
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Selecione uma classe.';
                        }
                        return null;
                      },
                    ),
                    // Só aparece quando a classe libera a subclasse no nível
                    // atual: `subclassUnlockedAt(1)` decide, e classe que
                    // escolhe no 3º nível não mostra etapa vazia aqui.
                    ..._buildSubclassSection(
                      selectedClass,
                      classSubclasses,
                      classSubclassOptions,
                    ),

                    // ----------------------------------------------- atributos
                    // Depois da classe e da subclasse, para o jogador
                    // distribuir o conjunto padrão já sabendo o que a classe
                    // pede. Muda só a posição na tela: valor-base, bônus de
                    // origem, limites e total continuam guardados e calculados
                    // exatamente como antes.
                    const SizedBox(height: 12),
                    ..._buildStandardArraySection(combinedRace),

                    // ---------------------------------------- demais escolhas
                    const SizedBox(height: 20),
                    Text(
                      'Perícias',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    ..._buildClassSkillSection(selectedClass, creationSkills),
                    ..._buildExtraSkillSection(selectedClass, creationSkills),
                    const SizedBox(height: 12),
                    // Equipamento inicial: depende da classe, então fica
                    // depois dela. Posição relativa preservada — continua
                    // logo após as perícias, como antes.
                    ClassEquipmentForm(
                      equipment: selectedEquipment,
                      weapons: weaponCatalog,
                      selection: _classEquipment,
                      onChanged:
                          (value) => _applyClassEquipment(
                            classId: effectiveClassId,
                            className: selectedClass.name,
                            equipment: selectedEquipment,
                            weaponCatalog: weaponCatalog,
                            selection: value,
                          ),
                    ),

                    // -------------------------------------------------- idiomas
                    // Depois de raça, sub-raça, antecedente, classe e
                    // subclasse, que são as etapas que determinam o que o
                    // personagem recebe em idioma.
                    ..._buildLanguageSection(
                      languageCatalog,
                      resolvedLanguages,
                    ),
                    const SizedBox(height: 24),
                    FilledButton.icon(
                      onPressed:
                          _saving
                              ? null
                              : () => _save(
                                classes,
                                combinedRace,
                                effectiveClassId,
                                backgrounds,
                                effectiveSubclassId,
                                resolvedLanguages,
                              ),
                      icon:
                          _saving
                              ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                              : const Icon(Icons.save),
                      label: Text(
                        _saving ? 'Criando personagem...' : 'Criar personagem',
                      ),
                    ),
                  ],
                ),
              );
            },
            error: (error, stackTrace) {
              return Center(child: Text('Erro ao carregar raças: $error'));
            },
            loading: () => const Center(child: CircularProgressIndicator()),
          );
        },
        error: (error, stackTrace) {
          return Center(child: Text('Erro ao carregar classes: $error'));
        },
        loading: () => const Center(child: CircularProgressIndicator()),
      ),
    );
  }

  /// Reage à troca de antecedente.
  ///
  /// A decisão do que sai e do que entra é toda do domínio
  /// (`BackgroundGrants`): aqui só se guarda o resultado e se avisa o jogador.
  /// Em particular, escolha de personalidade que continua válida no antecedente
  /// novo é preservada — Criminoso e Espião compartilham as tabelas, e obrigar
  /// a refazer tudo seria trabalho à toa.
  void _onBackgroundChanged(String? value, List<BackgroundEntry> backgrounds) {
    BackgroundEntry? next;
    for (final item in backgrounds) {
      if (item.id == value) {
        next = item;
        break;
      }
    }

    final result = BackgroundGrants.apply(
      background: next,
      inventory: _grantedInventory,
      wallet: _wallet,
      currencyGrants: _grantedCurrency,
      personality: _personalitySelection,
    );

    setState(() {
      _selectedBackgroundId = value;
      _backgroundSkillReplacements.clear();
      _grantedInventory = result.inventory;
      _grantedCurrency = result.currencyGrants;
      _wallet = result.wallet;
      _personalitySelection = result.personality;
    });

    // Avisa só quando há o que avisar: trocar entre dois antecedentes que
    // compartilham tabela não perde nada, e um aviso nesse caso seria ruído.
    final notice = BackgroundGrants.changeNotice(result);
    if (notice == null || !mounted) return;

    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(notice)));
  }

  BackgroundEntry? _findBackground(List<BackgroundEntry> backgrounds) {
    for (final item in backgrounds) {
      if (item.id == _selectedBackgroundId) return item;
    }
    return null;
  }

  ClassStartingEquipment? _findClassEquipment(
    List<ClassStartingEquipment> all,
    String classId,
  ) {
    for (final item in all) {
      if (item.classId == classId) return item;
    }
    return null;
  }

  /// Reage à escolha de equipamento e à troca de classe.
  ///
  /// A decisão do que sai e do que entra é toda do domínio
  /// (`ClassEquipmentGrants`): aqui só se guarda o resultado e se avisa o
  /// jogador. Vale para a primeira aplicação, para a troca de alternativa e
  /// para a troca de classe — os três passam por este mesmo caminho, e é por
  /// isso que ir e voltar na tela não duplica equipamento.
  void _applyClassEquipment({
    required String classId,
    required String className,
    required ClassStartingEquipment? equipment,
    required List<WeaponEntry> weaponCatalog,
    required ClassEquipmentSelection selection,
  }) {
    final result = ClassEquipmentGrants.apply(
      equipment: equipment,
      selection: selection.withClassId(classId),
      weaponCatalog: weaponCatalog,
      inventory: _grantedInventory,
      weapons: _grantedWeapons,
      className: className,
    );

    setState(() {
      _classEquipmentSyncedFor = classId;
      _classEquipment = result.selection;
      _grantedInventory = result.inventory;
      _grantedWeapons = result.weapons;
    });

    // Avisa só quando há o que avisar: trocar de alternativa sem ter mexido em
    // nada não perde trabalho, e um aviso nesse caso seria ruído.
    final notice = ClassEquipmentGrants.changeNotice(result);
    if (notice == null || !mounted) return;

    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(notice)));
  }

  String _resolveSelectedClassId(List<ClassEntry> classes) {
    final current = _selectedClassId;
    if (current != null && classes.any((item) => item.id == current)) {
      return current;
    }
    return classes.first.id;
  }

  String _resolveSelectedBaseRaceId(List<RaceEntry> baseRaces) {
    final current = _selectedRaceId;
    if (current != null && baseRaces.any((item) => item.id == current)) {
      return current;
    }

    return baseRaces.first.id;
  }

  String? _resolveSelectedSubraceId(List<RaceEntry> subraces) {
    if (subraces.isEmpty) return null;

    final current = _selectedSubraceId;
    if (current != null && subraces.any((item) => item.id == current)) {
      return current;
    }

    return subraces.first.id;
  }

  _CombinedRaceData _combineRaceAndSubrace(
    RaceEntry baseRace,
    RaceEntry? subrace,
  ) {
    final bonuses = <String, int>{};

    for (final entry in baseRace.fixedAbilityBonuses.entries) {
      bonuses[entry.key] = (bonuses[entry.key] ?? 0) + entry.value;
    }

    if (subrace != null) {
      for (final entry in subrace.fixedAbilityBonuses.entries) {
        bonuses[entry.key] = (bonuses[entry.key] ?? 0) + entry.value;
      }
    }

    final traits = <String>[
      ...baseRace.traits,
      if (subrace != null) ...subrace.traits,
    ];

    final languages = <String>{
      ...baseRace.languages,
      if (subrace != null) ...subrace.languages,
    }.toList(growable: false);

    final name =
        subrace == null ? baseRace.name : '${baseRace.name} — ${subrace.name}';

    final description =
        subrace?.description?.trim().isNotEmpty == true
            ? '${baseRace.description ?? ''}\n\n${subrace!.description}'
            : baseRace.description;

    // O modo mais aberto ganha: o Shifter usa padrão flexível na raça base e
    // as naturezas bestiais não mexem em atributo, então a combinação tem que
    // continuar flexível.
    final mode =
        baseRace.abilityBonusMode == AbilityBonusMode.flexible ||
                subrace?.abilityBonusMode == AbilityBonusMode.flexible
            ? AbilityBonusMode.flexible
            : baseRace.abilityBonusMode == AbilityBonusMode.choice ||
                subrace?.abilityBonusMode == AbilityBonusMode.choice
            ? AbilityBonusMode.choice
            : AbilityBonusMode.fixed;

    return _CombinedRaceData(
      idToSave: subrace?.id ?? baseRace.id,
      name: name,
      description: description,
      size: subrace?.size ?? baseRace.size,
      speed: subrace?.speed ?? baseRace.speed,
      abilityBonusMode: mode,
      abilityBonusChoices: [
        ...baseRace.abilityBonusChoices,
        if (subrace != null) ...subrace.abilityBonusChoices,
      ],
      grantedSkills: <String>{
        ...baseRace.grantedSkills,
        if (subrace != null) ...subrace.grantedSkills,
      }.toList(growable: false),
      skillChoice: baseRace.skillChoice ?? subrace?.skillChoice,
      creatureType: subrace?.creatureType ?? baseRace.creatureType,
      darkvision: subrace?.darkvision ?? baseRace.darkvision,
      allowsCustomOrigin:
          baseRace.allowsCustomOrigin && (subrace?.allowsCustomOrigin ?? true),
      fixedAbilityBonuses: bonuses,
      traits: traits,
      languages: languages,
    );
  }

  Future<void> _save(
    List<ClassEntry> classes,
    _CombinedRaceData selectedRace,
    String effectiveClassId,
    List<BackgroundEntry> backgrounds,
    String? subclassId,
    ResolvedLanguages resolvedLanguages,
  ) async {
    if (!_formKey.currentState!.validate()) return;

    final allocationError = StandardArray.validationError(_baseAbilityValues);
    if (allocationError != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(allocationError)));
      return;
    }

    // O formulário é um ListView: os campos que saem da viewport são
    // desmontados e se desregistram do Form, então `validate()` não enxerga
    // mais os validators deles. As regras que não podem escapar são checadas
    // aqui de novo, contra o estado, e não contra a árvore de widgets.
    final raceChoice = selectedRace.skillChoice;
    final raceSkillsPicked =
        raceChoice == null
            ? 0
            : _raceSkillPicks.where(raceChoice.options.contains).length;

    final selectedClass = classes.firstWhere(
      (item) => item.id == effectiveClassId,
    );

    final classSkillsPicked = _classPicksFor(selectedClass).length;

    final missing = <String>[
      if (_nameController.text.trim().isEmpty) 'o nome do personagem',
      if (_isCustomBackground &&
          (_customBackgroundSkillOne == null ||
              _customBackgroundSkillTwo == null))
        'as duas perícias do antecedente',
      // A tela já impede passar do limite; o que falta checar é ficar abaixo
      // dele, porque a seção sai da viewport e o Form não a valida mais.
      if (selectedClass.hasSkillChoices &&
          classSkillsPicked != selectedClass.skillChoices)
        'as ${selectedClass.skillChoices} perícias da classe',
      if (raceChoice != null && raceSkillsPicked < raceChoice.choose)
        raceChoice.choose == 1
            ? 'a perícia da raça'
            : 'as ${raceChoice.choose} perícias da raça',
    ];

    if (missing.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Falta preencher ${missing.join(' e ')}.')),
      );
      return;
    }

    final background = _findBackground(backgrounds);

    // No antecedente customizável as perícias e as características vêm do
    // formulário, não do compêndio.
    final customBackground =
        _isCustomBackground
            ? _buildCustomBackground()
            : const CustomBackground();
    final skillSelection = _buildCreationSkillSelection(
      selectedClass,
      selectedRace,
      background,
    );
    final skillError = skillSelection.validationError;
    if (skillError != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(skillError)));
      return;
    }

    // Personalidade: a seção também sai da viewport, então a contagem é
    // checada aqui contra o estado. Antecedente sem tabelas devolve `null` e
    // não gera pendência — é o que mantém a criação funcionando para dado
    // incompleto e para o antecedente customizável.
    final personalityError =
        background == null
            ? null
            : _personalitySelection.validationError(background.personality);
    if (personalityError != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(personalityError)));
      return;
    }

    // Equipamento da classe: checado aqui contra o estado pelo mesmo motivo do
    // resto: a seção sai da viewport e o Form não a valida mais. Classe sem
    // equipamento cadastrado devolve `null` e não gera pendência, o que mantém
    // a criação funcionando para dado incompleto.
    final equipmentError = _classEquipment.validationError(
      _findClassEquipment(
        ref.read(compendium_providers.classEquipmentProvider).value ??
            const <ClassStartingEquipment>[],
        effectiveClassId,
      ),
      ref.read(weapon_providers.weaponEntriesProvider).value ??
          const <WeaponEntry>[],
    );
    if (equipmentError != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(equipmentError)));
      return;
    }

    // Idiomas: a validação é do domínio (`LanguageSelection`), e vale mesmo se
    // a seção já tiver saído da viewport — como o resto das checagens daqui,
    // ela olha o estado, não a árvore de widgets. Vaga sem opção disponível
    // não trava a criação: faltar dado no compêndio não pode deixar o jogador
    // sem saída.
    final languageError = LanguageSelection.validationError(resolvedLanguages);
    if (languageError != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(languageError)));
      return;
    }

    setState(() {
      _saving = true;
    });

    try {
      final now = DateTime.now();
      final id = now.microsecondsSinceEpoch.toString();

      // Usa o atributo de conjuração declarado da classe (não o primário).
      final castingAbility = _abilityFromString(
        selectedClass.spellcastingAbility ?? selectedClass.primaryAbility,
      );
      final spellcastingType = _spellcastingTypeForClass(
        selectedClass.spellcastingType,
      );
      final abilityAllocation = _buildAbilityScoreAllocation(selectedRace);
      final finalScores = abilityAllocation.totals();

      // Veste a armadura do equipamento inicial agora, e não ao escolhê-la: a
      // Força só é definitiva aqui, e armadura com requisito não pode ser
      // vestida sem ela. Peça que o personagem não tem Força para usar fica
      // disponível no inventário, não equipada.
      final startingInventory = OwnedArmor.autoEquipSingle(
        inventory: _grantedInventory,
        abilityScores: finalScores,
      );
      final maxHp = _startingHitPointsForClass(selectedClass, finalScores);

      final portraitPath = await _storePortrait(id);

      final character = Character(
        id: id,
        name: _nameController.text.trim(),
        portraitPath: portraitPath,
        playerName:
            _playerController.text.trim().isEmpty
                ? null
                : _playerController.text.trim(),
        speciesId: selectedRace.idToSave,
        backgroundId: _selectedBackgroundId,
        alignment: _selectedAlignment,
        customBackground: customBackground,
        abilityScores: finalScores,
        abilityScoreAllocation: abilityAllocation,
        classLevels: [
          ClassLevel(
            classId: selectedClass.id,
            subclassId: subclassId,
            level: 1,
            spellcastingAbility:
                spellcastingType == null ? null : castingAbility,
            spellcastingType: spellcastingType,
          ),
        ],
        hitPoints: HitPoints(current: maxHp, maximum: maxHp),
        combatStats: CombatStats(
          // CA da armadura e do escudo que o equipamento inicial entregou e
          // que estão equipados. Sem armadura, dá o 10 + Destreza da regra —
          // antes era 10 fixo, que estava errado para quem tem Destreza alta.
          // Só o que está EQUIPADO entra: possuir duas armaduras não soma as
          // duas (ver `OwnedArmor`).
          armorClass:
              OwnedArmor.armorClass(
                inventory: startingInventory,
                abilityScores: finalScores,
              ).total,
          initiativeBonus: 0,
          speedInMeters: selectedRace.speed ?? 9,
        ),
        savingThrowProficiencies: _savingThrowsForClass(selectedClass),
        skillProficiencies: skillSelection.toProficiencies(),
        skillProficiencyGrants: skillSelection.grants,

        // Equipamento, dinheiro e personalidade do antecedente.
        //
        // Os três já foram resolvidos na troca de antecedente, com a origem
        // registrada, então aqui é só repassar. Recalcular neste ponto
        // arriscaria aplicar de novo o que já estava aplicado.
        inventory: startingInventory,
        currency: _wallet,
        currencyGrants: _grantedCurrency,
        backgroundPersonalityChoices: _personalitySelection.choices,

        // Armas do equipamento inicial da classe, com a origem registrada.
        // Munição não está aqui: foi para o inventário com a quantidade.
        weapons: _grantedWeapons,

        // Só as ESCOLHAS de idioma. Os automáticos não são gravados: são
        // derivados de raça, antecedente e classe a cada leitura, e gravá-los
        // faria uma correção no compêndio não chegar às fichas já criadas.
        // A poda garante que nada sem vaga vá para o banco.
        languages: LanguageSelection.pruneDropped(
          current: _languagePicks,
          resolved: resolvedLanguages,
        ),

        createdAt: now,
        updatedAt: now,
      );

      await ref.read(createCharacterProvider)(character);

      // Clérigo, Feiticeiro e Bruxo escolhem a subclasse já no 1º nível, então
      // as magias dela precisam entrar no livro assim que o personagem nasce.
      if (subclassId != null) {
        await _syncSubclassSpells(id);
      }

      if (!mounted) return;

      // Escolhas de classe do 1º nível, quando houver: Bênçãos do
      // Conhecimento, Ancestral Dracônico, Afinidade Divina, Fase Lunar.
      // A etapa só aparece com pendência — classe sem escolha no 1º nível não
      // mostra tela vazia.
      await _promptClassMechanics(id);

      if (!mounted) return;
      await AppNavigator.replaceWithCharacterSheet(context, characterId: id);
    } catch (error, stackTrace) {
      debugPrint('ERRO AO CRIAR PERSONAGEM: $error');
      debugPrint('$stackTrace');

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro ao criar personagem: $error')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
        });
      }
    }
  }

  /// Coloca as magias da subclasse no livro do personagem recém-criado.
  ///
  /// Não interrompe a criação se falhar: o personagem já existe, e perder a
  /// ficha inteira por causa das magias seria pior que avisar.
  Future<void> _syncSubclassSpells(String characterId) async {
    try {
      final subclasses = await ref.read(
        compendium_providers.subclassEntriesProvider.future,
      );
      final spellIndex = await ref.read(spellNameIndexProvider.future);

      await ref.read(syncSubclassSpellsProvider)(
        characterId: characterId,
        subclasses: subclasses,
        spellIndex: spellIndex,
      );
    } catch (error, stackTrace) {
      debugPrint('Falha ao sincronizar magias de subclasse: $error');
      debugPrintStack(stackTrace: stackTrace);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Personagem criado, mas as magias da subclasse não entraram. '
              'Adicione pelo gerenciador de magias.',
            ),
          ),
        );
      }
    }
  }

  /// Oferece as escolhas de classe do 1º nível, quando a classe tiver alguma.
  ///
  /// Lê o personagem recém-gravado em vez de montar um em memória: o
  /// resolvedor precisa do agregado como ele ficou no banco, e é esse o estado
  /// que a tela de gerenciamento vai editar em seguida.
  ///
  /// Não interrompe a criação se falhar, pelo mesmo motivo de
  /// [_syncSubclassSpells]: o personagem já existe, e a pendência continua
  /// marcada na ficha.
  Future<void> _promptClassMechanics(String characterId) async {
    try {
      final character = await ref
          .read(characterRepositoryProvider)
          .findById(characterId);

      if (character == null || !mounted) return;

      final pending = await ref.read(
        pendingClassMechanicsProvider(character).future,
      );

      // Sem pendência não há etapa: o requisito é explícito em não apresentar
      // etapa vazia.
      if (pending.isEmpty || !mounted) return;

      final chosen = await showDialog<ResolvedClassMechanic>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text('Escolhas de classe'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('A sua classe já pede decisões no 1º nível:'),
                const SizedBox(height: 8),
                for (final mechanic in pending)
                  ListTile(
                    key: ValueKey('creation-mechanic-${mechanic.id}'),
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(mechanic.name),
                    subtitle: Text(
                      '${mechanic.originLabel} • '
                      '${mechanic.freeSlots == 1 ? '1 escolha' : '${mechanic.freeSlots} escolhas'}'
                      ' em aberto',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(dialogContext).pop(mechanic),
                  ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Depois'),
              ),
            ],
          );
        },
      );

      if (chosen == null || !mounted) return;

      await AppNavigator.toManageClassMechanic(
        context,
        characterId: characterId,
        mechanicId: chosen.id,
      );
    } catch (error, stackTrace) {
      debugPrint('Falha ao resolver escolhas de classe: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  String? _resolveSelectedSubclassId(List<SubclassEntry> options) {
    if (options.isEmpty) return null;

    final current = _selectedSubclassId;
    if (current != null && options.any((item) => item.id == current)) {
      return current;
    }

    return options.first.id;
  }

  /// Seletor de subclasse.
  ///
  /// O personagem novo começa no 1º nível, então o seletor só aparece para
  /// quem escolhe já no 1º (Clérigo, Feiticeiro, Bruxo). Nas outras classes
  /// fica o aviso do nível em que a escolha vai acontecer, para o jogador não
  /// procurar por uma opção que ainda não existe.
  /// [options] é a lista canônica, que resolve o padrão e o lookup por id.
  /// [displayOptions] é a mesma lista em ordem alfabética, que vai para o
  /// dropdown.
  List<Widget> _buildSubclassSection(
    ClassEntry classEntry,
    List<SubclassEntry> options,
    List<SubclassEntry> displayOptions,
  ) {
    final label = classEntry.subclassLabelOrDefault;

    if (!classEntry.subclassUnlockedAt(1)) {
      final level = classEntry.subclassLevel;

      return [
        const SizedBox(height: 8),
        Text(
          level == null
              ? '$label: esta classe não define nível de escolha.'
              : '$label: você escolhe no $levelº nível.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ];
    }

    if (options.isEmpty) {
      return [
        const SizedBox(height: 8),
        Text(
          '$label: nenhuma opção cadastrada no compêndio ainda.',
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: AppColors.onDarkVariant),
        ),
      ];
    }

    final effectiveId = _resolveSelectedSubclassId(options);
    final selected = options.firstWhere((item) => item.id == effectiveId);

    return [
      const SizedBox(height: 12),
      DropdownButtonFormField<String>(
        initialValue: effectiveId,
        decoration: InputDecoration(labelText: label),
        items:
            displayOptions
                .map(
                  (item) => DropdownMenuItem<String>(
                    value: item.id,
                    child: Text(item.name),
                  ),
                )
                .toList(),
        onChanged: (value) {
          setState(() {
            _selectedSubclassId = value;
          });
        },
        validator: (value) {
          if (value == null || value.isEmpty) {
            return 'Selecione ${label.toLowerCase()}.';
          }
          return null;
        },
      ),
      SubclassSummary(subclass: selected, level: 1),
    ];
  }

  /// Controles dos bônus de atributo que dependem de escolha.
  ///
  /// Três situações caem aqui: o padrão flexível de Mordenkainen (+2/+1 ou
  /// +1/+1/+1), as raças com parte à escolha (Meio-Elfo, Híbrido Simic) e a
  /// origem personalizada, que é opcional e substitui os bônus da raça.
  List<Widget> _buildAbilityBonusSection(_CombinedRaceData race) {
    final slots = _bonusSlots(race);
    final abilities = _resolveBonusAbilities(race);
    final fixed = _fixedBonusesOf(race);

    return [
      if (race.abilityBonusMode == AbilityBonusMode.flexible) ...[
        Text(
          'Bônus de atributo',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: 4),
        Text(
          'Esta raça usa o padrão flexível: escolha como distribuir.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 8),
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment<bool>(value: false, label: Text('+2 e +1')),
            ButtonSegment<bool>(value: true, label: Text('+1, +1 e +1')),
          ],
          selected: {_flexibleTriple},
          onSelectionChanged: (selection) {
            setState(() {
              _flexibleTriple = selection.first;
              // As posições mudam de significado ao trocar a variante.
              _bonusPicks.clear();
            });
          },
        ),
        const SizedBox(height: 12),
      ],
      if (race.abilityBonusMode == AbilityBonusMode.fixed &&
          race.allowsCustomOrigin) ...[
        SwitchListTile(
          value: _useCustomOrigin,
          onChanged: (value) {
            setState(() {
              _useCustomOrigin = value;
              _bonusPicks.clear();
            });
          },
          title: const Text('Usar origem customizada'),
          subtitle: const Text(
            'Regra opcional: troca os bônus da raça por +2 em um atributo e '
            '+1 em outro.',
          ),
          contentPadding: EdgeInsets.zero,
        ),
      ],
      for (var index = 0; index < slots.length; index++) ...[
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: abilities[index],
          decoration: InputDecoration(
            labelText: 'Atributo que recebe +${slots[index]}',
          ),
          items:
              _abilityKeys
                  // Não deixa repetir atributo nem cair em cima de um bônus que a
                  // raça já concede: a regra não permite somar dois no mesmo.
                  .where(
                    (ability) =>
                        ability == abilities[index] ||
                        (!fixed.containsKey(ability) &&
                            !abilities.contains(ability)),
                  )
                  .map(
                    (ability) => DropdownMenuItem<String>(
                      value: ability,
                      child: Text(_abilityLabels[ability]!),
                    ),
                  )
                  .toList(),
          onChanged: (value) {
            if (value == null) return;
            setState(() {
              _bonusPicks[index] = value;
            });
          },
        ),
      ],
      if (slots.isNotEmpty) const SizedBox(height: 4),
    ];
  }

  /// Perícias que o jogador já marcou dentro das opções da classe.
  Iterable<String> _classPicksFor(ClassEntry entry) {
    return _classSkillIds.where(entry.skillOptions.contains);
  }

  /// Perícias da classe, limitadas ao que ela concede.
  ///
  /// A classe dá uma quantidade fixa: quase todas 2, bardo e patrulheiro 3,
  /// ladino 4. Antes a tela listava as opções e aceitava marcar quantas o
  /// jogador quisesse, o que virava uma ficha fora das regras logo na criação.
  List<Widget> _buildClassSkillSection(
    ClassEntry entry,
    CreationSkillSelection selection,
  ) {
    final options = entry.skillOptions
        .map(Skill.fromId)
        .whereType<Skill>()
        .toList(growable: false);

    if (options.isEmpty) return const [];

    final picked = _classPicksFor(entry).length;
    final limit = entry.skillChoices;
    // Sem quantidade declarada no asset a tela não trava nada: melhor deixar
    // escolher que impedir por falta de dado.
    final atLimit = entry.hasSkillChoices && picked >= limit;

    return [
      const SizedBox(height: 8),
      Text('Perícias da classe', style: Theme.of(context).textTheme.titleSmall),
      const SizedBox(height: 4),
      if (entry.hasSkillChoices)
        Text(
          'Perícias da classe: ${entry.skillChoiceLabel(picked)}',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: picked == limit ? AppColors.onDarkVariant : AppColors.error,
          ),
        )
      else
        Text(
          '${entry.name} não declara quantas perícias concede.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      const SizedBox(height: 4),
      ...options.map((skill) {
        final selected = _classSkillIds.contains(skill.id);
        final blocked = selection.acquiredFrom(
          skill,
          excluding: SkillGrantSource.characterClass,
        );

        return CheckboxListTile(
          // A seção seguinte repete rótulos; a key separa os dois grupos.
          key: ValueKey('class-skill-${skill.id}'),
          value: selected,
          // Desabilitar no limite deixa claro que acabou, em vez de aceitar a
          // marcação e reclamar só ao salvar.
          onChanged:
              (atLimit || blocked != null) && !selected
                  ? null
                  : (value) {
                    setState(() {
                      if (value == true) {
                        _classSkillIds.add(skill.id);
                      } else {
                        _classSkillIds.remove(skill.id);
                      }
                    });
                  },
          title: Text('${skill.label} (${skill.abbreviation})'),
          subtitle:
              blocked == null
                  ? null
                  : Text('Já adquirida por ${blocked.sourceLabel}'),
          dense: true,
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: EdgeInsets.zero,
        );
      }),
    ];
  }

  /// Perícias fora da lista da classe.
  ///
  /// Continuam disponíveis porque antecedente, raça, talento e concessão do
  /// mestre também dão perícia, e a criação não modela todas essas origens.
  /// Ficam separadas para não parecerem parte da cota da classe.
  List<Widget> _buildExtraSkillSection(
    ClassEntry entry,
    CreationSkillSelection selection,
  ) {
    final extras = Skill.sortedByLabel
        .where((skill) => !entry.skillOptions.contains(skill.id))
        .toList(growable: false);

    if (extras.isEmpty) return const [];

    return [
      const SizedBox(height: 12),
      Text('Outras perícias', style: Theme.of(context).textTheme.titleSmall),
      const SizedBox(height: 4),
      Text(
        'Fora da lista de ${entry.name}. Não contam na cota da classe: '
        'marque só o que vier de outra origem.',
        style: Theme.of(context).textTheme.bodySmall,
      ),
      const SizedBox(height: 4),
      ...extras.map((skill) {
        final selected = _additionalSkillIds.contains(skill.id);
        final blocked = selection.acquiredFrom(
          skill,
          excluding: SkillGrantSource.additionalChoice,
        );
        return CheckboxListTile(
          key: ValueKey('extra-skill-${skill.id}'),
          value: selected,
          onChanged:
              blocked != null && !selected
                  ? null
                  : (value) {
                    setState(() {
                      if (value == true) {
                        _additionalSkillIds.add(skill.id);
                      } else {
                        _additionalSkillIds.remove(skill.id);
                      }
                    });
                  },
          title: Text('${skill.label} (${skill.abbreviation})'),
          subtitle:
              blocked == null
                  ? null
                  : Text('Já adquirida por ${blocked.sourceLabel}'),
          dense: true,
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: EdgeInsets.zero,
        );
      }),
    ];
  }

  /// Perícias que vêm da raça: as concedidas direto e as que o jogador escolhe.
  List<Widget> _buildRaceSkillSection(
    _CombinedRaceData race,
    CreationSkillSelection selection,
  ) {
    final choice = race.skillChoice;
    if (race.grantedSkills.isEmpty && choice == null) return const [];

    final granted = race.grantedSkills
        .map(Skill.fromId)
        .whereType<Skill>()
        .toList(growable: false);

    final picks = _raceSkillPicks
        .where((id) => choice?.options.contains(id) ?? false)
        .toList(growable: false);

    return [
      const SizedBox(height: 12),
      Text('Perícias da raça', style: Theme.of(context).textTheme.titleSmall),
      if (granted.isNotEmpty) ...[
        const SizedBox(height: 4),
        Text(
          'Já concedidas: ${granted.map((skill) => skill.label).join(', ')}.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
      if (choice != null) ...[
        const SizedBox(height: 4),
        Text(
          'Escolha ${choice.choose} '
          '(${picks.length} de ${choice.choose} marcadas).',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color:
                picks.length == choice.choose
                    ? AppColors.onDarkVariant
                    : AppColors.error,
          ),
        ),
        const SizedBox(height: 4),
        ...choice.options.map(Skill.fromId).whereType<Skill>().map((skill) {
          final selected = _raceSkillPicks.contains(skill.id);
          final blocked = selection.acquiredFrom(
            skill,
            excluding: SkillGrantSource.raceChoice,
          );
          final atLimit = picks.length >= choice.choose;

          return CheckboxListTile(
            // A lista geral de perícias tem itens com o mesmo rótulo; a key
            // separa os dois grupos.
            key: ValueKey('race-skill-${skill.id}'),
            value: selected,
            // Impede marcar além do limite, em vez de avisar depois.
            onChanged:
                (blocked != null || atLimit) && !selected
                    ? null
                    : (value) {
                      setState(() {
                        if (value == true) {
                          _raceSkillPicks.add(skill.id);
                        } else {
                          _raceSkillPicks.remove(skill.id);
                        }
                      });
                    },
            title: Text('${skill.label} (${skill.abbreviation})'),
            subtitle:
                blocked == null
                    ? null
                    : Text('Já adquirida por ${blocked.sourceLabel}'),
            dense: true,
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: EdgeInsets.zero,
          );
        }),
      ],
    ];
  }

  /// Valores que o jogador distribui, conforme o modo da raça.
  ///
  /// Vazio quando a raça define tudo e o jogador não pediu origem
  /// personalizada.
  List<Widget> _buildStandardArraySection(_CombinedRaceData race) {
    final available = StandardArray.available(_baseAbilityValues);
    final bonuses = _allBonusesOf(race);
    final error = StandardArray.validationError(_baseAbilityValues);

    String availableLabel() {
      if (available.isEmpty) return 'nenhum';
      if (available.length == 1) return '${available.single}';
      return '${available.take(available.length - 1).join(', ')} e '
          '${available.last}';
    }

    return [
      const SizedBox(height: 20),
      Text(
        'Atributos — conjunto padrão',
        style: Theme.of(context).textTheme.titleLarge,
      ),
      const SizedBox(height: 4),
      Text(
        'Distribua 15, 14, 13, 12, 10 e 8. Cada valor só pode ser usado uma vez.',
        style: Theme.of(context).textTheme.bodySmall,
      ),
      const SizedBox(height: 8),
      Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              for (final ability in Ability.values) ...[
                Builder(
                  builder: (context) {
                    final current = _baseAbilityValues[ability];
                    final choices = <int>[
                      if (current != null) current,
                      ...available.where((value) => value != current),
                    ];
                    final originBonus = bonuses[ability.name] ?? 0;
                    final total =
                        current == null ? null : current + originBonus;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<int>(
                                key: ValueKey(
                                  'standard-${ability.name}-$current-'
                                  '${available.join('-')}',
                                ),
                                initialValue: current,
                                decoration: InputDecoration(
                                  labelText: ability.label,
                                  helperText:
                                      total == null
                                          ? 'Escolha o valor base'
                                          : '$current base + $originBonus de origem '
                                              '= $total '
                                              '(${total.abilityModifier >= 0 ? '+' : ''}'
                                              '${total.abilityModifier})',
                                ),
                                items: choices
                                    .map(
                                      (value) => DropdownMenuItem<int>(
                                        value: value,
                                        child: Text('$value'),
                                      ),
                                    )
                                    .toList(growable: false),
                                onChanged: (value) {
                                  setState(() {
                                    if (value == null) {
                                      _baseAbilityValues.remove(ability);
                                      return;
                                    }
                                    _baseAbilityValues[ability] = value;
                                  });
                                },
                              ),
                            ),
                            const SizedBox(width: 4),
                            IconButton(
                              tooltip: 'Remover valor de ${ability.label}',
                              onPressed:
                                  current == null
                                      ? null
                                      : () => setState(
                                        () =>
                                            _baseAbilityValues.remove(ability),
                                      ),
                              icon: const Icon(Icons.clear),
                            ),
                          ],
                        ),
                        if (ability != Ability.values.last)
                          const SizedBox(height: 8),
                      ],
                    );
                  },
                ),
              ],
            ],
          ),
        ),
      ),
      const SizedBox(height: 8),
      Text(
        'Valores disponíveis: ${availableLabel()}',
        key: const ValueKey('standard-array-available'),
        style: Theme.of(context).textTheme.bodySmall,
      ),
      if (error != null) ...[
        const SizedBox(height: 4),
        Text(
          error,
          key: const ValueKey('standard-array-error'),
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: AppColors.error),
        ),
      ],
    ];
  }

  List<int> _bonusSlots(_CombinedRaceData race) {
    switch (race.abilityBonusMode) {
      case AbilityBonusMode.flexible:
        return _flexibleTriple ? const [1, 1, 1] : const [2, 1];
      case AbilityBonusMode.choice:
        return race.abilityBonusChoices;
      case AbilityBonusMode.fixed:
        return _useCustomOrigin && race.allowsCustomOrigin
            ? const [2, 1]
            : const [];
    }
  }

  /// Bônus que a raça define sozinha.
  ///
  /// A origem personalizada substitui os bônus da raça, e o padrão flexível
  /// não tem parte fixa.
  Map<String, int> _fixedBonusesOf(_CombinedRaceData race) {
    if (race.abilityBonusMode == AbilityBonusMode.flexible) return const {};
    if (_useCustomOrigin && race.allowsCustomOrigin) return const {};
    return race.fixedAbilityBonuses;
  }

  /// Resolve em qual atributo cai cada bônus distribuído.
  ///
  /// Posição sem escolha do jogador, ou com escolha que colidiria com outro
  /// bônus, cai no primeiro atributo livre. Assim a ficha nunca soma dois
  /// bônus no mesmo atributo, que a regra não permite.
  List<String> _resolveBonusAbilities(_CombinedRaceData race) {
    final slots = _bonusSlots(race);
    if (slots.isEmpty) return const [];

    final taken = <String>{..._fixedBonusesOf(race).keys};
    final resolved = <String>[];

    for (var index = 0; index < slots.length; index++) {
      final picked = _bonusPicks[index];

      if (picked != null && !taken.contains(picked)) {
        taken.add(picked);
        resolved.add(picked);
        continue;
      }

      final fallback = _abilityKeys.firstWhere(
        (ability) => !taken.contains(ability),
        orElse: () => _abilityKeys.first,
      );
      taken.add(fallback);
      resolved.add(fallback);
    }

    return resolved;
  }

  Map<String, int> _allBonusesOf(_CombinedRaceData race) {
    final bonuses = <String, int>{..._fixedBonusesOf(race)};
    final slots = _bonusSlots(race);
    final abilities = _resolveBonusAbilities(race);

    for (var index = 0; index < abilities.length; index++) {
      final ability = abilities[index];
      bonuses[ability] = (bonuses[ability] ?? 0) + slots[index];
    }

    return bonuses;
  }

  AbilityScoreAllocation _buildAbilityScoreAllocation(_CombinedRaceData race) {
    final bonuses = _allBonusesOf(race);
    final originBonuses = <Ability, int>{};
    for (final entry in bonuses.entries) {
      final ability = Ability.fromName(entry.key);
      if (ability != null && entry.value > 0) {
        originBonuses[ability] = entry.value;
      }
    }

    return AbilityScoreAllocation(
      baseScores: StandardArray.toAbilityScores(_baseAbilityValues),
      originBonuses: originBonuses,
    );
  }

  /// PV no nível 1 = valor máximo do dado de vida + modificador de Constituição
  /// (regra 5e). O modificador de CON estava sendo ignorado.
  int _startingHitPointsForClass(
    ClassEntry classEntry,
    AbilityScores finalScores,
  ) {
    final normalized = classEntry.hitDie.toLowerCase().replaceAll('d', '');
    final hitDie = int.tryParse(normalized) ?? 8;
    final conModifier = finalScores.constitution.abilityModifier;

    final total = hitDie + conModifier;
    // Nunca abaixo de 1 PV, mesmo com Constituição muito baixa.
    return total < 1 ? 1 : total;
  }

  SavingThrowProficiencies _savingThrowsForClass(ClassEntry classEntry) {
    return SavingThrowProficiencies(
      strength: classEntry.savingThrows.contains('strength'),
      dexterity: classEntry.savingThrows.contains('dexterity'),
      constitution: classEntry.savingThrows.contains('constitution'),
      intelligence: classEntry.savingThrows.contains('intelligence'),
      wisdom: classEntry.savingThrows.contains('wisdom'),
      charisma: classEntry.savingThrows.contains('charisma'),
    );
  }

  /// Monta o antecedente criado pelo jogador a partir do formulário.
  CustomBackground _buildCustomBackground() {
    final name = _customBackgroundNameController.text.trim();

    return CustomBackground(
      name: name.isEmpty ? null : name,
      skillIds: [
        if (_customBackgroundSkillOne != null) _customBackgroundSkillOne!,
        if (_customBackgroundSkillTwo != null) _customBackgroundSkillTwo!,
      ],
      features: _customBackgroundFeaturesController.text.trim(),
    );
  }

  /// Aplica as substituições explícitas pedidas quando uma perícia automática
  /// do antecedente já foi concedida por outra origem.
  List<String> _effectiveBackgroundSkillIds(BackgroundEntry background) {
    return [
      for (final id in background.skillIds)
        _backgroundSkillReplacements[id] ?? id,
    ];
  }

  List<Widget> _buildBackgroundReplacementSection(
    BackgroundEntry background,
    CreationSkillSelection selection,
  ) {
    final rows = <Widget>[];
    final effective = _effectiveBackgroundSkillIds(background);

    for (final originalId in background.skillIds) {
      final original = Skill.fromId(originalId);
      if (original == null) continue;
      final replacementId = _backgroundSkillReplacements[originalId];
      final blocking = selection.acquiredFrom(
        original,
        excluding: SkillGrantSource.backgroundAutomatic,
      );
      if (replacementId == null && blocking == null) continue;

      final options = Skill.sortedByLabel
          .where(
            (skill) =>
                skill.id == replacementId ||
                !effective.contains(skill.id) ||
                skill.id == originalId,
          )
          .toList(growable: false);

      rows.add(
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: DropdownButtonFormField<String>(
            key: ValueKey('background-replacement-$originalId-$replacementId'),
            initialValue: replacementId,
            decoration: InputDecoration(
              labelText: 'Substituir ${original.label}',
              helperText:
                  blocking == null
                      ? 'A substituição pode ser revista.'
                      : 'Já adquirida por ${blocking.sourceLabel}.',
            ),
            // Sem `isExpanded` o campo se dimensiona pelo item mais largo, e
            // aqui os itens carregam o sufixo "— já adquirida por ...". Em
            // tela estreita isso passa da largura do cartão e estoura.
            isExpanded: true,
            // O campo fechado mostra só o nome da perícia: o motivo do bloqueio
            // interessa na lista aberta, e repeti-lo aqui só forçaria reticência
            // em cima do que o jogador já escolheu.
            selectedItemBuilder:
                (context) => [
                  for (final skill in options)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        skill.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
            items: options
                .map((skill) {
                  final usedBy = selection.acquiredFrom(
                    skill,
                    excluding: SkillGrantSource.backgroundAutomatic,
                  );
                  final enabled = skill.id == replacementId || usedBy == null;
                  return DropdownMenuItem<String>(
                    value: skill.id,
                    enabled: enabled,
                    child: Text(
                      usedBy == null
                          ? skill.label
                          : '${skill.label} — já adquirida por '
                              '${usedBy.sourceLabel}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  );
                })
                .toList(growable: false),
            onChanged: (value) {
              if (value == null) return;
              setState(() {
                if (value == originalId) {
                  _backgroundSkillReplacements.remove(originalId);
                } else {
                  _backgroundSkillReplacements[originalId] = value;
                }
              });
            },
          ),
        ),
      );
    }

    if (rows.isEmpty) return const [];
    return [
      Card(
        margin: const EdgeInsets.only(top: 8),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Perícia repetida',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 4),
              Text(
                'Escolha outra perícia para o antecedente; nenhuma '
                'proficiência será removida automaticamente.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              ...rows,
            ],
          ),
        ),
      ),
    ];
  }

  SubclassEntry? _findSubclass(List<SubclassEntry> all, String? id) {
    if (id == null || id.isEmpty) return null;
    for (final item in all) {
      if (item.id == id) return item;
    }
    return null;
  }

  /// Resolve os idiomas contra as origens escolhidas até agora.
  ///
  /// Montado a cada build, como `_buildCreationSkillSelection`: trocar a raça
  /// recalcula tudo sem ninguém limpar estado à mão, e as escolhas que
  /// continuam tendo vaga sobrevivem. Catálogo nulo (asset ainda carregando)
  /// devolve vazio em vez de meia resolução.
  ResolvedLanguages _resolveLanguages({
    required LanguageCatalog? catalog,
    required RaceEntry baseRace,
    required RaceEntry? subrace,
    required BackgroundEntry? background,
    required ClassEntry classEntry,
    required SubclassEntry? subclass,
  }) {
    if (catalog == null || catalog.isEmpty) return ResolvedLanguages.empty;

    final classFeatures =
        ref.watch(compendium_providers.classFeaturesProvider).value ??
        const <ClassFeatureEntry>[];

    final bundle = LanguageSourceBuilder.build(
      catalog: catalog,
      race: baseRace,
      subrace: subrace,
      // O antecedente customizável não declara idioma: o jogador escreve as
      // características dele à mão, e inventar vagas ali daria idioma de graça.
      background:
          background != null && !background.isCustom ? background : null,
      classes: [
        LanguageClassSource(entry: classEntry, level: 1, subclass: subclass),
      ],
      classFeatures: classFeatures,
    );

    return LanguageResolver.resolve(
      catalog: catalog,
      sources: bundle.sources,
      selections: _languagePicks,
    );
  }

  /// A etapa "Idiomas" do fluxo de criação.
  ///
  /// Não é uma aba porque esta tela não tem abas: a criação é um formulário
  /// único e rolável, e a seção fica depois das etapas que determinam as
  /// concessões — raça, sub-raça, antecedente, classe e subclasse.
  List<Widget> _buildLanguageSection(
    LanguageCatalog? catalog,
    ResolvedLanguages resolved,
  ) {
    if (catalog == null || catalog.isEmpty) return const [];
    if (resolved.automatic.isEmpty && resolved.totalSlots == 0) {
      return const [];
    }

    return [
      const SizedBox(height: 20),
      Text('Idiomas', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 8),
      LanguageSelectionForm(
        catalog: catalog,
        resolved: resolved,
        onChoose: (slot, languageId, includeGated) {
          setState(() {
            _languagePicks = LanguageSelection.choose(
              current: _languagePicks,
              slot: slot,
              languageId: languageId,
              catalog: catalog,
              resolved: resolved,
              includeGated: includeGated,
            );
          });
        },
        onClear: (slot) {
          setState(() {
            _languagePicks = LanguageSelection.clearSlot(
              current: _languagePicks,
              slotId: slot.id,
            );
          });
        },
      ),
    ];
  }

  CreationSkillSelection _buildCreationSkillSelection(
    ClassEntry classEntry,
    _CombinedRaceData race,
    BackgroundEntry? background,
  ) {
    final grants = <SkillProficiencyGrant>[];

    void addIds({
      required Iterable<String> ids,
      required SkillGrantSource source,
      required String sourceId,
      required String sourceLabel,
      required bool automatic,
    }) {
      for (final id in ids) {
        final skill = Skill.fromId(id);
        if (skill == null) continue;
        grants.add(
          SkillProficiencyGrant(
            skill: skill,
            source: source,
            sourceId: sourceId,
            sourceLabel: sourceLabel,
            automatic: automatic,
          ),
        );
      }
    }

    addIds(
      ids: _classPicksFor(classEntry),
      source: SkillGrantSource.characterClass,
      sourceId: classEntry.id,
      sourceLabel: 'classe ${classEntry.name}',
      automatic: false,
    );
    addIds(
      ids: race.grantedSkills,
      source: SkillGrantSource.raceAutomatic,
      sourceId: race.idToSave,
      sourceLabel: 'raça ${race.name}',
      automatic: true,
    );

    final raceOptions = race.skillChoice?.options ?? const <String>[];
    addIds(
      ids: _raceSkillPicks.where(raceOptions.contains),
      source: SkillGrantSource.raceChoice,
      sourceId: race.idToSave,
      sourceLabel: 'escolha da raça ${race.name}',
      automatic: false,
    );

    if (_isCustomBackground) {
      addIds(
        ids: [
          if (_customBackgroundSkillOne != null) _customBackgroundSkillOne!,
          if (_customBackgroundSkillTwo != null) _customBackgroundSkillTwo!,
        ],
        source: SkillGrantSource.backgroundChoice,
        sourceId: BackgroundEntry.customId,
        sourceLabel: 'antecedente personalizado',
        automatic: false,
      );
    } else if (background != null) {
      addIds(
        ids: _effectiveBackgroundSkillIds(background),
        source: SkillGrantSource.backgroundAutomatic,
        sourceId: background.id,
        sourceLabel: 'antecedente ${background.name}',
        automatic: true,
      );
    }

    addIds(
      ids: _additionalSkillIds,
      source: SkillGrantSource.additionalChoice,
      sourceId: 'additional',
      sourceLabel: 'escolha adicional',
      automatic: false,
    );

    return CreationSkillSelection(grants);
  }

  Map<String, String> _blockedSkillReasons(
    CreationSkillSelection selection, {
    required SkillGrantSource excluding,
  }) {
    final result = <String, String>{};
    for (final skill in Skill.values) {
      final grant = selection.acquiredFrom(skill, excluding: excluding);
      if (grant != null) result[skill.id] = grant.sourceLabel;
    }
    return result;
  }

  Ability? _abilityFromString(String? value) {
    switch (value) {
      case 'strength':
        return Ability.strength;
      case 'dexterity':
        return Ability.dexterity;
      case 'constitution':
        return Ability.constitution;
      case 'intelligence':
        return Ability.intelligence;
      case 'wisdom':
        return Ability.wisdom;
      case 'charisma':
        return Ability.charisma;
      default:
        return null;
    }
  }

  SpellcastingType? _spellcastingTypeForClass(String? value) {
    switch (value) {
      case 'full':
        return SpellcastingType.full;
      case 'half':
        return SpellcastingType.half;
      case 'third':
        return SpellcastingType.third;
      case 'pact':
        return SpellcastingType.pact;
      case 'artificer':
        return SpellcastingType.artificer;
      default:
        return null;
    }
  }
}

class _CombinedRaceData {
  const _CombinedRaceData({
    required this.idToSave,
    required this.name,
    required this.allowsCustomOrigin,
    required this.abilityBonusMode,
    required this.fixedAbilityBonuses,
    required this.abilityBonusChoices,
    required this.grantedSkills,
    required this.traits,
    required this.languages,
    this.skillChoice,
    this.description,
    this.size,
    this.speed,
    this.creatureType,
    this.darkvision,
  });

  final String idToSave;
  final String name;
  final String? description;
  final String? size;

  /// Deslocamento em metros.
  final double? speed;
  final String? creatureType;
  final int? darkvision;
  final bool allowsCustomOrigin;
  final AbilityBonusMode abilityBonusMode;
  final Map<String, int> fixedAbilityBonuses;
  final List<int> abilityBonusChoices;
  final List<String> grantedSkills;
  final RaceSkillChoice? skillChoice;
  final List<String> traits;
  final List<String> languages;
}

/// Mostra o que o antecedente concede, para o jogador entender a escolha.
class _BackgroundSummary extends StatelessWidget {
  const _BackgroundSummary({required this.background});

  final BackgroundEntry background;

  @override
  Widget build(BuildContext context) {
    final skillLabels = background.skills.map((s) => s.label).join(', ');

    return Card(
      margin: const EdgeInsets.only(top: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (background.description != null) Text(background.description!),
            if (skillLabels.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Perícias concedidas: $skillLabels',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            if (background.tools.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                'Ferramentas: ${background.tools.join(', ')}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            if (background.languages > 0) ...[
              const SizedBox(height: 4),
              Text(
                'Idiomas adicionais: ${background.languages}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            if (background.featureName != null) ...[
              const SizedBox(height: 8),
              Text(
                background.featureName!,
                style: Theme.of(context).textTheme.labelLarge,
              ),
              if (background.featureDescription != null)
                Text(
                  background.featureDescription!,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _RaceSummaryCard extends StatelessWidget {
  const _RaceSummaryCard({required this.race, required this.bonuses});

  final _CombinedRaceData race;

  /// Bônus já resolvidos: parte fixa da raça mais o que o jogador distribuiu.
  final Map<String, int> bonuses;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(race.name, style: Theme.of(context).textTheme.titleSmall),
            if (race.description != null &&
                race.description!.trim().isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(race.description!),
            ],
            const SizedBox(height: 8),
            Text(
              'Tipo: ${_translateCreatureType(race.creatureType)} • '
              'Tamanho: ${_translateSize(race.size)} • '
              'Deslocamento: ${formatMeters(race.speed ?? 9)}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (race.darkvision != null) ...[
              const SizedBox(height: 4),
              Text(
                'Visão no Escuro: ${formatMeters(race.darkvision)}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            if (race.languages.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                'Idiomas: ${race.languages.join(', ')}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: 12),
            Text(
              'Bônus de atributos',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 8),
            if (bonuses.isEmpty)
              const Text('Sem bônus de atributos definidos.')
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children:
                    bonuses.entries.map((entry) {
                      return Chip(
                        label: Text(
                          '${_abilityShortLabel(entry.key)} +${entry.value}',
                        ),
                      );
                    }).toList(),
              ),
            if (race.traits.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                'Características raciais',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: 6),
              ...race.traits
                  .take(8)
                  .map(
                    (trait) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text('• $trait'),
                    ),
                  ),
              if (race.traits.length > 8)
                Text(
                  '+${race.traits.length - 8} característica(s) adicional(is).',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
            ],
          ],
        ),
      ),
    );
  }

  String _abilityShortLabel(String key) {
    const labels = <String, String>{
      'strength': 'FOR',
      'dexterity': 'DES',
      'constitution': 'CON',
      'intelligence': 'INT',
      'wisdom': 'SAB',
      'charisma': 'CAR',
      'dois_atributos_escolhidos': '2 atributos',
      'um_escolhido': '1 atributo',
    };

    return labels[key] ?? key;
  }

  String _translateCreatureType(String? value) {
    switch (value) {
      case 'humanoid':
        return 'Humanoide';
      case 'fey':
        return 'Feérico';
      case 'construct':
        return 'Construto';
      case 'ooze':
        return 'Gosma';
      case 'monstrosity':
        return 'Monstruosidade';
      default:
        return 'Humanoide';
    }
  }

  String _translateSize(String? value) {
    switch (value) {
      case 'small':
        return 'Pequeno';
      case 'medium':
        return 'Médio';
      case 'large':
        return 'Grande';
      default:
        return 'Não definido';
    }
  }
}

/// Campo de aparência do personagem na criação.
///
/// Mostra a imagem escolhida direto do caminho de origem: a cópia para o
/// diretório do app só acontece ao salvar, então aqui o preview aponta para o
/// arquivo temporário do gerenciador de arquivos.
class _PortraitField extends StatelessWidget {
  const _PortraitField({
    required this.imageBytes,
    required this.onPick,
    required this.onClear,
  });

  final Uint8List? imageBytes;
  final Future<void> Function() onPick;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final has = imageBytes != null;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PortraitAvatar(
          path: null,
          bytes: imageBytes,
          size: 78,
          aspectRatio: PortraitCropPage.aspectRatio,
          emptyLabel: 'imagem',
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Aparência', style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 2),
              Text(
                has
                    ? 'Imagem escolhida. Ela é salva junto com o personagem.'
                    : 'Opcional. Você também pode adicionar depois, na ficha.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: onPick,
                    icon: const Icon(Icons.folder_open, size: 18),
                    label: Text(has ? 'Trocar' : 'Escolher imagem'),
                  ),
                  if (has)
                    TextButton.icon(
                      onPressed: onClear,
                      icon: const Icon(Icons.close, size: 18),
                      label: const Text('Remover'),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
