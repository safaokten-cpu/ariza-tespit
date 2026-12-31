import 'package:flutter/material.dart';

import '../models/fault_guide.dart';
import '../services/database_service.dart';
import '../services/pack_io_service.dart';
import '../theme/app_theme.dart';

class DataPacksScreen extends StatefulWidget {
  const DataPacksScreen({super.key});

  @override
  State<DataPacksScreen> createState() => _DataPacksScreenState();
}

class _DataPacksScreenState extends State<DataPacksScreen> {
  Map<FaultCategory, int> _installedCounts = {};
  int _customCount = 0;
  FaultCategory? _busyCategory;
  bool _busyAll = false;
  bool _busyIo = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadCounts();
  }

  Future<void> _loadCounts() async {
    final counts = await DatabaseService.instance.getInstalledCategoryCounts();
    final custom = await DatabaseService.instance.getCustomGuideCount();
    if (mounted) {
      setState(() {
        _installedCounts = counts;
        _customCount = custom;
        _loading = false;
      });
    }
  }

  Future<void> _togglePack(FaultCategory category, bool isInstalled) async {
    setState(() => _busyCategory = category);
    try {
      if (isInstalled) {
        await DatabaseService.instance.removeCategoryPack(category);
      } else {
        await DatabaseService.instance.installCategoryPack(category);
      }
      await _loadCounts();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isInstalled
                ? '${category.label} paketi kaldırıldı.'
                : '${category.label} paketi telefona yüklendi.',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _busyCategory = null);
    }
  }

  Future<void> _installAll() async {
    setState(() => _busyAll = true);
    try {
      await DatabaseService.instance.installAllPacks();
      await _loadCounts();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tüm çevrimdışı arıza veri paketleri yüklendi.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _busyAll = false);
    }
  }

  Future<void> _importPack() async {
    setState(() => _busyIo = true);
    try {
      final result = await PackIoService.importPackFromFile();
      if (result == null) return;
      await _loadCounts();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Paket içe aktarıldı: ${result.added} yeni, ${result.updated} güncellendi.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('İçe aktarma hatası: $e')),
      );
    } finally {
      if (mounted) setState(() => _busyIo = false);
    }
  }

  Future<void> _exportPack({required bool customOnly}) async {
    setState(() => _busyIo = true);
    try {
      final count =
          await PackIoService.exportAndSharePack(customOnly: customOnly);
      if (!mounted) return;
      if (count == 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              customOnly
                  ? 'Paylaşılacak ekip rehberi henüz yok. Önce çözülen bir arızayı kütüphaneye ekleyin.'
                  : 'Dışa aktarılacak yüklü rehber yok.',
            ),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Dışa aktarma hatası: $e')),
      );
    } finally {
      if (mounted) setState(() => _busyIo = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final totalInstalled =
        _installedCounts.values.fold<int>(0, (sum, v) => sum + v);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Çevrimdışı Veri Paketleri'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                // Ekip İçi Dosya Paylaşımı (İçe / Dışa Aktar)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.swap_horiz_rounded, color: scheme.primary),
                            const SizedBox(width: 8),
                            Text(
                              'Ekip İçi Paket Paylaşımı (.json)',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Ekibin eklediği $_customCount özel çözüm dahil veri paketlerini WhatsApp/Drive üzerinden dosya olarak paylaşın veya gelen dosyayı yükleyin.',
                          style: theme.textTheme.bodySmall,
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _busyIo ? null : _importPack,
                                icon: const Icon(
                                  Icons.file_upload_outlined,
                                  size: 18,
                                ),
                                label: const Text('İçe Aktar'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: PopupMenuButton<bool>(
                                enabled: !_busyIo,
                                onSelected: (customOnly) =>
                                    _exportPack(customOnly: customOnly),
                                itemBuilder: (_) => [
                                  PopupMenuItem(
                                    value: true,
                                    child: Text(
                                      'Sadece Ekip Rehberleri ($_customCount)',
                                    ),
                                  ),
                                  PopupMenuItem(
                                    value: false,
                                    child: Text(
                                      'Tüm Yüklü Rehberler ($totalInstalled)',
                                    ),
                                  ),
                                ],
                                child: Container(
                                  height: 40,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: scheme.primary,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.ios_share_rounded,
                                        size: 18,
                                        color: scheme.onPrimary,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        'Dışa Aktar',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          color: scheme.onPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                Row(
                  children: [
                    Text(
                      'Yüklü rehber: $totalInstalled',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: _busyAll ? null : _installAll,
                      icon: _busyAll
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(
                              Icons.download_for_offline_outlined,
                              size: 18,
                            ),
                      label: const Text('Tümünü Yükle'),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ...FaultCategory.values.map((category) {
                  final installed = _installedCounts[category] ?? 0;
                  final available =
                      DatabaseService.instance.getAvailablePackCount(category);
                  final isInstalled = installed > 0;
                  final isBusy = _busyCategory == category;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 22,
                              backgroundColor:
                                  category.color.withValues(alpha: 0.16),
                              child: Icon(category.icon, color: category.color),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    category.label,
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    category.description,
                                    style: theme.textTheme.bodySmall,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    isInstalled
                                        ? 'Yüklü ($installed/$available rehber)'
                                        : 'Yüklü değil ($available rehber)',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: isInstalled
                                          ? AppTheme.successGreen
                                          : scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            isBusy
                                ? const SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : isInstalled
                                    ? OutlinedButton(
                                        onPressed: () =>
                                            _togglePack(category, true),
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: AppTheme.dangerRed,
                                          side: BorderSide(
                                            color: AppTheme.dangerRed
                                                .withValues(alpha: 0.5),
                                          ),
                                          visualDensity: VisualDensity.compact,
                                        ),
                                        child: const Text('Kaldır'),
                                      )
                                    : FilledButton(
                                        onPressed: () =>
                                            _togglePack(category, false),
                                        style: FilledButton.styleFrom(
                                          visualDensity: VisualDensity.compact,
                                        ),
                                        child: const Text('Yükle'),
                                      ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ),
    );
  }
}
