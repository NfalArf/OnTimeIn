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
  static const _themeColors = <({String label, Color color})>[
    (label: 'Hitam', color: Color(0xFF000000)),
    (label: 'Putih', color: Color(0xFFFFFFFF)),
    (label: 'Abu-abu muda', color: Color(0xFFE7E6E6)),
    (label: 'Biru gelap', color: Color(0xFF44546A)),
    (label: 'Biru', color: Color(0xFF4472C4)),
    (label: 'Oranye', color: Color(0xFFED7D31)),
    (label: 'Abu-abu', color: Color(0xFFA5A5A5)),
    (label: 'Kuning', color: Color(0xFFFFC000)),
    (label: 'Biru langit', color: Color(0xFF5B9BD5)),
    (label: 'Hijau', color: Color(0xFF70AD47)),
  ];
  static const _standardColors = <({String label, Color color})>[
    (label: 'Merah gelap', color: Color(0xFFC00000)),
    (label: 'Merah', color: Color(0xFFFF0000)),
    (label: 'Jingga', color: Color(0xFFFF9900)),
    (label: 'Kuning terang', color: Color(0xFFFFFF00)),
    (label: 'Hijau muda', color: Color(0xFF92D050)),
    (label: 'Hijau terang', color: Color(0xFF00B050)),
    (label: 'Sian', color: Color(0xFF00B0F0)),
    (label: 'Biru terang', color: Color(0xFF0070C0)),
    (label: 'Nila', color: Color(0xFF002060)),
    (label: 'Ungu', color: Color(0xFF7030A0)),
  ];
  static const _brushSizes = <double>[2, 4, 8, 12];
  static const _themeShadeLevels = <double>[0.2, 0.4, 0.6, 0.8, 1];

  final _canvasKey = GlobalKey();
  late List<List<Offset>> _strokes;
  late List<int> _strokeColors;
  late List<double> _strokeWidths;
  int? _activePointer;
  Color _selectedColor = const Color(0xFF000000);
  double _selectedWidth = 4;

  Future<void> _showColorPicker() async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      builder: (sheetContext) => ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.8,
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.sm,
              AppSpacing.page,
              AppSpacing.xl,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Pilih warna', style: AppTextStyles.title),
                const SizedBox(height: AppSpacing.lg),
                Text('Warna tema', style: AppTextStyles.body),
                const SizedBox(height: AppSpacing.sm),
                _buildThemeColorPalette(sheetContext),
                const SizedBox(height: AppSpacing.lg),
                Text('Warna standar', style: AppTextStyles.body),
                const SizedBox(height: AppSpacing.sm),
                _buildColorGrid(_standardColors, sheetContext),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildThemeColorPalette(BuildContext sheetContext) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final option in _themeColors)
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.xs),
              child: Column(
                children: [
                  SizedBox(
                    width: 44,
                    height: 44,
                    child: _buildColorButton(option, sheetContext),
                  ),
                  for (final shade in _themeShadeLevels)
                    SizedBox(
                      width: 44,
                      height: 44,
                      child: _buildColorButton((
                        label: '${option.label} ${(shade * 100).round()}%',
                        color: Color.lerp(Colors.white, option.color, shade)!,
                      ), sheetContext),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildColorGrid(
    List<({String label, Color color})> colors,
    BuildContext sheetContext,
  ) {
    return GridView.count(
      crossAxisCount: 5,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: AppSpacing.sm,
      crossAxisSpacing: AppSpacing.sm,
      children: [
        for (final option in colors) _buildColorButton(option, sheetContext),
      ],
    );
  }

  Future<void> _showBrushSizePicker() async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.sm,
            AppSpacing.page,
            AppSpacing.xl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Ukuran coretan', style: AppTextStyles.title),
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: [
                  for (final size in _brushSizes)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.xs,
                        ),
                        child: _buildBrushSizeOption(size, sheetContext),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBrushSizeOption(double size, BuildContext sheetContext) {
    final isSelected = _selectedWidth == size;
    return Semantics(
      button: true,
      selected: isSelected,
      label: 'Ukuran coretan ${size.toInt()} piksel',
      child: InkWell(
        key: ValueKey('brush-size-${size.toInt()}'),
        borderRadius: BorderRadius.circular(AppSpacing.smallRadius),
        onTap: () {
          setState(() => _selectedWidth = size);
          Navigator.pop(sheetContext);
        },
        child: Container(
          height: 88,
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primarySoft : AppColors.surface,
            border: Border.all(
              color: isSelected ? AppColors.primary : AppColors.line,
            ),
            borderRadius: BorderRadius.circular(AppSpacing.smallRadius),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 36,
                height: size,
                decoration: BoxDecoration(
                  color: AppColors.ink,
                  borderRadius: BorderRadius.circular(size),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                '${size.toInt()} px',
                style: AppTextStyles.caption.copyWith(
                  color: isSelected ? AppColors.primary : AppColors.mutedInk,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    final scratchpad = widget.initialScratchpad;
    _strokes = scratchpad.strokes.map(List<Offset>.of).toList();
    _strokeColors = List<int>.generate(
      _strokes.length,
      (index) => index < scratchpad.strokeColors.length
          ? scratchpad.strokeColors[index]
          : _themeColors.first.color.toARGB32(),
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
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Warna', style: AppTextStyles.caption),
                            const SizedBox(height: AppSpacing.xs),
                            OutlinedButton(
                              key: const ValueKey('open-color-picker'),
                              onPressed: _showColorPicker,
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.sm,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 24,
                                    height: 24,
                                    decoration: BoxDecoration(
                                      color: _selectedColor,
                                      border: Border.all(color: AppColors.line),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  const Expanded(
                                    child: Text(
                                      'Pilih warna',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const Icon(Icons.arrow_drop_down_rounded),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Ukuran coretan',
                              style: AppTextStyles.caption,
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            OutlinedButton(
                              key: const ValueKey('open-brush-size-picker'),
                              onPressed: _showBrushSizePicker,
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.sm,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 28,
                                    height: _selectedWidth,
                                    decoration: BoxDecoration(
                                      color: AppColors.ink,
                                      borderRadius: BorderRadius.circular(
                                        _selectedWidth,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  Expanded(
                                    child: Text('${_selectedWidth.toInt()} px'),
                                  ),
                                  const Icon(Icons.arrow_drop_down_rounded),
                                ],
                              ),
                            ),
                          ],
                        ),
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
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final portraitWidth =
                        constraints.maxWidth < constraints.maxHeight * 0.72
                        ? constraints.maxWidth
                        : constraints.maxHeight * 0.72;
                    return Center(
                      child: SizedBox(
                        width: portraitWidth,
                        height: constraints.maxHeight,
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
                    );
                  },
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

  Widget _buildColorButton(
    ({String label, Color color}) option,
    BuildContext sheetContext,
  ) {
    final isSelected = _selectedColor == option.color;
    return Semantics(
      button: true,
      selected: isSelected,
      label: 'Warna ${option.label}',
      child: Tooltip(
        message: 'Warna ${option.label}',
        child: InkWell(
          borderRadius: BorderRadius.circular(4),
          onTap: () {
            setState(() => _selectedColor = option.color);
            Navigator.pop(sheetContext);
          },
          child: Padding(
            padding: const EdgeInsets.all(2),
            child: Container(
              decoration: BoxDecoration(
                color: option.color,
                borderRadius: BorderRadius.circular(4),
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
      ),
    );
  }
}
