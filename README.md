# Cálculo de Flujo de Potencia en TI-Nspire CX CAS

Estos scripts en Python permiten resolver problemas de **flujo de potencia** en sistemas eléctricos usando métodos numéricos adaptados para la **TI-Nspire CX II CAS**. Fueron desarrollados por **Bernhardt Gotschlich** para apoyar el análisis de sistemas eléctricos de potencia en contextos académicos y evaluaciones.

Los programas son **interactivos**: permiten ingresar datos de barras, líneas o matriz Y, editar la información antes de iterar y visualizar resultados detallados como **voltajes, ángulos, potencias calculadas y pérdidas en las líneas**.

## Archivos incluidos

- `Gauss seidel para TI.py`
- `NR para TI.py`

## Métodos disponibles

### 1. Gauss-Seidel
Método iterativo clásico para resolver flujo de potencia.  
Es más simple y liviano computacionalmente, por lo que resulta útil cuando se busca una implementación directa en calculadora.

### 2. Newton-Raphson
Implementa:
- **NR Completo**
- **Desacoplado rápido**

Este método converge más rápido que Gauss-Seidel y entrega más información intermedia, como matrices reducidas, Jacobiana, desbalances de potencia y actualizaciones de estado.

---

## Requisitos

### Para TI-Nspire CX II CAS
- Tener disponible el entorno **Python** de la calculadora.
- Copiar el código a un archivo `.py` dentro de alguna carpeta de la calculadora usando **TI-Nspire CX CAS Student Software**.
- Abrir el archivo y ejecutarlo con **Ctrl + R**.

### Para cerrar el programa
Si deseas salir durante la ejecución:
- presiona **ON** por **5 segundos**.

---

## Pasos de uso

1. **Ingresa el número de barras** (`n ≥ 1`).
2. **Define el tipo de cada barra**:
   - `sl` o `slack`: barra de referencia
   - `pv`: barra con potencia activa y magnitud de voltaje especificadas
   - `pq`: barra con potencia activa y reactiva especificadas
3. **Elige el modo de ingreso de la red**:
   - **Líneas**: ingresando impedancias (`R`, `X`) o admitancias (`G`, `B`), con opción de shunt.
   - **Matriz Y**: ingresando directamente la matriz de admitancias en forma simétrica.
4. **Ingresa los datos eléctricos**:
   - Potencias programadas `P` y `Q`
   - Magnitudes de voltaje especificadas
   - Voltajes iniciales
   - Ángulos iniciales
5. **Edita los datos si es necesario** antes de iterar:
   - Matriz `Y`
   - Potencias `P/Q`
   - Voltajes y ángulos iniciales
   - Líneas
   - Tipo de barra
6. **Selecciona el número de iteraciones** y ejecuta el cálculo.

---

## Salida del programa

Durante cada iteración, el programa puede mostrar:

- **Matriz de admitancia Y**
- **Voltajes complejos**
- **Magnitudes de voltaje**
- **Ángulos en radianes**
- **Potencias activas y reactivas calculadas**
- **Valores usados para actualizar el estado**
- **Matrices reducidas** (en Newton-Raphson)
- **Desbalances** `ΔP` y `ΔQ`
- **Pérdidas por línea**
- **Pérdidas totales de la red**

Esto permite seguir el proceso iterativo paso a paso y revisar cómo evoluciona la solución.

---

## Tipos de barras

- **Slack (SL)**: fija la referencia de voltaje y ángulo del sistema.
- **PV**: se especifican `P` y `|V|`; el programa calcula `Q`.
- **PQ**: se especifican `P` y `Q`; el programa calcula `V` y `δ`.


## Licencia

Este proyecto está distribuido bajo la licencia **GNU General Public License v3.0 (GPLv3)**.

Esto significa que puedes:
- usar el software libremente,
- estudiarlo y modificarlo,
- redistribuir copias,
- y distribuir versiones modificadas,

siempre que cualquier redistribución o trabajo derivado mantenga la misma licencia GPLv3.

Para más detalles, revisa el archivo `LICENSE` del repositorio.

---
