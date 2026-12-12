import 'package:material_ui/material_ui.dart';

import '../models/scratchpad.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import '../widgets/scratchpad_sketch.dart';

class FreeSketchScreen extends StatefulWidget {
  const FreeSketchScreen({super.key, required this.initialScratchpad});

  final Scratchpad initialScratchpad;

  @override
  State<FreeSketchScreen> createState() => _FreeSketchScreenState();
}

class _FreeSketchScreenState extends State<FreeSketchScreen> {
  static const _colors = <({String label, Color color})>[
    (label: 'Hitam', color: Color(0xFF000000)),
    (label: 'Merah', color: Color(0xFFD32F2F)),
    (label: 'Biru', color: Color(0xFF1976D2)),
    (label: 'Hijau', color: Color(0xFF388E3C)),
    (label: 'Ungu', color: Color(0xFF7B1FA2)),
    (label: 'Oranye', color: Color(0xFFEF6C00)),
  ];
  static const _brushSizes = <double>[2, 4, 8, 12];

  final _canvasKey = GlobalKey();
  late List<List<Offset>> _strokes;
  late List<int> _strokeColors;
  late List<double> _strokeWidths;
  int? _activePointer;
  Color _selectedColor = const Color(0xFF000000);
  double _selectedWidth = 4;

  @override
  void initState() {
    super.initState();
    final scratchpad = widget.initialScratchpad;
    _strokes = scratchpad.strokes.map(List<Offset>.of).toList();
    _strokeColors = List<int>.generate(
      _strokes.length,
      (index) => index < scratchpad.strokeColors.length
          ? scratchpad.strokeColors[index]
          : _colors.first.color.toARGB32(),
    );
    _strokeWidths = List<double>.generate(
      _strokes.length,
      (index) => index < scratchpad.strokeWidths.length
          ? scratchpad.strokeWidths[index]
          : 3,
    );
  }

  Offset? _normalizedPosition(Offset localPosition) {
    final renderObject = _canvasKey.currentContext?.findRenderObject();
    if (renderObject is! RenderBox) return null;

    final size = renderObject.size;
    if (size.isEmpty) return null;

    return Offset(
      (localPosition.dx / size.width).clamp(0.0, 1.0),
      (localPosition.dy / size.height).clamp(0.0, 1.0),
    );
  }

  void _startStroke(PointerDownEvent event) {
    if (_activePointer != null) return;
    final point = _normalizedPosition(event.localPosition);
    if (point == null) return;

    _activePointer = event.pointer;
    setState(() {
      _strokes = [
        ..._strokes,
        [point],
      ];
      _strokeColors = [..._strokeColors, _selectedColor.toARGB32()];
      _strokeWidths = [..._strokeWidths, _selectedWidth];
    });
  }

  void _updateStroke(PointerMoveEvent event) {
    if (event.pointer != _activePointer || _strokes.isEmpty) return;
    final point = _normalizedPosition(event.localPosition);
    if (point == null) return;

    setState(() {
      _strokes = [
        ..._strokes.take(_strokes.length - 1),
        [..._strokes.last, point],
      ];
    });
  }

  void _endStroke(PointerEvent event) {
    if (event.pointer != _activePointer) return;
    _activePointer = null;
  }

  void _clearSketch() {
    if (_strokes.isEmpty) return;
    setState(() {
      _strokes = [];
      _strokeColors = [];
      _strokeWidths = [];
    });
  }

  void _save() {
    Navigator.pop(
      context,
      widget.initialScratchpad.copyWith(
        strokes: _strokes,
        strokeColors: _strokeColors,
        strokeWidths: _strokeWidths,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        title: const Text('Sketsa bebas'),
        actions: [
          IconButton(
            tooltip: 'Hapus semua sketsa',
            onPressed: _strokes.isEmpty ? null : _clearSketch,
            icon: const Icon(Icons.delete_outline_rounded),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.md,
                AppSpacing.page,
                AppSpacing.sm,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Warna', style: AppTextStyles.caption),
                  const SizedBox(height: AppSpacing.sm),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final option in _colors) ...[
                          _buildColorButton(option),
                          const SizedBox(width: AppSpacing.sm),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text('Ukuran coretan', style: AppTextStyles.caption),
                  const SizedBox(height: AppSpacing.xs),
                  Wrap(
                    spacing: AppSpacing.sm,
                    children: [
                      for (final size in _brushSizes)
                        ChoiceChip(
                          key: ValueKey('brush-size-${size.toInt()}'),
                          label: Text('${size.toInt()} px'),
                          selected: _selectedWidth == size,
                          onSelected: (_) =>
                              setState(() => _selectedWidth = size),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  AppSpacing.sm,
                  AppSpacing.page,
                  AppSpacing.md,
                ),
                child: KeyedSubtree(
                  key: const ValueKey('free-sketch-canvas'),
                  child: Listener(
                    key: _canvasKey,
                    behavior: HitTestBehavior.opaque,
                    onPointerDown: _startStroke,
                    onPointerMove: _updateStroke,
                    onPointerUp: _endStroke,
                    onPointerCancel: _endStroke,
                    child: SizedBox.expand(
                      child: ScratchpadSketch(
                        strokes: _strokes,
                        strokeColors: _strokeColors,
                        strokeWidths: _strokeWidths,
                        width: double.infinity,
                        height: double.infinity,
                        showHint: true,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                0,
                AppSpacing.page,
                AppSpacing.md,
              ),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _save,
                  icon: const Icon(Icons.check_rounded),
                  label: const Text('Simpan sketsa'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildColorButton(({String label, Color color}) option) {
    final isSelected = _selectedColor == option.color;
    return Semantics(
      button: true,
      selected: isSelected,
      label: 'Warna ${option.label}',
      child: Tooltip(
        message: 'Warna ${option.label}',
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () => setState(() => _selectedColor = option.color),
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: option.color,
              shape: BoxShape.circle,
              border: Border.all(
                color: isSelected ? AppColors.primary : AppColors.line,
                width: isSelected ? 3 : 1,
              ),
            ),
            child: isSelected
                ? Icon(
                    Icons.check_rounded,
                    size: 20,
                    color: option.color.computeLuminance() < 0.5
                        ? Colors.white
                        : Colors.black,
                  )
                : null,
          ),
        ),
      ),
    );
  }
}
