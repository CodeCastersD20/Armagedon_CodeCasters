# Registro de nerfeos y ajustes de balance (`nerfeos.md`)

Documento de control para tener trazabilidad exacta de los nerfeos aplicados al techo de DPS de armas de fuego y al escalado de enemigos/jefes, junto con los motivos y valores previos.

---

## 1. Nerfeos al daño de armas de fuego

| Elemento | Valor anterior | Valor nuevo | Motivo del cambio | Archivo |
|---|---|---|---|---|
| **Multishot en armas de 1 proyectil** (Rifle FX-05, Pistola, Subfusil) | Cada rayo extra hacía `100 %` del daño (`1 + N` = hasta `6.0×` DPS con +5 multishot) | Cada rayo extra aporta `40 %` (`1 + 0.40 × N` = hasta `3.0×` con +5 multishot, repartido entre los rayos) | Evitar que el Rifle FX-05 multiplique ×6 su DPS total contra jefes grandes como Lucifer | [`weapon.gd`](../armagedon/scripts/Weapons/weapon.gd) (`MULTISHOT_EXTRA_RAY_SCALE = 0.40`) |
| **Poder de Fe: Daño extra al arma equipada** (`dano_extra_arma`) | `+22` daño plano por nivel × `10` niveles (`+220` máx.) | `+10` daño plano por nivel × `10` niveles (`+100` máx.) | Al sumarse antes del `% daño` (`×2.8`) y críticos, `+220` disparaba el DPS del Rifle a `~832,000` (mataba a Lucifer en `0.4 s`) | [`dano_extra_arma.tres`](../armagedon/data/faith_powers/dano_extra_arma.tres) |
| **Prob. de crítico (fuego)** (`fuego_crit_chance`) | `+8 %` por nivel × `10` niveles (`85 %` máx. con 5 % base) | `+6 %` por nivel × `8` niveles (`53 %` máx. con 5 % base) | Reducir la consistencia del multiplicador crítico sostenido en armas automáticas de alta cadencia | [`fuego_crit_chance.tres`](../armagedon/data/upgrades/fuego_crit_chance.tres) |
| **Daño crítico (fuego)** (`fuego_crit_damage`) | `+0.35×` por nivel × `10` niveles (`×5.5` máx. con `×2.0` base) | `+0.20×` por nivel × `6` niveles (`×3.2` máx. con `×2.0` base) | Evitar picos multiplicativos extremos al combinarse con `% daño`, cadencia y multishot | [`fuego_crit_damage.tres`](../armagedon/data/upgrades/fuego_crit_damage.tres) |

> **Nota sobre la Escopeta:** sus perdigones ya se dividían entre `pellet_count` (`8`), por lo que con `+5` multishot queda en `13 / 8 = 1.625×` y no necesitó nerf adicional en `_perform_attack()`.

---

## 2. Ajustes a Jefes y Lucifer (duración objetivo ~60–90 s y ~9–15+ ataques)

| Elemento | Valor anterior | Valor nuevo | Motivo del cambio | Archivo |
|---|---|---|---|---|
| **HP base de Jefes de círculo** | `3,534 HP` | `6,500 HP` | Evitar que los jefes mueran en <5 s a mitad/final de partida | [`jefe_squeletor.tres`](../armagedon/data/enemies/jefe_squeletor.tres), [`jefe_demonio.tres`](../armagedon/data/enemies/jefe_demonio.tres), [`jefe_wrapped.tres`](../armagedon/data/enemies/jefe_wrapped.tres) |
| **Escalado extra de HP de Jefes** | Solo lineal (`1 + 0.1 × (ronda − 1)`) | Factor extra `1 + 0.08 × (ronda − 1)` para `is_boss = true` | Acompañar la acumulación progresiva de mejoras entre R10 y R90 | [`enemy_data.gd`](../armagedon/scripts/Enemies/enemy_data.gd), [`enemy.gd`](../armagedon/scripts/Enemies/enemy.gd) |
| **HP base de Lucifer (R100)** | `30,000 HP` (`327,000 HP` en R100) | `280,000 HP` con `boss_hp_extra_per_round = 0.0` (`3,052,000 HP` en R100) | Lograr un combate de ~60–85 s contra un jugador con ~198 compras (tienda R99) | [`lucifer.tres`](../armagedon/data/enemies/lucifer.tres) |
| **Intervalo de ataques de Jefes** | `7.0 – 10.0 s` (`6.5 – 9.0 s` en Lucifer) | `4.5 – 6.5 s` (`4.0 – 5.5 s` en Lucifer) | Permitir ver ~9–15+ habilidades por jefe durante el combate | [`boss_profile_data.gd`](../armagedon/scripts/Enemies/Bosses/boss_profile_data.gd), [`bosses/lucifer.tres`](../armagedon/data/enemies/bosses/lucifer.tres) |

---

## 3. Desaceleración del daño enemigo (nerfeo al escalado enemigo en rondas altas)

| Elemento | Valor anterior | Valor nuevo | Motivo del cambio | Archivo |
|---|---|---|---|---|
| **Escalado de daño enemigo** | Lineal sin freno `+10 %`/ronda (`10.9×` en R100; Lucifer `1,635` daño) | `+10 %`/ronda hasta R10; luego `0.1 / (1 + 0.04 × max(0, ronda − 10))` (`~5.67×` en R100) | Eliminar *insta-kills* injustos en rondas altas sin perder dificultad temprana ni depender de RNG | [`enemy_data.gd`](../armagedon/scripts/Enemies/enemy_data.gd), [`enemy.gd`](../armagedon/scripts/Enemies/enemy.gd) |

---

## 4. Nerfs de progresión y supervivencia (planificados en `#175`)

| Elemento | Valor anterior | Valor nuevo | Motivo del cambio | Archivo |
|---|---|---|---|---|
| **Curación pasiva** (`curacion_pasiva`) | `+2.0 HP/s`, cooldown `8 s` | `+1.2 HP/s`, mayor cooldown (p. ej. `10–12 s`) | Evitar que el jugador se cure al 100 % mientras recibe golpes | `TODO(#175)` |
| **Costo creciente en tienda** | Precio fijo por compra sin importar el nivel | Precio creciente por cada nivel comprado de la misma mejora | Evitar completar el 100 % de mejoras antes de ronda 60–70 (El Vacío es el endgame para completarlas) | `TODO(#175)` |
| **Peso decreciente en tienda** | Peso fijo tras comprar el primer nivel | Primera aparición/compra con peso normal; al tener nivel ≥ 1 baja su probabilidad de reaparición | Evitar maxear las mismas mejoras fuertes demasiado temprano | `TODO(#175)` |
