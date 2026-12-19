# Flujo de Potencia para TI-Nspire

Si buscas la versión para la calculadora [HP Prime la encontrás acá](https://github.com/SCLDarkKnight/Newton-Raphson-Gauss-Seidel-para-HP-Prime)


**`Flujo de Potencia.tns`** — una sola aplicación con interfaz gráfica que
resuelve flujos de potencia en la calculadora, con cinco métodos:

| Método                       | Tipo      | Qué entrega                                                                      |
| ----------------------------- | --------- | --------------------------------------------------------------------------------- |
| **Gauss-Seidel**        | iterativo | voltajes complejos,`P`/`Q` de actualización, potencias calculadas, pérdidas |
| **Newton-Raphson**      | iterativo | `H N M L`, Jacobiano reducido, desbalances, residuos, pérdidas                 |
| **Desacoplado**         | iterativo | `H` y `L` exactas por iteración, residuos, pérdidas                         |
| **Desacoplado rápido** | iterativo | `B'` y `B''` constantes, residuos, pérdidas                                  |
| **Flujo DC**            | directo   | matriz`B'`, ángulos, inyecciones y flujos por línea                           |

Hecho con amor por **Bernhardt Gotschlich** ·
[linkedin.com/in/bernhardt-gotschlich](https://www.linkedin.com/in/bernhardt-gotschlich/)

---

## 1. Instalación

**Requisitos:** TI-Nspire **CX** o **CX II**, CAS o no CAS, con OS **3.0.2 o
superior**. No necesita el entorno Python de la calculadora.

1. Conecta la calculadora y abre **TI-Nspire Student Software** (o TI-Nspire
   CX Connect).
2. Arrastra `Flujo de Potencia.tns` a la carpeta que quieras del handheld.
3. Ábrelo desde el explorador de documentos. La app arranca sola.

Para salir de la app, sal del documento como con cualquier otro `.tns`. Si la
calculadora se queda pegada, mantén **ON** presionado 5 segundos.

---

## 2. La pantalla

```
┌──────────────────────────────────────────────┐
│ ◀  2. Barras             Bernhardt Gotschlich│  ← barra de título
├──────────────────────────────────────────────┤
│                                              │
│              área de trabajo                 │
│         (tablas, botones, resultados)        │
│                                              │
├──────────────────────────────────────────────┤
│ Enter: editar  Tab: mover  in/bernhardt-go...│  ← ayuda y autoría
└──────────────────────────────────────────────┘
```

El **botón ◀ azul** de arriba a la izquierda siempre vuelve a la pantalla
anterior, incluso a media edición de una celda. Aparece en todas las
pantallas menos en Inicio.

---

## 3. Controles

| Tecla                     | Acción                                                                              |
| ------------------------- | ------------------------------------------------------------------------------------ |
| **flechas**         | mover el cursor por la tabla / desplazar los resultados. Si estás editando, guardan la celda y se mueven |
| **tab**             | pasar al siguiente elemento (tabla → botones); guarda la celda en edición          |
| **enter**           | editar / guardar la celda, activar el botón, cambiar el tipo de barra (`Tipo`, `Dato`) |
| *escribir un número*   | empieza a editar la celda directamente                                               |
| **esc**             | cancelar la edición (único modo de descartar lo escrito), o volver atrás           |
| **del**             | sobre una celda, la vacía para escribir de cero; editando, borra el último dígito |
| **menu**            | menú de la app (Atrás, Inicio, Método, Calcular, Ver matriz Y…)                  |
| **7** / **3** | página arriba / abajo en los resultados                                             |
| **1** / **9** | ir al principio / al final de los resultados                                         |

También responde al **touchpad**: toca botones, celdas y el botón ◀.

Para escribir un número negativo usa la tecla de negación **(−)**; también se
acepta el guion normal del teclado. Para notación científica usa la tecla
**EE** (o la letra `e`): `2EE-3` = `0.002`.

**Lo que escribes en una celda se guarda solo** al salir de ella por cualquier
camino: enter, tab, flechas, tocar otra celda o un botón (por ejemplo
**Calcular**), el botón ◀ o el menú. Solo **esc** descarta lo escrito. Si el
texto no es un número válido (por ejemplo `-` o `1.2.3`), la celda sigue
abierta y el pie de pantalla lo avisa en rojo; si igual sales de ella tocando
otra cosa, se conserva el valor anterior.

Al editar una celda se muestra el valor con **precisión completa** (no los 4
decimales de la tabla), así que entrar y salir con enter no lo redondea.

---

## 4. Flujo de trabajo

```
Inicio ──► Sistema ──► Barras ──► Líneas  ó  Matriz Y ──► Calcular ──► Resultados
```

1. **Inicio** — elige el método (o carga el ejemplo de 3 barras).
2. **Sistema** — número de barras, cómo ingresarás la red, método e iteraciones.
3. **Barras** — tipo de cada barra y sus datos eléctricos.
4. **Líneas** o **Matriz Y** — la topología de la red.
5. **Calcular** — salta a Resultados.

Puedes ir y volver por las pantallas con ◀ o con el menú sin perder nada. Los
datos también se guardan **dentro del documento**: si guardas el `.tns`
(**ctrl + S** o al cerrarlo), la próxima vez que lo abras estarán ahí. Cambiar de método **no
borra** los datos, así que puedes resolver el mismo sistema con los cinco
métodos y comparar.

---

## 5. Convenciones (léelo antes de ingresar datos)

| Cosa                             | Convención                                                                                                                                               |
| -------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Unidades**               | todo en**por unidad (pu) y en base común**. La app no maneja MVA ni kV                                                                             |
| **Signo de `P` y `Q`** | es potencia**inyectada**: generación **positiva**, carga **negativa**. Una carga de 50 MW en base 100 MVA se ingresa como `P = -0.5` |
| **Ángulos**               | siempre en**radianes** (el flujo DC además los muestra en grados)                                                                                  |
| **Shunt `Bsh`**          | se ingresa el**total** de la línea; la app pone la mitad en cada extremo (modelo π)                                                               |
| **Matriz Y**               | simétrica: ingresas solo el triángulo superior y se completa sola                                                                                       |
| **Barra slack**            | debe haber**exactamente una**. Al marcar una barra como SL, las demás pasan a PQ automáticamente                                                  |

---

## 6. Datos de barras

Pantalla **Barras**. Una fila por barra, siete columnas:

| Columna    | Qué es                                                                   |
| ---------- | ------------------------------------------------------------------------- |
| `#`      | número de barra (no editable)                                            |
| `Tipo`   | `SL` (slack), `PV` o `PQ` — con **enter** (o tocándola) va rotando. Las flechas solo mueven el cursor |
| `P`      | potencia activa**programada** (pu)                                  |
| `Q`      | potencia reactiva**programada** (pu)                                |
| `\|V\|esp` | voltaje al que está regulada la barra (pu) — solo SL y PV               |
| `V0`     | estimación inicial del voltaje (pu) — solo PQ                           |
| `ang0`   | ángulo inicial (rad)                                                     |

Las celdas que **no aplican** al tipo de barra se muestran como `-` y no se
dejan editar. Qué pide cada tipo:

| Tipo                 | Se ingresa                     | La app calcula       |
| -------------------- | ------------------------------ | -------------------- |
| **SL** (slack) | `\|V\|esp`, `ang0`           | `P` y `Q`        |
| **PV**         | `P`, `\|V\|esp`, `ang0`    | `Q` y el ángulo   |
| **PQ**         | `P`, `Q`, `V0`, `ang0` | `\|V\|` y el ángulo |

Las dos columnas de voltaje no se pisan, porque cubren casos distintos:

- En **slack y PV** el módulo de voltaje es un **dato**: lo fija `|V|esp` y no
  cambia durante el cálculo. Ahí `V0` no aplica y aparece como `-`.
- En **PQ** el módulo es la **incógnita**: `V0` es solo el punto de partida.
  Da igual de dónde arranques, se converge al mismo resultado.

Los cinco métodos leen `|V|esp` igual, así que el mismo sistema entrega el
mismo resultado con cualquiera de ellos.

---

## 7. Ingreso de la red

En **Sistema** eliges entre los dos modos.

### Modo *Líneas* (recomendado)

Pantalla **Líneas**. Una fila por línea:

| Columna        | Qué es                                                        |
| -------------- | -------------------------------------------------------------- |
| `De` / `A` | barras que une (1..n)                                          |
| `Dato`       | `Z` si vas a dar impedancia, `Y` si vas a dar admitancia   |
| `R/G`        | `R` si el dato es `Z`; `G` si el dato es `Y`           |
| `X/B`        | `X` si el dato es `Z`; `B` si el dato es `Y`           |
| `Bsh`        | susceptancia shunt**total** de la línea (0 si no tiene) |

Botones: **+ Línea** agrega una fila, **− Línea** borra la que tenga el
cursor, **Ver Y** muestra la matriz de admitancia que resulta, **Calcular**
ejecuta el método.

- Si defines **dos líneas entre las mismas barras**, se fusionan solas: se
  suman las admitancias serie y los `Bsh`.
- Una línea con `Z = 0` se ignora (no se puede invertir).
- Es el único modo que permite reportar **pérdidas por línea**.

### Modo *Matriz Y*

Pantalla **Matriz Y**. Una fila por elemento del **triángulo superior**
(`i ≤ j`), con columnas `i`, `j`, `G` y `B`. Los elementos bajo la diagonal se
copian solos por simetría, así que no aparecen en la tabla.

En este modo **no hay reporte de pérdidas por línea** ni flujos DC por línea:
sin datos de línea no hay forma de calcularlos. La app te lo avisa en los
resultados.

---

## 8. Qué método usar

| Método                       | Iteraciones típicas | Fuerte en                                             | Ojo con                         |
| ----------------------------- | -------------------- | ----------------------------------------------------- | ------------------------------- |
| **Gauss-Seidel**        | 5–15                | simple, robusto desde arranques malos                 | converge lento en redes grandes |
| **Newton-Raphson**      | 2–4                 | converge rapidísimo, da el Jacobiano completo        | más sensible al arranque       |
| **Desacoplado**         | 3–6                 | mitad del sistema por resolver, casi igual de rápido | ídem                           |
| **Desacoplado rápido** | 4–10                | `B'` y `B''` se arman una sola vez                | supone`R ≪ X`                |
| **Flujo DC**            | —                   | instantáneo, lineal, sin convergencia                | no da voltajes ni reactivos     |

**Convergencia medida** sobre el ejemplo de 3 barras — error máximo en `|V|`
y ángulo respecto de la solución exacta:

| Método             | 1 iter. | 2 iter. | 3 iter. | 5 iter. | Iteraciones para 4 decimales |
| ------------------- | ------- | ------- | ------- | ------- | ---------------------------- |
| Gauss-Seidel        | 0.0116  | 0.0022  | 0.0004  | 0.0000  | **5**                  |
| Newton-Raphson      | 0.0014  | 0.0000  | 0.0000  | 0.0000  | **2**                  |
| Desacoplado         | 0.0087  | 0.0013  | 0.0001  | 0.0000  | **4**                  |
| Desacoplado rápido | 0.0088  | 0.0013  | 0.0002  | 0.0000  | **4**                  |

> La app **no tiene tolerancia de corte**: ejecuta exactamente el número de
> iteraciones que le pidas. Si quieres ver cómo evoluciona, pide varias y
> revisa iteración por iteración; si solo quieres el resultado, pide de sobra.

---

## 9. Casos paso a paso

Todos usan el mismo sistema, el que carga **Inicio ▸ Cargar ejemplo
(3 barras)**:

**Barras**

| # | Tipo | P     | Q     | \|V\|esp | V0   | ang0 |
| - | ---- | ----- | ----- | -------- | ---- | ---- |
| 1 | SL   | —    | —    | 1.05     | 1.05 | 0    |
| 2 | PQ   | −0.5 | −0.2 | —       | 1.00 | 0    |
| 3 | PV   | 0.4   | —    | 1.02     | 1.02 | 0    |

**Líneas**

| De | A | Dato | R    | X    | Bsh  |
| -- | - | ---- | ---- | ---- | ---- |
| 1  | 2 | Z    | 0.02 | 0.06 | 0.06 |
| 1  | 3 | Z    | 0.08 | 0.24 | 0.05 |
| 2  | 3 | Z    | 0.06 | 0.18 | 0.04 |

Barra 2 es una carga de 0.5 pu activa y 0.2 pu reactiva; barra 3 genera
0.4 pu manteniendo 1.02 pu de voltaje.

---

### Caso 1 — Sistema con líneas, Gauss-Seidel

1. **Inicio** ▸ `Gauss-Seidel`.
2. **Sistema**: `N de barras` = **3** (con ◀ ▶), `Ingreso de red` =
   **Líneas**, `Iteraciones` = **5**. Baja a `Datos de barras >` y pulsa
   **enter**.
3. **Barras**: en la fila 1, columna `Tipo`, pulsa **enter** hasta que diga
   `SL`. Muévete con ▶ hasta `|V|esp`, escribe `1.05`, **enter**. En `V0`
   escribe `1.05`.
   - Fila 2: `Tipo` = `PQ`, `P` = `-0.5`, `Q` = `-0.2`, `V0` = `1`.
   - Fila 3: `Tipo` = `PV`, `P` = `0.4`, `|V|esp` = `1.02`, `V0` = `1.02`.
4. **tab** hasta `Red >` y **enter**.
5. **Líneas**: pulsa **+ Línea** tres veces y llena la tabla de arriba. En
   `Dato` deja `Z`; en `R/G` va la `R` y en `X/B` la `X`.
6. Pulsa **Ver Y** si quieres revisar la matriz antes de iterar.
7. Pulsa **Calcular**.

**Resultado esperado** (tras 5 iteraciones):

| Bar | \|V\|  | ang (rad) | Pcalc    | Qcalc    |
| --- | ------ | --------- | -------- | -------- |
| 1   | 1.0500 | 0.0000    | 0.1112   | 0.4165   |
| 2   | 1.0284 | −0.0082  | −0.5000 | −0.2000 |
| 3   | 1.0200 | 0.0438    | 0.4000   | −0.3431 |

Pérdidas por línea: `(1-2) 0.0027−0.0567j`, `(1-3) 0.0037−0.0425j`,
`(2-3) 0.0049−0.0274j`. **Total de la red: `0.0112 − 0.1266j`**.

Lecturas: las barras PQ y PV reproducen exactamente su potencia programada
(es la condición de convergencia); la slack aporta `0.1112` pu, que son los
`0.1` del balance más las pérdidas activas. La parte imaginaria negativa de
las pérdidas significa que la red **inyecta** reactivos netos, por los shunts
capacitivos de las líneas.

---

### Caso 2 — El mismo sistema con Newton-Raphson

Desde los resultados, pulsa ◀ hasta **Sistema** (o *menu ▸ Sistema*), cambia
`Método` a **Newton-Raphson** e `Iteraciones` a **3**, y pulsa **Calcular**.

No hace falta reingresar nada. Verifica que la barra 3 (PV) tenga
`V0 = 1.02`, por lo advertido en la sección 6.

Converge a **la misma solución** que el Caso 1, en 2 iteraciones. Además de
voltajes y pérdidas, cada iteración reporta:

- `Potencias y desbalances` — `Pcalc`, `Qcalc`, `dP`, `dQ`
- `H reducida`, `N reducida`, `M reducida`, `L reducida`
- `Jacobiano reducido` — el sistema completo que se resuelve
- `Residuos` — `d-ang` y `d-V/V`, las correcciones aplicadas (`N` y `L` están
  multiplicadas por `|V|`, así que la incógnita es `ΔV/V` y `V ← V·(1 + d-V/V)`)

> En `dP` y `dQ` verás valores grandes en la fila de la slack y en `dQ` de las
> PV. Es normal: ahí no hay incógnita, y esos desbalances no forman parte del
> sistema que se resuelve. Fíjate en `dP` de las no-slack y en `dQ` de las PQ:
> esos sí deben tender a cero.

---

### Caso 3 — Desacoplado y Desacoplado rápido

Igual que el Caso 2, cambiando solo `Método`. Con **4 iteraciones** ambos
llegan a la misma solución.

- **Desacoplado** resuelve `ΔP = H·Δδ` y `ΔQ = L·(ΔV/V)` con `H` y `L`
  exactas, recalculadas en cada iteración. El residuo de voltaje sale
  etiquetado `d-V/V` porque la incógnita es la normalizada.
- **Desacoplado rápido** usa `B'` y `B''` constantes, armadas una sola vez
  con la parte imaginaria de `Y`, y resuelve `ΔP/V` y `ΔQ/V`.

Compara los bloques `H reducida` y `L reducida` entre iteraciones: en el
Desacoplado cambian, en el rápido `B'` y `B''` son siempre las mismas.

---

### Caso 4 — Flujo DC

**Sistema** ▸ `Método` = **Flujo DC** ▸ **Calcular**. El campo `Iteraciones`
se ignora: es un método directo.

**Resultado esperado:**

`B'` de continua:

```
  20.8333  -16.6667   -4.1667
 -16.6667   22.2222   -5.5556
  -4.1667   -5.5556    9.7222
```

| Bar | ang (rad) | ang (deg) | P (pu)   | tipo  |
| --- | --------- | --------- | -------- | ----- |
| 1   | 0.0000    | 0.0000    | 0.1000   | slack |
| 2   | −0.0143  | −0.8165  | −0.5000 | pq    |
| 3   | 0.0330    | 1.8908    | 0.4000   | pv    |

Flujos por línea:

| Línea | X      | P_ab     | P_ba     |
| ------ | ------ | -------- | -------- |
| (1-2)  | 0.0600 | 0.2375   | −0.2375 |
| (1-3)  | 0.2400 | −0.1375 | 0.1375   |
| (2-3)  | 0.1800 | −0.2625 | 0.2625   |

Lecturas:

- `|V| = 1.0000` en todas las barras — es hipótesis del modelo, no resultado.
- La slack aporta `0.1000` pu, **exactamente** lo que falta para el balance
  (`0.5 − 0.4`). El modelo DC no tiene pérdidas, por eso `P_ba = −P_ab`.
- Compara con el Caso 1: en AC la slack aportaba `0.1112`. La diferencia,
  `0.0112`, son justo las pérdidas activas de la red. El flujo DC te da el
  reparto de potencia activa, no las pérdidas.
- El shunt `Bsh` **no participa** en el flujo DC.

---

### Caso 5 — Ingresar la matriz Y directamente

Si el enunciado ya te da la `Y` y no las impedancias:

1. **Sistema** ▸ `Ingreso de red` = **Matriz Y** ▸ `Datos de barras >` o
   `Datos de red >`.
2. **Matriz Y**: la tabla ya trae una fila por cada par `i ≤ j`. Llena `G` y
   `B` de cada una. Los elementos bajo la diagonal se completan solos.
3. **Calcular**.

Los cinco métodos funcionan igual, pero **no habrá pérdidas por línea ni
flujos DC por línea**: la app avisa *"No disponibles: se ingresó la matriz Y
directa"*.

---

### Caso 6 — Líneas en paralelo y shunts

Para dos circuitos en paralelo entre las barras 1 y 2, agrega **dos filas**
con `De = 1`, `A = 2` y los datos de cada uno. La app suma sus admitancias
serie y sus `Bsh` antes de armar `Y`, y en los resultados aparecen como una
sola línea equivalente `(1-2)`.

Sobre el shunt: `Bsh` es el **total** de la línea. Si el enunciado te da
`B/2 = 0.03` por extremo, ingresa `0.06`. Comprobación rápida con **Ver Y**:
el shunt aparece sumado en la diagonal, mitad en `Y[1][1]` y mitad en
`Y[2][2]`.

---

### Caso 7 — Cambiar un dato y recalcular

Cualquier dato se puede cambiar y volver a calcular sin rehacer el resto:

- **Cambiar el tipo de una barra**: en **Barras**, columna `Tipo`, **enter**
  rota `SL → PV → PQ`. Al marcar una barra como `SL`, la que era slack pasa a
  `PQ` sola. Revisa después las columnas que se habilitan o deshabilitan.
- **Cambiar el número de barras**: en **Sistema**, con ◀ ▶. Los datos que ya
  tenías se conservan; las barras nuevas entran como PQ con `V0 = 1`.
- **Borrar una línea**: en **Líneas**, pon el cursor en su fila y pulsa
  **− Línea**.
- **Comparar métodos**: cambia solo `Método` en **Sistema** y pulsa
  **Calcular**. En Resultados también tienes el botón **Recalcular**.

---

## 10. Cómo leer los resultados

La pantalla de Resultados es un informe desplazable. Muévete con las flechas,
**7**/**3** para paginar y **1**/**9** para ir al inicio o al final. Si el
contenido es más ancho que la pantalla aparece una **barra azul abajo**:
desplázate con ◀ ▶ para ver el resto de las columnas.

Bloques comunes:

| Bloque                                | Qué es                                                       |
| ------------------------------------- | ------------------------------------------------------------- |
| `Matriz de admitancia Y`            | la`Y` que se usó, en `G+jB`                              |
| `Voltajes` / `Estado actualizado` | `\|V\|`, ángulo y forma rectangular                          |
| `Potencias calculadas`              | `P` y `Q` que resultan del estado actual                  |
| `Pérdidas en líneas`              | `S_ab`, `S_ba` y `S_loss` de cada línea, más el total |

Propios de Gauss-Seidel:

| Bloque                             | Qué es                                                                                                                                                                        |
| ---------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| `P y Q usadas para actualizar V` | los valores que entran en la fórmula de`V` en esa iteración. En las PQ son los programados; en las PV, `Q` es la que se recalcula; en la slack, lo que resulta de la red |

Propios de la familia Newton:

| Bloque                      | Qué es                                                                         |
| --------------------------- | ------------------------------------------------------------------------------- |
| `Potencias y desbalances` | `Pcalc`, `Qcalc`, `dP`, `dQ`                                            |
| `H N M L reducidas`       | submatrices del Jacobiano, sin la slack (y sin las PV donde corresponde)        |
| `Jacobiano reducido`      | solo en NR completo: el sistema que se resuelve                                 |
| `Residuos`                | `d-ang` y `d-V/V` (o `d-V` en el Desacoplado rápido): las correcciones aplicadas |

Propios del flujo DC:

| Bloque                    | Qué es                                                     |
| ------------------------- | ----------------------------------------------------------- |
| `Matriz B' de continua` | armada con`1/X` de cada línea                            |
| `Sistema reducido`      | `B'` sin la fila y columna de la slack, y el vector `P` |
| `Resultado`             | ángulos en rad y grados, inyecciones y tipo de barra       |
| `Flujos por línea`     | `X`, `P_ab` y `P_ba` de cada línea                   |

---

## 11. Avisos y errores

| Mensaje                                            | Qué significa                                                            |
| -------------------------------------------------- | ------------------------------------------------------------------------- |
| `No hay barra slack`                              | ninguna barra es `SL`. Ve a **Barras** y marca una (no se calcula) |
| `Hay mas de una barra slack`                     | deja solo una barra como `SL` (no se calcula)                       |
| `No hay lineas`                                  | modo Líneas sin ninguna línea (no se calcula)                       |
| `Aviso: Linea k (a-a): mismos extremos`          | la línea une una barra consigo misma y se ignora                    |
| `Aviso: Linea k: Z = 0`                          | R y X en cero: no se puede invertir y se ignora                     |
| `Aviso: Barra i: \|V\|esp <= 0`                    | SL o PV sin voltaje especificado; se usa V0 o 1 pu                  |
| `No es un numero valido` (pie, en rojo)          | lo escrito en la celda no es un número; corrígelo o pulsa **esc**    |
| `Valor no numerico descartado` (pie, en rojo)    | saliste de una celda con texto inválido; quedó el valor anterior    |
| `Aviso: Y[i,i] casi nulo`                        | esa barra quedó aislada o sin conexión útil; revisa las líneas        |
| `No disponibles: se ingreso la matriz Y directa` | las pérdidas por línea necesitan datos de línea                        |
| `Sin lineas para reportar perdidas`              | estás en modo Líneas pero no agregaste ninguna                          |
| `Linea (a-b) con X = 0: se omite en DC`          | el flujo DC necesita reactancia; una línea puramente resistiva no aporta |
| `Error durante el calculo`                       | algo inesperado; anota el mensaje y revisa los datos                      |

**Si el resultado sale raro, revisa en este orden:**

1. ¿Los signos de `P` y `Q`? Las cargas van **negativas**.
2. ¿Las barras SL y PV tienen su `|V|esp`? Es el voltaje al que quedan fijas.
3. ¿El `Bsh` es el total y no la mitad?
4. ¿Hay exactamente una barra slack?
5. ¿Suficientes iteraciones? Compara con la tabla de la sección 8.
6. ¿La red está conectada? Una barra sin líneas no tiene solución.

---

## 12. Límites

|                     |                                                          |
| ------------------- | -------------------------------------------------------- |
| Barras              | 1 a 20                                                   |
| Iteraciones         | 1 a 50                                                   |
| Líneas             | sin límite fijo                                         |
| Precisión mostrada | 4 decimales (el cálculo interno es en doble precisión) |

---

## 13. Modificar la app

El código fuente es [Flujo de Potencia.lua](<Flujo%20de%20Potencia.lua>). Edítalo
y regenera el documento:

```powershell
powershell -ExecutionPolicy Bypass -File herramientas\construir_tns.ps1
```

El script usa [Luna](https://github.com/ndless-nspire/Luna), el conversor
`.lua → .tns` de código abierto; si no encuentra `luna.exe` lo compila solo
(necesita `git` y `gcc` con zlib).

Antes de regenerar, puedes correr las pruebas en el PC (necesita Lua 5.1).
Simulan la calculadora y revisan la edición de celdas, el guardado en el
documento, la validación de datos y los resultados numéricos de un sistema de
5 barras contra una solución de referencia:

```
lua5.1 herramientas/pruebas/pruebas.lua
```

---

## 14. Licencia

Distribuido bajo **GNU General Public License v3.0 (GPLv3)**. Puedes usarlo,
estudiarlo, modificarlo y redistribuirlo, siempre que cualquier trabajo
derivado mantenga la misma licencia. Detalles en [LICENSE](LICENSE).

**Tu deber es pasarle este programa a todas las personas a las que les sirva.**

---
