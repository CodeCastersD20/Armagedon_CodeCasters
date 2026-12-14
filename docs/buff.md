# Registro de buffs y mejoras de balance (`buff.md`)

Documento de control paralelo a [`nerfeos.md`](nerfeos.md) para tener trazabilidad exacta de los buffs aplicados al jugador, habilidades, enemigos o modos de juego, junto con sus motivos y valores previos.

---

## 1. Buffs al jugador y habilidades

| Elemento | Valor anterior | Valor nuevo | Motivo del cambio | Archivo |
|---|---|---|---|---|
| **Mejoras de Slam** (`#174`) | Solo slam base (`25` daño, `4.0 m` radio, `1.0 s` CD) sin mejoras en tienda | 3 mejoras de stats (`+15` daño ×4, `+1.2 m` radio ×3 + VFX, `−0.2 s` CD ×3 mín. `0.25 s`) + 3 especiales exclusivas 1/3 (Empuje, Impacto Sagrado `+2.5 Fe`, Altura Letal) | Dar progresión y sinergia aérea al Ground Slam durante la partida | [`upgrade_applier.gd`](../armagedon/scripts/shop/upgrade_applier.gd), [`player.gd`](../armagedon/scripts/Player/player.gd), [`shop_manager.gd`](../armagedon/scripts/shop/shop_manager.gd) |
| **Sinergia de movimiento con Slam** (`#174`) | Al aterrizar del Slam se frena la inercia | Ventana de `0.25 s` al aterrizar para encadenar Slide (`×1.15` vel.) o Salto (`×1.25` vertical, conserva impulso horizontal) | Mantener el flujo rápido de movimiento estilo ULTRAKILL | [`player.gd`](../armagedon/scripts/Player/player.gd), [`player_stats.gd`](../armagedon/scripts/Player/player_stats.gd) |
| **Bola de fuego (Poder de Fe)** (planificado) | Proyectil de daño único plano (`+20` por nivel) | Explosión en área, mayor daño base, aplica quemadura y escala con mejoras | Evitar que quede obsoleta en rondas medias/altas | `TODO(#175)` |
| **Habilidad de Escopeta** (planificado) | Sin impulso de retroceso al jugador | Empuja ligeramente hacia atrás al jugador; disparada hacia el suelo impulsa hacia arriba | Dar movilidad vertical y control de espacio estilo shooter clásico | `TODO(#175)` |
| **Armas Melee** (planificado) | Sin recompensa defensiva/recurso al matar de cerca | Buff a melee (p. ej. recuperar Fe o bono de velocidad/supervivencia por baja cercana) | Premiar el riesgo de jugar cuerpo a cuerpo en rondas altas | `TODO(#175)` |

---

## 2. Buffs a enemigos y El Vacío (dificultad tardía)

| Elemento | Valor anterior | Valor nuevo | Motivo del cambio | Archivo |
|---|---|---|---|---|
| **Stat de defensa en enemigos** (`#175`, planificado) | Sin defensa (`0` mitigación; solo HP lineal) | Defensa aplicada a todos los enemigos en general con escalado **muy bajo** por ronda | Evitar que la horda normal pierda relevancia tan rápido desde ~ronda 36 | `TODO(#175)` |
| **Frecuencia de Campeones** (`#175`, planificado) | Probabilidad fija baja | Mayor frecuencia de aparición conforme avanzan las rondas | Añadir picos de amenaza dentro de la horda | `TODO(#175)` |
| **Escalado por tramos / El Vacío (101+)** (`#175`, planificado) | Mismo escalado lento continuo (permite llegar a R201–400+ sin riesgo) | Escalado más agresivo con un **buff mayor cada 10 rondas** (especialmente en El Vacío 101+) | Hacer que El Vacío sea realmente letal y ponga fin a las runs infinitas | `TODO(#175)` |
