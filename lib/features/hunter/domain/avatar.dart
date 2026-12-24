enum BodyType {
  male('Masculino'),
  female('Feminino');

  const BodyType(this.label);
  final String label;
}

enum FaceShape {
  oval('Oval'),
  square('Quadrado'),
  sharp('Fino'),
  round('Redondo');

  const FaceShape(this.label);
  final String label;
}

enum HairStyle {
  spiky('Repicado'),
  swept('De lado'),
  undercut('Topete'),
  buzz('Raspado'),
  curly('Cacheado'),
  afro('Black power'),
  bob('Chanel'),
  long('Longo'),
  ponytail('Rabo de cavalo'),
  braid('Trança'),
  bun('Coque'),
  wavy('Ondulado'),
  bald('Careca');

  const HairStyle(this.label);
  final String label;
}

enum EyeStyle {
  steady('Firme'),
  calm('Sereno'),
  bright('Aberto'),
  narrow('Estreito');

  const EyeStyle(this.label);
  final String label;
}

enum MouthStyle {
  serious('Séria'),
  neutral('Neutra'),
  smile('Sorriso'),
  full('Cheia');

  const MouthStyle(this.label);
  final String label;
}

enum Beard {
  none('Sem barba'),
  stubble('Por fazer'),
  goatee('Cavanhaque'),
  full('Cheia');

  const Beard(this.label);
  final String label;
}

enum Extra {
  none('Nenhum'),
  glasses('Óculos'),
  scar('Cicatriz'),
  earring('Brinco');

  const Extra(this.label);
  final String label;
}

enum Outfit {
  jacket('Jaqueta'),
  tank('Regata'),
  hoodie('Moletom'),
  cloak('Manto'),
  armor('Armadura');

  const Outfit(this.label);
  final String label;
}

/// Aparência do Caçador. As cores são posições nas paletas abaixo.
class Avatar {
  const Avatar({
    this.body = BodyType.male,
    this.face = FaceShape.oval,
    this.skin = 3,
    this.hair = HairStyle.spiky,
    this.hairColor = 0,
    this.eyes = EyeStyle.steady,
    this.eyeColor = 0,
    this.mouth = MouthStyle.serious,
    this.beard = Beard.none,
    this.extra = Extra.none,
    this.outfit = Outfit.jacket,
  });

  factory Avatar.fromJson(Map<String, Object?> json) {
    T byName<T extends Enum>(List<T> values, String key) => values.firstWhere(
      (value) => value.name == json[key],
      orElse: () => values.first,
    );
    int color(String key, List<int> palette) => switch (json[key]) {
      final int value when value >= 0 && value < palette.length => value,
      _ => 0,
    };
    return Avatar(
      body: byName(BodyType.values, 'body'),
      face: byName(FaceShape.values, 'face'),
      skin: color('skin', skins),
      hair: byName(HairStyle.values, 'hair'),
      hairColor: color('hairColor', hairColors),
      eyes: byName(EyeStyle.values, 'eyes'),
      eyeColor: color('eyeColor', eyeColors),
      mouth: byName(MouthStyle.values, 'mouth'),
      beard: byName(Beard.values, 'beard'),
      extra: byName(Extra.values, 'extra'),
      outfit: byName(Outfit.values, 'outfit'),
    );
  }

  /// Da mais clara à mais escura.
  static const skins = [
    0xFFFBE3D2,
    0xFFF3CDB0,
    0xFFE6B48F,
    0xFFD39A70,
    0xFFB97C52,
    0xFF97603C,
    0xFF74452B,
    0xFF52301F,
  ];

  /// As primeiras são naturais; as últimas, de Caçador.
  static const hairColors = [
    0xFF1B1D26,
    0xFF3B261C,
    0xFF6E4527,
    0xFFA9743A,
    0xFFDDB866,
    0xFFA8401F,
    0xFFA9AFBC,
    0xFFEDF1F8,
    0xFF2FA9E0,
    0xFFD23A4A,
    0xFF7C5BE0,
  ];

  /// Quantas cores de [hairColors] a leitura do rosto pode escolher.
  static const naturalHairColors = 8;

  static const eyeColors = [
    0xFF5A3520,
    0xFF9A6A2C,
    0xFF3F8F57,
    0xFF3E7FC4,
    0xFF7F8CA3,
    0xFF3FD8FF,
    0xFFFFB52E,
    0xFFE0405A,
  ];

  final BodyType body;
  final FaceShape face;
  final int skin;
  final HairStyle hair;
  final int hairColor;
  final EyeStyle eyes;
  final int eyeColor;
  final MouthStyle mouth;
  final Beard beard;
  final Extra extra;
  final Outfit outfit;

  /// A barba só existe no rosto masculino. A escolha fica guardada para quem
  /// trocar de corpo e voltar.
  bool get hasBeard => body == BodyType.male && beard != Beard.none;

  Avatar copyWith({
    BodyType? body,
    FaceShape? face,
    int? skin,
    HairStyle? hair,
    int? hairColor,
    EyeStyle? eyes,
    int? eyeColor,
    MouthStyle? mouth,
    Beard? beard,
    Extra? extra,
    Outfit? outfit,
  }) => Avatar(
    body: body ?? this.body,
    face: face ?? this.face,
    skin: skin ?? this.skin,
    hair: hair ?? this.hair,
    hairColor: hairColor ?? this.hairColor,
    eyes: eyes ?? this.eyes,
    eyeColor: eyeColor ?? this.eyeColor,
    mouth: mouth ?? this.mouth,
    beard: beard ?? this.beard,
    extra: extra ?? this.extra,
    outfit: outfit ?? this.outfit,
  );

  Map<String, Object?> toJson() => {
    'body': body.name,
    'face': face.name,
    'skin': skin,
    'hair': hair.name,
    'hairColor': hairColor,
    'eyes': eyes.name,
    'eyeColor': eyeColor,
    'mouth': mouth.name,
    'beard': beard.name,
    'extra': extra.name,
    'outfit': outfit.name,
  };

  @override
  bool operator ==(Object other) =>
      other is Avatar &&
      other.body == body &&
      other.face == face &&
      other.skin == skin &&
      other.hair == hair &&
      other.hairColor == hairColor &&
      other.eyes == eyes &&
      other.eyeColor == eyeColor &&
      other.mouth == mouth &&
      other.beard == beard &&
      other.extra == extra &&
      other.outfit == outfit;

  @override
  int get hashCode => Object.hash(
    body,
    face,
    skin,
    hair,
    hairColor,
    eyes,
    eyeColor,
    mouth,
    beard,
    extra,
    outfit,
  );
}
