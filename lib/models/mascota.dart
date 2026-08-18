enum NivelEvolucion {
  bronce(1, 'Bronce', 'Forma Inicial', '🥉', 0, 60),
  plata(2, 'Plata', 'Forma Ágil', '🥈', 60, 120),
  oro(3, 'Oro', 'Forma Fuerte', '🏆', 120, 200),
  platino(4, 'Platino', 'Forma Mística', '💎', 200, 280),
  diamante(5, 'Diamante', 'Forma Suprema', '👑', 280, 999999);

  const NivelEvolucion(
    this.etapa,
    this.nombreNivel,
    this.tituloForma,
    this.iconoNivel,
    this.puntosMinimos,
    this.puntosMaximos,
  );

  final int etapa;
  final String nombreNivel;
  final String tituloForma;
  final String iconoNivel;
  final int puntosMinimos;
  final int puntosMaximos;

  static NivelEvolucion desdeNivelNombre(String nombre) {
    for (final nivel in NivelEvolucion.values) {
      if (nivel.nombreNivel.toLowerCase() == nombre.toLowerCase()) {
        return nivel;
      }
    }
    return NivelEvolucion.bronce;
  }
}

class EvolucionInfo {
  const EvolucionInfo({
    required this.nivel,
    required this.nombreEtapa,
    required this.emojiPlaceholder,
    required this.descripcion,
  });

  final NivelEvolucion nivel;
  final String nombreEtapa;
  final String emojiPlaceholder;
  final String descripcion;

  String rutaAsset(String mascotaId) =>
      'assets/mascotas/$mascotaId/${nivel.nombreNivel.toLowerCase()}.png';
}

class MascotaDefinicion {
  const MascotaDefinicion({
    required this.id,
    required this.nombre,
    required this.descripcionCorta,
    required this.colorHex,
    required this.emojiBase,
    required this.evoluciones,
  });

  final String id;
  final String nombre;
  final String descripcionCorta;
  final int colorHex;
  final String emojiBase;
  final Map<NivelEvolucion, EvolucionInfo> evoluciones;

  EvolucionInfo evolucionPara(NivelEvolucion nivel) {
    return evoluciones[nivel] ?? evoluciones[NivelEvolucion.bronce]!;
  }
}

class CatalogoMascotas {
  static const idDragon = 'dragon';
  static const idGato = 'gato';
  static const idPerro = 'perro';
  static const idRobot = 'robot';
  static const idCapibara = 'capibara';

