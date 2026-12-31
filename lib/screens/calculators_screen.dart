import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../theme/app_theme.dart';

class CalculatorsView extends StatefulWidget {
  const CalculatorsView({super.key});

  @override
  State<CalculatorsView> createState() => _CalculatorsViewState();
}

class _CalculatorsViewState extends State<CalculatorsView> {
  int _selectedCalc = 0;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _chip(0, Icons.settings_input_component_rounded, AppStrings.t('calc_motor_chip')),
              const SizedBox(width: 8),
              _chip(1, Icons.bolt_rounded, AppStrings.t('calc_ohm_chip')),
              const SizedBox(width: 8),
              _chip(2, Icons.linear_scale_rounded, AppStrings.t('calc_res_chip')),
              const SizedBox(width: 8),
              _chip(3, Icons.cable_rounded, AppStrings.t('calc_vdrop_chip')),
            ],
          ),
        ),
        const SizedBox(height: 14),
        switch (_selectedCalc) {
          0 => const _MotorCurrentCalc(),
          1 => const _OhmPowerCalc(),
          2 => const _ResistorSmdCalc(),
          _ => const _VoltageDropCalc(),
        },
      ],
    );
  }

  Widget _chip(int index, IconData icon, String label) {
    final selected = _selectedCalc == index;
    return ChoiceChip(
      avatar: Icon(icon, size: 16),
      label: Text(label),
      selected: selected,
      onSelected: (_) => setState(() => _selectedCalc = index),
    );
  }
}

// ================= 1) 3 Faz / 1 Faz Motor Akım (In) =================
class _MotorCurrentCalc extends StatefulWidget {
  const _MotorCurrentCalc();

  @override
  State<_MotorCurrentCalc> createState() => _MotorCurrentCalcState();
}

class _MotorCurrentCalcState extends State<_MotorCurrentCalc> {
  bool _threePhase = true;
  final _kwCtrl = TextEditingController(text: '7.5');
  final _vCtrl = TextEditingController(text: '400');
  final _cosCtrl = TextEditingController(text: '0.85');
  final _effCtrl = TextEditingController(text: '0.88');

  @override
  void dispose() {
    _kwCtrl.dispose();
    _vCtrl.dispose();
    _cosCtrl.dispose();
    _effCtrl.dispose();
    super.dispose();
  }

  double? _parse(String s) => double.tryParse(s.trim().replaceAll(',', '.'));

  String _suggestBreaker(double current) {
    const ratings = [6, 10, 16, 20, 25, 32, 40, 50, 63, 80, 100, 125, 160, 200, 250];
    final target = current * 1.25;
    for (final r in ratings) {
      if (r >= target) return 'C$r A';
    }
    return '>${ratings.last} A';
  }

  String _suggestCable(double current) {
    if (current <= 13) return '1.5 mm² Cu';
    if (current <= 18) return '2.5 mm² Cu';
    if (current <= 25) return '4 mm² Cu';
    if (current <= 32) return '6 mm² Cu';
    if (current <= 44) return '10 mm² Cu';
    if (current <= 60) return '16 mm² Cu';
    if (current <= 80) return '25 mm² Cu';
    if (current <= 105) return '35 mm² Cu';
    if (current <= 130) return '50 mm² Cu';
    return '≥ 70 mm² Cu';
  }

