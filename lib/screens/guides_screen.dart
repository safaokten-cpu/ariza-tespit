import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../models/fault_guide.dart';
import '../models/troubleshooting_case.dart';
import '../services/auth_service.dart';
import '../services/database_service.dart';
import '../services/settings_service.dart';
import 'case_checklist_screen.dart';
import 'data_packs_screen.dart';

class GuidesScreen extends StatefulWidget {
  const GuidesScreen({
    super.key,
    required this.settings,
    required this.auth,
    required this.onCaseCreated,
  });

  final SettingsService settings;
  final AuthService auth;
  final VoidCallback onCaseCreated;

  @override
  State<GuidesScreen> createState() => _GuidesScreenState();
}

class _GuidesScreenState extends State<GuidesScreen> {
  final TextEditingController _searchController = TextEditingController();
  FaultCategory? _selectedCategory;
  List<FaultGuide> _guides = [];
  bool _hasAnyPack = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadGuides();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadGuides() async {
    final hasPack = await DatabaseService.instance.hasAnyPackInstalled();
    final items = await DatabaseService.instance.searchGuides(
      query: _searchController.text,
      category: _selectedCategory,
    );
    if (mounted) {
      setState(() {
        _hasAnyPack = hasPack;
        _guides = items;
        _loading = false;
      });
    }
  }

  Future<void> _openDataPacks() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const DataPacksScreen()),
    );
    await _loadGuides();
    widget.onCaseCreated();
  }

  Future<void> _openGuideAsChecklist(FaultGuide guide) async {
    final now = DateTime.now();
    final stamp = now.microsecondsSinceEpoch;
    final steps = guide.steps.asMap().entries.map((entry) {
      final i = entry.key;
      final s = entry.value;
      return ChecklistStepItem(
        id: 'guide_${guide.code}_${i + 1}_$stamp',
        round: 1,
        title: s.title,
        instruction: s.instruction,
        expectedValue: s.expectedValue,
        warning: s.warning,
      );
    }).toList();

    final newCase = TroubleshootingCase(
      title: guide.title,
      probableFault: guide.causesAndFixes.isNotEmpty
          ? guide.causesAndFixes.first.split('→').first.trim()
          : guide.title,
      riskLevel: guide.severity.label,
      safetyAlert: guide.safetyWarning,
      summary: guide.summary,
      mediaNotes: '',
      userDescription: AppStrings.t('started_from_guide', {'code': guide.code}),
      imagePaths: const [],
      mode: 'local',
      status: CaseStatus.open,
      steps: steps,
      rounds: [
        FollowUpRound(
          round: 1,
          createdAt: now,
          userFeedback: guide.code,
          imagePaths: const [],
          mode: 'local',
          summary: guide.summary,
        ),
      ],
      recommendedTools: guide.tools,
      createdAt: now,
      updatedAt: now,
    );

    final id = await DatabaseService.instance.insertCase(newCase);
    final saved = newCase.copyWith(id: id);
    widget.onCaseCreated();

    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CaseChecklistScreen(
          initialCase: saved,
          settings: widget.settings,
          auth: widget.auth,
        ),
      ),
    );
    widget.onCaseCreated();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.t('guides_title')),
        actions: [
          TextButton.icon(
            onPressed: _openDataPacks,
            icon: const Icon(Icons.download_for_offline_outlined, size: 18),
            label: Text(AppStrings.t('packs_short')),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : !_hasAnyPack
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.cloud_download_outlined,
                          size: 52,
                          color: scheme.primary,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          AppStrings.t('no_packs_title'),
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          AppStrings.t('no_packs_desc'),
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall,
                        ),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          onPressed: _openDataPacks,
                          icon: const Icon(Icons.download_for_offline_outlined),
                          label: Text(AppStrings.t('login_install_packs')),
                        ),
                      ],
                    ),
                  ),
                )
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                      child: TextField(
                        controller: _searchController,
                        onChanged: (_) => _loadGuides(),
                        decoration: InputDecoration(
                          hintText:
                              AppStrings.t('guides_search_hint'),
                          prefixIcon: const Icon(Icons.search_rounded),
                          suffixIcon: _searchController.text.isEmpty
                              ? null
                              : IconButton(
                                  onPressed: () {
                                    _searchController.clear();
                                    _loadGuides();
                                  },
                                  icon: const Icon(Icons.clear_rounded),
                                ),
                        ),
                      ),
                    ),
                    SizedBox(
                      height: 44,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(AppStrings.t('all')),
                              selected: _selectedCategory == null,
                              onSelected: (_) {
                                setState(() => _selectedCategory = null);
                                _loadGuides();
                              },
                            ),
                          ),
                          ...FaultCategory.values.map(
                            (cat) => Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                avatar:
                                    Icon(cat.icon, size: 16, color: cat.color),
                                label: Text(cat.shortLabel),
                                selected: _selectedCategory == cat,
                                onSelected: (_) {
                                  setState(
                                    () => _selectedCategory =
                                        _selectedCategory == cat ? null : cat,
                                  );
                                  _loadGuides();
                                },
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: _guides.isEmpty
                          ? const Center(
                              child: Text(AppStrings.t('no_matching_guide')),
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                              itemCount: _guides.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 10),
                              itemBuilder: (ctx, i) {
                                final guide = _guides[i];
                                return Card(
                                  child: ListTile(
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 8,
                                    ),
                                    leading: CircleAvatar(
                                      backgroundColor: guide.category.color
                                          .withValues(alpha: 0.16),
                                      child: Icon(
                                        guide.category.icon,
                                        color: guide.category.color,
                                      ),
                                    ),
                                    title: Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            guide.title,
                                            style: theme.textTheme.titleSmall
                                                ?.copyWith(
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                        if (guide.isCustom)
                                          Container(
                                            margin:
                                                const EdgeInsets.only(left: 6),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFF59E0B)
                                                  .withValues(alpha: 0.16),
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                            ),
                                            child: Text(
                                              AppStrings.t('team_badge'),
                                              style: const TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w800,
                                                color: Color(0xFFF59E0B),
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                    subtitle: Padding(
                                      padding: const EdgeInsets.only(top: 4),
                                      child: Text(
                                        AppStrings.t('guide_subtitle', {'code': guide.code, 'n': guide.steps.length, 'v': guide.voltageLevel.label}),
                                        style: theme.textTheme.bodySmall,
                                      ),
                                    ),
                                    trailing: const Icon(
                                      Icons.checklist_rounded,
                                    ),
                                    onTap: () => _openGuideAsChecklist(guide),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
    );
  }
}