  static const List<MascotaDefinicion> todas = [
    MascotaDefinicion(
      id: idDragon,
      nombre: 'Dragón',
      descripcionCorta: 'Valiente y lleno de energía mágica.',
      colorHex: 0xFFE53935, // Rojo fuego
      emojiBase: '🐉',
      evoluciones: {
        NivelEvolucion.bronce: EvolucionInfo(
          nivel: NivelEvolucion.bronce,
          nombreEtapa: 'Dragoncito Bebé',
          emojiPlaceholder: '🥚 🐲',
          descripcion: 'Un pequeño dragón curioso que recién aprende a volar.',
        ),
        NivelEvolucion.plata: EvolucionInfo(
          nivel: NivelEvolucion.plata,
          nombreEtapa: 'Dragón Ágil',
          emojiPlaceholder: '🔥 🐲',
          descripcion: 'Vuela más rápido y lanza pequeñas chispas de colores.',
        ),
        NivelEvolucion.oro: EvolucionInfo(
          nivel: NivelEvolucion.oro,
          nombreEtapa: 'Dragón Guardián',
          emojiPlaceholder: '🛡️ 🐲',
          descripcion: 'Fuerte, protector y con grandes alas doradas.',
        ),
        NivelEvolucion.platino: EvolucionInfo(
          nivel: NivelEvolucion.platino,
          nombreEtapa: 'Dragón Místico',
          emojiPlaceholder: '✨ 🐉',
          descripcion: 'Domina los cielos con su aura luminosa y mágica.',
        ),
        NivelEvolucion.diamante: EvolucionInfo(
          nivel: NivelEvolucion.diamante,
          nombreEtapa: 'Dragón Supremo',
          emojiPlaceholder: '👑 🐉 ⚡',
          descripcion: '¡El dragón legendario más poderoso del universo!',
        ),
      },
    ),
    MascotaDefinicion(
      id: idGato,
      nombre: 'Gato',
      descripcionCorta: 'Curioso, ágil y muy juguetón.',
      colorHex: 0xFF8E24AA, // Violeta elegante
      emojiBase: '🐱',
      evoluciones: {
        NivelEvolucion.bronce: EvolucionInfo(
          nivel: NivelEvolucion.bronce,
          nombreEtapa: 'Gatito Tierno',
          emojiPlaceholder: '🧶 🐱',
          descripcion: 'Un minino travieso al que le encanta jugar con ovillos.',
        ),
        NivelEvolucion.plata: EvolucionInfo(
          nivel: NivelEvolucion.plata,
          nombreEtapa: 'Gato Saltarín',
          emojiPlaceholder: '🐾 🐱',
          descripcion: 'Da grandes saltos y atrapa cualquier cosa en el aire.',
        ),
        NivelEvolucion.oro: EvolucionInfo(
          nivel: NivelEvolucion.oro,
          nombreEtapa: 'Gato Noble',
          emojiPlaceholder: '🌟 🐱',
          descripcion: 'Elegante y veloz con un pelaje dorado y brillante.',
        ),
        NivelEvolucion.platino: EvolucionInfo(
          nivel: NivelEvolucion.platino,
          nombreEtapa: 'Gato Cósmico',
          emojiPlaceholder: '🌌 😸',
          descripcion: 'Capaz de flotar entre estrellas y nebulosas suaves.',
        ),
        NivelEvolucion.diamante: EvolucionInfo(
          nivel: NivelEvolucion.diamante,
          nombreEtapa: 'Gato Leyenda',
          emojiPlaceholder: '👑 🐈 💎',
          descripcion: '¡El felino definitivo con sabiduría infinita!',
        ),
      },
    ),
    MascotaDefinicion(
      id: idPerro,
      nombre: 'Perro',
      descripcionCorta: 'Leal, alegre y el mejor amigo.',
      colorHex: 0xFFFB8C00, // Naranja cálido
      emojiBase: '🐶',
      evoluciones: {
        NivelEvolucion.bronce: EvolucionInfo(
          nivel: NivelEvolucion.bronce,
          nombreEtapa: 'Perrito Alegre',
          emojiPlaceholder: '🦴 🐶',
          descripcion: 'Un cachorro simpático que mueve la cola sin parar.',
        ),
        NivelEvolucion.plata: EvolucionInfo(
          nivel: NivelEvolucion.plata,
          nombreEtapa: 'Perro Rastreador',
          emojiPlaceholder: '🎾 🐶',
          descripcion: 'Siempre encuentra juguetes y corre a gran velocidad.',
        ),
        NivelEvolucion.oro: EvolucionInfo(
          nivel: NivelEvolucion.oro,
          nombreEtapa: 'Perro Campeón',
          emojiPlaceholder: '🏆 🐕',
          descripcion: 'Fuerte, inteligente y listo para cualquier aventura.',
        ),
        NivelEvolucion.platino: EvolucionInfo(
          nivel: NivelEvolucion.platino,
          nombreEtapa: 'Perro Héroe',
          emojiPlaceholder: '🦸 🐕',
          descripcion: 'Un guardián con capa brillante que ayuda a todos.',
        ),
        NivelEvolucion.diamante: EvolucionInfo(
          nivel: NivelEvolucion.diamante,
          nombreEtapa: 'Perro Supremo',
          emojiPlaceholder: '👑 🐕 💎',
          descripcion: '¡El compañero legendario más fiel del mundo!',
        ),
      },
    ),
    MascotaDefinicion(
      id: idRobot,
      nombre: 'Robot',
      descripcionCorta: 'Inteligente, futurista y creativo.',
      colorHex: 0xFF0288D1, // Azul tecnológico
      emojiBase: '🤖',
      evoluciones: {
        NivelEvolucion.bronce: EvolucionInfo(
          nivel: NivelEvolucion.bronce,
          nombreEtapa: 'Bot Explorador',
          emojiPlaceholder: '⚙️ 🤖',
          descripcion: 'Un robot pequeño que analiza colores y formas.',
        ),
        NivelEvolucion.plata: EvolucionInfo(
          nivel: NivelEvolucion.plata,
          nombreEtapa: 'Robot Artista',
          emojiPlaceholder: '💡 🤖',
          descripcion: 'Equipado con luces de neón y propulsores turbo.',
        ),
        NivelEvolucion.oro: EvolucionInfo(
          nivel: NivelEvolucion.oro,
          nombreEtapa: 'Mecha Dorado',
          emojiPlaceholder: '⚡ 🤖',
          descripcion: 'Armadura reforzada y circuitos de alta potencia.',
        ),
        NivelEvolucion.platino: EvolucionInfo(
          nivel: NivelEvolucion.platino,
          nombreEtapa: 'Ciborg Cuántico',
          emojiPlaceholder: '🛸 🤖',
          descripcion: 'Proyecta hologramas 3D y viaja a través del tiempo.',
        ),
        NivelEvolucion.diamante: EvolucionInfo(
          nivel: NivelEvolucion.diamante,
          nombreEtapa: 'Robot Supremo',
          emojiPlaceholder: '👑 🤖 💎',
          descripcion: '¡La máquina de arte más avanzada del universo!',
        ),
      },
    ),
    MascotaDefinicion(
      id: idCapibara,
      nombre: 'Capibara',
      descripcionCorta: 'Tranquilo, tierno y amigo de todos.',
      colorHex: 0xFF6D4C41, // Marrón cálido
      emojiBase: '🦫',
      evoluciones: {
        NivelEvolucion.bronce: EvolucionInfo(
          nivel: NivelEvolucion.bronce,
          nombreEtapa: 'Capibarita Zen',
          emojiPlaceholder: '🌿 🦫',
          descripcion: 'Relajado en la laguna con una pequeña hojita verde.',
        ),
        NivelEvolucion.plata: EvolucionInfo(
          nivel: NivelEvolucion.plata,
          nombreEtapa: 'Capibara Andariego',
          emojiPlaceholder: '🍊 🦫',
          descripcion: 'Lleva una naranja en la cabeza y hace amigos por doquier.',
        ),
        NivelEvolucion.oro: EvolucionInfo(
          nivel: NivelEvolucion.oro,
          nombreEtapa: 'Capibara Sabio',
          emojiPlaceholder: '👓 🦫',
          descripcion: 'El rey de la calma con un sombrero dorado.',
        ),
        NivelEvolucion.platino: EvolucionInfo(
          nivel: NivelEvolucion.platino,
          nombreEtapa: 'Capibara Místico',
          emojiPlaceholder: '🌸 🦫',
          descripcion: 'Rodeado de flores mágicas y serenidad luminosa.',
        ),
        NivelEvolucion.diamante: EvolucionInfo(
          nivel: NivelEvolucion.diamante,
          nombreEtapa: 'Capibara Supremo',
          emojiPlaceholder: '👑 🦫 💎',
          descripcion: '¡El ser más tierno, pacífico y legendario!',
        ),
      },
    ),
  ];

  static MascotaDefinicion? porId(String id) {
    for (final m in todas) {
      if (m.id == id) return m;
    }
    return null;
  }
}