  @override
  Widget build(BuildContext context) {
    final kw = _parse(_kwCtrl.text) ?? 0;
    final v = _parse(_vCtrl.text) ?? 0;
    final cos = _parse(_cosCtrl.text) ?? 0;
    final eff = _parse(_effCtrl.text) ?? 0;

    final valid = kw > 0 && v > 0 && cos > 0 && cos <= 1 && eff > 0 && eff <= 1;
    final nominalA = valid
        ? (_threePhase
            ? (kw * 1000) / (math.sqrt(3) * v * cos * eff)
            : (kw * 1000) / (v * cos * eff))
        : 0.0;
    final thermalMin = nominalA * 0.95;
    final thermalMax = nominalA * 1.1;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              AppStrings.t('calc_motor_title'),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 10),
            SegmentedButton<bool>(
              segments: [
                ButtonSegment(value: true, label: Text(AppStrings.t('calc_3ph_400'))),
                ButtonSegment(value: false, label: Text(AppStrings.t('calc_1ph_230'))),
              ],
              selected: {_threePhase},
              onSelectionChanged: (s) {
                setState(() {
                  _threePhase = s.first;
                  _vCtrl.text = _threePhase ? '400' : '230';
                });
              },
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _kwCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(labelText: AppStrings.t('calc_power_kw')),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _vCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(labelText: AppStrings.t('calc_voltage_v')),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _cosCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'cos φ'),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _effCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(labelText: AppStrings.t('calc_eff')),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (valid) ...[
              _resultBox(
                context,
                primaryLabel: AppStrings.t('calc_nominal_current'),
                primaryValue: '${nominalA.toStringAsFixed(2)} A',
                color: AppTheme.primaryBlue,
                details: [
                  AppStrings.t('calc_thermal_setting', {'min': thermalMin.toStringAsFixed(1), 'max': thermalMax.toStringAsFixed(1)}),
                  AppStrings.t('calc_breaker', {'b': _suggestBreaker(nominalA)}),
                  AppStrings.t('calc_cable', {'c': _suggestCable(nominalA)}),
                  if (_threePhase)
                    AppStrings.t('calc_sd_phase', {'v': (nominalA / math.sqrt(3)).toStringAsFixed(2)}),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                AppStrings.t('calc_motor_note'),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ================= 2) Ohm Kanunu & Güç =================
class _OhmPowerCalc extends StatefulWidget {
  const _OhmPowerCalc();

  @override
  State<_OhmPowerCalc> createState() => _OhmPowerCalcState();
}

class _OhmPowerCalcState extends State<_OhmPowerCalc> {
  final _vCtrl = TextEditingController();
  final _iCtrl = TextEditingController();
  final _rCtrl = TextEditingController();
  final _pCtrl = TextEditingController();
  String? _status;

  @override
  void dispose() {
    _vCtrl.dispose();
    _iCtrl.dispose();
    _rCtrl.dispose();
    _pCtrl.dispose();
    super.dispose();
  }

  double? _p(TextEditingController c) =>
      double.tryParse(c.text.trim().replaceAll(',', '.'));

  void _calculate() {
    double? v = _p(_vCtrl);
    double? i = _p(_iCtrl);
    double? r = _p(_rCtrl);
    double? p = _p(_pCtrl);

    final filled = [v, i, r, p].whereType<double>().length;
    if (filled < 2) {
      setState(() => _status = AppStrings.t('calc_need_2'));
      return;
    }

    if (v != null && i != null) {
      if (i == 0) {
        setState(() => _status = AppStrings.t('calc_i_zero'));
        return;
      }
      r = v / i;
      p = v * i;
    } else if (v != null && r != null) {
      if (r == 0) {
        setState(() => _status = AppStrings.t('calc_r_zero'));
        return;
      }
      i = v / r;
      p = (v * v) / r;
    } else if (v != null && p != null) {
      if (v == 0 || p == 0) {
        setState(() => _status = AppStrings.t('calc_vp_pos'));
        return;
      }
      i = p / v;
      r = (v * v) / p;
    } else if (i != null && r != null) {
      v = i * r;
      p = i * i * r;
    } else if (i != null && p != null) {
      if (i == 0) {
        setState(() => _status = AppStrings.t('calc_i_zero'));
        return;
      }
      v = p / i;
      r = p / (i * i);
    } else if (r != null && p != null) {
      if (r <= 0 || p < 0) {
        setState(() => _status = AppStrings.t('calc_rp_valid'));
        return;
      }
      v = math.sqrt(p * r);
      i = math.sqrt(p / r);
    }

    setState(() {
      _vCtrl.text = v!.toStringAsFixed(3).replaceAll(RegExp(r'\.?0+$'), '');
      _iCtrl.text = i!.toStringAsFixed(3).replaceAll(RegExp(r'\.?0+$'), '');
      _rCtrl.text = r!.toStringAsFixed(3).replaceAll(RegExp(r'\.?0+$'), '');
      _pCtrl.text = p!.toStringAsFixed(3).replaceAll(RegExp(r'\.?0+$'), '');
      _status = AppStrings.t('calc_done');
    });
  }

  void _clear() {
    _vCtrl.clear();
    _iCtrl.clear();
    _rCtrl.clear();
    _pCtrl.clear();
    setState(() => _status = null);
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              AppStrings.t('calc_ohm_title'),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 6),
            Text(
              AppStrings.t('calc_ohm_hint'),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _vCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(labelText: AppStrings.t('calc_voltage_v')),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _iCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(labelText: AppStrings.t('calc_current_a')),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _rCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(labelText: AppStrings.t('calc_resistance_ohm')),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _pCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(labelText: AppStrings.t('calc_power_w')),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _calculate,
                    icon: const Icon(Icons.calculate_outlined, size: 18),
                    label: Text(AppStrings.t('calc_btn')),
                  ),
                ),
                const SizedBox(width: 10),
                OutlinedButton(
                  onPressed: _clear,
                  child: Text(AppStrings.t('clear')),
                ),
              ],
            ),
            if (_status != null) ...[
              const SizedBox(height: 10),
              Text(
                _status!,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: _status!.contains('✓')
                      ? AppTheme.successGreen
                      : AppTheme.safetyAmber,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ================= 3) Direnç Renk Kodu & SMD Kod Okuyucu =================
class _BandColor {
  const _BandColor(this.name, this.color, {this.digit, this.multiplier, this.tol});
  final String name;
  final Color color;
  final int? digit;
  final double? multiplier;
  final String? tol;
}

class _ResistorSmdCalc extends StatefulWidget {
  const _ResistorSmdCalc();

  @override
  State<_ResistorSmdCalc> createState() => _ResistorSmdCalcState();
}

class _ResistorSmdCalcState extends State<_ResistorSmdCalc> {
  static const _colors = <_BandColor>[
    _BandColor('bc_black', Color(0xFF111827), digit: 0, multiplier: 1),
    _BandColor('bc_brown', Color(0xFF78350F), digit: 1, multiplier: 10, tol: '±1%'),
    _BandColor('bc_red', Color(0xFFDC2626), digit: 2, multiplier: 100, tol: '±2%'),
    _BandColor('bc_orange', Color(0xFFEA580C), digit: 3, multiplier: 1000),
    _BandColor('bc_yellow', Color(0xFFEAB308), digit: 4, multiplier: 10000),
    _BandColor('bc_green', Color(0xFF16A34A), digit: 5, multiplier: 100000, tol: '±0.5%'),
    _BandColor('bc_blue', Color(0xFF2563EB), digit: 6, multiplier: 1000000, tol: '±0.25%'),
    _BandColor('bc_violet', Color(0xFF7C3AED), digit: 7, multiplier: 10000000, tol: '±0.1%'),
    _BandColor('bc_grey', Color(0xFF6B7280), digit: 8),
    _BandColor('bc_white', Color(0xFFF8FAFC), digit: 9),
    _BandColor('bc_gold', Color(0xFFD4AF37), multiplier: 0.1, tol: '±5%'),
    _BandColor('bc_silver', Color(0xFF94A3B8), multiplier: 0.01, tol: '±10%'),
  ];

  int _b1 = 1; // Kahve
  int _b2 = 0; // Siyah
  int _mul = 2; // Kırmızı (100) -> 1k
  int _tol = 10; // Altın (±5%)
  final _smdCtrl = TextEditingController(text: '472');

  @override
  void dispose() {
    _smdCtrl.dispose();
    super.dispose();
  }

  String _formatOhms(double ohms) {
    if (ohms >= 1e6) return '${(ohms / 1e6).toStringAsFixed(2).replaceAll(RegExp(r'\.?0+$'), '')} MΩ';
    if (ohms >= 1e3) return '${(ohms / 1e3).toStringAsFixed(2).replaceAll(RegExp(r'\.?0+$'), '')} kΩ';
    return '${ohms.toStringAsFixed(3).replaceAll(RegExp(r'\.?0+$'), '')} Ω';
  }

  String _decodeSmd(String raw) {
    final code = raw.trim().toUpperCase();
    if (code.isEmpty) return AppStrings.t('calc_smd_hint');
    if (code == '0' || code == '00' || code == '000' || code == '0000') {
      return AppStrings.t('calc_smd_jumper');
    }
    if (code.contains('R')) {
      final parsed = double.tryParse(code.replaceAll('R', '.'));
      if (parsed != null) return _formatOhms(parsed);
    }
    if (RegExp(r'^\d{3}$').hasMatch(code)) {
      final base = int.parse(code.substring(0, 2));
      final exp = int.parse(code.substring(2));
      return _formatOhms(base * math.pow(10, exp).toDouble());
    }
    if (RegExp(r'^\d{4}$').hasMatch(code)) {
      final base = int.parse(code.substring(0, 3));
      final exp = int.parse(code.substring(3));
      return _formatOhms(base * math.pow(10, exp).toDouble());
    }
    return AppStrings.t('calc_smd_invalid');
  }

  @override
  Widget build(BuildContext context) {
    final d1 = _colors[_b1].digit ?? 0;
    final d2 = _colors[_b2].digit ?? 0;
    final mult = _colors[_mul].multiplier ?? 1;
    final tol = _colors[_tol].tol ?? '';
    final value = (d1 * 10 + d2) * mult;

    return Column(
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.t('calc_4band_title'),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 12),
                // Görsel direnç şeridi
                Center(
                  child: Container(
                    width: 240,
                    height: 54,
                    decoration: BoxDecoration(
                      color: const Color(0xFFD6B98C),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: Colors.black26, width: 1.5),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _bandStripe(_colors[_b1].color),
                        _bandStripe(_colors[_b2].color),
                        _bandStripe(_colors[_mul].color),
                        const SizedBox(width: 14),
                        _bandStripe(_colors[_tol].color),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                _bandPicker(
                  AppStrings.t('calc_band1'),
                  _colors.where((c) => c.digit != null).toList(),
                  _b1,
                  (i) => setState(() => _b1 = i),
                ),
                const SizedBox(height: 8),
                _bandPicker(
                  AppStrings.t('calc_band2'),
                  _colors.where((c) => c.digit != null).toList(),
                  _b2,
                  (i) => setState(() => _b2 = i),
                ),
                const SizedBox(height: 8),
                _bandPicker(
                  AppStrings.t('calc_mult'),
                  _colors.where((c) => c.multiplier != null).toList(),
                  _mul,
                  (i) => setState(() => _mul = i),
                ),
                const SizedBox(height: 8),
                _bandPicker(
                  AppStrings.t('calc_tol'),
                  _colors.where((c) => c.tol != null).toList(),
                  _tol,
                  (i) => setState(() => _tol = i),
                ),
                const SizedBox(height: 14),
                _resultBox(
                  context,
                  primaryLabel: AppStrings.t('calc_res_val'),
                  primaryValue: '${_formatOhms(value)}  $tol',
                  color: AppTheme.successGreen,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.t('calc_smd_title'),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _smdCtrl,
                  textCapitalization: TextCapitalization.characters,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: AppStrings.t('calc_smd_code'),
                    hintText: '472, 103, 4R7, R100, 1002',
                  ),
                ),
                const SizedBox(height: 12),
                _resultBox(
                  context,
                  primaryLabel: AppStrings.t('calc_decoded_val'),
                  primaryValue: _decodeSmd(_smdCtrl.text),
                  color: AppTheme.accentCyan,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _bandStripe(Color color) {
    return Container(width: 14, height: 54, color: color);
  }

  Widget _bandPicker(
    String label,
    List<_BandColor> items,
    int selectedGlobalIndex,
    ValueChanged<int> onPick,
  ) {
    return Row(
      children: [
        SizedBox(
          width: 68,
          child: Text(
            label,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
          ),
        ),
        Expanded(
          child: DropdownButtonFormField<int>(
            initialValue: items.any((e) => _colors.indexOf(e) == selectedGlobalIndex)
                ? selectedGlobalIndex
                : _colors.indexOf(items.first),
            isDense: true,
            items: items.map((c) {
              final idx = _colors.indexOf(c);
              return DropdownMenuItem<int>(
                value: idx,
                child: Row(
                  children: [
                    Container(
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(
                        color: c.color,
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: Colors.white24),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(AppStrings.t(c.name), style: const TextStyle(fontSize: 13)),
                  ],
                ),
              );
            }).toList(),
            onChanged: (val) {
              if (val != null) onPick(val);
            },
          ),
        ),
      ],
    );
  }
}

// ================= 4) Kablo Kesiti & Gerilim Düşümü =================
class _VoltageDropCalc extends StatefulWidget {
  const _VoltageDropCalc();

  @override
  State<_VoltageDropCalc> createState() => _VoltageDropCalcState();
}

class _VoltageDropCalcState extends State<_VoltageDropCalc> {
  bool _threePhase = true;
  bool _isCopper = true;
  double _section = 2.5;
  final _ampCtrl = TextEditingController(text: '16');
  final _lenCtrl = TextEditingController(text: '35');
  final _vCtrl = TextEditingController(text: '400');

  static const _sections = [1.5, 2.5, 4.0, 6.0, 10.0, 16.0, 25.0, 35.0, 50.0, 70.0];

  @override
  void dispose() {
    _ampCtrl.dispose();
    _lenCtrl.dispose();
    _vCtrl.dispose();
    super.dispose();
  }

  double? _p(String s) => double.tryParse(s.trim().replaceAll(',', '.'));

  @override
  Widget build(BuildContext context) {
    final i = _p(_ampCtrl.text) ?? 0;
    final len = _p(_lenCtrl.text) ?? 0;
    final v = _p(_vCtrl.text) ?? 400;
    // Resistivity approx: Cu = 0.0178, Al = 0.0286 ohm*mm2/m (cosφ ≈ 1 conservative check)
    final rho = _isCopper ? 0.0178 : 0.0286;
    final factor = _threePhase ? math.sqrt(3) : 2.0;
    final dropV = (i > 0 && len > 0 && _section > 0)
        ? (factor * len * i * rho) / _section
        : 0.0;
    final dropPct = v > 0 ? (dropV / v) * 100 : 0.0;
    final statusColor = dropPct <= 3
        ? AppTheme.successGreen
        : dropPct <= 5
            ? AppTheme.safetyAmber
            : AppTheme.dangerRed;
    final statusText = dropPct <= 3
        ? AppStrings.t('calc_vdrop_ok')
        : dropPct <= 5
            ? AppStrings.t('calc_vdrop_warn')
            : AppStrings.t('calc_vdrop_high');

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              AppStrings.t('calc_vdrop_title'),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: SegmentedButton<bool>(
                    segments: [
                      ButtonSegment(value: true, label: Text(AppStrings.t('calc_3ph'))),
                      ButtonSegment(value: false, label: Text(AppStrings.t('calc_1ph'))),
                    ],
                    selected: {_threePhase},
                    onSelectionChanged: (s) {
                      setState(() {
                        _threePhase = s.first;
                        _vCtrl.text = _threePhase ? '400' : '230';
                      });
                    },
                  ),
                ),
                const SizedBox(width: 8),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: true, label: Text('Cu')),
                    ButtonSegment(value: false, label: Text('Al')),
                  ],
                  selected: {_isCopper},
                  onSelectionChanged: (s) => setState(() => _isCopper = s.first),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _ampCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(labelText: AppStrings.t('calc_current_a')),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _lenCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration:
                        InputDecoration(labelText: AppStrings.t('calc_len_m')),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _vCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration:
                        InputDecoration(labelText: AppStrings.t('calc_voltage_v')),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<double>(
                    initialValue: _section,
                    decoration: InputDecoration(labelText: AppStrings.t('calc_section')),
                    items: _sections
                        .map(
                          (s) => DropdownMenuItem(
                            value: s,
                            child: Text('$s mm²'),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _section = val);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _resultBox(
              context,
              primaryLabel: AppStrings.t('calc_vdrop_chip'),
              primaryValue:
                  '${dropV.toStringAsFixed(2)} V  (%${dropPct.toStringAsFixed(2)})',
              color: statusColor,
              details: [statusText],
            ),
          ],
        ),
      ),
    );
  }
}

Widget _resultBox(
  BuildContext context, {
  required String primaryLabel,
  required String primaryValue,
  required Color color,
  List<String> details = const [],
}) {
  return Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: color.withValues(alpha: 0.45)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          primaryLabel,
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color),
        ),
        const SizedBox(height: 2),
        Text(
          primaryValue,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: color,
              ),
        ),
        for (final d in details) ...[
          const SizedBox(height: 4),
          Text('• $d', style: const TextStyle(fontSize: 13)),
        ],
      ],
    ),
  );
}
