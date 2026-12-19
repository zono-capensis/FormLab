import '../domain/exercise.dart';

/// Catálogo semilla inicial con 30 ejercicios esenciales en español.
///
/// Balanceado entre los 8 grupos musculares y todos los tipos de equipamiento
/// para habilitar el explorador técnico y las futuras fases de rutinas/IA.
const List<Exercise> initialExerciseSeed = <Exercise>[
  // ===========================================================================
  // PECHO (5)
  // ===========================================================================
  Exercise(
    id: 'barbell_bench_press',
    name: 'Press de banca plano con barra',
    description:
        'Ejercicio compuesto base para desarrollar fuerza y masa en el pectoral mayor.',
    primaryMuscle: MuscleGroup.chest,
    secondaryMuscles: <String>['Tríceps', 'Deltoides anterior'],
    movementPattern: MovementPattern.horizontalPush,
    equipment: EquipmentType.barbell,
    fatigueLevel: FatigueLevel.high,
    jointFriendlyTags: <String>[JointFriendlyTags.kneeFriendly],
    postureCues: <String>[
      'Retrae y deprime las escápulas contra el banco antes de sacar la barra.',
      'Mantén los pies firmes en el suelo con un ligero arco torácico natural.',
      'Baja la barra de forma controlada hacia la línea media-baja del pecho.',
      'Empuja manteniendo los codos a unos 45° respecto al torso.',
    ],
    commonMistake:
        'Abrir los codos a 90° y rebotar la barra sobre el esternón, sobrecargando el hombro anterior.',
    mediaAsset: 'assets/exercises/barbell_bench_press.webp',
    videoUrl:
        'https://www.youtube.com/results?search_query=tecnica+press+banca+plano+barra',
  ),
  Exercise(
    id: 'incline_dumbbell_press',
    name: 'Press inclinado con mancuernas',
    description:
        'Empuje inclinado a 30° con mayor énfasis en el haz clavicular del pectoral.',
    primaryMuscle: MuscleGroup.chest,
    secondaryMuscles: <String>['Deltoides anterior', 'Tríceps'],
    movementPattern: MovementPattern.horizontalPush,
    equipment: EquipmentType.dumbbells,
    fatigueLevel: FatigueLevel.medium,
    jointFriendlyTags: <String>[
      JointFriendlyTags.shoulderFriendly,
      JointFriendlyTags.kneeFriendly,
    ],
    postureCues: <String>[
      'Ajusta el banco entre 25° y 35° para no transferir exceso de carga al hombro.',
      'Mantén las muñecas neutras alineadas verticalmente sobre los codos.',
      'Desciende las mancuernas buscando un estiramiento controlado del pecho.',
      'Sube en un arco suave sin chocar las mancuernas arriba.',
    ],
    commonMistake:
        'Colocar el banco demasiado vertical (45°-60°), convirtiendo el movimiento en un press de hombro.',
    mediaAsset: 'assets/exercises/incline_dumbbell_press.webp',
    videoUrl:
        'https://www.youtube.com/results?search_query=tecnica+press+inclinado+mancuernas',
  ),
  Exercise(
    id: 'machine_chest_press',
    name: 'Press de pecho en máquina convergente',
    description:
        'Empuje guiado de alta estabilidad ideal para acumular volumen con baja fatiga sistémica.',
    primaryMuscle: MuscleGroup.chest,
    secondaryMuscles: <String>['Tríceps', 'Deltoides anterior'],
    movementPattern: MovementPattern.horizontalPush,
    equipment: EquipmentType.machine,
    fatigueLevel: FatigueLevel.low,
    jointFriendlyTags: <String>[
      JointFriendlyTags.lowBackSafe,
      JointFriendlyTags.shoulderFriendly,
      JointFriendlyTags.kneeFriendly,
    ],
    postureCues: <String>[
      'Regula el asiento para que los agarres queden a la altura media del pecho.',
      'Apoya cabeza, escápulas y glúteos de forma constante contra el respaldo.',
      'Controla la fase excéntrica en 2-3 segundos sin perder tensión abajo.',
    ],
    commonMistake:
        'Despegar los hombros del respaldo al final del empuje, perdiendo la retracción escapular.',
    mediaAsset: 'assets/exercises/machine_chest_press.webp',
    videoUrl:
        'https://www.youtube.com/results?search_query=tecnica+press+pecho+maquina',
  ),
  Exercise(
    id: 'cable_chest_fly',
    name: 'Cruces en polea alta',
    description:
        'Aislamiento de aducción horizontal con tensión constante en todo el recorrido.',
    primaryMuscle: MuscleGroup.chest,
    secondaryMuscles: <String>['Deltoides anterior', 'Core'],
    movementPattern: MovementPattern.isolation,
    equipment: EquipmentType.cable,
    fatigueLevel: FatigueLevel.low,
    jointFriendlyTags: <String>[
      JointFriendlyTags.lowBackSafe,
      JointFriendlyTags.wristFriendly,
    ],
    postureCues: <String>[
      'Adelanta un pie para estabilizar el tronco e inclínate ligeramente hacia delante.',
      'Mantén una semiflexión fija en los codos durante todo el movimiento.',
      'Junta las manos frente al pecho bajo pensando en acercar los bíceps entre sí.',
    ],
    commonMistake:
        'Doblar y extender los codos como si fuera un press, restando estímulo al pectoral.',
    mediaAsset: 'assets/exercises/cable_chest_fly.webp',
    videoUrl:
        'https://www.youtube.com/results?search_query=tecnica+cruces+polea+pecho',
  ),
  Exercise(
    id: 'bodyweight_push_up',
    name: 'Flexiones de brazos',
    description:
        'Empuje clásico con peso corporal que integra estabilidad escapular y control de core.',
    primaryMuscle: MuscleGroup.chest,
    secondaryMuscles: <String>['Tríceps', 'Deltoides anterior', 'Core'],
    movementPattern: MovementPattern.horizontalPush,
    equipment: EquipmentType.bodyweight,
    fatigueLevel: FatigueLevel.medium,
    jointFriendlyTags: <String>[
      JointFriendlyTags.shoulderFriendly,
      JointFriendlyTags.kneeFriendly,
    ],
    postureCues: <String>[
      'Alinea cabeza, torso y cadera en una sola línea recta activando glúteos y abdomen.',
      'Coloca las manos ligeramente más anchas que los hombros.',
      'Baja el pecho casi hasta el suelo con codos en diagonal (~45°).',
      'Empuja fuerte dejando que las escápulas se separen suavemente arriba.',
    ],
    commonMistake:
        'Dejar caer la cadera hacia el suelo por falta de activación abdominal.',
    mediaAsset: 'assets/exercises/bodyweight_push_up.webp',
    videoUrl:
        'https://www.youtube.com/results?search_query=tecnica+flexiones+pecho',
  ),

  // ===========================================================================
  // ESPALDA (5)
  // ===========================================================================
  Exercise(
    id: 'pull_up',
    name: 'Dominadas pronas',
    description:
        'Jalón vertical con peso corporal enfocado en dorsal ancho y fuerza relativa del tren superior.',
    primaryMuscle: MuscleGroup.back,
    secondaryMuscles: <String>['Bíceps', 'Romboides', 'Antebrazo'],
    movementPattern: MovementPattern.verticalPull,
    equipment: EquipmentType.bodyweight,
    fatigueLevel: FatigueLevel.high,
    jointFriendlyTags: <String>[
      JointFriendlyTags.lowBackSafe,
      JointFriendlyTags.kneeFriendly,
    ],
    postureCues: <String>[
      'Inicia cada repetición deprimiendo los hombros lejos de las orejas.',
      'Dirige los codos hacia las costillas mientras llevas el pecho hacia la barra.',
      'Controla el descenso hasta extender casi por completo los brazos.',
    ],
    commonMistake:
        'Usar impulso excesivo de piernas o acortar el rango de movimiento sin bajar del todo.',
    mediaAsset: 'assets/exercises/pull_up.webp',
    videoUrl:
        'https://www.youtube.com/results?search_query=tecnica+dominadas+pronas',
  ),
  Exercise(
    id: 'lat_pulldown',
    name: 'Jalón al pecho en polea',
    description:
        'Jalón vertical regulable ideal para trabajar el dorsal con control preciso de carga.',
    primaryMuscle: MuscleGroup.back,
    secondaryMuscles: <String>['Bíceps', 'Trapecio inferior'],
    movementPattern: MovementPattern.verticalPull,
    equipment: EquipmentType.cable,
    fatigueLevel: FatigueLevel.medium,
    jointFriendlyTags: <String>[
      JointFriendlyTags.lowBackSafe,
      JointFriendlyTags.kneeFriendly,
    ],
    postureCues: <String>[
      'Fija bien los muslos bajo el rodillo y mantén el pecho orgulloso.',
      'Inclina el torso ligeramente atrás (~15°) sin balancearte.',
      'Tira de la barra hacia la parte superior del pecho liderando con los codos.',
      'Sube despacio permitiendo el estiramiento completo del dorsal.',
    ],
    commonMistake:
        'Tirar con demasiado peso balanceando la espalda hacia atrás para bajar la barra.',
    mediaAsset: 'assets/exercises/lat_pulldown.webp',
    videoUrl:
        'https://www.youtube.com/results?search_query=tecnica+jalon+al+pecho+polea',
  ),
  Exercise(
    id: 'barbell_bent_over_row',
    name: 'Remo con barra',
    description:
        'Jalón horizontal multiarticular para densidad de espalda media, dorsal y cadena posterior.',
    primaryMuscle: MuscleGroup.back,
    secondaryMuscles: <String>['Bíceps', 'Deltoides posterior', 'Erectores espinales'],
    movementPattern: MovementPattern.horizontalPull,
    equipment: EquipmentType.barbell,
    fatigueLevel: FatigueLevel.high,
    jointFriendlyTags: <String>[JointFriendlyTags.kneeFriendly],
    postureCues: <String>[
      'Inclina el torso desde la cadera manteniendo la columna neutra y abdomen firme.',
      'Deja caer la barra pegada a los muslos y rema hacia el ombligo.',
      'Haz una breve pausa contrayendo las escápulas arriba.',
      'Desciende de forma controlada sin redondear la zona lumbar.',
    ],
    commonMistake:
        'Ergir demasiado el torso y dar tirones lumbares para subir cargas excesivas.',
    mediaAsset: 'assets/exercises/barbell_bent_over_row.webp',
    videoUrl:
        'https://www.youtube.com/results?search_query=tecnica+remo+con+barra',
  ),
  Exercise(
    id: 'seated_cable_row',
    name: 'Remo sentado en polea baja',
    description:
        'Jalón horizontal de tensión continua excelente para espalda media y control escapular.',
    primaryMuscle: MuscleGroup.back,
    secondaryMuscles: <String>['Bíceps', 'Romboides', 'Deltoides posterior'],
    movementPattern: MovementPattern.horizontalPull,
    equipment: EquipmentType.cable,
    fatigueLevel: FatigueLevel.medium,
    jointFriendlyTags: <String>[
      JointFriendlyTags.kneeFriendly,
      JointFriendlyTags.wristFriendly,
    ],
    postureCues: <String>[
      'Mantén las rodillas ligeramente flexionadas y el tronco erguido.',
      'Permite una ligera protracción controlada de hombros al extender.',
      'Lleva el agarre hacia el abdomen bajo manteniendo los codos cerca del cuerpo.',
    ],
    commonMistake:
        'Colapsar la espalda baja al volver adelante o encoger los hombros hacia las orejas.',
    mediaAsset: 'assets/exercises/seated_cable_row.webp',
    videoUrl:
        'https://www.youtube.com/results?search_query=tecnica+remo+sentado+polea',
  ),
  Exercise(
    id: 'chest_supported_machine_row',
    name: 'Remo con pecho apoyado en máquina',
    description:
        'Jalón horizontal con soporte torácico que elimina la carga lumbar y maximiza el estímulo.',
    primaryMuscle: MuscleGroup.back,
    secondaryMuscles: <String>['Romboides', 'Bíceps', 'Deltoides posterior'],
    movementPattern: MovementPattern.horizontalPull,
    equipment: EquipmentType.machine,
    fatigueLevel: FatigueLevel.low,
    jointFriendlyTags: <String>[
      JointFriendlyTags.lowBackSafe,
      JointFriendlyTags.kneeFriendly,
      JointFriendlyTags.wristFriendly,
    ],
    postureCues: <String>[
      'Ajusta el asiento para apoyar el esternón cómodamente contra la almohadilla.',
      'Tira llevando los codos hacia atrás y aprieta escápulas 1 segundo.',
      'Controla el retorno sin despegar el pecho del apoyo.',
    ],
    commonMistake:
        'Separar el pecho del soporte para ayudarse con la espalda baja.',
    mediaAsset: 'assets/exercises/chest_supported_machine_row.webp',
    videoUrl:
        'https://www.youtube.com/results?search_query=tecnica+remo+pecho+apoyado+maquina',
  ),

  // ===========================================================================
  // HOMBRO (5)
  // ===========================================================================
  Exercise(
    id: 'barbell_overhead_press',
    name: 'Press militar con barra de pie',
    description:
        'Empuje vertical estricto que fortalece hombros, tríceps y estabilidad global del tronco.',
    primaryMuscle: MuscleGroup.shoulders,
    secondaryMuscles: <String>['Tríceps', 'Trapecio superior', 'Core'],
    movementPattern: MovementPattern.verticalPush,
    equipment: EquipmentType.barbell,
    fatigueLevel: FatigueLevel.high,
    jointFriendlyTags: <String>[JointFriendlyTags.kneeFriendly],
    postureCues: <String>[
      'Contrae glúteos y abdomen para bloquear la pelvis antes de empujar.',
      'Mantén los antebrazos verticales y los codos ligeramente delante de la barra.',
      'Empuja en línea vertical apartando levemente la cabeza al paso de la barra.',
      'Termina con la barra alineada sobre la mitad del pie y los hombros estables.',
    ],
    commonMistake:
        'Hiperextender la zona lumbar inclinando demasiado el tronco hacia atrás.',
    mediaAsset: 'assets/exercises/barbell_overhead_press.webp',
    videoUrl:
        'https://www.youtube.com/results?search_query=tecnica+press+militar+barra',
  ),
  Exercise(
    id: 'seated_dumbbell_shoulder_press',
    name: 'Press de hombros sentado con mancuernas',
    description:
        'Empuje vertical con respaldo que reduce fatiga de core y permite recorrido articular natural.',
    primaryMuscle: MuscleGroup.shoulders,
    secondaryMuscles: <String>['Tríceps', 'Trapecio superior'],
    movementPattern: MovementPattern.verticalPush,
    equipment: EquipmentType.dumbbells,
    fatigueLevel: FatigueLevel.medium,
    jointFriendlyTags: <String>[
      JointFriendlyTags.shoulderFriendly,
      JointFriendlyTags.kneeFriendly,
    ],
    postureCues: <String>[
      'Usa un banco casi vertical (~80°) y apoya bien la espalda y los pies.',
      'Mantén los codos ligeramente adelantados (plano escapular, ~30°).',
      'Baja las mancuernas hasta la altura de las orejas con control.',
    ],
    commonMistake:
        'Abrir los codos completamente en línea lateral, generando pinzamiento en el hombro.',
    mediaAsset: 'assets/exercises/seated_dumbbell_shoulder_press.webp',
    videoUrl:
        'https://www.youtube.com/results?search_query=tecnica+press+hombros+sentado+mancuernas',
  ),
  Exercise(
    id: 'dumbbell_lateral_raise',
    name: 'Elevaciones laterales con mancuernas',
    description:
        'Aislamiento clave para el deltoides lateral y la anchura visual del hombro.',
    primaryMuscle: MuscleGroup.shoulders,
    secondaryMuscles: <String>['Trapecio superior'],
    movementPattern: MovementPattern.isolation,
    equipment: EquipmentType.dumbbells,
    fatigueLevel: FatigueLevel.low,
    jointFriendlyTags: <String>[
      JointFriendlyTags.lowBackSafe,
      JointFriendlyTags.kneeFriendly,
    ],
    postureCues: <String>[
      'Inclina el torso apenas 5°-10° hacia delante y relaja el cuello.',
      'Eleva los brazos en el plano escapular (ligeramente hacia delante).',
      'Sube hasta la altura de los hombros liderando con codos y antebrazos.',
      'Baja lento en 2-3 segundos evitando golpear los muslos.',
    ],
    commonMistake:
        'Encoger los trapecios y balancear el cuerpo para subir mancuernas demasiado pesadas.',
    mediaAsset: 'assets/exercises/dumbbell_lateral_raise.webp',
    videoUrl:
        'https://www.youtube.com/results?search_query=tecnica+elevaciones+laterales+mancuernas',
  ),
  Exercise(
    id: 'cable_face_pull',
    name: 'Face pull en polea',
    description:
        'Ejercicio postural imprescindible para deltoides posterior, manguito rotador y salud escapular.',
    primaryMuscle: MuscleGroup.shoulders,
    secondaryMuscles: <String>['Romboides', 'Trapecio medio'],
    movementPattern: MovementPattern.horizontalPull,
    equipment: EquipmentType.cable,
    fatigueLevel: FatigueLevel.low,
    jointFriendlyTags: <String>[
      JointFriendlyTags.shoulderFriendly,
      JointFriendlyTags.lowBackSafe,
      JointFriendlyTags.wristFriendly,
    ],
    postureCues: <String>[
      'Ajusta la polea a la altura del rostro y sujeta la cuerda con agarre neutro.',
      'Tira separando la cuerda hacia las orejas mientras rotas externamente los hombros.',
      'Mantén las costillas abajo y sostén 1 segundo la contracción final.',
    ],
    commonMistake:
        'Dejar caer los codos por debajo de las manos o arquear la espalda al jalar.',
    mediaAsset: 'assets/exercises/cable_face_pull.webp',
    videoUrl:
        'https://www.youtube.com/results?search_query=tecnica+face+pull+polea',
  ),
  Exercise(
    id: 'band_pull_apart',
    name: 'Band pull-apart con banda elástica',
    description:
        'Activación y fortalecimiento de espalda alta y deltoides posterior, ideal para postura de escritorio.',
    primaryMuscle: MuscleGroup.shoulders,
    secondaryMuscles: <String>['Romboides', 'Trapecio medio'],
    movementPattern: MovementPattern.horizontalPull,
    equipment: EquipmentType.band,
    fatigueLevel: FatigueLevel.low,
    jointFriendlyTags: <String>[
      JointFriendlyTags.shoulderFriendly,
      JointFriendlyTags.lowBackSafe,
      JointFriendlyTags.wristFriendly,
      JointFriendlyTags.kneeFriendly,
    ],
    postureCues: <String>[
      'Sujeta la banda al ancho de los hombros con brazos extendidos al frente.',
      'Abre los brazos llevando la banda hacia el pecho sin encoger los hombros.',
      'Aprieta suavemente las escápulas atrás y regresa de forma controlada.',
    ],
    commonMistake:
        'Doblar los codos en exceso o perder tensión al volver demasiado rápido.',
    mediaAsset: 'assets/exercises/band_pull_apart.webp',
    videoUrl:
        'https://www.youtube.com/results?search_query=tecnica+band+pull+apart',
  ),

  // ===========================================================================
  // CUÁDRICEPS (4)
  // ===========================================================================
  Exercise(
    id: 'barbell_back_squat',
    name: 'Sentadilla trasera con barra',
    description:
        'Patrón dominante de rodilla principal para fuerza de tren inferior, cuádriceps y glúteos.',
    primaryMuscle: MuscleGroup.quads,
    secondaryMuscles: <String>['Glúteos', 'Aductores', 'Core'],
    movementPattern: MovementPattern.kneeDominant,
    equipment: EquipmentType.barbell,
    fatigueLevel: FatigueLevel.high,
    jointFriendlyTags: <String>[JointFriendlyTags.wristFriendly],
    postureCues: <String>[
      'Toma aire hacia el abdomen (bracing) antes de iniciar el descenso.',
      'Flexiona rodillas y caderas a la vez manteniendo todo el pie apoyado.',
      'Alinea las rodillas en la misma dirección que apuntan las puntas de los pies.',
      'Sube empujando el suelo de forma uniforme sin colapsar el torso.',
    ],
    commonMistake:
        'Meter las rodillas hacia adentro (valgo) o levantar los talones al bajar.',
    mediaAsset: 'assets/exercises/barbell_back_squat.webp',
    videoUrl:
        'https://www.youtube.com/results?search_query=tecnica+sentadilla+barra',
  ),
  Exercise(
    id: 'goblet_squat',
    name: 'Sentadilla goblet con mancuerna',
    description:
        'Variante frontal muy intuitiva que favorece un torso vertical y descarga la zona lumbar.',
    primaryMuscle: MuscleGroup.quads,
    secondaryMuscles: <String>['Glúteos', 'Core'],
    movementPattern: MovementPattern.kneeDominant,
    equipment: EquipmentType.dumbbells,
    fatigueLevel: FatigueLevel.medium,
    jointFriendlyTags: <String>[
      JointFriendlyTags.lowBackSafe,
      JointFriendlyTags.shoulderFriendly,
    ],
    postureCues: <String>[
      'Sostén la mancuerna pegada al pecho con los codos apuntando hacia abajo.',
      'Desciende entre las piernas manteniendo el pecho alto y la espalda neutra.',
      'Pausa brevemente abajo y sube extendiendo rodillas y caderas.',
    ],
    commonMistake:
        'Alejar la mancuerna del pecho, lo que inclina el torso hacia delante.',
    mediaAsset: 'assets/exercises/goblet_squat.webp',
    videoUrl:
        'https://www.youtube.com/results?search_query=tecnica+sentadilla+goblet',
  ),
  Exercise(
    id: 'leg_press_45',
    name: 'Prensa de piernas 45°',
    description:
        'Empuje guiado de tren inferior para cargar cuádriceps con gran estabilidad y sin fatiga axial.',
    primaryMuscle: MuscleGroup.quads,
    secondaryMuscles: <String>['Glúteos', 'Isquiotibiales'],
    movementPattern: MovementPattern.kneeDominant,
    equipment: EquipmentType.machine,
    fatigueLevel: FatigueLevel.medium,
    jointFriendlyTags: <String>[
      JointFriendlyTags.lowBackSafe,
      JointFriendlyTags.wristFriendly,
      JointFriendlyTags.shoulderFriendly,
    ],
    postureCues: <String>[
      'Coloca los pies al ancho de hombros en la zona media-baja de la plataforma.',
      'Mantén siempre la pelvis y la espalda baja pegadas al asiento.',
      'Baja de forma controlada hasta el máximo rango sin despegar el glúteo.',
      'Empuja sin bloquear bruscamente las rodillas al final.',
    ],
    commonMistake:
        'Bajar demasiado levantando la cadera del asiento, redondeando la zona lumbar bajo carga.',
    mediaAsset: 'assets/exercises/leg_press_45.webp',
    videoUrl:
        'https://www.youtube.com/results?search_query=tecnica+prensa+de+piernas',
  ),
  Exercise(
    id: 'leg_extension',
    name: 'Extensión de cuádriceps en máquina',
    description:
        'Aislamiento directo del cuádriceps (incluido el recto femoral) con muy baja fatiga general.',
    primaryMuscle: MuscleGroup.quads,
    secondaryMuscles: <String>[],
    movementPattern: MovementPattern.isolation,
    equipment: EquipmentType.machine,
    fatigueLevel: FatigueLevel.low,
    jointFriendlyTags: <String>[
      JointFriendlyTags.lowBackSafe,
      JointFriendlyTags.wristFriendly,
      JointFriendlyTags.shoulderFriendly,
    ],
    postureCues: <String>[
      'Alinea el eje de la máquina exactamente con la articulación de tu rodilla.',
      'Sujeta las asas laterales para mantener la cadera firme en el asiento.',
      'Extiende por completo sosteniendo 1 segundo arriba y baja en 2-3 segundos.',
    ],
    commonMistake:
        'Patear con impulso y dejar caer las placas golpeando al bajar.',
    mediaAsset: 'assets/exercises/leg_extension.webp',
    videoUrl:
        'https://www.youtube.com/results?search_query=tecnica+extension+cuadriceps+maquina',
  ),

  // ===========================================================================
  // FEMORAL / GLÚTEO (4)
  // ===========================================================================
  Exercise(
    id: 'barbell_romanian_deadlift',
    name: 'Peso muerto rumano con barra',
    description:
        'Bisagra de cadera fundamental para fortalecer isquiotibiales, glúteos y espalda baja.',
    primaryMuscle: MuscleGroup.hamstringsGlutes,
    secondaryMuscles: <String>['Erectores espinales', 'Antebrazo', 'Dorsal ancho'],
    movementPattern: MovementPattern.hipHinge,
    equipment: EquipmentType.barbell,
    fatigueLevel: FatigueLevel.high,
    jointFriendlyTags: <String>[JointFriendlyTags.kneeFriendly],
    postureCues: <String>[
      'Desbloquea suavemente las rodillas y mantén ese ángulo casi fijo.',
      'Empuja la cadera hacia atrás deslizando la barra pegada a muslos y espinillas.',
      'Detén el descenso cuando la cadera deje de retroceder y sientas tensión femoral.',
      'Regresa arriba extendiendo la cadera y apretando glúteos sin hiperextender la lumbar.',
    ],
    commonMistake:
        'Alejar la barra del cuerpo o bajar más allá de tu movilidad redondeando la columna.',
    mediaAsset: 'assets/exercises/barbell_romanian_deadlift.webp',
    videoUrl:
        'https://www.youtube.com/results?search_query=tecnica+peso+muerto+rumano+barra',
  ),
  Exercise(
    id: 'barbell_hip_thrust',
    name: 'Hip thrust con barra',
    description:
        'Extensión de cadera con máxima activación del glúteo mayor en acortamiento.',
    primaryMuscle: MuscleGroup.hamstringsGlutes,
    secondaryMuscles: <String>['Cuádriceps', 'Core'],
    movementPattern: MovementPattern.hipHinge,
    equipment: EquipmentType.barbell,
    fatigueLevel: FatigueLevel.high,
    jointFriendlyTags: <String>[
      JointFriendlyTags.kneeFriendly,
      JointFriendlyTags.wristFriendly,
    ],
    postureCues: <String>[
      'Apoya la parte inferior de las escápulas en el banco y usa almohadilla en la barra.',
      'Coloca los pies para que las espinillas queden verticales arriba.',
      'Mantén el mentón ligeramente recogido y las costillas hacia dentro.',
      'Empuja con los talones y pausa 1 segundo contrayendo glúteos arriba.',
    ],
    commonMistake:
        'Mirar al techo y arquear la espalda baja en lugar de rotar la pelvis desde la cadera.',
    mediaAsset: 'assets/exercises/barbell_hip_thrust.webp',
    videoUrl:
        'https://www.youtube.com/results?search_query=tecnica+hip+thrust+barra',
  ),
  Exercise(
    id: 'lying_leg_curl',
    name: 'Curl femoral tumbado en máquina',
    description:
        'Aislamiento de flexión de rodilla enfocado en isquiotibiales sin carga sobre la columna.',
    primaryMuscle: MuscleGroup.hamstringsGlutes,
    secondaryMuscles: <String>['Gemelos'],
    movementPattern: MovementPattern.isolation,
    equipment: EquipmentType.machine,
    fatigueLevel: FatigueLevel.low,
    jointFriendlyTags: <String>[
      JointFriendlyTags.lowBackSafe,
      JointFriendlyTags.wristFriendly,
      JointFriendlyTags.shoulderFriendly,
    ],
    postureCues: <String>[
      'Ajusta el rodillo justo por encima de los talones y alinea las rodillas con el pivote.',
      'Presiona la cadera firmemente contra el banco durante toda la serie.',
      'Flexiona hasta acercar los talones al glúteo y controla la bajada lenta.',
    ],
    commonMistake:
        'Levantar la cadera del banco al subir el peso para compensar falta de fuerza.',
    mediaAsset: 'assets/exercises/lying_leg_curl.webp',
    videoUrl:
        'https://www.youtube.com/results?search_query=tecnica+curl+femoral+tumbado',
  ),
  Exercise(
    id: 'banded_glute_bridge',
    name: 'Puente de glúteo con banda elástica',
    description:
        'Activación de glúteo mayor y medio de bajo impacto, ideal para calentamiento o recuperación.',
    primaryMuscle: MuscleGroup.hamstringsGlutes,
    secondaryMuscles: <String>['Core', 'Isquiotibiales'],
    movementPattern: MovementPattern.hipHinge,
    equipment: EquipmentType.band,
    fatigueLevel: FatigueLevel.low,
    jointFriendlyTags: <String>[
      JointFriendlyTags.lowBackSafe,
      JointFriendlyTags.kneeFriendly,
      JointFriendlyTags.wristFriendly,
      JointFriendlyTags.shoulderFriendly,
    ],
    postureCues: <String>[
      'Coloca la banda justo por encima de las rodillas y mantén ligera tensión hacia fuera.',
      'Empuja el suelo desde los talones elevando la pelvis en bloque.',
      'Sostén 1-2 segundos arriba apretando glúteos sin arquear las costillas.',
    ],
    commonMistake:
        'Dejar que las rodillas colapsen hacia dentro o empujar excesivamente con la zona lumbar.',
    mediaAsset: 'assets/exercises/banded_glute_bridge.webp',
    videoUrl:
        'https://www.youtube.com/results?search_query=tecnica+puente+de+gluteo+banda',
  ),

  // ===========================================================================
  // BÍCEPS (3)
  // ===========================================================================
  Exercise(
    id: 'alternating_dumbbell_curl',
    name: 'Curl de bíceps alterno con mancuernas',
    description:
        'Aislamiento clásico de flexión de codo con supinación progresiva del antebrazo.',
    primaryMuscle: MuscleGroup.biceps,
    secondaryMuscles: <String>['Braquial', 'Antebrazo'],
    movementPattern: MovementPattern.isolation,
    equipment: EquipmentType.dumbbells,
    fatigueLevel: FatigueLevel.low,
    jointFriendlyTags: <String>[
      JointFriendlyTags.lowBackSafe,
      JointFriendlyTags.kneeFriendly,
    ],
    postureCues: <String>[
      'Mantén los codos cerca de los costados sin adelantar los hombros.',
      'Supina la muñeca mientras subes la mancuerna con control.',
      'Extiende casi por completo el brazo al bajar para aprovechar todo el rango.',
    ],
    commonMistake:
        'Balancear la espalda hacia atrás para iniciar la subida con impulso.',
    mediaAsset: 'assets/exercises/alternating_dumbbell_curl.webp',
    videoUrl:
        'https://www.youtube.com/results?search_query=tecnica+curl+biceps+mancuernas',
  ),
  Exercise(
    id: 'dumbbell_hammer_curl',
    name: 'Curl martillo con mancuernas',
    description:
        'Curl en agarre neutro que trabaja braquial, braquiorradial y bíceps con bajo estrés en muñecas.',
    primaryMuscle: MuscleGroup.biceps,
    secondaryMuscles: <String>['Braquial', 'Braquiorradial', 'Antebrazo'],
    movementPattern: MovementPattern.isolation,
    equipment: EquipmentType.dumbbells,
    fatigueLevel: FatigueLevel.low,
    jointFriendlyTags: <String>[
      JointFriendlyTags.wristFriendly,
      JointFriendlyTags.elbowFriendly,
      JointFriendlyTags.lowBackSafe,
    ],
    postureCues: <String>[
      'Sujeta las mancuernas con las palmas enfrentadas durante todo el recorrido.',
      'Mantén el torso quieto y los codos fijos junto al costado.',
      'Sube de forma controlada y desciende en 2 segundos manteniendo tensión.',
    ],
    commonMistake:
        'Adelantar demasiado el codo al subir, reduciendo la tensión en el bíceps y braquial.',
    mediaAsset: 'assets/exercises/dumbbell_hammer_curl.webp',
    videoUrl:
        'https://www.youtube.com/results?search_query=tecnica+curl+martillo+mancuernas',
  ),
  Exercise(
    id: 'cable_biceps_curl',
    name: 'Curl de bíceps en polea baja',
    description:
        'Flexión de codo con tensión constante desde el inicio hasta la contracción final.',
    primaryMuscle: MuscleGroup.biceps,
    secondaryMuscles: <String>['Braquial', 'Antebrazo'],
    movementPattern: MovementPattern.isolation,
    equipment: EquipmentType.cable,
    fatigueLevel: FatigueLevel.low,
    jointFriendlyTags: <String>[
      JointFriendlyTags.lowBackSafe,
      JointFriendlyTags.kneeFriendly,
    ],
    postureCues: <String>[
      'Da un pequeño paso atrás para mantener tensión en la base del movimiento.',
      'Mantén hombros abajo y codos pegados al tronco.',
      'Flexiona de forma fluida sin doblar las muñecas hacia arriba.',
    ],
    commonMistake:
        'Flexionar las muñecas al final del recorrido o inclinarse hacia atrás con el cable.',
    mediaAsset: 'assets/exercises/cable_biceps_curl.webp',
    videoUrl:
        'https://www.youtube.com/results?search_query=tecnica+curl+biceps+polea+baja',
  ),

  // ===========================================================================
  // TRÍCEPS (2)
  // ===========================================================================
  Exercise(
    id: 'cable_rope_triceps_pushdown',
    name: 'Extensión de tríceps en polea con cuerda',
    description:
        'Aislamiento cómodo y efectivo para el tríceps con posición neutra y amigable para codos.',
    primaryMuscle: MuscleGroup.triceps,
    secondaryMuscles: <String>['Antebrazo'],
    movementPattern: MovementPattern.isolation,
    equipment: EquipmentType.cable,
    fatigueLevel: FatigueLevel.low,
    jointFriendlyTags: <String>[
      JointFriendlyTags.elbowFriendly,
      JointFriendlyTags.wristFriendly,
      JointFriendlyTags.lowBackSafe,
    ],
    postureCues: <String>[
      'Inclina ligeramente el tronco y bloquea los codos junto a las costillas.',
      'Extiende completamente los brazos separando suavemente la cuerda al final.',
      'Regresa despacio hasta superar ligeramente los 90° sin mover los hombros.',
    ],
    commonMistake:
        'Cargar demasiado peso y empujar con el peso del cuerpo en lugar de extender el codo.',
    mediaAsset: 'assets/exercises/cable_rope_triceps_pushdown.webp',
    videoUrl:
        'https://www.youtube.com/results?search_query=tecnica+extension+triceps+polea+cuerda',
  ),
  Exercise(
    id: 'dumbbell_skull_crusher',
    name: 'Press francés con mancuernas',
    description:
        'Extensión de codo en banco que trabaja intensamente la cabeza larga del tríceps en estiramiento.',
    primaryMuscle: MuscleGroup.triceps,
    secondaryMuscles: <String>[],
    movementPattern: MovementPattern.isolation,
    equipment: EquipmentType.dumbbells,
    fatigueLevel: FatigueLevel.low,
    jointFriendlyTags: <String>[
      JointFriendlyTags.lowBackSafe,
      JointFriendlyTags.wristFriendly,
    ],
    postureCues: <String>[
      'Tumbado en banco plano, inclina ligeramente los brazos hacia atrás (~15°).',
      'Flexiona únicamente los codos bajando las mancuernas a los lados de la cabeza.',
      'Extiende suavemente manteniendo los codos apuntando hacia arriba.',
    ],
    commonMistake:
        'Abrir los codos excesivamente hacia los lados o bajar demasiado rápido sobre el codo.',
    mediaAsset: 'assets/exercises/dumbbell_skull_crusher.webp',
    videoUrl:
        'https://www.youtube.com/results?search_query=tecnica+press+frances+mancuernas',
  ),

  // ===========================================================================
  // CORE (2)
  // ===========================================================================
  Exercise(
    id: 'forearm_plank',
    name: 'Plancha abdominal isométrica',
    description:
        'Ejercicio anti-extensión para fortalecer la faja abdominal profunda y proteger la columna.',
    primaryMuscle: MuscleGroup.core,
    secondaryMuscles: <String>['Glúteos', 'Serrato anterior', 'Hombros'],
    movementPattern: MovementPattern.core,
    equipment: EquipmentType.bodyweight,
    fatigueLevel: FatigueLevel.low,
    jointFriendlyTags: <String>[
      JointFriendlyTags.lowBackSafe,
      JointFriendlyTags.kneeFriendly,
      JointFriendlyTags.wristFriendly,
    ],
    postureCues: <String>[
      'Apoya antebrazos justo debajo de los hombros empujando ligeramente el suelo.',
      'Realiza una suave retroversión pélvica apretando glúteos y abdomen.',
      'Mantén respiración fluida sin dejar caer la cadera ni elevarla en exceso.',
    ],
    commonMistake:
        'Hundir la zona lumbar por fatiga y aguantar el tiempo a costa de mala alineación.',
    mediaAsset: 'assets/exercises/forearm_plank.webp',
    videoUrl:
        'https://www.youtube.com/results?search_query=tecnica+plancha+abdominal+isometrica',
  ),
  Exercise(
    id: 'cable_pallof_press',
    name: 'Press Pallof en polea',
    description:
        'Estabilización anti-rotación de alta transferencia para salud lumbar y levantamientos compuestos.',
    primaryMuscle: MuscleGroup.core,
    secondaryMuscles: <String>['Oblicuos', 'Glúteos'],
    movementPattern: MovementPattern.core,
    equipment: EquipmentType.cable,
    fatigueLevel: FatigueLevel.low,
    jointFriendlyTags: <String>[
      JointFriendlyTags.lowBackSafe,
      JointFriendlyTags.kneeFriendly,
      JointFriendlyTags.wristFriendly,
      JointFriendlyTags.shoulderFriendly,
    ],
    postureCues: <String>[
      'Colócate de costado a la polea a la altura del pecho con pies al ancho de hombros.',
      'Extiende los brazos al frente resistiendo que el cable gire tu torso.',
      'Sostén 2 segundos con los brazos estirados y regresa al esternón con control.',
    ],
    commonMistake:
        'Girar la cadera o los hombros hacia la polea por usar demasiada carga.',
    mediaAsset: 'assets/exercises/cable_pallof_press.webp',
    videoUrl:
        'https://www.youtube.com/results?search_query=tecnica+press+pallof+polea',
  ),
];
