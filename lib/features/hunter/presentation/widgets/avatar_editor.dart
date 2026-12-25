import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/choice_tile.dart';
import '../../../../core/widgets/segments.dart';
import '../../../../core/widgets/whole_words.dart';
import '../../domain/avatar.dart';
import 'avatar_view.dart';

enum _Part {
  face('Rosto', _head),
  hair('Cabelo', _all),
  eyes('Olhos', Rect.fromLTWH(332, 214, 360, 360)),
  mouth('Boca', Rect.fromLTWH(372, 430, 280, 280)),
  beard('Barba', _head),
  outfit('Roupa', _all),
  extra('Extras', _head);

  const _Part(this.label, this.zoom);
  final String label;

  /// O que a miniatura mostra de perto.
  final Rect zoom;

  static const _all = Rect.fromLTWH(0, 0, 1024, 1024);
  static const _head = Rect.fromLTWH(212, 140, 600, 600);
}

/// Monta o avatar peça por peça.
class AvatarEditor extends StatefulWidget {
  const AvatarEditor({
    super.key,
    required this.avatar,
    required this.onChanged,
  });

  final Avatar avatar;
  final ValueChanged<Avatar> onChanged;

  @override
  State<AvatarEditor> createState() => _AvatarEditorState();
}

class _AvatarEditorState extends State<AvatarEditor> {
  _Part _part = _Part.hair;

  @override
  Widget build(BuildContext context) {
    final avatar = widget.avatar;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Segments(
          labels: [for (final body in BodyType.values) body.label],
          selected: avatar.body.index,
          onChanged: _changeBody,
        ),
        const SizedBox(height: 14),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final part in _Part.values)
                if (part != _Part.beard || avatar.body == BodyType.male)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceTile(
                      selected: part == _part,
                      onTap: () => setState(() => _part = part),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Center(
                        widthFactor: 1,
                        child: Text(
                          part.label,
                          style: Theme.of(context).textTheme.labelLarge,
                        ),
                      ),
                    ),
                  ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        ...switch (_part) {
          _Part.face => [
            _options(
              FaceShape.values,
              avatar.face,
              (v) => v.label,
              (v) => avatar.copyWith(face: v),
            ),
            _colors(
              'Tom de pele',
              Avatar.skins,
              avatar.skin,
              (i) => avatar.copyWith(skin: i),
            ),
          ],
          _Part.hair => [
            _options(
              HairStyle.values,
              avatar.hair,
              (v) => v.label,
              (v) => avatar.copyWith(hair: v),
            ),
            _colors(
              'Cor do cabelo',
              Avatar.hairColors,
              avatar.hairColor,
              (i) => avatar.copyWith(hairColor: i),
            ),
          ],
          _Part.eyes => [
            _options(
              EyeStyle.values,
              avatar.eyes,
              (v) => v.label,
              (v) => avatar.copyWith(eyes: v),
            ),
            _colors(
              'Cor dos olhos',
              Avatar.eyeColors,
              avatar.eyeColor,
              (i) => avatar.copyWith(eyeColor: i),
            ),
          ],
          _Part.mouth => [
            _options(
              MouthStyle.values,
              avatar.mouth,
              (v) => v.label,
              (v) => avatar.copyWith(mouth: v),
            ),
          ],
          _Part.outfit => [
            _options(
              Outfit.values,
              avatar.outfit,
              (v) => v.label,
              (v) => avatar.copyWith(outfit: v),
            ),
          ],
          _Part.beard => [
            _options(
              Beard.values,
              avatar.beard,
              (v) => v.label,
              (v) => avatar.copyWith(beard: v),
            ),
          ],
          _Part.extra => [
            _options(
              Extra.values,
              avatar.extra,
              (v) => v.label,
              (v) => avatar.copyWith(extra: v),
            ),
          ],
        },
      ],
    );
  }

  void _changeBody(int index) {
    final body = BodyType.values[index];
    // A aba da barba some no corpo feminino.
    if (body == BodyType.female && _part == _Part.beard) {
      setState(() => _part = _Part.hair);
    }
    widget.onChanged(widget.avatar.copyWith(body: body));
  }

  /// Miniaturas do próprio avatar com cada opção.
  Widget _options<T>(
    List<T> values,
    T selected,
    String Function(T) label,
    Avatar Function(T) apply,
  ) => SingleChildScrollView(
    // Cada parte começa do início da fila.
    key: ValueKey(_part),
    scrollDirection: Axis.horizontal,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final value in values)
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: Semantics(
              button: true,
              selected: value == selected,
              label: label(value),
              excludeSemantics: true,
              child: GestureDetector(
                onTap: () => widget.onChanged(apply(value)),
                child: SizedBox(
                  width: 92,
                  child: Column(
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: value == selected
                                ? AppColors.ice
                                : AppColors.line,
                            width: value == selected ? 3 : 1,
                          ),
                        ),
                        padding: EdgeInsets.all(value == selected ? 3 : 5),
                        child: AvatarView(
                          avatar: apply(value),
                          size: 80,
                          zoom: _part.zoom,
                          radius: 11,
                        ),
                      ),
                      const SizedBox(height: 6),
                      WholeWords(
                        child: Text(
                          label(value),
                          textAlign: TextAlign.center,
                          style: Theme.of(
                            context,
                          ).textTheme.labelLarge?.copyWith(fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );

  Widget _colors(
    String title,
    List<int> palette,
    int selected,
    Avatar Function(int) apply,
  ) => Padding(
    padding: const EdgeInsets.only(top: 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontSize: 14),
        ),
        const SizedBox(height: 4),
        Wrap(
          children: [
            for (final (i, color) in palette.indexed)
              Semantics(
                button: true,
                selected: i == selected,
                label: '$title ${i + 1}',
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => widget.onChanged(apply(i)),
                  child: SizedBox.square(
                    dimension: 48,
                    child: Center(
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: Color(color),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: i == selected
                                ? AppColors.ice
                                : AppColors.line,
                            width: i == selected ? 4 : 1,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    ),
  );
}
