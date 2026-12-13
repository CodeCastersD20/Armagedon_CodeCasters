# ARMAGEDDON — Game Design Document

Versión 0.2 (beta) · Motor: Godot 4 (3D, GDScript) · Equipo CodeCasters

Tablero de tarjetas: [Armagedon kanban](https://github.com/orgs/CodeCastersD20/projects/3)

> **Alcance:** desarrollo rápido, menos de un mes. Se hace lo mínimo que sea entretenido y cumpla los requisitos. Todos los números están sujetos a cambios tras pruebas.
>
> Convención: **[PENDIENTE]** = falta definir. **[FUTURO]** = fuera de la beta.

---

## 1. Visión general

**Armageddon** es un roguelike shooter en primera persona de supervivencia por oleadas, con estética low-poly PSX. El jugador es el Arcángel Zahariel, atrapado en el Infierno. Sobrevive a hordas cada vez más fuertes, compra mejoras entre rondas y desciende por los círculos del Infierno hasta enfrentar a Lucifer.

| Campo | Valor |
|---|---|
| Género | Roguelike + shooter en primera persona (fuego y melee) |
| Público | +16 |
| Plataforma | PC |
| Motor | Godot 4, GDScript |
| Referencias | ULTRAKILL, DOOM, Dusk |
| Partida | Rondas sin límite de tiempo (cronómetro ascendente), sin progreso entre partidas, rejugable |

**Pilares**
1. **Movimiento constante** y combate rápido.
2. **Dos huecos de arma** (solo una equipada a la vez, reemplazables en cada descanso).
3. **Builds distintas** por la oferta aleatoria de la tienda.
4. **Estética PSX unificada** con un shader y resolución bajos.
5. **Alcance mínimo**: pocos sistemas, bien hechos.

---

## 2. Historia y ambientación

El Infierno se desbordó y una horda subió a la Tierra. El Cielo envió a sus huestes; la guerra dejó el mundo inhabitable. El Arcángel **Zahariel** limpia lo que queda, pero al avanzar cruza al Infierno mismo y **pierde sus poderes divinos**. Bajo la burla de **Lucifer** y con la ayuda del **Mercante Anónimo**, debe sobrevivir, recuperar su poder y descender hasta derrotar al Infierno desde dentro.

La pérdida de poderes justifica que cada partida empiece casi sin nada.

### 2.1 Los círculos del Infierno

Cada 10 rondas es un círculo. Al iniciar cada tramo se muestra el nombre del círculo.

| Rondas | Círculo | Jefe al final |
|---|---|---|
| 1–10 | 1. Limbo | Ronda 10: Jefe de Limbo |
| 11–20 | 2. Lujuria | Ronda 20: Jefe de Lujuria |
| 21–30 | 3. Gula | Ronda 30: Jefe de Gula |
| 31–40 | 4. Avaricia y Prodigalidad | Ronda 40: Jefe de Avaricia |
| 41–50 | 5. Ira y Pereza | Ronda 50: Jefe de Ira |
| 51–60 | 6. Herejía | Ronda 60: Jefe de Herejía |
| 61–70 | 7. Violencia | Ronda 70: Jefe de Violencia |
| 71–80 | 8. Fraude | Ronda 80: Jefe de Fraude |
| 81–90 | 9. Traición | Ronda 90: Jefe de Traición |
| 91–99 | **Castillo de Lucifer** (nombre tentativo) | — |
| 100 | Final: **Lucifer** | Lucifer |
| 101+ | **El Vacío (Void)**: rondas infinitas hasta morir | Cada 10 rondas, uno de los 9 jefes al azar (sin repetir el anterior) |

Cada círculo tiene **su propio jefe** con ataques temáticos (§7.3). Los nombres propios de los jefes son **[PENDIENTE]**; por ahora se llaman «Jefe de <círculo>».

### 2.2 Transición entre círculos [EXPERIMENTO]

Al vencer al jefe no se pasa de golpe al siguiente círculo; el jugador vive un momento de paso. Se diferencia de Ultrakill porque nunca se cae por un agujero: se baja o se viaja con ritmo y con el control del jugador.

**Flujo:**
1. El jefe muere: el cronómetro se para y la horda se limpia (estado `TRANSITION`).
2. Respiro de 6 s sin enemigos para recoger los drops.
3. Aparece el **Sello del Jefe** (un haz de luz marca dónde). El jugador lo rompe con **F**.
4. Viaje de la opción sorteada. El círculo cambia (niebla, cielo, luna y tinte de la arena) cuando el jugador no ve la arena.
5. Llegada a la arena del nuevo círculo con el cartel del nombre, y luego descanso con el Mercader.

**Opciones:** en cada paso de círculo (p. ej. Limbo → Lujuria) se sortea una al azar de `options` en `data/rounds/circle_transition_config.tres`, **sin repetir la del paso anterior** (`random_order = true`). Para fijar una: `random_order = false` + `selected`, o forzarla en el menú debug F1 (botón «Al azar» para volver al sorteo). Valores en `data/rounds/transitions/*.tres` (`TODO(GDD)`).

| Opción | Estado | Qué pasa |
|---|---|---|
| **A. Elevador del Mercader** | Hecha | El sello aparece sobre la plataforma central (a ras del suelo). Bajan cadenas y la plataforma desciende por un pozo de **catacumba**: osario de huesos y cráneos, nichos, antorchas con fuego 2D, cráneos y brazos esqueléticos que se lanzan al pasar y almas que gritan. Todo se puede romper a tiros. En la plataforma se puede caminar pero no saltar ni esquivar (una pared invisible en el borde evita caer). Tras un fundido llega colgada de las cadenas sobre la arena nueva y encaja en el hueco. Se puede mirar y disparar. |
| **E. Visión del arcángel** | Hecha | El alma del jefe entra en Zahariel y hay un destello. Visión en un vacío: el nombre del círculo, siluetas que esperan y una frase. Despierta en la arena levantándose del suelo. |
| **D. La arena se hunde** | Hecha | Con el jugador en la plataforma central, el suelo cae por anillos de fuera a dentro sobre un abismo rojo. El pilar baja por el pozo de catacumba y **emerge desde abajo** por el hueco central en la arena nueva. |
| **C. Barca de Caronte** | Hecha | En el muro oeste se abre un paso de niebla con el farol de Caronte y el jugador lo cruza. Va de pie en la barca por un río negro entre columnas de roca: Caronte rema, salen brazos del agua, cruzan almas, hay cráneos en las rocas y el nombre del círculo asoma en la niebla. Se puede mirar y disparar. Un arco de luz en la orilla lo devuelve a la arena nueva por el mismo paso, que se cierra. |

**Sonido** (sintetizado, `diseños/transition_sfx.py` → `assets/audio/sfx/transitions/*.ogg`):
- Campana al llegar al círculo nuevo.
- Retumbo y piedra que se agrieta.
- Alma en pena.
- Remo en el agua.

Arte y valores de diseño editables:
- `diseños/transition_sprites.py`: almas, sello, polvo, chispa, cadena y brazo.
- `diseños/catacomb_art.py`: pared de osario con nichos y sprites de cráneos, brazo, antorcha, huesos y alma. Las capturas están en `diseños/out/transicion_*_preview.png`.

---

## 3. Bucle de juego

```
Inicio → cinemática de caída (8 s, omitible)
   ↓
┌→ RONDA (cronómetro ascendente): enemigos aparecen y siguen a Zahariel
│     ↓ (fin de ronda al derrotar a todos)
│  DESCANSO (40 s): aparece el Mercante, tienda y cambio de arma
│     ↓ ([F] o fin del tiempo)
└─ siguiente ronda (más amenaza)
      ↓ (HP = 0)
   Escape: aro de luz → Cielo → pantalla de Score
```

- **Duración de ronda:** sin límite de tiempo; un **cronómetro ascendente** mide cuánto tardas desde `00:00`. La ronda termina únicamente al derrotar a todos los enemigos de la ronda, y entonces inicia el descanso de **40 s**.
- **Recompensa por tiempo de ronda:** al superar la ronda se otorgan un **Score fijo** y **Esquirlas de Alma fijas** modulados por el cronómetro (**a menor tiempo, más puntos y esquirlas; a mayor tiempo, menos**, con un piso mínimo configurable).
- **Ronda con jefe:** aparece el jefe junto con la oleada de la ronda.
- Todos estos valores (`40 s` de descanso, recompensa base de Score/Esquirlas y curva de tiempo) son provisionales y se ajustan durante el desarrollo y la fase de QA.
- **Ronda 10, 20, …:** ronda con jefe.
- **Cuando HP llega a 0:** no es una muerte real. Un **aro de luz** protege a Zahariel y lo lleva de vuelta al Cielo "para que la siguiente vez vuelva mejor". La partida termina y se guarda el mayor Score.
- **Ronda 100:** final contra Lucifer. Aun así el juego continúa en la **101+ (El Vacío)** con rondas infinitas.
- **Progreso entre partidas:** ninguno. Solo se conserva el mejor Score.

---

## 4. Controles

| Acción | Entrada |
|---|---|
| Moverse | WASD |
| Mirar | Mouse |
| Atacar / disparar | Clic izquierdo |
| Cubrirse con el escudo | Clic derecho (mantener) |
| Cambiar arma equipada (hueco 1 ↔ hueco 2) | Q o rueda del mouse |
| Saltar | Espacio |
| Dash | Shift |
| Recargar | R |
| Poderes de Fe | Teclas numéricas (1–4) |
| Saltar el descanso | F |
| Omitir cinemática | Espacio |

Cámara en primera persona, FOV 90°, balanceo ligero de arma y animación de desenfunde al cambiar de arma/escudo (`Q` o rueda).
Slide omnidireccional (`C` en el suelo mientras te mueves, `1.15 s` en `data/player_stats.tres`) con líneas de velocidad PSX en los bordes.

---

## 5. Zahariel (personaje jugable)

| Atributo | Valor |
|---|---|
| Vida | 100 HP |
| Regeneración | Tras varios segundos sin recibir daño, regenera **1 HP cada 1.2 s**. Espera de **5 s** sin recibir daño antes de empezar (ajustable en QA) |
| Estamina | 3 cargas. Cada dash consume **1 carga**; cada carga se recupera en **3 s** (ajustable en QA) |
| Dash | Shift |
| Armas | Dos huecos de cualquier tipo; solo una equipada (Q/rueda). Ambas se pueden **reemplazar por otra** desde el 2.º descanso |
| Arma inicial | Espada + escudo |

### 5.1 Fe
La Fe es la energía de los poderes divinos. Se obtiene **recogiendo esferas azules** que sueltan los enemigos. Los poderes se activan con las teclas numéricas.

### 5.2 Vida
Los enemigos sueltan **esferas rojas** que restauran vida.

---

## 6. Combate y armas

Munición **infinita**: el número de munición es el tamaño del cargador antes de recargar.

**Dos huecos de arma, cualquier tipo:** el jugador lleva dos armas y solo una equipada (Q o rueda alternan). Cada hueco acepta cualquier arma: espada + escudo y una de fuego, o dos armas de fuego. Al comprar un arma en el puesto del Mercante se reemplaza el arma del **hueco equipado**: la nueva queda equipada y el arma anterior de ese hueco se pierde. Las mejoras globales de fuego o melee ya compradas se conservan en el arma nueva.

### 6.1 Cuerpo a cuerpo

| Arma | Daño | Velocidad de ataque | Notas |
|---|---|---|---|
| Espada | 35 | 1.2 s por ataque | Daña a varios enemigos a la vez (arco frontal) |
| Guadañas (5 variantes) | 45 | 1.1 s por ataque | A dos manos, sin escudo. Barrido amplio: arco de 150° y alcance de 3.2 m (la espada usa 90° y 2.5 m) |

**Guadañas:** cinco armas melee a dos manos con las **mismas stats** (provisionales, `TODO(GDD)`, en `data/weapons/scythe_*.tres`); cambian el modelo, sus animaciones y su habilidad única (§6.4). No llevan escudo ni el pasivo de §6.1. Cada modelo trae una animación en bucle en reposo y otra al atacar:

| Guadaña | Modelo | Animación en reposo | Al atacar |
|---|---|---|---|
| Guadaña del Ojo | Carcasa mecánica con un ojo en cada cara | El ojo mira alrededor (sin parpadear) | Párpado de enojo y pupila contraída |
| Guadaña Caída | Oro ennegrecido, grieta de fuego, plumas quemadas | El halo roto gira y flota | El halo gira rápido y se agranda |
| Guadaña Infernal | Cráneo de carnero, mango de vértebras | Castañea la mandíbula y laten los ojos | Ruge: abre la mandíbula y los ojos se encienden |
| Guadaña Angelical | Oro y plata, alas blancas, runas | Las alas respiran y las runas flotan | Las alas se abren de golpe y las runas destellan |
| Guadaña del Segador | Madera curva, hierro con filo de brasa, farol | La correa y el farol se balancean, la llama parpadea | El golpe lanza correa y farol hacia atrás, la llama crece |

**Habilidad de la Guadaña del Ojo: *Cazadora de Brujas*** (clic derecho, acción `block`: con escudo bloquea, con la guadaña carga la habilidad). Se compra en la tienda (§6.4). Las demás guadañas tienen su habilidad en §6.4.
- **Cargar:** mientras se mantiene clic derecho, el arma se transforma (1.25 s): la hoja de acero se pliega, el ojo del tambor se cierra y brota una media luna plana de energía con el ojo del arma en su parte gruesa. Si se suelta antes de 0.45 s, la carga se cancela y no gasta la habilidad.
- **Soltar:** barrido que golpea a **todos los enemigos del frente** (cono de 110° y 24 m, con línea de visión). Más daño cuanto más cerca: 260 a quemarropa → 40 en el borde del alcance, escalado por la carga (40 % con la carga mínima, 100 % completa). Puede ser crítico e ignora blindajes.
- **Jefes:** reciben el 35 % del daño (`EnemyData.is_boss`).
- **Enfriamiento:** 30 s (sigue corriendo con el arma guardada).
- Valores provisionales (`TODO(GDD)`) en `data/weapons/scythe_eye_witch_hunter.tres`.

**Escudo**
- **Clic derecho:** cubre todo el daño que viene de frente.
- **Pasivo:** mientras se lleve **equipada** la combinación espada + escudo, el daño recibido se reduce un **30%** de forma permanente (no hace falta cubrirse). Cubrirse con clic derecho sigue bloqueando todo el daño frontal. Otras espadas futuras (p. ej. espada larga) no llevarán escudo y no tendrán este pasivo. El 30% es provisional y se ajusta en QA.
- **[FUTURO] Parry de proyectiles:** algunos proyectiles de enemigos podrán ser desviados únicamente haciendo *parry* con el escudo. **[PENDIENTE]** ventana de *parry* y proyectiles reflejables.

**Habilidad única de la espada:** *La Espada en Llamas* (tecla **E**, porque el clic derecho es cubrirse). Se compra en la tienda (§6.4).
- **Cargar:** mientras se mantiene E, la espada sube y la hoja se prende en fuego (llamas 2D pixel art que crecen con la carga).
- **Soltar:** lanza una media luna de fuego hacia adelante. Es un sprite 2D que siempre mira a la cámara, así se lee igual aunque el jugador se mueva.
- **Escala con la carga:** a más carga, más daño, más enemigos atravesados (cada uno recibe daño una vez) y más alcance. Con poca carga atraviesa a pocos enemigos y se deshace antes.
- **Carga completa:** el alcance es infinito hasta chocar con algo sólido (piso o pared).
- Valores provisionales en `data/weapons/sword_slash_wave.tres` (`TODO(GDD)`): carga completa 1.2 s; daño 20 → 90; atraviesa 1 → 10 enemigos; alcance 6 → 30 m (infinito a carga completa); enfriamiento 4 s.

### 6.2 Armas de fuego

| Arma | Daño | Cargador | Recarga | Cadencia | Notas |
|---|---|---|---|---|---|
| Pistola | 10 | 12 | 2 s | 0.3 s entre disparos (200 RPM) | Arma de fuego inicial |
| Escopeta | 160 por disparo (8 perdigones de 20, pegada al enemigo) | 8 | 2.5 s | 0.7 s entre disparos (≈86 RPM) | Más daño cerca: completo hasta 4 m y baja hasta 40 % a 20 m; golpea a varios enemigos |
| Subfusil | 14 | 30 | 3 s | 0.08 s entre disparos (750 RPM) | |
| Rifle FX-05 | 28 | 60 | 3.5 s | 650 RPM | |

Las armas se desbloquean/cambian en la tienda (ver §8).

### 6.3 Críticos
El crítico solo aumenta el daño; **no afecta el Score**. En la beta el crítico es una **tirada aleatoria** por golpe según la probabilidad. Un disparo a la cabeza **no** es crítico.

Ejemplo propuesto (ajustable):
- Probabilidad base de crítico: **5%**. Multiplicador base: **×2**.
- Espada (35): normal 35, crítico **70**.
- Rifle (28): normal 28, crítico **56**.
- Con mejoras: +10% de probabilidad y +0.5 al multiplicador → 15% de probabilidad y ×2.5 → espada crítica **87**.

### 6.4 Habilidades de armas

> **Principio de diseño:** todas las habilidades y sinergias se diseñan y balancean pensando principalmente en **nivel máximo y con todas las mejoras** (endgame / El Vacío).

Cada arma tiene **una habilidad única** que **no viene incluida**: se **compra en la tienda** (§8.1, una vez por habilidad, 200 Esq. provisional). Aplica también a *La Espada en Llamas*, *Ricochet* y *Cazadora de Brujas*. Tecla: la espada usa **E** (clic derecho = cubrirse); el resto, **clic derecho** (acción `block`). Si una habilidad necesita objetivo (*Juicio*, *Marca*) y no lo hay, no se gasta. El enfriamiento sigue corriendo con el arma guardada; al guardar el arma se corta lo que esté en curso (vuelo de *Cosecha*, caída de *Ángel Caído*, salvo *Eco de Cadencia* de *Ráfaga Sagrada*).

**Implementación:** nodo hijo `WeaponAbility` en la escena del arma (`scripts/Weapons/abilities/`), datos en `data/weapons/abilities/*.tres` y mejora de tienda `data/upgrades/habilidad_*.tres`. Valores provisionales (`TODO(GDD)`):

| Arma | Habilidad | Estado | Efecto | Valores provisionales |
|---|---|---|---|---|
| Espada + escudo | *La Espada en Llamas* | Implementada (§6.1) | Carga y lanza una media luna de fuego que atraviesa enemigos | Ver §6.1 |
| Pistola | *Ricochet* | Implementada | Disparo cargado que rebota en paredes y suelo | Carga 0.45 s, hasta 5 rebotes |
| Guadaña del Ojo | *Cazadora de Brujas* | Implementada (§6.1) | Golpe cargado a todos los enemigos del frente | Ver §6.1 |
| Guadaña Angelical | *Juicio* | Implementada | A los enemigos del frente (**máximo 5**) les cae a cada uno un rayo de luz desde el cielo. Daño **fijo y muy alto**: en rondas tempranas casi seguro los mata de un golpe; en rondas altas, con enemigos más fuertes, solo hace mucho daño | 600 de daño, cono de 100° y 22 m, CD 25 s |
| Guadaña Caída | *Ángel Caído* | Implementada | Salto y golpe contra el suelo que suelta una onda de choque alrededor (solo en suelo) | Salto 9 m/s, picado 32 m/s, 180 de daño en 6 m, empuje 12, CD 14 s |
| Guadaña Infernal | *Siega Ígnea* (nombre provisional) | Implementada | Giro de 360° con daño fijo a todo lo que alcanza; deja a los enemigos en estado **quemado** (daño en el tiempo) | 120 de daño en 5 m; quemado 20/s durante 4 s; CD 12 s |
| Guadaña del Segador | *Cosecha* | Implementada | Lanza la guadaña como bumerán: atraviesa enemigos y vuelve. Cada baja durante el vuelo reduce el enfriamiento | 90 de daño (ida y vuelta), 18 m, −1.5 s de CD por baja, CD 10 s |
| Escopeta | *Bala de Dragón* | Implementada | Cono de fuego de corto alcance que empuja a los enemigos | 140 de daño, cono de 70° y 9 m, empuje 14, CD 10 s |
| Subfusil | *Ráfaga Sagrada* | Implementada | Unos segundos sin dispersión y con balas que perforan | 5 s, +3 enemigos atravesados; CD 18 s al terminar |
| Rifle FX-05 | *Marca* | Implementada | Un disparo marca al enemigo: recibe daño extra y, al morir, la marca salta a otro enemigo | Daño recibido ×1.5 durante 10 s, salto a 15 m, CD 12 s |

### 6.5 Sinergias entre armas y mecánicas de combate [PENDIENTE]

Mecánicas planificadas para premiar el uso de los **2 huecos de arma**, el *parry* de alto riesgo y la movilidad:

| Mecánica / Sinergia | Descripción |
|---|---|
| **Eco de Cadencia** (SMG) | Se vuelve mecánica oficial el comportamiento actual: al activar *Ráfaga Sagrada* y cambiar de arma, el bono de cadencia se conserva aunque vuelvas a cambiar de arma. |
| **Detonación de Marca** (Rifle FX-05 + otra arma) | Golpear o rematar a un enemigo marcado con la otra arma equipada hace explotar la marca en área. |
| **Aceite y Chispa** (Bala de Dragón + Melee / Pistola) | Los enemigos quemados reciben daño crítico garantizado (o daño extra) del primer golpe melee o disparo de Pistola. |
| **Cambio Letal** | Cada baja con un arma potencia el primer disparo o golpe de la otra arma equipada. |
| **Recarga en funda** | Mejora pasiva que recarga **1 bala cada 1.5 s** en el arma guardada (sin recargar todo el cargador de golpe, para mantener la gestión de munición). |
| **Parry explosivo** | Cada enemigo tiene un ataque parryable. Al hacerle *parry* (con escudo/melee, o a distancia **solo con *Ricochet***) genera una **explosión que daña a todos alrededor, incluido el jugador**. |
| **Tajo de Ejecución** (Melee) | Las armas cuerpo a cuerpo hacen más daño contra enemigos por debajo del **25 % de vida**. |
| **Dash Eléctrico** | Hacer *dash* cerca o atravesando enemigos los aturde/ralentiza brevemente. |
| **Gancho** | Atrae enemigos ligeros hacia Zahariel; si apunta a un **jefe**, Zahariel se lanza hacia el jefe. |
| **Sinergia Slam + Movimiento** | Encadenar *slide* o salto al aterrizar de un Ground Slam conserva impulso horizontal; si se activa un Poder de Fe en el aire y se hace Slam, aplica el efecto al impactar. |
| **Última Bala Divina / Estilo → Fe** | La última bala del cargador hace daño extra; mantener rangos de combo **S–SSS** otorga Fe adicional por baja o por segundo. |

---

## 7. Enemigos

**Comportamiento único (beta):** todos siguen a Zahariel y le hacen daño al tocarlo. Solo cambian tamaño, vida y daño.

| Enemigo | HP base | Daño base | Aparece desde |
|---|---|---|---|
| Esqueleto Condenado | 30 | 10 | Ronda 1 |
| Demonio del Averno | 80 | 21 | Ronda 2 |
| The Wrapped | 325 | 30 | Ronda 4 |
| **Jefe** (rondas 10, 20…, §7.3) | 6,500 | 40 | Cada 10 rondas |
| Lucifer (ronda 100) | 280,000 | 150 | Ronda 100 |

Los stats de la tabla son los de la ronda 1 y escalan con la ronda (§9).

- **Tope de enemigos simultáneos:** 30.
- **Jefes:** ver §7.3 (jefe por círculo con ataques propios). El **modelo** sale al azar entre estos 3 (sin repetir el inmediatamente anterior); los tamaños de abajo son los del modelo base, antes del `×1.3` de §7.3:
  - **Jefe Esqueleto** (`JefeSqueletor.tscn`): versión gigante (`2.7 m` de alto, radio `0.6 m`) del Esqueleto Condenado; `move_speed = 3.0 m/s`, `contact_range = 2.25 m`.
  - **Jefe Demonio** (`JefeDemonio.tscn`): versión gigante (`3.45 m` de alto, radio `0.78 m`) del Demonio del Averno; `move_speed = 3.15 m/s`, `contact_range = 2.76 m`.
  - **Jefe The Wrapped** (`JefeWrapped.tscn`): versión gigante (`3.9 m` de alto, radio `0.9 m`) de The Wrapped; `move_speed = 2.8 m/s`, `contact_range = 3.0 m`.
- **Drops:** esferas azules (Fe), esferas rojas (vida) y Esquirlas de Alma (moneda); ver valores, comportamiento y probabilidades por tipo de enemigo en §11.
- **Jefe secreto:** **Bon** es el **único jefe secreto** de la beta (§7.4). Otros jefes secretos (Malenia, otros animatrónicos) y los eventos especiales siguen en **[FUTURO]**. **Por ahora no hay eventos especiales.**

### 7.1 Variantes de enemigos con habilidades [EXPERIMENTO]

Implementadas en `experiment/sandbox` (a validar con playtest antes de pasar a issue). Cada modelo tiene 3 variantes, distinguidas por un **tinte de color** sobre la textura y un modelo un 10 % más grande; todas las variantes con habilidad activa disparan su animación de ataque al ejecutarla. Los valores viven en `data/enemies/variants/*.tres` y son **propuestas** (`TODO(GDD)`).

| Modelo | Variante | Color | Habilidad | Desde ronda |
|---|---|---|---|---|
| Esqueleto Condenado | Tirador | Azul | Proyectil recto (8 de daño, cada 2 s, aviso 0.4 s) | 3 |
| | Invocador | Verde | 2-4 mini esqueletos (40 % vida, 50 % daño, atacan más rápido), cada 8 s | 3 |
| | Kamikaze | Amarillo | Velocidad ×1.8; explota al llegar (radio 4 m, 50 % del daño a enemigos). A 12 m del jugador suena una mecha con tic-tac en 3D desde el enemigo y una luz naranja parpadea sobre él; el tono y el parpadeo se aceleran al acercarse | 3 |
| Demonio del Averno | Lanzallamas | Rojo | Cono de 5 m; quemadura de 1.5 s, 3 de daño cada 0.5 s | 5 |
| | Escupe-creep | Morado | Proyectil en arco que deja una zona dañina 4 s | 5 |
| | Teletransportador | Cian | Parpadea 0.7 s y reaparece detrás del jugador, cada 6 s | 5 |
| The Wrapped | Cargador | Negro | Aviso de 1 s con línea roja y grito (`Scream_lol`), embestida a `25 m/s` (`Run_Frantic`, 45 de daño); aturde al jugador `0.85 s` (bloquea movimiento, ataque y cámara) y lo empuja (`knockback_speed = 20`); si choca con pared queda aturdido `2.0 s` (`WallSlam_Recover`) | 7 |
| | Blindado | Gris acero | Solo recibe daño por la espalda (arco de 150°); gira muy lento; vida 260 | 7 |
| | Artillero | Naranja | 7 proyectiles rectos (sin gravedad, 12 de daño c/u) disparados uno tras otro cada 0.15 s en abanico de 60° que alterna entre horizontal y vertical; ráfaga cada 3 s | 7 |

Ideas del GDD original sin asignar todavía: **Francotirador de rayo rojo** (2 s de línea de vista y rayo), **Tirador de cono / aro de proyectiles**, **Sacerdote / Estandarte** `[PENDIENTE]` (enemigo soporte que se mantiene atrás proyectando un aura de defensa/curación sobre la horda cercana) y **Bounties / Campeón Dorado** `[PENDIENTE]` (a evaluar tras el nerf de costo creciente en tienda).

- **Aparición:** cada spawn de un modelo tiene 20 % de ser una variante (si hay alguna disponible esa ronda), con máximo 4 variantes vivas.
- **Campeones:** sistema aparte, combinable con cualquier variante. Corona flotante y aura pequeña; vida ×2.5, daño ×1.5, velocidad ×1.1, tamaño ×1.25. 5 % por spawn desde la ronda 5, máximo 2 vivos. Al morir sueltan **10–20 Esquirlas extra** (en 3 pickups) además de las de su tipo. Valores en `data/champion.tres`.

### 7.2 Comportamientos de enemigos (IA) [EXPERIMENTO]

Los enemigos no persiguen todos en línea recta: cada tipo tiene una forma de acercarse, inspirada en los fantasmas de Pac-Man (uno persigue, otro embosca, otro flanquea, otro va y vuelve). Es IA **programada** (reglas simples por enemigo), configurable por datos y sin costo extra de pathfinding.

- **Cómo funciona:** cada `EnemyData` lista uno o varios `BehaviorData` (`data/enemies/behaviors/*.tres`). Al aparecer, el enemigo **sortea uno según su peso**, así un grupo del mismo tipo se reparte en tácticas distintas. El comportamiento elige cada frame un **punto objetivo** y el enemigo navega hacia él con su `NavigationAgent3D` (mismo presupuesto de rutas de `EnemyManager`).
- **Al alcance del golpe** el enemigo va directo y mira al jugador para atacar, salvo los que estén huyendo o retirándose.
- **Las habilidades tienen prioridad:** mientras una habilidad controla el movimiento (aviso de disparo, embestida, teletransporte) el comportamiento se pausa.
- **Programar uno nuevo:** crear un script que extienda `EnemyBehavior` (`scripts/Enemies/Behaviors/`) y sobrescriba `get_target_point()` (y opcionalmente `get_speed_multiplier()`, `faces_player()`, `keeps_target_when_close()` y `on_contact_attack()`); luego un `BehaviorData` que lo apunte con sus parámetros.

| Patrón | Inspiración | Qué hace |
|---|---|---|
| **Perseguidor** | Blinky | Va directo al jugador. |
| **Emboscador** | Pinky | Apunta a un punto por delante del jugador según hacia dónde se mueve, para cortarle el paso. Si el jugador está quieto, o el enemigo ya está a menos de esa distancia, va directo (nunca sigue la mira). |
| **Flanqueador** | Inky | Se abre hacia un costado (lado al azar por enemigo) y entra por el lado; una vez comprometido, persigue. |
| **Golpear y retirarse** | Clyde | Persigue; tras conectar un golpe se aleja ~1.6 s y vuelve a entrar. |
| **Mantener distancia** | — | Si el jugador se acerca, huye en diagonal; si se aleja, se acerca; dentro de su banda se desplaza de lado mirando al jugador. |
| **Órbita** | — | Rodea al jugador cerrando en espiral; al atacar vuelve a abrir el radio y cambia de sentido. |
| **Zigzag** | — | Avanza serpenteando de lado a lado para ser difícil de apuntar. |

| Enemigo | Comportamiento (propuesta, `TODO(GDD)`) |
|---|---|
| Esqueleto Condenado | 50 % Perseguidor · 50 % Flanqueador |
| Demonio del Averno | 60 % Emboscador · 40 % Golpear y retirarse |
| The Wrapped | 70 % Perseguidor · 30 % Emboscador (adelanta 6 m) |
| Esqueleto Tirador | Mantener distancia (8–14 m) |
| Esqueleto Invocador | Mantener distancia (12–18 m): se queda lejos invocando |
| Esqueleto Kamikaze | Zigzag |
| Demonio Lanzallamas | Emboscador (entra a menos de 4.5 m para su cono) |
| Demonio Escupe-creep | Mantener distancia (8–12 m) |
| Demonio Teletransportador | Órbita (radio 7 m) |
| Wrapped Cargador | Mantener distancia (8–15 m): deja carril para la embestida |
| Wrapped Blindado | Perseguidor (gira lento) |
| Wrapped Artillero | Mantener distancia (10–16 m) |
| Jefes y esqueletos invocados | Perseguidor |

**Movimiento en grupo** (`data/enemies/crowd_config.tres`, `TODO(GDD)`), lo aplica `EnemyManager` a todos los enemigos a la vez, encima del comportamiento de cada uno:
- **Separación:** dos enemigos a menos de 1.6 m se apartan; no se apilan aunque se atraviesen entre sí.
- **No hacer fila:** si un enemigo queda detrás de otro visto desde el jugador (menos de 9°), se abre de lado para no compartir la línea de fuego. Así una ráfaga o un tajo no atraviesa a varios en hilera.
- **Cerco:** los que van directo al jugador (perseguidor, emboscador cerca o con el jugador quieto, golpear y retirarse) reciben un ángulo repartido alrededor de él. Rodean por el arco hasta su lado y solo se cierran cuando están alineados; a menos de 3 m van directo a golpear. Mantener distancia, órbita y flanqueo ya tienen su ruta y no entran al cerco.

### 7.3 Jefes por círculo [EXPERIMENTO]

Cada círculo tiene un jefe con ataques que hay que **esquivar**, temáticos de su círculo (§2.1). El **modelo** sigue saliendo al azar entre los 3 jefes de §7 (Esqueleto, Demonio, The Wrapped); lo que pertenece al círculo es el **kit de ataques**. En **El Vacío** (101+) sale cada 10 rondas uno de los 9 kits al azar, sin repetir el anterior.

**Reglas comunes**
- **Fija al jugador:** va directo a Zahariel (no entra en el cerco ni la separación de la horda, §7.2), lo mira siempre y mantiene la presión (si queda lejos, acelera para alcanzarlo). Un jefe puede romper esta regla si su mecánica lo pide (p. ej. teletransportarse a la espalda).
- **Tamaño:** `×1.3` sobre el modelo de jefe actual. **Lucifer siempre es el más grande.**
- **Ritmo:** usa un ataque al azar de su kit cada **7–10 s**; entre medias persigue y pega al contacto. La horda llena los huecos.
- **Horda:** sale con la oleada normal, como hasta ahora (§9).
- **Fases:** ninguna por ahora (el kit es el mismo todo el combate).
- **Avisos:** cada ataque se anuncia con una **marca en el suelo** (círculo o línea roja que se llena), un **sonido propio** y, en los ataques fuertes, la **voz de Lucifer** («esquiva esto»).
- **Stats:** los de §7 (`3,534 HP`, `40` de daño, escalan por ronda); se ajustan en QA.
- **Valores** (daño, radios, tiempos) de cada ataque: **[PENDIENTE]**.

| Círculo | Ataque | Qué hace |
|---|---|---|
| 1. Limbo | Entre mundos | Se desvanece y reaparece **a la espalda** con un tajo; un suspiro y un destello avisan de dónde sale |
| | Almas en pena | Suelta almas lentas que flotan hacia ti y explotan al tocarte; se pueden destruir a tiros |
| | Golpe de llanto | Pisotón que lanza un anillo de almas por el suelo que hay que saltar |
| 2. Lujuria | Encanto | Un beso/proyectil que, si te da, **invierte los controles** 2–3 s |
| | Atracción fatal | Te jala hacia él (con aviso) y remata con un golpe; se corta con dash |
| | Huracán | Viento que te empuja en una dirección unos segundos; hay que caminar contra él o usar coberturas |
| 3. Gula | Devorar | Se come a enemigos de la horda para **curarse y crecer**; conviene matarlos antes de que lleguen a él |
| | Granizo | Marca círculos en el suelo donde cae granizo poco después |
| | Charcos de lodo | Vomita lodo que deja charcos que ralentizan |
| | Tres cabezas | Como Cerbero: tres mordidas en cono seguidas, cada una hacia donde estés |
| 4. Avaricia y Prodigalidad | Peñasco rodante | Empuja una roca de oro que rueda y rebota por la arena |
| | Robar Esquirlas | Cada golpe que te da te roba Esquirlas; las suelta si le pegas fuerte o al morir |
| | Escudo de oro | Es **invulnerable** mientras haya cofres o ídolos en la arena; hay que destruirlos para dañarle |
| | Lluvia de monedas | Monedas que caen y explotan; algunas son reales y se pueden recoger |
| 5. Ira y Pereza | Dos humores | Alterna modo **Ira** (rápido, embiste en cadena) y modo **Pereza** (lento, con un aura que te ralentiza) |
| | Furia creciente | Cuanto más daño recibe, más rápido se mueve y ataca |
| | Emerger del pantano | Se hunde en el suelo y sale bajo tus pies; una burbuja avisa dónde |
| | Ondas de rabia | Pisotones con anillos que se expanden y hay que saltar uno tras otro |
| 6. Herejía | Tumbas ardientes | Brotan sarcófagos que escupen columnas de fuego en línea |
| | Fuego del suelo | Líneas de fuego que avanzan por el suelo hacia ti |
| | Falsa fe | Convierte las esferas de Vida y Fe del suelo en trampas que explotan |
| 7. Violencia | Centauro arquero | Mantiene la distancia y lanza ráfagas de flechas |
| | Marea de sangre | Una ola de sangre cruza la arena; hay que saltarla o subirse a una cobertura |
| | Lluvia de fuego | Copos de fuego caen por toda la arena durante unos segundos |
| | Bosque de espinas | Brotan árboles con espinas del suelo que bloquean el paso y dañan |
| 8. Fraude | Ilusiones | Crea copias de sí mismo; solo el real recibe daño (lo delata, p. ej., su sombra) |
| | Asesino a la espalda | Se vuelve invisible y aparece detrás de ti para apuñalarte |
| | Disfraz | Se encoge y se esconde entre la horda con la forma de un enemigo normal |
| | Robar arma | Te quita el arma equipada unos segundos; obliga a usar la otra |
| 9. Traición | Suelo helado | Congela zonas de la arena: patinas y cuesta frenar |
| | Prisión de hielo | Te encierra en un bloque de hielo que debes romper a golpes antes de que llegue |
| | Viento helado | Ráfagas de alas que te ralentizan y empujan hacia atrás |
| | Puñalada traidora | Algunos enemigos de la horda se vuelven invisibles o explotan al acercarse |
| 100. **Lucifer** | Trono fijo | Habilidad corta: se sienta en el trono, invoca enemigos, te lanza proyectiles y se cura **muy poco** |
| | Alas de Cocito | Bate las alas: viento helado en toda la arena y lluvia de plumas que cortan |
| | Caída del ángel | Salta y cae sobre ti con una onda enorme |
| | Resumen del Infierno | Usa un ataque de cada círculo |

**Implementación (base común):** `BossProfileData` por círculo (`data/enemies/bosses/*.tres`: tamaño, ritmo, fijación y lista de ataques), `BossBrain` (elige un ataque cada 7–10 s y gestiona aviso → golpe), `BossAttack`/`BossAttackData` (base de cada ataque) y `TelegraphMarker` (marca en el suelo). Los ataques concretos aún no están hechos.

### 7.4 Jefe secreto: Bon [BETA]

Cameo de **Bon**, de la serie de terror analógico *The Walten Files*, usado **con permiso de su creador** (§13). Es el **único jefe secreto** del juego en la beta. Issue `#164`.

**Condición:** completar las **10 rondas de un círculo** (rondas 1–10, 11–20…, jefe del círculo incluido) **sin recibir daño**. Cuenta cualquier golpe que llegue a restar HP. Un golpe bloqueado con el escudo no cuenta. Usar el **modo dios** del debug descalifica el círculo. La ruta sale **una sola vez por partida**. No aplica a la ronda 100 (Lucifer) ni al Vacío (101+) **[PENDIENTE]** confirmar.

**Dos rayos:** al matar al jefe de un círculo limpio aparecen **dos rayos de luz** en lugar de uno:

| Rayo | Aspecto | Destino |
|---|---|---|
| Normal | El sello/rayo de luz de siempre (§2.2) | La transición de círculo al azar, como siempre |
| Secreto | **Rojo con estática**, como una interferencia de TV: cortes, ruido y un zumbido eléctrico | La zona secreta del búnker K-9 |

El primer rayo con el que interactúa el jugador (`interact`, F) es el que vale; el otro desaparece.

**Zona secreta (recorrido):** toda la zona usa el **shader de terror analógico** (§13): líneas de escaneo, *tracking* VHS, ruido, aberración cromática, sangrado de color, tonos desaturados y viñeta.

1. **Bosque:** un bosque pequeño y **muy delimitado**. Un sendero estrecho entre árboles densos, con hojas secas y niebla espesa; paredes invisibles impiden salir de la ruta. El sendero lleva hacia dentro del bosque hasta que, de pronto, aparece la puerta.
2. **Búnker K-9:** la fachada del *Storage Facility K-9* (muro de hormigón con musgo, puerta blindada gris con bisagras de pistón, rejilla redonda y el letrero de la empresa), fiel a la foto de referencia. Se abre con `interact`.
3. **Pasillo:** un pasillo largo con **suelo a cuadros blanco y negro**, sucio, con paredes manchadas, fluorescentes rotos que parpadean y tramos muy oscuros. Se camina un rato hasta una puerta con el nombre **«BON»**.
4. **Habitación de Bon:** al abrir la puerta se enciende una luz. La habitación es una **arena cuadrada grande**, casi totalmente a oscuras; solo Bon, parado en una esquina, está bien iluminado y se ve perfecto. Al entrar, Bon **grita abriendo la boca** y empieza la pelea.

**Pelea:** en la beta Bon solo tiene **ataques cuerpo a cuerpo**: daño por contacto, un **zarpazo** en cono corto con aviso y una **embestida** en línea recta con aviso que se esquiva hacia un lado. Usa la barra de vida de jefe. Es **muy difícil**: sus stats son **fijos** (no escalan con la ronda) e iguales a los de **Lucifer en la ronda 100** (multiplicador `1 + 0,1 × 99 = 10,9`): **327 000 HP**, **1 635** de daño por contacto, velocidad **7,7**, y **654** de daño por zarpazo y por embestida (como el golpe más fuerte de Lucifer); ataca cada 2–3,5 s.

**Recompensa y salida:** al matar a Bon el jugador recibe **1000 Esquirlas** y aparece un **rayo de luz**. Este lleva al jugador al **descanso de la ronda siguiente al jefe del círculo** (por ejemplo, ronda 11), con la atmósfera del círculo nuevo.

**Valores provisionales** `TODO(GDD)`: tamaño de la sala (**~24 × 24 m**), largo del bosque (**~40 m**) y del pasillo (**~30 m**).

**Implementación:**
- `SecretRouteTracker` sigue el «sin daño» (escucha `Player.damaged` y `RoundManager.round_started`).
- `CircleTransitionDirector` crea el segundo `CircleSeal` en variante secreta.
- `SecretBunkerTransition` (bolsillo fuera de la arena) carga `scenes/Secret/BunkerZone.tscn`.
- Bon vive en `scenes/Enemies/Bon.tscn` con datos en `data/enemies/bosses/secret/`.
- `BossSpawner.spawn_secret_boss()` emite `secret_boss_died` en vez de `boss_died`, para no disparar otra transición de círculo.

---

## 8. Mercante Anónimo, tienda y mejoras

El Mercante aparece **40 segundos** entre rondas. Al entrar a la tienda:

- **Siempre se ofrecen:** Vida y Fe.
- **Además se sortean 4 opciones** entre mejoras, habilidades y poderes de Fe. Las armas ya no entran en el sorteo aleatorio.
- **Habilidades de armas en tienda:** las habilidades (`HABILIDAD_ARMA`) pueden aparecer poco a poco en el sorteo aunque el jugador aún no tenga equipada esa arma (con menor peso si no la posee), para darlas a conocer, incentivar el cambio de arma y permitir completar todas las mejoras (activas y pasivas) en partidas largas.
- **Exclusión de mejoras especiales de Slam (1 de 3 + tortura visual):** las 3 mejoras especiales de Slam (**Slam Gravitacional**, **Impacto Sagrado** y **Altura Letal**) son mutuamente excluyentes: solo se puede comprar **1 de las 3** por partida. Al comprar una, las otras 2 **siguen saliendo en el sorteo de la tienda**, pero **bloqueadas** (sin poder comprarse), ocupando un slot de oferta como tortura visual.
- **Progresión de tienda [PENDIENTE]:** costo creciente por nivel comprado y menor peso/probabilidad de reaparición tras la primera compra de una mejora (para evitar completar el 100 % de las mejoras antes de ronda 60–70). El Vacío (101+) es el *endgame* pensado para terminar de completarlas (sin nerfear las Esquirlas).
- **Poderes Sagrados (Poderes de Fe) — límite de 3 [PENDIENTE]:** solo se pueden tener **3 Poderes Sagrados** elegidos por partida; una vez elegidos los 3, no se pueden cambiar (`[FUTURO]`: el Mercader o un trato con un demonio podría quitar alguno por un precio o castigo). La **Fe** se mantiene abundante en rondas altas (eficiencia y esferas azules), acorde a que Zahariel es un arcángel.
- **Sorteo de armas sobre el puesto:** desde el **segundo descanso** el Mercader sortea (por peso) y expone hasta 3 armas que el jugador no lleve equipadas como modelos girando sobre peanas, junto al menú. Para comprar una, el jugador **apunta con la mira** al arma y **mantiene** `interact` (F) 0,7 s (el aviso muestra el avance; un toque corto abre la tienda, así no se compra por accidente): se paga su precio y reemplaza el arma del hueco equipado. Las mejoras globales de ese tipo ya compradas se conservan en el arma nueva. Al abrir la tienda se ignoran clics, aceptar y F durante 0,4 s, para que el clic o la F con que se venía jugando no compre nada ni inicie la ronda. El menú de la tienda solo muestra consumibles, mejoras y Fe; las armas se compran sobre el puesto. La **espada + escudo** inicial vuelve a estar disponible en el sorteo si se reemplaza, para poder recuperar el pasivo.

Moneda: Esquirlas de Alma. **[PENDIENTE]** confirmar.

### 8.1 Tabla de poderes y mejoras

Valores base sincronizados con los recursos `.tres` de `armagedon/data/` (`upgrades/`, `faith_powers/` y `weapons/`), sujetos a ajuste en pruebas de QA. Todos los precios están expresados en **Esquirlas de Alma (Esq.)**.

| Nombre | Categoría | Efecto | Precio | Valor por nivel | Nivel máx. |
|---|---|---|---|---|---|
| Vida (curación) | Siempre | Restaura una parte de la vida | 50 Esq. | +30 HP por compra | Sin límite / Siempre disponible |
| Fe (recarga) | Siempre | Restaura una parte de la barra de Fe | 50 Esq. | +30 Fe por compra | Sin límite / Siempre disponible |
| Prob. de crítico (melee) | Melee | Aumenta la probabilidad de crítico de la espada | 100 Esq. | +5% | 5 |
| Daño crítico (melee) | Melee | Aumenta el multiplicador de los críticos de la espada | 100 Esq. | +0.25× | 5 |
| Daño plano (melee) | Melee | Suma daño fijo a cada golpe de la espada | 100 Esq. | +5 daño | 5 |
| Daño % (melee) | Melee | Aumenta en porcentaje el daño de la espada | 120 Esq. | +10% | 5 |
| Prob. de crítico (fuego) | Fuego | Aumenta la probabilidad de crítico del arma de fuego | 100 Esq. | +6% | 8 |
| Daño crítico (fuego) | Fuego | Aumenta el multiplicador de los críticos del arma de fuego | 100 Esq. | +0.20× | 6 |
| Daño plano (fuego) | Fuego | Suma daño fijo a cada disparo | 100 Esq. | +3 daño | 5 |
| Daño % (fuego) | Fuego | Aumenta en porcentaje el daño del arma de fuego | 120 Esq. | +10% | 5 |
| Cadencia | Fuego | Reduce el tiempo entre disparos | 120 Esq. | −10% intervalo entre disparos | 5 |
| Tamaño de cargador | Fuego | Aumenta las balas por cargador | 100 Esq. | +4 balas | 5 |
| Vida máxima | Personaje | Aumenta los HP máximos | 100 Esq. | +20 HP máx. | 5 |
| Vida máxima % | Personaje | Aumenta porcentualmente los HP máximos | 150 Esq. (provisional) | +10 % HP máx. | 5 |
| Defensa % | Personaje | Reduce el daño recibido en porcentaje (multiplicativo) | 140 Esq. (provisional) | −8 % daño recibido | 5 |
| Dash | Personaje | Mejora el dash (añade cargas adicionales de estamina) | 150 Esq. | +1 carga de estamina | 3 |
| Velocidad | Personaje | Aumenta la velocidad de movimiento | 100 Esq. | +10% velocidad | 5 |
| Doble salto (alas) | Personaje | Permite un segundo salto en el aire | 250 Esq. | +1 salto aéreo (desbloqueo) | 1 |
| Dash en el aire | Personaje | Permite usar el dash mientras está en el aire | 250 Esq. | Habilita dash aéreo (desbloqueo) | 1 |
| Oblea (The Wafer) | Personaje | Reduce todo el daño recibido a la mitad | 300 Esq. (provisional) | ×0.5 al daño recibido | 1 |
| Impacto Sísmico (Slam daño) | Personaje | Aumenta el daño del Ground Slam | 120 Esq. (provisional) | +15 daño slam | 4 |
| Onda Expansiva (Slam radio) | Personaje | Aumenta el radio de impacto del Ground Slam | 130 Esq. (provisional) | +1.2 m radio slam | 3 |
| Caída Meteórica (Slam cooldown) | Personaje | Reduce el enfriamiento del Ground Slam | 110 Esq. (provisional) | −0.2 s cooldown slam (mín. 0.25 s) | 3 |
| Slam Gravitacional / Empuje | Personaje | Empuja o lanza hacia atrás/arriba a los enemigos golpeados por el Slam (exclusiva: solo 1 de las 3 especiales; las otras 2 siguen saliendo bloqueadas) | 220 Esq. (provisional) | Desbloqueo exclusivo (1/3) | 1 |
| Impacto Sagrado (Slam Fe) | Personaje | Cada enemigo golpeado por el Slam recupera Fe (+2 a +3 Fe por enemigo; exclusiva: solo 1 de las 3 especiales; las otras 2 siguen saliendo bloqueadas) | 220 Esq. (provisional) | +2.5 Fe por enemigo (exclusivo 1/3) | 1 |
| Altura Letal (Slam altura) | Personaje | El daño y radio del Slam escalan según la altura caída (exclusiva: solo 1 de las 3 especiales; las otras 2 siguen saliendo bloqueadas) | 220 Esq. (provisional) | Escalado por altura (exclusivo 1/3) | 1 |
| Bola de fuego | Poder de Fe | Poder de Fe: lanza una bola de fuego que daña a los enemigos | 150 Esq. | +20 daño (costo: 25 Fe · CD: 4 s) | 3 |
| Curación pasiva | Poder de Fe | Poder de Fe: aumenta la regeneración de vida | 150 Esq. | +2 HP/s (costo: 20 Fe · CD: 8 s) | 3 |
| Daño extra al arma equipada | Poder de Fe | Poder de Fe: suma daño al arma que esté equipada | 150 Esq. | +10 daño (costo: 30 Fe · CD: 10 s) | 10 |
| Sello / Pulso Consagrado | Poder de Fe `[PENDIENTE]` | Emite una onda divina que destruye proyectiles enemigos cercanos y empuja a la horda | 150 Esq. (provisional) | Limpia proyectiles + empuje (costo: 30–35 Fe · CD: 10 s) | 3 |
| Juicio Celestial / Pilar de Luz | Poder de Fe `[PENDIENTE]` | Rayo de luz sobre el área apuntada que daña por segundo y ralentiza enemigos | 150 Esq. (provisional) | Daño/s + slow en 4 m (costo: 35 Fe · CD: 12 s) | 3 |
| Escudo de Gracia / Égida | Poder de Fe `[PENDIENTE]` | Escudo temporal de absorción que al romperse o expirar aturde alrededor | 150 Esq. (provisional) | Absorción temporal (costo: 40 Fe · CD: 14 s) | 3 |
| Lanza de Longino / Castigo | Poder de Fe `[PENDIENTE]` | Jabalina de luz perforante en línea recta; daño masivo contra enemigos marcados o parryables | 150 Esq. (provisional) | Daño perforante en línea (costo: 25 Fe · CD: 6 s) | 3 |
| Fervor del Mártir | Poder de Fe `[PENDIENTE]` | Aumenta velocidad de ataque/disparo y devuelve Fe por baja a cambio de recibir más daño temporalmente | 150 Esq. (provisional) | Buff ofensivo + riesgo (costo: 30 Fe · CD: 15 s) | 3 |
| La Espada en Llamas | Armas y Habilidades | Habilidad de espada: se carga con E y lanza una media luna de fuego que atraviesa enemigos | 200 Esq. | Desbloqueo de habilidad | 1 |
| Pistola | Armas y Habilidades | Reemplaza el arma del hueco equipado por la pistola | 150 Esq. | Reemplazo de arma (ver §6.2) | Reemplazable (sin límite) |
| Escopeta | Armas y Habilidades | Reemplaza el arma del hueco equipado por la escopeta | 250 Esq. | Reemplazo de arma (ver §6.2) | Reemplazable (sin límite) |
| Subfusil | Armas y Habilidades | Reemplaza el arma del hueco equipado por el subfusil | 250 Esq. | Reemplazo de arma (ver §6.2) | Reemplazable (sin límite) |
| Rifle FX-05 | Armas y Habilidades | Reemplaza el arma del hueco equipado por el rifle | 350 Esq. | Reemplazo de arma (ver §6.2) | Reemplazable (sin límite) |
| Espada + escudo | Armas y Habilidades | Reemplaza el arma del hueco equipado por la espada + escudo (recupera el pasivo espada+escudo) | 200 Esq. | Reemplazo de arma (ver §6.2) | Reemplazable (sin límite) |
| Guadañas (Ojo, Caída, Infernal, Angelical, del Segador) | Armas y Habilidades | Reemplaza el arma del hueco equipado por la guadaña elegida (§6.1) | 300 Esq. (provisional) | Reemplazo de arma (ver §6.2) | Reemplazable (sin límite) |
| Habilidades de otras armas (Ricochet, Cazadora de Brujas, Juicio, Ángel Caído, Siega Ígnea, Cosecha, Bala de Dragón, Ráfaga Sagrada, Marca) | Armas y Habilidades | Desbloquea la habilidad única del arma (§6.4) | 200 Esq. (provisional) | Desbloqueo de habilidad | 1 |

> **Notas de balance y economía:**
> - **Coherencia con drops de Esquirlas de Alma (ref. `#25`):** la escala de precios se divide en niveles claros — consumibles siempre disponibles (`50 Esq.`), mejoras incrementales (`100–150 Esq.`), habilidades/movilidad avanzada (`200–250 Esq.`) y armas de tienda (`150–350 Esq.`) — calibrada para coordinar con la cantidad y probabilidad de drops de Esquirlas de Alma definidos en `#25`, de forma que el jugador pueda adquirir 1–2 mejoras o consumibles en descansos tempranos y ahorrar para armas o desbloqueos de mayor impacto.
> - **Costo en Fe de los Poderes de Fe:** además de su precio de compra/mejora en tienda (`150 Esq.` por nivel, hasta nivel 3), cada activación en combate consume energía de la barra de Fe (recuperable mediante esferas azules de enemigos o la recarga de tienda de `+30 Fe` por `50 Esq.`): **Bola de fuego** (`25 Fe`, cooldown `4 s`), **Curación pasiva** (`20 Fe`, cooldown `8 s`) y **Daño extra al arma equipada** (`30 Fe`, cooldown `10 s`).

---

## 9. Oleadas

- **Cantidad constante:** 12 enemigos simultáneos en todas las rondas (1–100); al morir uno se repone otro. El tope duro de 30 (§17) es un límite de seguridad, no un objetivo de aparición.
- **Escalado de stats:** la vida, el daño y la velocidad de cada enemigo se calculan con `stat = base × (1 + 0.1 × (ronda − 1))`. La velocidad se aplica como multiplicador sobre la velocidad base configurada en `data/` y **tiene tope**: deja de subir en la primera ronda de Lujuria (ronda 11, ×2.0); desde ahí solo escalan vida y daño (`EnemyData.speed_scaling_max_round`). El daño usa desaceleración progresiva desde la ronda 10 (`EnemyData.damage_scaling_decay`, `0.04` por defecto): cada ronda suma `0.1 / (1 + 0.04 × max(0, ronda − 10))`, reduciendo suavemente el incremento hasta `~5.67×` en la ronda 100 sin saltos bruscos. Además, los jefes de círculo (`is_boss = true`) multiplican su HP por un factor extra (`1 + 0.08 × (ronda − 1)`, configurable en `EnemyData.boss_hp_extra_per_round`; Lucifer usa `0.0` sobre su base de `280,000 HP`) y atacan cada `4.5–6.5 s` (`2.5–3.5 s` en Lucifer) para garantizar combates de ~60–90 s con ~9–15+ habilidades.
- **Composición por rango de rondas:**

  | Rondas | Enemigos en la horda |
  |---|---|
  | 1 | Esqueleto Condenado |
  | 2–3 | Esqueleto Condenado + Demonio del Averno |
  | 4–9 | Esqueleto Condenado + Demonio del Averno + The Wrapped |
  | 10+ (excepto la 100) | La horda anterior; en las rondas múltiplos de 10 se añade el jefe |
  | 100 | La horda anterior y Lucifer en lugar del jefe |

Sobre la horda pueden salir variantes con habilidad y campeones (§7.1). Configuración en `data/horde_config.tres`.

- **Ronda con jefe:** cada 10 rondas aparece el jefe junto a la horda, nunca solo.
- **Último asesinato de ronda (`[PENDIENTE]`):** al morir el **último enemigo vivo** de la ronda, explota con **más sangre** y aplica un **empuje al jugador sin hacerle daño** (remate estilo *ULTRAKILL*); con los **jefes** el efecto (explosión, sangre y empuje) es aún mayor.
- **Eventos especiales:** ninguno por ahora.
- **Arena y puntos de aparición:** coliseo circular (`coliseo.tscn`, radio `25 m`, ver §10 y `docs/arena_layout.md`) con 4 `SpawnPoints` en `(±15.2, 0.5, ±15.2)` junto a portones diagonales, 6 coberturas en anillo `r ≈ 14 m`, 4 zonas perimetrales de movilidad, `HuecoCentral` (radio `5 m`) y `PlataformaMercader` central (parámetros en `armagedon/data/arena_layout.tres`). En el cielo (`World.tscn`), la luna (`moon_glow.gdshader`) cambia entre 8 fases por ronda y en el círculo de Lucifer (`91–100`) se fuerza luna llena roja.

---

## 10. Arena

Diseño completo, diagrama cenital y justificación de flujo en `docs/arena_layout.md`. Parámetros de balance y límites en `armagedon/data/arena_layout.tres` (`ArenaLayoutData`).

### 10.1 Forma y medidas base
- **Geometría:** Coliseo circular poligonal (`24` lados, estética low-poly PSX) en `armagedon/scenes/World/coliseo.tscn`, con suelo plano, muralla perimetral cerrada y texturizado `TEXTURE_FILTER_NEAREST` compatible con el tinte dinámico de `CircleAtmosphere`.
- **Radio jugable (suelo):** `25.0 m` (diámetro total `50.0 m`, área total `1,963.5 m²`, `~1,885 m²` fuera del foso central).
- **Muralla exterior:** Radio externo `27.0 m` (grosor `2.0 m`), altura `12.0 m`.
- **Punto focal (Norte, `Z = -26 m`):** Aguja de roca elevada (`AgujaTrono`, `Height: 24.0 m`, `Radius: 5.0 m`) incrustada en el muro norte, con línea de visión despejada desde el centro y el spawn del jugador `(0, 0.1, 15)`. La muralla Sur (`(0, 0, 24.6)`) queda libre (antes la usaba la transición «Puerta y escalera», eliminada).
- **Colisiones y rendimiento (§17):** Suelo físico en 8 losas simples (`SueloColision`), un único `StaticBody3D` (`CoberturasColision`) con `BoxShape3D` simples para coberturas y rampas, y cero colisiones en props decorativos, portones o escombros.

### 10.2 Flujo y capacidad (tope de 30 enemigos)
Diseñada para permitir *kiting* continuo sin callejones sin salida ni atascos con el tope de **30 enemigos simultáneos** (`~62.8 m²` transitables por enemigo):
- **Anillo interior libre:** Pasillo continuo de `7.2 m` entre el reborde del Mercante (`r = 5.4 m`) y las coberturas (`r ≈ 12.6 m`).
- **Anillo exterior libre:** Pasillo continuo de `9.2 m` entre las coberturas (`r ≈ 15.8 m`) y la muralla (`r = 25.0 m`).
- **Corredor mínimo garantizado:** ≥ `6.0 m` en todo el circuito (`6.4 m` entre terrazas laterales E/O y ruinas laterales; `≥ 8.3 m` entre coberturas adyacentes).

### 10.3 Coberturas y movilidad vertical
- **Anillo de 6 coberturas (`r ≈ 14.0 m`, `coliseo_arena.gd`):**
  - `2` pilares monumentales al Norte en `(±10, 0, -10)` (base `2.2 m × 2.2 m`, altura `6.2 m`) que enmarcan `AgujaTrono` sin taparla.
  - `2` pilares fracturados al Sur en `(±10, 0, 10)` (base `2.2 m × 2.2 m`, altura `3.8 m`) para mantener líneas de tiro limpias desde el spawn del jugador.
  - `2` ruinas bajas laterales en `(±14, 0, 0)` (muro en ruina al Oeste y columna caída al Este, altura `3.0–3.2 m`) que rompen el anillo lateral sin cerrar el paso.
- **4 zonas perimetrales de movilidad:**
  - `2` terrazas con escalera ancha adosadas a los muros Este y Oeste (`X = ±22.1..24.0`, `Z = 0`, altura `1.3 m`) con colisión en rampa inclinada suave (sin peldaños que traben *dash* o enemigos).
  - `2` bordillos bajos flanqueando `AgujaTrono` en `(±7.2, 0, -21.8)` (altura `1.15 m`, base `2.8 m × 2.8 m`) diseñados para encadenar salto, doble salto y dash aéreo.

### 10.4 Puntos de aparición de enemigos (`#54`)
- **Portones visuales:** `4` arcos con reja (`arch.fbx` + `arch_fence.fbx`, sin colisión) adosados a la muralla interior (`r = 24.3 m`) en las diagonales **NE (`45°`)**, **NO (`-45°`)**, **SE (`135°`)** y **SO (`-135°`)**, acompañados de luces cálidas parpadeantes sin sombras y ceniza ambiental ligera.
- **Marcadores de spawn (`SpawnPoints`):** `4` `Marker3D` en `(±15.2, 0.5, ±15.2)` (`r = 21.5 m`). `HordeSpawner` y `BossSpawner` validan cada aparición contra `arena_layout.tres` (margen al muro, `HuecoCentral`, coberturas, bordillos y separación mínima) y hacen cumplir el tope duro de `30` enemigos simultáneos.

### 10.5 Zona del Mercante (`#55`)
- **Ubicación:** Centro exacto de la arena `(0, 0, 0)`, dentro de `HuecoCentral` (radio `5.0 m`, diámetro `10.0 m`, reborde metálico decorativo a `r = 5.4 m`).
- **Estética:** Quiosco circular gótico de 8 lados (`merchant_npc.tscn` + `merchant_stall_props.gd`) con base de piedra/metal oscuro, mostrador circular bajo de madera envejecida, 8 postes delgados, techo cónico octogonal con remate superior, una sola linterna interior cálida y props decorativos sin colisión (barriles, cajas, cofre, velas y cajas de munición).
- **Comportamiento del elevador (`PlataformaMercader` / `KioskBody`):**
  - *Durante la ronda:* La base circular sella `HuecoCentral` al ras del suelo (`y = 0.0 m`) y el quiosco permanece retraído en `y = -5.4 m` (oculto), dejando el centro completamente transitable.
  - *Durante el descanso (40 s):* El quiosco asciende en `1.5 s` hasta `y = 0.0 m`, revelando al Mercante Anónimo, la interacción `[F]`, el atajo `[N]` para iniciar la siguiente ronda y los 3 aros de luz alrededor del puesto con armas 3D a partir del 2.º descanso.

## 11. Objetos y drops

No hay cajas de munición porque la munición es infinita. Los enemigos derrotados pueden soltar tres tipos de objetos recolectables en la arena, calibrados con la economía de la tienda (§8.1, `#22`).

### 11.1 Valor y comportamiento de cada drop

| Objeto | Efecto / Valor base | Agrupación y reglas | Recolección y tiempo de vida |
|---|---|---|---|
| **Esfera azul** (Fe) | Restaura **+15 Fe** por esfera (los Poderes de Fe cuestan 20–30 Fe; la recarga en tienda da +30 Fe por 50 Esq.) | 1 esfera por unidad sorteada; solo se consume si la barra de Fe no está llena | Radio de atracción magnética **`2.5 m`** (velocidad `12.0 m/s`, recolección a `< 0.8 m`). Desaparece tras **`25 s`** (parpadeo en los últimos `5 s`) o se limpia al iniciar la siguiente ronda |
| **Esfera roja** (Vida) | Restaura **+15 HP** por esfera (base de 100 HP; la curación en tienda da +30 HP por 50 Esq.) | 1 esfera por unidad sorteada; solo se consume si los HP no están al máximo | Radio de atracción magnética **`2.5 m`** (velocidad `12.0 m/s`, recolección a `< 0.8 m`). Desaparece tras **`25 s`** (parpadeo en los últimos `5 s`) o se limpia al iniciar la siguiente ronda |
| **Esquirlas de Alma** (Moneda) | **`10 Esq.`** por esquirla base (moneda para la tienda del Mercante) | Si un enemigo suelta más de `10 Esq.`, se agrupa en **1 pickup** con el monto total (enemigos normales) o en **`3–5` pickups** de mayor denominación (Jefes y Lucifer) para no saturar nodos en pantalla (§17) | Radio de atracción magnética **`2.5 m`** (`radio_recoleccion` en `currency_config.tres`, velocidad `12.0 m/s`, recolección a `< 0.8 m`). Desaparece tras **`25 s`** (parpadeo en los últimos `5 s`) o se limpia al iniciar la siguiente ronda |

### 11.2 Probabilidad y cantidad de drops por tipo de enemigo

Cada columna se evalúa de forma independiente al morir el enemigo (un mismo enemigo siempre otorga Esquirlas de Alma y, adicionalmente, puede soltar esferas de Fe y/o Vida):

| Tipo de enemigo | Esquirlas de Alma (prob. y cantidad) | Esfera azul / Fe (prob. y cantidad) | Esfera roja / Vida (prob. y cantidad) |
|---|---|---|---|
| **Esqueleto Condenado** | `100%` · **10 Esq.** (1 pickup base) | `15%` · **1 esfera** (+15 Fe) | `10%` · **1 esfera** (+15 HP) |
| **Demonio del Averno** | `100%` · **15–20 Esq.** (1 pickup agrupado) | `25%` · **1 esfera** (+15 Fe) | `20%` · **1 esfera** (+15 HP) |
| **The Wrapped** | `100%` · **30–40 Esq.** (1 pickup agrupado) | `40%` · **1–2 esferas** (+15 a +30 Fe) | `35%` · **1–2 esferas** (+15 a +30 HP) |
| **Jefe** (rondas 10, 20…) | `100%` · **100–150 Esq.** (agrupado en 3–5 pickups) | `100%` · **2–3 esferas** (+30 a +45 Fe) | `100%` · **2–3 esferas** (+30 a +45 HP) |
| **Lucifer** (ronda 100) | `100%` · **300 Esq.** (agrupado en 5 pickups de 60 Esq.) | `100%` · **4 esferas** (+60 Fe) | `100%` · **4 esferas** (+60 HP) |

- **Variantes con habilidad (§7.1):** sueltan lo mismo que su modelo base (p. ej. el Esqueleto Tirador, como el Esqueleto Condenado).
- **Campeones:** además de lo de su tipo, **10–20 Esquirlas extra** repartidas en 3 pickups (`data/champion.tres`).
- **Esqueletos invocados** por el Invocador: **no sueltan nada**, para que no se puedan farmear Esquirlas dejando vivo al Invocador.

> **Coherencia económica y nota técnica:**
> - **Rendimiento por ronda:** con una densidad típica de 15–20 bajas en rondas normales, una ronda rinde aprox. **150–300 Esq.** según la composición de enemigos (ronda 1 de solo Esqueletos ≈ 150–200 Esq.; rondas con Demonios y The Wrapped ≈ 220–300+ Esq.), alineado con los precios de `#22` (consumibles `50 Esq.`, mejoras `100–150 Esq.`, habilidades `200–250 Esq.` y armas `150–350 Esq.`). Las probabilidades moderadas de esferas de Vida y Fe sostienen el ritmo del combate sin volver innecesarios los consumibles de la tienda.
> - **Implementación configurable (`#64` y `#95`):** todos estos valores (cantidades, probabilidades, montos de restauración, radio magnético `2.5 m` y tiempo de vida) se expondrán como constantes configurables en recursos `Resource` dentro de `armagedon/data/` (p. ej. `EnemyData`, `CurrencyData` y un recurso de configuración de drops) y usarán pooling de pickups (§17.5), sin valores hardcodeados en los scripts, para facilitar su implementación en **`#64`** (Drops) y el ajuste fino en **`#95`** (Pruebas de balance).

---

## 12. Interfaz

**HUD** (parte inferior):
- **HP** (barra roja) y **Fe** (barra azul).
- **Estamina:** 3 cargas.
- **Ranuras de poderes** (centro): íconos de ejemplo, solo boceto (no son necesariamente poderes de Fe).
- **Munición:** cargador (la reserva es infinita).
- **Mira** al centro: un punto dorado.
- **Estilo:** HUD gótico único (`data/ui/hud/gothic.tres`): emblema dorado con la vida, barra de Fe, cargas de dash, Esquirlas en una placa a la izquierda del arco de munición (abajo a la derecha), ronda y cronómetro en una placa arriba a la izquierda, y el medidor de estilo (Score y combo) arriba a la derecha.
- **Indicador de daño:** un arco rojo alrededor de la mira apunta hacia quien pegó (sigue el giro del jugador) y se desvanece en ~1,3 s; el daño sin origen (zonas) enciende un anillo tenue.
- **Ronda actual** y **cronómetro** (ascendente desde 00:00), arriba a la izquierda.
- **Medidor de estilo** (arriba a la derecha): Score, letra del combo (D..SSS) con su título y bajas, multiplicador, barra que se vacía hasta que expira el combo y un feed con los últimos puntos (`+120 DEMONIO`, `+2,000 RONDA`), §16.1.

**Menús:** splash ("Presiona cualquier tecla para descender"), tienda del Mercante. **Pantalla de Score** al escapar (`scenes/UI/ScoreScreen.tscn`, tras el destello blanco): marco gótico con rayos de luz y brasas, título y subtítulo (ronda y tiempo jugado), emblema con el rango E..SSS (§16.3) que cae como un sello, desglose animado (bajas, mejor combo, rondas, bono de tiempo, Fe), total que cuenta hacia arriba, mejor Score y aviso de nuevo récord. Enter salta la animación; otra pulsación (o clic en «Continuar») vuelve al menú. **[PENDIENTE]** pausa. **Opciones:** límite de FPS y V-Sync (ver §17.4); el resto de ajustes **[PENDIENTE]**.

**Pantalla de inicio** (`scenes/UI/PlayMenu.tscn`, escena principal): fondo 3D en vivo (`scenes/UI/TitleStage.tscn`) con la sala de ladrillo morado, la Puerta del Infierno de la intro (calavera, pentagramas), el rayo rojo, pilares con antorchas, brasas y Zahariel de espaldas con las alas abiertas (clip `splash_pose`); la cámara orbita despacio. Encima, el logo «Armageddon» y "Presiona cualquier tecla para descender" parpadeando. Al pulsar cualquier tecla, botón del mouse o del mando, el logo sube y aparece el menú: **Jugar** (elegir slot), **Configuración** y **Salir**.

**Selección de partida:** tres tarjetas «lápida» (`scenes/UI/SaveSlotCard.tscn`) con número romano (I, II, III), emblema, mejor Score y mejor ronda; las vacías dicen «Nueva cruzada» y las dañadas «Archivo dañado» (no se pueden jugar, solo borrar). Borrar pide confirmación (no se puede deshacer). Al enfocar una tarjeta, la cámara del fondo se acerca a Zahariel, gira hacia ella y el rayo y el aura destellan.

**Configuración general:** audio (Master, Música, SFX, Voz), idioma, gráficos y controles son **globales del juego**, no del slot: se guardan en `user://settings.cfg` (autoload `DisplayConfig`) y se editan con el mismo panel (`scenes/UI/SettingsPanel.tscn`) desde el menú principal y desde la pausa. Los slots (`user://save_slot_N.cfg`) solo guardan progreso: mejor Score, mejor ronda e intro vista.

---

## 13. Dirección de arte

- Low-poly PSX: modelos de 300–1,200 triángulos, texturas de 256–500 px.
- Resolución interna 640×480 o 320×240, Nearest-Neighbor, vertex snapping, dithering. Detalles de compatibilidad y rendimiento en §17.8 y §17.9.
- **Feedback de impacto (`[PENDIENTE]`):** añadir una **aberración cromática sutil** durante el *hit-stop* para reforzar visualmente los golpes fuertes.
- Paleta: rojos y negros del Infierno, dorado para Zahariel y lo divino, azul para el Mercante.
- **Fuentes:** la interfaz (menús, pausa, opciones, tienda, Score) usa la fuente del proyecto, **RetroByte**; el HUD del jugador usa las suyas (`data/ui/hud/gothic.tres`). Quitar el suavizado al importar las fuentes pixel se probó y se descartó: se veían peor.
- **Interfaz en alta resolución:** la ventana escala en modo `canvas_items` con 640×360 como tamaño base. La interfaz (HUD, menús, tienda) se dibuja a la resolución real de la pantalla, con letras finas. El 3D se renderiza cerca de la resolución interna (escalado 3D, ahorro en iGPU) y `PsxPostProcess`, en una capa por debajo de toda la interfaz, lo pixela a 640×360 con dithering.
- **Terror analógico (zona secreta, §7.4):** un shader de pantalla imita una cinta VHS vieja (líneas de escaneo, *tracking* que tiembla en bandas, ruido, aberración cromática, sangrado de color, tonos desaturados verdosos/sepia, viñeta y tirones de imagen ocasionales). Solo se activa en la zona secreta y se suma al dither PSX.

| Uso | Autor / Pack | Licencia |
|---|---|---|
| Espada y escudo | Amos — PSX weapon pack | CC0 |
| Guadañas (5 modelos) | Propios del equipo, hechos en Blender (Guadaña del Ojo: diseño original inspirado en una referencia, sin copiarla) | Propios |
| Brazos y armas de fuego | Kuptchi — PSX-Weapons Assets | Libre sin atribución |
| Esqueleto | Puck — PSX Low Poly Skeleton | CC0 |
| Rifle FX-05 | Puck — PSX Rifle Free | CC0 (sin atribución requerida) |
| Demonio del Averno | Max Damage — Zombie low-poly | Requiere atribución |
| The Wrapped | Codyanka — THE WRAPPED | CC0 (dominio público) |
| Personajes / monstruos (referencia de diseño) | Elbolilloduro — Characters PSX | Licencia propia: uso comercial y no comercial sin atribución; prohibido re-subir el pack |
| Calavera de carnero (puerta de la intro) | Loïc Norgeot — Lowpoly Animal Skulls - 1 (Sketchfab), modificada a PSX | Requiere atribución (CC BY 4.0) |
| `SFX_Sword_Slash` | CogFireStudios — Hit Swing Sword Small 3 (freesound 547041) | CC0 |
| `SFX_Pistol_Fire` | Kodack — Pistol Shot (freesound 253736) | CC0 |
| `SFX_Shotgun_Pump` | Dentrabert — Shotgun Pump (freesound 673320) | CC0 |
| `SFX_Rifle_FX05` | Rijam — Rifle Shot M1 Garand (freesound 385785) | CC0 |
| `SFX_Mag_Reload` | serøutōnin--deprivěd — Glock magazine reload (freesound 854460) | CC0 |
| `SFX_Skeleton_Rattle` | DARKSOUL3303 — Rugido 109 (freesound 759818) | CC0 |
| `SFX_Demon_Roar` | NoahBangs — Demon Laugh 1 (freesound 587951) | Requiere atribución (CC BY 4.0) |
| `SFX_Wrapped_Scream` | DangAdv64 — Monster Scream Death (freesound 398802) | CC0 |
| `SFX_Shard_Pickup` | The Audio Horizon SFX — Money Transition / Coin Whoosh (YouTube) | Royalty Free (declarado por el autor) |
| `SFX_Divine_Restore` | Qvantor — Heal Restore (freesound 878621) | CC0 |
| `SFX_Bell_Truce` | SignatureSoundsOrg — Bells of St. Peter & Paul (freesound 870015) | CC0 |
| `SFX_Upgrade_Buy` | Esteban Yepes — Caja Registradora (SoundCloud) | Requiere atribución |
| `SFX_Fall_Impact` | Vrymaa — Body Fall, heavy dangerous (freesound 734629) | CC0 |
| `SFX_Grace_Shatter` | matthewHoldenSound — Crystal class shatter (freesound 542565) | CC0 |
| Bon, búnker K-9 y marca *Bunny Smiles* (jefe secreto, §7.4) | Martin Walls — *The Walten Files*; modelo base `K9 Bon` (autor **[PENDIENTE]**), reducido a PSX | **Permiso del creador** para usarlos en el juego (la prueba la conserva Sadrach) |
| Logo «Armageddon» (pantalla de inicio) | Recortado del concept art del equipo (`assets/textures/ui/title_logo.png`) | Propio |
| Fuente de las interfaces (menús, pausa, opciones, tienda, Score) | RetroByte — Igor Ovsyannykov (`assets/fonts/RetroByte.ttf`) | **[PENDIENTE]** confirmar licencia (no hay archivo de licencia en el repo) |
| Fuente de texto anterior (UI) | Pixelify Sans — The Pixelify Sans Project Authors (`assets/fonts/`) | OFL 1.1 |
| Fuente de números (HUD) | Jersey 10 — The Soft Type Project Authors (`assets/fonts/`) | OFL 1.1 |

---

## 14. Audio

Efectos a 22.05 kHz / 16 bits.

| Pista | Uso | Estilo |
|---|---|---|
| "Coro de Ceniza" | Menú, splash, créditos | Órgano distorsionado, coros sintéticos |
| "Liturgia del Plomo" | Rondas normales | Industrial metal / dark synth, 145 BPM |
| "Santuario de Azufre" | Descanso con el Mercante | Campanas, viento, clavecín, 80 BPM |
| "Heraldo del Abismo" | Rondas de jefe | Orquesta barroca + breakcore, 165 BPM |

**Efectos:** `SFX_Sword_Slash`, `SFX_Pistol_Fire`, `SFX_Shotgun_Pump`, `SFX_Rifle_FX05`, `SFX_Mag_Reload`, `SFX_Skeleton_Rattle`, `SFX_Demon_Roar`, `SFX_Wrapped_Scream`, `SFX_Shard_Pickup`, `SFX_Divine_Restore`, `SFX_Bell_Truce`, `SFX_Upgrade_Buy`, `SFX_Fall_Impact`, `SFX_Grace_Shatter`.

**Zona secreta (§7.4):** grito de Bon (`SFX_Bon_Scream`), ambiente de bosque, zumbido de fluorescentes y ruido de cinta. **[PENDIENTE]** fuentes con licencia.

**Voz de Lucifer:** sin cuerpo; líneas procesadas (grave, reverb, lo-fi). Baja la música 30% durante 3 s al hablar. Se burla al inicio, anuncia jefes y ríe cuando HP < 20%.

---

## 15. Guión y storyboard

| Escena | Disparador | Cámara | Texto / voz | Audio |
|---|---|---|---|---|
| 1. Splash | Arranque | Cámara lenta orbitando a Zahariel | "ARMAGEDDON — Presiona cualquier tecla para descender" | "Coro de Ceniza" |
| 2. Caída | Inicio. **Primera partida del slot:** cinemática "Descenso al abismo" en 3ª persona (~32 s, se salta manteniendo ENTER/ESC) y después la caída en 1ª persona. **Siguientes partidas:** solo la caída en 1ª persona | De ruinas grises a abismo rojo; el aura dorada se apaga | Narrador: "Purgar la Tierra no bastó. Al cruzar el umbral del Infierno, tu gracia divina se ha extinguido." Lucifer: "Bienvenido a mi reino, Zahariel... Aquí eres solo carne y hierro. ¡Que empiece la cacería!" | Caída, cristal roto, risa |
| 3. Rondas | Ronda activa | FOV 90°, weapon bob | Ronda 4, aparece The Wrapped: "Mis torturadores reclaman tus huesos." | "Liturgia del Plomo" |
| 4. Descanso | Fin de ronda | Aparece el Mercante | "Las almas que siegas pesan en tus manos, Arcángel... Dámelas, y te daré con qué matar a un dios." | Campana, "Santuario de Azufre" |
| 5. Escape (nueva) | HP = 0 | Un aro de luz envuelve a Zahariel y lo eleva al Cielo | **[PENDIENTE]** línea | **[PENDIENTE]** |

**Lámina de storyboard "Descenso al abismo"** (`scenes/Cinematics/intro_descent.tscn`, solo la primera vez por slot; `SaveManager.intro_seen`):

| Toma | Plano | Duración | Acción | Aura |
|---|---|---|---|---|
| 1 | General, cámara fija | 4 s | Ruinas grises bajo ceniza; Zahariel avanza por la avenida hacia las puertas | 100 % |
| 2 | Medio largo, contrapicado (tilt ↑) | 3 s | Se detiene ante el umbral; la grieta entre las hojas late en rojo | 100 % |
| 3 | General, cámara baja | 4 s | Puerta: muro de ladrillo, marco de piedra de castillo con arco apuntado, calavera con cuernos y un pentagrama en cada hoja. Las hojas se abren de par en par hacia dentro; luz roja inunda la avenida; Zahariel a contraluz | 100 % |
| 4 | Primer plano, dolly in | 3 s | Cruza el umbral; el aura parpadea y saltan chispas de las alas | 40 % |
| 5 | Detalle, cámara lateral | 3 s | El aura se extingue; el guantelete aprieta la empuñadura. Disuelve de gris a rojo | 0 % |
| 6 | General, travelling lateral | 5 s | El abismo: ríos de lava, agujas de roca, cadenas colosales; Zahariel al borde del acantilado | 0 % |
| 7 | General, contrapicado (tilt ↑) | 5 s | El Coliseo de la arena sobre una meseta en el mar de lava; tilt por la AgujaTrono hasta el trono de su cumbre, contra el sol rojo. **[PENDIENTE]** modelo de Lucifer sentado (hueco `LuciferSlot`) | 0 % |
| 8 | Sobre el hombro, dolly in lento | 5 s | Desde el acantilado sur (como el spawn), la horda despierta sobre las murallas del Coliseo; funde a negro y sigue la caída en 1ª persona | 0 % |

Clave de color: gris ceniza (Tierra, tomas 1-3), oro (gracia de Zahariel, se apaga en 4-5), rojo (Infierno, de la toma 4 al final). Voces y diálogos **[PENDIENTE]**: las graba el equipo.

---

## 16. Score

Premia la agresividad en combate (combos sin recibir daño), la eficiencia al limpiar rondas y el progreso en el descenso. El golpe crítico **no** afecta el puntaje. El Score no tiene tope artificial de 9 dígitos (usa entero de 64 bits hasta `~9.22E18`) y se muestra en notación científica (`1.00E10`) a partir de `10^10` (`1E10`).

### 16.1 Combo y multiplicador
- **Inicio del combo:** matar **2 enemigos en `≤ 2 s`**. La primera baja puntúa a `×1.0`; al concretarse la segunda dentro de la ventana, el combo inicia con `bajas_en_combo = 2`.
- **Extensión del combo:** cada baja adicional dentro de la ventana de mantenimiento suma `+1` a `bajas_en_combo` y aumenta el multiplicador.
- **Ventana de expiración:** si pasan **`4 s`** sin matar a ningún enemigo, el combo expira (`bajas_en_combo = 0`, multiplicador vuelve a `×1.0`). Cada baja recarga la ventana completa. (Antes `0.5 s` / `1.5 s`: se relajó porque mantener el combo era demasiado difícil.)
- **Golpe recibido:** recibir un golpe **recorta el combo a la mitad** (`bajas_en_combo = floor(bajas × 0.5)`); si queda por debajo de 2, se rompe (`×1.0`). No resta puntos acumulados.
- **Medidor de estilo (HUD):** según `bajas_en_combo` se muestra una letra con el mismo título celestial que el rango final (§16.3): **D** (2 bajas), **C** (5), **B** (9), **A** (14), **S** (20), **SS** (28), **SSS** (40, tope `×5.0`), con una barra que se vacía hasta que expira el combo.
- **Fórmula oficial del multiplicador:** `multiplicador = min(1.0 + 0.1 × bajas_en_combo, 5.0)`. El tope de **`×5.0`** se alcanza a las **40 bajas consecutivas** en combo. El puntaje de cada baja se redondea al entero más cercano (`roundi`).

### 16.2 Tabla de puntos base y bonos

| Evento | Puntos base | Aplica multiplicador | Notas |
|---|---|---|---|
| **Esqueleto Condenado** | `50` | Sí (`× combo`) | Enemigo básico (desde ronda 1) |
| **Demonio del Averno** | `120` | Sí (`× combo`) | Enemigo intermedio (desde ronda 2) |
| **The Wrapped** | `350` | Sí (`× combo`) | Enemigo pesado (desde ronda 4) |
| **Jefe** (rondas 10, 20…) | `2,500` | Sí (`× combo`) | Jefe cada 10 rondas |
| **Lucifer** (ronda 100) | `15,000` | Sí (`× combo`) | Jefe final de la ronda 100 |
| **Ronda superada** | `500 × n.º de ronda` | No | Escala linealmente (ej. R1 = `500`, R4 = `2,000`, R10 = `5,000`) |
| **Bono de ronda por tiempo** | `1,000 × factor` (Score) / `100 × factor` (Esq.) | No | Sin límite de tiempo (§3 y `round_config.gd`): `factor = max(0.25, 90 / (90 + t))` según los segundos `t` que tardó la ronda |
| **Fe recuperada (esfera azul)** | `15 / esfera` | No | Equivalente a `1 pt` por punto de Fe restaurado (no aplica a la recarga comprada en tienda) |
| **Poder de Fe recuperado** | `250 / nivel` | No | Al adquirir o subir de nivel un Poder de Fe en la tienda |
| **Golpe recibido** | `0` (sin resta) | — | **Recorta el combo a la mitad** (se rompe si quedan menos de 2 bajas). Se elimina la penalización previa de `−50` para evitar puntajes negativos y centrar el castigo en perder el multiplicador |

### 16.3 Tabla de rangos

Al finalizar la partida (escape con HP = 0), la pantalla de Score asigna un rango según el puntaje total alcanzado:

| Rango | Título | Umbral de puntaje | Referencia de partida |
|---|---|---|---|
| **E** | Penitente | `0 – 9,999 pts` | Partida inicial (rondas 1–2) |
| **D** | Alma Errante | `10,000 – 24,999 pts` | Supervivencia temprana (rondas 3–4) |
| **C** | Centinela Caído | `25,000 – 49,999 pts` | Rondas 5–7 |
| **B** | Verdugo Celestial | `50,000 – 89,999 pts` | Partida sólida con combos regulares (rondas 8–9) |
| **A** | Serafín de Guerra | `90,000 – 149,999 pts` | Supera al primer Jefe (ronda 10+) con combos constantes |
| **S** | **Arcángel Supremo** | `150,000 – 249,999 pts` | Varios jefes y combos altos |
| **SS** | Trono Ardiente | `250,000 – 399,999 pts` | Dominio total cerca de `×5.0` |
| **SSS** | Mano de Dios | `400,000+ pts` | Descenso profundo con combos al tope y rondas limpias |

Cada letra tiene un único título, el mismo en el medidor de estilo del HUD y en la pantalla de Score. D–S son los títulos originales del GDD (S = «Arcángel Supremo», #106); **E, SS y SSS y todos los umbrales son provisionales** (configurables en `data/score_config.tres`, a revisar en el balanceo #95).

### 16.4 Ejemplo recalculado (Ronda 4)

Sustituye el ejemplo anterior (`46,540 pts`), que quedó obsoleto tras el cambio de reglas. Ejemplo paso a paso de una **Ronda 4** con 9 bajas, 1 golpe recibido, 4 esferas de Fe recogidas, 1 Poder de Fe adquirido en el descanso y `25 s` sobrantes:

| Paso | Evento | Cálculo | Puntos |
|---|---|---|---|
| 1 | Baja 1: Esqueleto Condenado (sin combo, `×1.0`) | `50 × 1.0` | `50` |
| 2 | Baja 2 (`≤ 0.5 s`): Esqueleto Condenado (inicia combo, `bajas = 2`, `×1.2`) | `50 × 1.2` | `60` |
| 3 | Baja 3 (`≤ 1.5 s`): Demonio del Averno (`bajas = 3`, `×1.3`) | `120 × 1.3` | `156` |
| 4 | Baja 4 (`≤ 1.5 s`): Demonio del Averno (`bajas = 4`, `×1.4`) | `120 × 1.4` | `168` |
| 5 | Baja 5 (`≤ 1.5 s`): The Wrapped (`bajas = 5`, `×1.5`) | `350 × 1.5` | `525` |
| — | *Subtotal secuencia 1* | `50 + 60 + 156 + 168 + 525` | **`959`** |
| 6 | **Golpe recibido** (rompe combo → `bajas = 0`, `×1.0`, sin resta de puntos) | `0` | `0` |
| 7 | Baja 6: Esqueleto Condenado (sin combo, `×1.0`) | `50 × 1.0` | `50` |
| 8 | Baja 7 (`≤ 0.5 s`): Demonio del Averno (inicia combo, `bajas = 2`, `×1.2`) | `120 × 1.2` | `144` |
| 9 | Baja 8 (`≤ 1.5 s`): The Wrapped (`bajas = 3`, `×1.3`) | `350 × 1.3` | `455` |
| 10 | Baja 9 (`≤ 1.5 s`): The Wrapped (`bajas = 4`, `×1.4`) | `350 × 1.4` | `490` |
| — | *Subtotal secuencia 2* | `50 + 144 + 455 + 490` | **`1,139`** |
| 11 | Fe recuperada (4 esferas azules recogidas) | `4 × 15` | `60` |
| 12 | Poder de Fe recuperado (1 compra en tienda) | `1 × 250` | `250` |
| 13 | Ronda 4 superada | `500 × 4` | `2,000` |
| 14 | Bono por tiempo restante (`25 s` sobrantes) | `25 × 100` | `2,500` |
| — | *Subtotal bonos* | `60 + 250 + 2,000 + 2,500` | **`4,810`** |
| **Total** | **Score obtenido en Ronda 4** | **`959 + 1,139 + 4,810`** | **`6,908 pts`** |

> **Nota técnica (`#101–#106` y `#95`):** todos los parámetros del sistema de Score — puntos base por enemigo, incremento de combo (`0.1`), tope (`×5.0`), ventanas de inicio (`2 s`) y expiración (`4 s`), recorte por golpe (`0.5`), bonos de ronda/tiempo/Fe y umbrales de rango — se expondrán como constantes configurables en un `Resource` dentro de `armagedon/data/` (ej. `score_config.tres`), sin valores hardcodeados en código, para facilitar la implementación en `#101–#106` y el balanceo final en `#95`.

> **Nota técnica (`#101–#106`):** las bajas se consumen desde `EnemyEvents.enemy_died` (contrato en `AGENTS.md` → “Eventos globales de gameplay”), no desde `take_damage()` ni sondeando el grupo `enemies`; los puntos base salen del `Resource` indicado arriba, no de comparar `enemy_type` en código. Los timers de combo deben ignorar el hit-stop (`Engine.time_scale = 0`).

---

## 17. Rendimiento y alcance

- Meta: 60 FPS en las 4 PCs (la más modesta: AMD Ryzen 5 serie 7000 + gráficos AMD integrados + 8 GB de RAM).
- Tope de 30 enemigos a la vez.
- **Fuera de alcance de la beta:** multijugador, jefes secretos (salvo **Bon**, §7.4), eventos especiales y guardado entre partidas.

Principio: medir antes de optimizar (Profiler y Monitors de Godot, siempre sobre un build exportado, no sobre el editor). Las técnicas de abajo se aplican poco a poco, cuando existe el contenido que las necesita.

### 17.1 Culling (qué se dibuja)

- **Frustum culling:** Godot lo hace **automáticamente**. Consiste en no dibujar lo que está fuera del campo de visión de la cámara. No requiere configuración ni código.
- **Occlusion culling:** no dibujar lo que queda tapado por paredes u obstáculos grandes. Se usa `OccluderInstance3D` y se aplica al diseñar la arena (§10) y su blockout. En una arena muy abierta aporta poco.
- **Visibility range (LOD manual):** `visibility_range_end` en los `GeometryInstance3D` para ocultar o simplificar objetos lejanos. Con modelos low-poly (§13) se usa solo si el Profiler lo pide.

### 17.2 Física y colisiones

- Solo formas simples (cápsula, caja, esfera). **Nunca** mallas trimesh en objetos dinámicos ni en enemigos.
- Capas y máscaras de colisión nombradas en Project Settings (por ejemplo: Player, World, Enemy). Cada objeto colisiona únicamente con las capas que necesita, para no calcular colisiones inútiles. **[PENDIENTE]** tabla final de capas.
- Arena final con `StaticBody3D` + `BoxShape3D`, no con `CSGBox3D` (el CSG es válido solo para el blockout). Paredes y suelo con grosor real, para evitar que raycasts o movimientos rápidos los atraviesen.

### 17.3 IA de enemigos

- Los enemigos **no** calculan su ruta en cada frame. Recalculan el destino con un temporizador de **0.1 a 0.2 s** (actualmente `NAV_UPDATE_INTERVAL = 0.15 s` en `Enemy`, guardando la última dirección en caché entre intervalos).
- El recálculo va **escalonado**: cada enemigo arranca con un desfase aleatorio (`0` a `NAV_UPDATE_INTERVAL`), de modo que no todos recalculan en el mismo frame.
- El tope de 30 enemigos simultáneos (§7) acota el costo total.
- Intervalo configurable en `armagedon/data/`. **[PENDIENTE]** mover `NAV_UPDATE_INTERVAL` a `EnemyData` si hace falta ajustarlo por tipo de enemigo.

### 17.4 Ajustes de rendimiento (opciones del jugador)

- **Límite de FPS:** 30, 60, 144, 180 o ilimitado. **[PENDIENTE]** valor por defecto (propuesta: 60, igual que la meta). Mientras no exista el menú, el autoload `DisplayConfig` (`scripts/Settings/display_config.gd`) aplica 180 FPS y V-Sync activado, y guarda la elección en `user://settings.cfg`.
- **V-Sync:** activado o desactivado.
- Se guardan como preferencia de usuario global (`user://settings.cfg`, igual para los 3 slots). No cuentan como progreso entre partidas, así que no contradicen la regla de "sin progreso salvo el mejor Score".
- Viven en el menú de opciones (§12).

### 17.5 Caché, preload y pooling

- **Preload:** las escenas y recursos de uso frecuente (enemigos, trazadores, impactos, efectos, sonidos) se cargan con `preload` y no con `load()` durante la partida.
- **Pooling:** objetos que se crean y destruyen muy seguido se reutilizan en vez de instanciarse y liberarse. Aplica a enemigos (30 fijos), trazadores de disparo, marcas de impacto y números de daño.
- **Caché de modelos y materiales de enemigos:** el modelo y sus materiales se cargan una sola vez y se comparten entre todas las instancias.
- **Armas:** se instancian una vez y se alternan (visibilidad y procesado), no se destruyen y recrean en cada cambio.
- **Precalentamiento de shaders:** al iniciar la partida o la ronda se muestra una vez cada efecto y enemigo fuera de cámara (o tras la pantalla de carga), para que la compilación no cause tirones durante el combate.

### 17.6 Assets

- Solo se importa y versiona lo que el juego usa (§13). Los packs completos sin usar se dejan fuera de `res://` o con `.gdignore`.

### 17.7 Reglas de código de rendimiento

**Regla de calidad (siempre):** todo error o aviso que aparezca en la consola de Godot, en el arranque headless o en `gdlint`/`gdformat` se soluciona; y antes de cada commit y push se comprueba en local que el CI pasará (`godot-ci.yml`: lint, formato, importación y carga del proyecto), y tras el push que los checks del PR estén en verde. El detalle operativo está en `AGENTS.md`.

Reglas que se aplican desde el inicio (la lista operativa vive en `AGENTS.md`, «Rendimiento: reglas desde el inicio»):
- Recursos (mallas, materiales, formas, consultas de física) se crean una vez y se reutilizan; no se crean por disparo, golpe o frame.
- Referencias a nodos (jugador, manager, cámara) se resuelven una vez y se guardan; no se buscan por grupo en cada frame ni en cada ataque.
- El HUD se actualiza por señales y solo reasigna el texto cuando cambia.
- Al guardar un arma se cancelan sus animaciones, tweens y golpes pendientes.
- Los datos de los Resources y los nodos opcionales se validan antes de usarse (divisores en 0, `null`).
- Las ayudas de depuración no corren en el juego exportado.
- Renderer activo: **Compatibility (`gl_compatibility`)** en `project.godot` (ligero para el estilo PSX y compatible con GPUs modestas; pendiente validar QA final #94).

### 17.8 Compatibilidad y costo del shader PSX

- **Multiplataforma:** el shader (`assets/shaders/psx.gdshader`) es shader estándar de Godot 4 (`.gdshader`), sin código específico de plataforma. Godot lo compila para Compatibility (OpenGL/GLES3), Vulkan (Linux) y Direct3D 12 (Windows, ver `project.godot`). No usa extensiones ni texturas especiales.
- **Estado de la verificación:** probado en Linux (AMD RX 7600, OpenGL Compatibility). **[PENDIENTE]** probarlo en Windows y en la PC más modesta (iGPU) antes de cerrar #37.
- **Costo:** el vertex snapping es una multiplicación de matriz, una división y un `floor` por vértice; con modelos de 300–1,200 triángulos es despreciable. El fragment shader (`lambert`, sin especular) es más barato que el material estándar. El costo real en una iGPU está en los píxeles (resolución, sombras, glow, luces), no en el shader.
- **Cómo medirlo:** ejecutar `scenes/Test/psx_test.tscn` (F6) y anotar FPS y tiempo de frame (Debugger → Monitors) con y sin el shader en cada PC. Meta: 60 FPS (16.6 ms por frame).

### 17.9 Optimización (modelos, enemigos y escena)

| Área | Regla |
|---|---|
| Modelos | Respetar 300–1,200 triángulos; sin mallas ocultas ni caras que nunca se ven. |
| Texturas | 256–500 px, sin mipmaps innecesarios, filtro Nearest. Compartir un atlas por familia de enemigos. |
| Materiales | Pocos y compartidos. `PsxStyle.apply()` cachea el `ShaderMaterial` por material original, textura y rejilla: 30 enemigos del mismo tipo comparten un solo material. |
| Resolución | Renderizar a 640×480 o 320×240 (#38): es la mayor ganancia en una iGPU, porque reduce el costo por píxel. |
| Iluminación | Una luz direccional y pocas luces dinámicas. Sombras desactivadas o solo en la luz principal; sin SSAO, SSR ni SDFGI. Revisar el `glow` de `WorldEnvironment`. |
| Enemigos | Tope de 30 simultáneos. Simulación centralizada en `EnemyManager` (un único `_physics_process` y `_process`, física a mitad de tasa para lejanos > 16 m y presupuesto de 10 recálculos de ruta por frame); esqueleto con pocos huesos, **LOD de animación por distancia** (20 Hz media distancia, 8 Hz lejos) y **culling de animación detrás de cámara**; no instanciar ni liberar en cada frame. |
| Pooling | Reutilizar objetos de efectos frecuentes (trazos de disparo, marcas de impacto, números de daño) en vez de crearlos y liberarlos por golpe (ver §17.5). Ya hay pooling de trazadores, impactos y `DamageNumber`; los enemigos se agregan con #58. **[PENDIENTE]** decidir si `DamageNumber` (hoy solo en el muñeco de pruebas) pasa al juego final o se quita. |
| Física e IA | Colisiones con formas simples (cápsula, caja); evitar `ConcavePolygonShape3D` salvo la arena estática. Recalcular rutas del NavMesh con intervalo, no cada frame. |
| Escena | Props y restos repetidos con `MultiMeshInstance3D` (ej. `BonePiece` dibuja hasta 120 piezas en 1 solo draw call); `VisibleOnScreenNotifier`/visibility range para lo lejano; la arena es pequeña, así que el occlusion culling solo si hace falta. |
| Proceso | Medir antes de optimizar (Profiler y Monitors). Probar en la PC más modesta antes de mergear cualquier cambio visual pesado. |

---

## 18. Pendientes consolidados

1. ~~Fin de ronda y aparición del jefe~~ (resuelto, §3 y §9).
2. Nombre definitivo del Castillo de Lucifer (rondas 91–99).
3. ~~Estamina, espera de regeneración~~ (resuelto, §5).
4. ~~Cadencias de pistola, escopeta y subfusil~~ (resuelto, §6.2; valores provisionales).
5. Stats de jefes y Lucifer.
6. ~~Tabla de mejoras (precios y valores) — §8.1~~ (resuelto, §8.1; valores base sincronizados con `armagedon/data/`, sujetos a ajuste en QA).
7. ~~Multiplicador de combo, puntos de jefe/ronda/Fe, golpe recibido, rangos~~ (resuelto, §16; parámetros configurables en `armagedon/data/` para `#101–#106` y `#95`).
8. ~~Drops: cantidad y probabilidad~~ (resuelto, §11; valores base configurables en `armagedon/data/`, sujetos a ajuste en `#64` y `#95`).
9. ~~Arena~~ (resuelto, §10 y `docs/arena_layout.md`); boceto y storyboard.
10. Menús (pausa, opciones, pantalla de escape).
11. ~~Confirmar licencias marcadas como "Verificar"~~ (resuelto, §13: Rifle FX-05 y The Wrapped = CC0; Characters PSX de Elbolilloduro con licencia propia: uso comercial/no comercial sin atribución y sin re-subir el pack; verificado el 2026-12-01 en la página de cada autor).
12. Rendimiento (§17): tabla de capas de colisión, intervalo y desfase del recálculo de IA, FPS por defecto.
13. `DamageNumber`: decidir si el número flotante de daño pasa al juego final (ya tiene pooling) o queda solo como depuración del muñeco.
14. Verificar el shader PSX en Windows y en la PC con iGPU (§17.8).
15. Meta-progresión, dificultad y pactos (§19): borrador `[EXPERIMENTO]` `[FUTURO]`; falta decidir tope de poder permanente, curva de Score por reto, tope de enemigos por dificultad y nombre de la moneda de reliquias.
16. Eventos durante la partida y Pactos de reino (§20): borrador `[EXPERIMENTO]` `[FUTURO]`; falta elegir qué eventos pasan a implementación, frecuencias, círculo de desbloqueo, condiciones en ronda y mejoras únicas de Limbo, Cielo e Infierno.
17. Habilidades de armas (§6.4): ajustar valores y precios en QA, iconos propios en la tienda (ahora reutilizan iconos de mejoras) y nombre definitivo de *Siega Ígnea*.
18. Jefes por círculo (§7.3): nombres propios, valores de cada ataque, assets (marcas, sonidos de aviso) y el audio «esquiva esto» de Lucifer.
19. **[IMPORTANTE — RÁPIDO DE RESOLVER]** Mejoras infinitas en **El Vacío (`101+`)**: al pasar de la ronda 100, desbloquear el límite (`nivel_maximo`) solo en mejoras de escalado seguro (daño plano/%, vida máxima plana/%, Fe máxima, cargador y poderes de Fe), manteniendo el tope en defensa %, reducciones de enfriamiento/costo, prob. crítico, velocidad y desbloqueos únicos.
20. **Balance meta de armas en rondas altas (QA):** revisar el DPS combinado de Escopeta / Rifle FX-05 con `multishot`, cadencia al máximo y críticos frente a la vida de enemigos y jefes en ronda 100.

---

## 19. Modos, dificultad y meta-progresión [EXPERIMENTO] [FUTURO]

> **Estado:** borrador de planeación, **fuera de la beta**. No modifica ninguna regla vigente: §1 y §3 («sin progreso entre partidas») siguen valiendo para el **modo Clásico**. Al aprobarse la sección, habrá que actualizar §1, §3 y `AGENTS.md`. No hay issues todavía. Todo número es una propuesta.

### 19.1 Dos ejes independientes

| Eje | Opciones | Qué cambia |
|---|---|---|
| **Modo** | **Clásico** · **Cruzada** | Si hay progreso entre partidas |
| **Reto** | Dificultad (Fácil / Normal / Difícil) + **pactos** | Qué tan difícil es la partida y cuánto Score da |

- **Clásico:** el juego tal como está hoy. Sin Cielo, personajes, reliquias ni Gracia. Solo se conserva el mejor Score (por combinación de reto, ver §19.3).
- **Cruzada:** añade el Cielo, la Gracia, mejoras permanentes, reliquias, personajes y archivos de guardado.
- La dificultad y los pactos funcionan en **ambos** modos y no dependen de la meta: se pueden implementar primero.

### 19.2 Dificultad base y pactos

**Dificultad base:** cambia stats de los enemigos (vida, daño, velocidad) y, en Difícil, el **tope de enemigos simultáneos**. Los valores viven en `armagedon/data/`.

| Dificultad | Stats enemigos | Tope simultáneo | Mult. Score |
|---|---|---|---|
| Fácil | **[PENDIENTE]** | 30 | **[PENDIENTE]** (muy bajo) |
| Normal | base | 30 (regla actual) | ×1 |
| Difícil | **[PENDIENTE]** | **[PENDIENTE]** (> 30) | **[PENDIENTE]** (alto) |

> **Tope de enemigos:** subir el tope solo existe en Difícil o en un pacto; Clásico/Normal conserva `30`. En la PC de desarrollo, con 300–500 enemigos los FPS caen a 10–20, así que cualquier tope nuevo se **mide en la PC más modesta** (§17) antes de fijarse. Un pacto «Legión» (más enemigos) es candidato.

**Pactos:** modificadores voluntarios que se eligen antes de partir. Cada uno suma al multiplicador de Score. **Los pactos no dan Esquirlas extra** (no alteran la economía de la tienda).

| Pacto (ejemplo) | Efecto | Mult. propuesto |
|---|---|---|
| Legión de campeones | Todos los enemigos son variante campeón (§7.1) | ×1.5 |
| Legión | Más enemigos simultáneos (tope según medición) | **[PENDIENTE]** |
| Voto de pobreza | Solo una arma, sin reemplazo | ×1.5 |
| Contrarreloj | Límite de tiempo por ronda | ×1.5 |
| Cañón de cristal | El jugador muere de un golpe, pero hace **×2 de daño** | ×2 |
| Fe agotada | Sin Fe ni Poderes de Fe | ×1.25 |
| Mercante mudo | Sin tienda en rondas pares | ×1.25 |

- Los multiplicadores se **suman** (`1 + Σ(m − 1)`), con tope **[PENDIENTE]**, para que apilar pactos no se dispare.
- El crítico sigue sin afectar el Score (§6.3, §16).

### 19.3 Score por reto

- Se guarda **un mejor Score por combinación** de modo + dificultad + conjunto de pactos.
- **Tabla de récords:** filas por dificultad y número de pactos; al hacer clic en una fila se muestran los pactos exactos de esa partida.
- **Objetivo de balance:** una partida difícil con muchos pactos debe dar **mucho más** Score que una fácil sin pactos, no una mejora marginal. La suma lineal de arriba da ~9× entre el extremo fácil y el difícil con 5 pactos; si no basta, se usa una curva creciente por número de pactos. **[PENDIENTE]** calibrar en QA.
- Los umbrales de rango (§16.3) se revisan cuando exista este sistema.

### 19.4 Cruzada

**El Cielo:** escena 3D pequeña (hub) que funciona como menú de Cruzada y es donde se aterriza tras el aro de luz. Ahí se gasta la Gracia.

**Gracia:** moneda permanente. Solo se gana en **Cruzada**: por ronda superada, por jefe y por hito (10, 25, 50, 100). Pasada la ronda 100 (El Vacío, infinito) la ganancia por ronda crece menos que la dificultad, o tiene tope por partida, para que el farmeo infinito no sea la mejor estrategia. **[PENDIENTE]** curva. No se confunde con las **Esquirlas de Alma** (moneda de la partida, §8).

**Mejoras permanentes** (de menor a mayor riesgo de balance):
1. **Arranque:** Esquirlas iniciales, vida máxima inicial.
2. **Economía:** más Esquirlas por drop, descuento pequeño en tienda.
3. **Pool de tienda:** desbloquea ítems nuevos en el sorteo de §8.
4. **Poder directo** (daño, velocidad): **tope total propuesto de +25 %**, sujeto a cambio.

**Reliquias [EXPERIMENTO]:** objetos santos que se compran con Gracia y se equipan para la partida (cantidad máxima **[PENDIENTE]**). Candidatos de la tradición bíblica (nombres a validar con el equipo; no se han contrastado contra fuentes):
- **Zarza ardiente** (Éxodo 3, «llama sagrada») · **Luz perpetua** (lámpara/Menorá) · **Santo Grial / Cáliz** · **Santa Lanza** (Longinos) · **Arca de la Alianza** · **Corona de espinas** · **Vara de Aarón** · **Maná** · **Trompetas de Jericó**.
- **Armadura de Dios** (Efesios 6:13-17): yelmo de la salvación, coraza de la justicia, cinturón de la verdad, escudo de la fe, calzado del evangelio, espada del Espíritu; encaja como 6 ranuras de reliquia.
- «Armagedón» viene de *Har-Magedón* (Apocalipsis 16:16), y las 7 trompetas y los 7 sellos del Apocalipsis sirven como temática de jefes o hitos.
- Cada reliquia es un `Resource` en `armagedon/data/` con un efecto acotado (nivel 1 de reutilización por datos), sin lógica por nombre.

**Personajes:** Zahariel es el base (nombre inventado para el juego). Los demás usan nombres de **arcángeles reales**: Miguel, Gabriel, Rafael y Uriel (tradición común); el Libro de Enoc añade Raguel, Sariel y Remiel. Cada uno es un `CharacterData` (`.tres`) con stats base, arma inicial, pasiva y árbol de mejoras propio. Para abaratar arte, comparten el modelo de Zahariel con distinto color o textura. Se desbloquean con logros de Cruzada.

**Archivos de guardado:** **3 slots**, cada uno con su Gracia, mejoras, reliquias y personajes. El formato del guardado lleva versión.

### 19.5 Logros

- Cada logro es un `Resource` en `armagedon/data/` (estadística + umbral + recompensa); las estadísticas se alimentan de eventos (p. ej. `EnemyEvents.enemy_died`), nunca sondeando enemigos.
- Hay tres tipos: **solo Clásico**, **solo Cruzada** y **ambos**. Las recompensas materiales (Gracia, personajes, reliquias) son de Cruzada.
- Los logros se pueden cumplir en varias partidas y sin condiciones que empujen a jugar mal.

### 19.6 Secreto «Dead God» [FUTURO]

Completar al 100 % los **3 slots** de Cruzada (qué cuenta como 100 % **[PENDIENTE]**: todos los logros, árbol completo de cada personaje, ronda 100 con cada uno) desbloquea un secreto. La **portada** cambia y añade el subtítulo **«Dead God»** o **«God Is Dead»** (**[PENDIENTE]** elegir). Qué contiene el secreto (final, jefe oculto) **[PENDIENTE]**; salvo Bon (§7.4), los jefes secretos están fuera de la beta (`AGENTS.md`).

### 19.7 Fases tentativas

| Fase | Contenido |
|---|---|
| 0 | Beta actual (= Clásico) |
| 1 | Dificultad, pactos y tabla de récords por reto |
| 2 | Cruzada: Cielo, Gracia, mejoras permanentes y reliquias (un slot) |
| 3 | Personajes y logros |
| 4 | 3 slots y secreto «Dead God» |

---

## 20. Eventos durante la partida y Pactos de reino [EXPERIMENTO] [FUTURO]

> **Estado:** borrador de planeación, **fuera de la beta** (`AGENTS.md` deja los eventos especiales fuera del alcance de la beta). No modifica las reglas vigentes de §3 ni §9. Todo número, condición y mejora aquí es una propuesta sujeta a decisión del equipo.

### 20.1 Eventos durante la partida

Modificadores temporales que ocurren de forma aleatoria (o por probabilidad) al iniciar una ronda o un descanso, anunciados con un aviso visual/sonoro. Su objetivo es romper la monotonía entre rondas sin cambiar el bucle base.

| Evento (candidato) | Momento | Efecto propuesto | Estado |
|---|---|---|---|
| **Luna de Sangre** | Ronda | Cielo y niebla carmesí; enemigos más rápidos/agresivos (o mayor presencia de campeones), pero sueltan más Esquirlas de Alma y suben el Score de la ronda. | **[PENDIENTE]** |
| **Eclipse / Oscuridad Total** | Ronda | Se reduce la visibilidad (niebla más densa y luz tenue; destacan ojos/ataques enemigos y el aro de luz). Bono de Score o recarga de Fe al sobrevivir. | **[PENDIENTE]** |
| **Lluvia de Ceniza / Fuego Infernal** | Ronda | Caen brasas o zonas de fuego telegrafiadas en la arena que dañan tanto al jugador como a los enemigos. | **[PENDIENTE]** |
| **Frenesí de Fe (Bendición)** | Ronda | La Fe se recarga más rápido o los Poderes de Fe cuestan menos durante toda la ronda. | **[PENDIENTE]** |
| **Pacto de Sangre / Caos Crítico** | Ronda | Sube fuertemente la probabilidad y/o el daño crítico de ambos bandos (ronda rápida de alto riesgo). | **[PENDIENTE]** |
| **Cacería (Heraldo)** | Ronda | Un enemigo marcado aparece con aura distintiva y más vida; eliminarlo antes del fin de ronda suelta un paquete grande de Esquirlas y esferas. | **[PENDIENTE]** |
| **Niebla de Miasma / Gravedad Alterada** | Ronda | Altera temporalmente una regla física de movimiento (p. ej. menor gravedad / saltos altos o zonas de ralentización en la arena). | **[PENDIENTE]** |
| **Feria del Mercante** | Descanso | El Mercante Anónimo aparece con un ítem extra garantizado o descuento temporal durante ese descanso. | **[PENDIENTE]** |

- **[PENDIENTE]** definir frecuencia de aparición, si pueden ocurrir en rondas de jefe y qué eventos quedan aprobados.

### 20.2 Pactos de reino (Limbo, Cielo e Infierno)

A diferencia de los **pactos de reto** iniciales (§19.2, que se eligen antes de empezar la partida para subir dificultad y Score), los **Pactos de reino** son recompensas especiales que aparecen **durante la partida** si el jugador demuestra mérito en combate:

- **Tres tipos de pacto:**
  1. **Pacto del Limbo**
  2. **Pacto del Cielo**
  3. **Pacto del Infierno**
- **Desbloqueo por progresión (círculos):** cada pacto solo empieza a estar disponible después de haber alcanzado cierto círculo del Infierno / hito de rondas (**[PENDIENTE]** definir qué círculo desbloquea cada pacto).
- **Condición de acceso en partida:** para que se abra la oferta de un pacto durante la partida deben cumplirse requisitos específicos en ronda (por ejemplo, **completar una ronda sin recibir ningún golpe**; **[PENDIENTE]** definir la condición exacta de cada reino).
- **Recompensa:** al cumplir la condición, el jugador puede aceptar el pacto correspondiente para obtener **mejoras únicas** exclusivas de ese reino (**[PENDIENTE]** diseñar el catálogo de mejoras únicas de Limbo, Cielo e Infierno).
- Cuando se implementen, cada mejora de pacto se definirá como `Resource` en `armagedon/data/` (nivel 1 de reutilización por datos).
