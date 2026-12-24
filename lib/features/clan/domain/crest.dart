import 'dart:math';

/// Forma do escudo. A ordem vai para o servidor: só acrescente no fim.
enum CrestShape {
  heater('Clássico'),
  round('Redondo'),
  scalloped('Torneio'),
  kite('Gota'),
  hexagon('Hexágono'),
  iberian('Ibérico'),
  blade('Lâmina'),
  banner('Estandarte');

  const CrestShape(this.label);
  final String label;
}

/// Como as duas cores dividem o campo. Só acrescente no fim.
enum CrestField {
  plain('Liso'),
  pale('Partido'),
  fess('Cortado'),
  bend('Faixa'),
  chevron('Chevron'),
  quarterly('Quarteado'),
  bolt('Raio'),
  rays('Sol');

  const CrestField(this.label);
  final String label;
}

/// Figura no centro do escudo. Só acrescente no fim.
enum CrestSymbol {
  sword('Espada'),
  swords('Espadas'),
  axe('Machado'),
  hammer('Martelo'),
  wolf('Lobo'),
  dragon('Dragão'),
  raven('Corvo'),
  skull('Caveira'),
  crown('Coroa'),
  tower('Torre'),
  portal('Portal'),
  rune('Runa'),
  flame('Chama'),
  bolt('Raio'),
  moon('Lua'),
  fist('Punho'),
  wing('Asa'),
  eye('Olho'),
  mountain('Montanha'),
  tree('Árvore');

  const CrestSymbol(this.label);
  final String label;
}

/// Metal da borda. Só acrescente no fim.
enum CrestFrame {
  steel('Aço'),
  gold('Ouro'),
  ice('Gelo'),
  thorns('Espinhos');

  const CrestFrame(this.label);
  final String label;
}

/// Paleta do brasão. Só acrescente no fim.
enum CrestColor {
  silver('Prata', 0xFFE3EAF6),
  gold('Ouro', 0xFFFFC93C),
  orange('Laranja', 0xFFFF7424),
  crimson('Carmim', 0xFFC9243A),
  rose('Rosa', 0xFFFF7FA6),
  violet('Violeta', 0xFF7A48E0),
  navy('Marinho', 0xFF1D3263),
  blue('Azul', 0xFF2563D9),
  ice('Gelo', 0xFF4FDBFF),
  jade('Jade', 0xFF3BE0A4),
  forest('Floresta', 0xFF146B45),
  coal('Carvão', 0xFF272C3B);

  const CrestColor(this.label, this.argb);
  final String label;
  final int argb;

  /// Brilho de 0 a 1, na fórmula de contraste da WCAG.
  double get luminance {
    double channel(int shift) {
      final value = ((argb >> shift) & 0xFF) / 255;
      return value <= 0.03928
          ? value / 12.92
          : pow((value + 0.055) / 1.055, 2.4).toDouble();
    }

    return 0.2126 * channel(16) + 0.7152 * channel(8) + 0.0722 * channel(0);
  }

  /// De 1 (iguais) a 21 (preto no branco).
  double contrast(CrestColor other) {
    final a = luminance, b = other.luminance;
    return (max(a, b) + 0.05) / (min(a, b) + 0.05);
  }
}

/// O brasão do clã: peças e cores escolhidas pelo líder.
class Crest {
  const Crest({
    this.shape = CrestShape.heater,
    this.field = CrestField.pale,
    this.symbol = CrestSymbol.sword,
    this.frame = CrestFrame.steel,
    this.colorA = CrestColor.blue,
    this.colorB = CrestColor.navy,
    this.colorC = CrestColor.silver,
  });

  /// O que este app não conhece, ou veio quebrado, cai na peça padrão.
  factory Crest.fromJson(Object? json) {
    const base = Crest();
    final map = json is Map ? json : const <Object?, Object?>{};
    T read<T>(String key, List<T> values, T fallback) {
      final value = map[key];
      return value is int && value >= 0 && value < values.length
          ? values[value]
          : fallback;
    }

    return Crest(
      shape: read('shape', CrestShape.values, base.shape),
      field: read('field', CrestField.values, base.field),
      symbol: read('symbol', CrestSymbol.values, base.symbol),
      frame: read('frame', CrestFrame.values, base.frame),
      colorA: read('colorA', CrestColor.values, base.colorA),
      colorB: read('colorB', CrestColor.values, base.colorB),
      colorC: read('colorC', CrestColor.values, base.colorC),
    );
  }

  /// Sorteia um brasão com o símbolo sempre destacado do campo.
  factory Crest.random(Random random) {
    T pick<T>(List<T> values) => values[random.nextInt(values.length)];
    // O símbolo vem primeiro: as cores do campo é que se ajustam a ele.
    final colorC = pick(CrestColor.values);
    final behind = [
      for (final color in CrestColor.values)
        if (color.contrast(colorC) >= minContrast) color,
    ]..shuffle(random);
    return Crest(
      shape: pick(CrestShape.values),
      field: pick(CrestField.values),
      symbol: pick(CrestSymbol.values),
      frame: pick(CrestFrame.values),
      colorA: behind[0],
      colorB: behind[1],
      colorC: colorC,
    );
  }

  // Quantas opções há de cada peça: no json, vale de 0 até a contagem menos 1.
  static const shapeCount = 8;
  static const fieldCount = 8;
  static const symbolCount = 20;
  static const frameCount = 4;
  static const colorCount = 12;

  /// Contraste mínimo do sorteio entre o símbolo e as cores do campo.
  static const minContrast = 2.4;

  final CrestShape shape;
  final CrestField field;
  final CrestSymbol symbol;
  final CrestFrame frame;

  /// Cor do campo.
  final CrestColor colorA;

  /// Segunda cor do campo; o campo liso não usa.
  final CrestColor colorB;

  /// Cor do símbolo.
  final CrestColor colorC;

  /// Para o leitor de tela.
  String get description =>
      'Brasão com ${symbol.label.toLowerCase()}, cor '
      '${colorC.label.toLowerCase()}, em campo '
      '${field.label.toLowerCase()} ${colorA.label.toLowerCase()}'
      '${field == CrestField.plain ? '' : ' e ${colorB.label.toLowerCase()}'}';

  Crest copyWith({
    CrestShape? shape,
    CrestField? field,
    CrestSymbol? symbol,
    CrestFrame? frame,
    CrestColor? colorA,
    CrestColor? colorB,
    CrestColor? colorC,
  }) => Crest(
    shape: shape ?? this.shape,
    field: field ?? this.field,
    symbol: symbol ?? this.symbol,
    frame: frame ?? this.frame,
    colorA: colorA ?? this.colorA,
    colorB: colorB ?? this.colorB,
    colorC: colorC ?? this.colorC,
  );

  Map<String, int> toJson() => {
    'shape': shape.index,
    'field': field.index,
    'symbol': symbol.index,
    'frame': frame.index,
    'colorA': colorA.index,
    'colorB': colorB.index,
    'colorC': colorC.index,
  };

  @override
  bool operator ==(Object other) =>
      other is Crest &&
      other.shape == shape &&
      other.field == field &&
      other.symbol == symbol &&
      other.frame == frame &&
      other.colorA == colorA &&
      other.colorB == colorB &&
      other.colorC == colorC;

  @override
  int get hashCode =>
      Object.hash(shape, field, symbol, frame, colorA, colorB, colorC);
}
