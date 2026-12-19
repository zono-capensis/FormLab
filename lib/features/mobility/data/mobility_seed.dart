import '../domain/mobility_routine.dart';

/// Seed inicial con 5 micro-rutinas guiadas (5–8 min) en español para salud
/// postural frente al PC y preparación articular para el gimnasio.
const List<MobilityRoutine> initialMobilitySeed = <MobilityRoutine>[
  MobilityRoutine(
    id: 'desk_neck_traps',
    name: 'Pausa activa: cuello y trapecios',
    category: MobilityCategory.neckBack,
    estimatedMinutes: 5,
    description:
        'Descarga tensión cervical y hombros adelantados tras bloques largos frente al monitor.',
    steps: <MobilityStep>[
      MobilityStep(
        routineId: 'desk_neck_traps',
        orderIndex: 0,
        title: 'Retracciones cervicales (chin tucks)',
        instruction:
            'Siéntate erguido, lleva suavemente el mentón hacia atrás creando doble papada sin inclinar la cabeza. Mantén 3s y suelta.',
        durationSeconds: 45,
      ),
      MobilityStep(
        routineId: 'desk_neck_traps',
        orderIndex: 1,
        title: 'Inclinación lateral de cuello',
        instruction:
            'Acerca la oreja al hombro mientras bajas el hombro contrario hacia el suelo. Respira lento sin forzar con la mano.',
        durationSeconds: 60,
        sideAware: true,
      ),
      MobilityStep(
        routineId: 'desk_neck_traps',
        orderIndex: 2,
        title: 'Círculos lentos de hombros atrás',
        instruction:
            'Eleva hombros hacia orejas, llévalos atrás juntando escápulas y bájalos despacio liberando tensión.',
        durationSeconds: 45,
      ),
      MobilityStep(
        routineId: 'desk_neck_traps',
        orderIndex: 3,
        title: 'Estiramiento de elevador de la escápula',
        instruction:
            'Gira la cabeza 45° hacia un lado y mira suavemente hacia tu axila manteniendo la espalda recta.',
        durationSeconds: 60,
        sideAware: true,
      ),
      MobilityStep(
        routineId: 'desk_neck_traps',
        orderIndex: 4,
        title: 'Apertura pectoral en marco o pared',
        instruction:
            'Apoya antebrazo o manos atrás abriendo el esternón y tomando 5 respiraciones profundas hacia las costillas.',
        durationSeconds: 60,
      ),
    ],
  ),
  MobilityRoutine(
    id: 'lumbar_decompression',
    name: 'Descarga de espalda baja y lumbar',
    category: MobilityCategory.neckBack,
    estimatedMinutes: 7,
    description:
        'Alivia rigidez lumbar por sedentarismo o carga axial con movilidad torácica y descompresión suave.',
    steps: <MobilityStep>[
      MobilityStep(
        routineId: 'lumbar_decompression',
        orderIndex: 0,
        title: 'Gato–Vaca controlado',
        instruction:
            'En cuadrupedia, alterna arqueo suave al inhalar y redondeo de toda la columna al exhalar lentamente.',
        durationSeconds: 60,
      ),
      MobilityStep(
        routineId: 'lumbar_decompression',
        orderIndex: 1,
        title: 'Postura del niño con alcance lateral',
        instruction:
            'Lleva glúteos hacia talones, estira brazos al frente y camina las manos suavemente hacia un lado y luego al otro.',
        durationSeconds: 90,
        sideAware: true,
      ),
      MobilityStep(
        routineId: 'lumbar_decompression',
        orderIndex: 2,
        title: 'Rotación torácica en libro abierto',
        instruction:
            'Tumbado de lado con rodillas flexionadas a 90°, abre el brazo superior hacia atrás siguiendo la mano con la mirada.',
        durationSeconds: 90,
        sideAware: true,
      ),
      MobilityStep(
        routineId: 'lumbar_decompression',
        orderIndex: 3,
        title: 'Rodillas al pecho con balanceo suave',
        instruction:
            'Boca arriba, abraza ambas rodillas y realiza círculos lentos masajeando la zona sacrolumbar contra el suelo.',
        durationSeconds: 60,
      ),
      MobilityStep(
        routineId: 'lumbar_decompression',
        orderIndex: 4,
        title: 'Respiración diafragmática 90/90',
        instruction:
            'Apoya gemelos sobre una silla o banco, inhala por la nariz expandiendo costillas y exhala largo relajando la lumbar.',
        durationSeconds: 90,
      ),
    ],
  ),
  MobilityRoutine(
    id: 'hips_flexors_mobility',
    name: 'Movilidad de cadera y flexores',
    category: MobilityCategory.hips,
    estimatedMinutes: 6,
    description:
        'Libera flexores acortados por estar sentado y mejora la profundidad de sentadilla y bisagra.',
    steps: <MobilityStep>[
      MobilityStep(
        routineId: 'hips_flexors_mobility',
        orderIndex: 0,
        title: 'Estiramiento de psoas de rodilla',
        instruction:
            'En posición de caballero, aprieta el glúteo de la pierna trasera haciendo retroversión pélvica sin arquear la lumbar.',
        durationSeconds: 90,
        sideAware: true,
      ),
      MobilityStep(
        routineId: 'hips_flexors_mobility',
        orderIndex: 1,
        title: 'Transiciones de cadera 90/90',
        instruction:
            'Sentado con ambas rodillas a 90°, rota suavemente las caderas de un lado a otro manteniendo el pecho alto.',
        durationSeconds: 75,
      ),
      MobilityStep(
        routineId: 'hips_flexors_mobility',
        orderIndex: 2,
        title: 'Estiramiento del mejor del mundo',
        instruction:
            'Desde zancada larga, apoya la mano contraria en el suelo y rota el brazo interno hacia el techo abriendo el pecho.',
        durationSeconds: 90,
        sideAware: true,
      ),
      MobilityStep(
        routineId: 'hips_flexors_mobility',
        orderIndex: 3,
        title: 'Sentadilla profunda asistida (pry squat)',
        instruction:
            'Baja a sentadilla profunda sujetándote de un soporte si hace falta y empuja suavemente rodillas hacia fuera con los codos.',
        durationSeconds: 60,
      ),
    ],
  ),
  MobilityRoutine(
    id: 'wrists_forearms_care',
    name: 'Salud de muñecas y antebrazos',
    category: MobilityCategory.wrists,
    estimatedMinutes: 5,
    description:
        'Reduce fatiga por teclado/ratón y prepara las articulaciones de muñeca para press y flexiones.',
    steps: <MobilityStep>[
      MobilityStep(
        routineId: 'wrists_forearms_care',
        orderIndex: 0,
        title: 'Círculos completos de muñecas',
        instruction:
            'Entrelaza los dedos o cierra puños suaves y dibuja círculos amplios y lentos en ambas direcciones.',
        durationSeconds: 45,
      ),
      MobilityStep(
        routineId: 'wrists_forearms_care',
        orderIndex: 1,
        title: 'Estiramiento de flexores de muñeca',
        instruction:
            'Extiende un brazo al frente con la palma hacia fuera y lleva suavemente los dedos hacia ti sin bloquear el hombro.',
        durationSeconds: 60,
        sideAware: true,
      ),
      MobilityStep(
        routineId: 'wrists_forearms_care',
        orderIndex: 2,
        title: 'Estiramiento de extensores de antebrazo',
        instruction:
            'Con el brazo extendido y el dorso de la mano al frente, flexiona la muñeca suavemente hacia abajo.',
        durationSeconds: 60,
        sideAware: true,
      ),
      MobilityStep(
        routineId: 'wrists_forearms_care',
        orderIndex: 3,
        title: 'Balanceos en cuadrupedia sobre muñecas',
        instruction:
            'Apoya palmas con dedos abiertos y traslada suavemente el peso hacia delante y atrás sin provocar dolor agudo.',
        durationSeconds: 60,
      ),
      MobilityStep(
        routineId: 'wrists_forearms_care',
        orderIndex: 4,
        title: 'Aperturas rápidas de dedos',
        instruction:
            'Abre y cierra los dedos con amplitud completa para activar extensores y mejorar la circulación local.',
        durationSeconds: 45,
      ),
    ],
  ),
  MobilityRoutine(
    id: 'general_preworkout_warmup',
    name: 'Calentamiento articular pre-entreno',
    category: MobilityCategory.warmup,
    estimatedMinutes: 8,
    description:
        'Secuencia dinámica de cuerpo completo para elevar temperatura, lubricar articulaciones y activar el core.',
    steps: <MobilityStep>[
      MobilityStep(
        routineId: 'general_preworkout_warmup',
        orderIndex: 0,
        title: 'Círculos amplios de brazos y escápulas',
        instruction:
            'Realiza círculos controlados hacia delante y atrás aumentando el rango progresivamente sin encoger el cuello.',
        durationSeconds: 60,
      ),
      MobilityStep(
        routineId: 'general_preworkout_warmup',
        orderIndex: 1,
        title: 'Rotaciones torácicas de pie',
        instruction:
            'Con pies al ancho de hombros y cadera estable, rota el tronco de lado a lado acompañando con brazos relajados.',
        durationSeconds: 60,
      ),
      MobilityStep(
        routineId: 'general_preworkout_warmup',
        orderIndex: 2,
        title: 'Bisagra de cadera sin peso (good mornings)',
        instruction:
            'Manos detrás de la cabeza, rodillas semidesbloqueadas y lleva la cadera atrás sintiendo activación femoral.',
        durationSeconds: 60,
      ),
      MobilityStep(
        routineId: 'general_preworkout_warmup',
        orderIndex: 3,
        title: 'Zancada atrás con elevación de brazos',
        instruction:
            'Alterna zancada controlada hacia atrás elevando ambos brazos al techo para abrir cadera y tórax.',
        durationSeconds: 90,
        sideAware: true,
      ),
      MobilityStep(
        routineId: 'general_preworkout_warmup',
        orderIndex: 4,
        title: 'Sentadillas al aire con pausa',
        instruction:
            'Ejecuta sentadillas fluidas con 2 segundos de pausa abajo manteniendo todo el pie apoyado.',
        durationSeconds: 75,
      ),
      MobilityStep(
        routineId: 'general_preworkout_warmup',
        orderIndex: 5,
        title: 'Activación Dead Bug (core)',
        instruction:
            'Boca arriba con lumbar pegada al suelo, extiende alternadamente brazo y pierna contrarios controlando la respiración.',
        durationSeconds: 75,
      ),
    ],
  ),
];
