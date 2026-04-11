# Hecho con amor por Bernhardt Gotschlich
# bernhardt.gotschlich@usach.cl 
# https://www.linkedin.com/in/bernhardt-gotschlich/
# Tu deber es pasarle este código a todas
# las personas a las que les sirva este código
# Calcula matriz de impedancia,
# Voltajes en rectangular y polar,
# P y Q para actualizar los Voltajes,
# Potencias calculadas y pérdidas en las líneas
# Reporta resultados en cada iteración
# y permite editar datos antes de iterar
# https://github.com/SCLDarkKnight/Newton-Raphson-Gauss-Seidel

from math import cos, sin
import cmath

AVISO_SALIDA = "\nPara cerrar el programa presiona ON por 5 seg"


def leer_input(msg):
    s = input(msg)
    return s


def pedir_opcion(msg, opciones, permitir_vacio=False, default=None):
    opciones_norm = [str(op).strip().lower() for op in opciones]
    while True:
        s = leer_input(msg).strip().lower()
        if s == "" and permitir_vacio:
            return default
        if s in opciones_norm:
            return s
        print("Entrada inválida.\nOpciones válidas: {0} {1}".format(", ".join(opciones_norm), AVISO_SALIDA))


def pedir_int(msg, min_val=None, max_val=None, permitir_vacio=False, default=None):
    while True:
        s = leer_input(msg).strip()
        if s == "" and permitir_vacio:
            return default
        try:
            v = int(s)
        except:
            print("Entrada inválida.\nDebe ingresar un número entero. " + AVISO_SALIDA)
            continue
        if min_val is not None and v < min_val:
            print("Valor fuera de rango.\nDebe ser >= {0}. {1}".format(min_val, AVISO_SALIDA))
            continue
        if max_val is not None and v > max_val:
            print("Valor fuera de rango.\nDebe ser <= {0}. {1}".format(max_val, AVISO_SALIDA))
            continue
        return v


def pedir_float(msg, min_val=None, max_val=None, permitir_vacio=False, default=None):
    while True:
        s = leer_input(msg).strip()
        if s == "" and permitir_vacio:
            return default
        try:
            v = float(s)
        except:
            print("Entrada inválida.\nDebe ingresar un número. " + AVISO_SALIDA)
            continue
        if min_val is not None and v < min_val:
            print("Valor fuera de rango.\nDebe ser >= {0}. {1}".format(min_val, AVISO_SALIDA))
            continue
        if max_val is not None and v > max_val:
            print("Valor fuera de rango.\nDebe ser <= {0}. {1}".format(max_val, AVISO_SALIDA))
            continue
        return v


def fmt_num(x):
    try:
        return "{:.4f}".format(float(x))
    except:
        return str(x)


def fmt_complex(c):
    try:
        return "{:.4f}{:+.4f}j".format(c.real, c.imag)
    except:
        return str(c)


def fmt_list(lst):
    return [fmt_num(v) for v in lst]


def conj(z):
    return complex(z.real, -z.imag)


def y_a_z(y_re, y_im):
    y = complex(y_re, y_im)
    if abs(y) < 1e-12:
        return None
    return 1.0 / y


def merge_lineas_paralelas(lineas):
    acc = {}
    for a, b, y_re, y_im, bs_total in lineas:
        key = (a, b) if a <= b else (b, a)
        if key not in acc:
            acc[key] = [0.0, 0.0, 0.0]
        acc[key][0] += y_re
        acc[key][1] += y_im
        acc[key][2] += bs_total

    out = []
    for key in acc:
        a, b = key
        y_re, y_im, bs_total = acc[key]
        out.append((a, b, y_re, y_im, bs_total))
    return out


def construir_ybus_desde_lista_lineas(nbus, lineas):
    Yr = [[0.0 for _ in range(nbus)] for _ in range(nbus)]
    Yi = [[0.0 for _ in range(nbus)] for _ in range(nbus)]

    for a, b, y_re, y_im, bs_total in lineas:
        # Off diagonal
        Yr[a][b] -= y_re
        Yi[a][b] -= y_im
        Yr[b][a] = Yr[a][b]
        Yi[b][a] = Yi[a][b]

        # Diagonal
        Yr[a][a] += y_re
        Yi[a][a] += y_im
        Yr[b][b] += y_re
        Yi[b][b] += y_im

        # Shunt total (mitad-mitad)
        Yi[a][a] += bs_total / 2.0
        Yi[b][b] += bs_total / 2.0

    return Yr, Yi


def construir_ybus_desde_lineas(nbus):
    lineas = []

    nlineas = pedir_int("Número de líneas: ", min_val=0)
    for k in range(nlineas):
        print("Línea {0}:".format(k + 1))
        a = pedir_int("Bus origen (1..{0}): ".format(nbus), min_val=1, max_val=nbus) - 1
        b = pedir_int("Bus destino (1..{0}): ".format(nbus), min_val=1, max_val=nbus) - 1

        tipo = pedir_opcion("Dato de línea (1 impedancia Z, 2 admitancia Y): ", ["1", "2", "z", "y"])
        if tipo in ["1", "z"]:
            r = pedir_float("R (pu): ")
            x = pedir_float("X (pu): ")
            den = r * r + x * x
            if den == 0:
                print("Impedancia nula, se ignora línea.")
                continue
            y_re = r / den
            y_im = -x / den
        else:
            y_re = pedir_float("G (pu): ")
            y_im = pedir_float("B (pu): ")

        # Shunt total (mitad-mitad)
        agregar_shunt = pedir_opcion("¿Agregar shunt? (1 Sí, 2 No): ", ["1", "2", "s", "n"])
        bs_total = 0.0
        if agregar_shunt in ["1", "s"]:
            bs_total = pedir_float("B shunt TOTAL (pu): ")

        lineas.append((a, b, y_re, y_im, bs_total))

    # Reducir líneas paralelas ANTES de construir Y y reportar pérdidas
    lineas_reducidas = merge_lineas_paralelas(lineas)
    Yr, Yi = construir_ybus_desde_lista_lineas(nbus, lineas_reducidas)

    return Yr, Yi, lineas_reducidas


def calcular_pq(n, Vmag, delta, Yr, Yi):
    P = [0.0] * n
    Q = [0.0] * n
    for i in range(n):
        for j in range(n):
            ang = delta[i] - delta[j]
            P[i] += Vmag[i] * Vmag[j] * (Yr[i][j] * cos(ang) + Yi[i][j] * sin(ang))
            Q[i] += Vmag[i] * Vmag[j] * (Yr[i][j] * sin(ang) - Yi[i][j] * cos(ang))
    return P, Q


def polar_a_complejo(v, ang):
    return v * complex(cos(ang), sin(ang))


def calcular_inyecciones_desde_V(Yr, Yi, V):
    n = len(V)
    Y = [[complex(Yr[i][j], Yi[i][j]) for j in range(n)] for i in range(n)]
    Piny = [0.0] * n
    Qiny = [0.0] * n
    Siny = [0j] * n

    for i in range(n):
        Ii = complex(0.0, 0.0)
        for j in range(n):
            Ii += Y[i][j] * V[j]
        Si = V[i] * conj(Ii)
        Siny[i] = Si
        Piny[i] = Si.real
        Qiny[i] = Si.imag

    return Piny, Qiny, Siny


def calcular_perdidas_lineas(lineas, V):
    if lineas is None:
        return [], complex(0.0, 0.0)

    perdidas = []
    S_total = complex(0.0, 0.0)

    for it in lineas:
        a, b, y_re, y_im, bs_total = it
        y_series = complex(y_re, y_im)
        y_sh_half = complex(0.0, bs_total / 2.0)

        Va = V[a]
        Vb = V[b]

        Iab = (Va - Vb) * y_series + Va * y_sh_half
        Iba = (Vb - Va) * y_series + Vb * y_sh_half

        Sab = Va * conj(Iab)
        Sba = Vb * conj(Iba)
        Sloss = Sab + Sba

        S_total += Sloss
        perdidas.append((a, b, Sab, Sba, Sloss))

    return perdidas, S_total


def gauss_seidel_flujo(n, tipos, Yr, Yi, lineas, Pesp, Qesp, Vesp, V0, d0, n_iter):
    Y = [[complex(Yr[i][j], Yi[i][j]) for j in range(n)] for i in range(n)]
    V = [polar_a_complejo(V0[i], d0[i]) for i in range(n)]

    idx_slack = -1
    idx_pq = []
    idx_pv = []
    for i in range(n):
        if tipos[i] in ["sl", "slack"]:
            idx_slack = i
        elif tipos[i] == "pq":
            idx_pq.append(i)
        elif tipos[i] == "pv":
            idx_pv.append(i)

    if idx_slack < 0:
        print("No se definió barra slack. No se puede iterar.")
        return V

    for k in range(n_iter):
        print("\nIteración k={0}\n".format(k))

        # dP y dQ usados en la actualización de V en ESTA iteración
        # (según lo pedido: valores de P y Q que alimentan la fórmula de V)
        dP_iter = [0.0] * n
        dQ_iter = [0.0] * n

        for i in range(n):
            if i == idx_slack:
                continue

            suma = complex(0.0, 0.0)
            for j in range(n):
                if j != i:
                    suma += Y[i][j] * V[j]

            Yii = Y[i][i]
            if abs(Yii) < 1e-12:
                print("Advertencia: Y[{0},{0}] casi nulo; se omite actualización.".format(i + 1))
                continue

            if i in idx_pq:
                Sesp_conj = complex(Pesp[i], -Qesp[i])
                dP_iter[i] = Pesp[i]
                dQ_iter[i] = Qesp[i]
                Vold = V[i]
                if abs(Vold) < 1e-12:
                    base = Vesp[i] if Vesp[i] > 0.0 else 1.0
                    Vold = polar_a_complejo(base, 0.0)
                Vnew = (1.0 / Yii) * ((Sesp_conj / conj(Vold)) - suma)
                V[i] = Vnew
            else:
                # PV: primero calcula Q con estado actual, luego actualiza y fuerza |V|
                I_i = complex(0.0, 0.0)
                for j in range(n):
                    I_i += Y[i][j] * V[j]
                S_i = V[i] * conj(I_i)
                Qcalc = S_i.imag
                dP_iter[i] = Pesp[i]
                dQ_iter[i] = Qcalc

                Sesp_conj = complex(Pesp[i], -Qcalc)
                Vold = V[i]
                if abs(Vold) < 1e-12:
                    base = Vesp[i] if Vesp[i] > 0.0 else 1.0
                    Vold = polar_a_complejo(base, 0.0)
                Vtemp = (1.0 / Yii) * ((Sesp_conj / conj(Vold)) - suma)

                if abs(Vtemp) > 1e-12:
                    unit = Vtemp / abs(Vtemp)
                    V[i] = Vesp[i] * unit
                else:
                    V[i] = polar_a_complejo(Vesp[i], 0.0)

        Vmag = [abs(v) for v in V]
        delta = [0.0 if abs(v) < 1e-12 else cmath.phase(v) for v in V]
        Pcalc, Qcalc = calcular_pq(n, Vmag, delta, Yr, Yi)
        # Para slack, reportamos lo calculado en red
        for i in range(n):
            if tipos[i] in ["sl", "slack"]:
                dP_iter[i] = Pcalc[i]
                dQ_iter[i] = Qcalc[i]

        Piny, Qiny, Siny = calcular_inyecciones_desde_V(Yr, Yi, V)
        perdidas, S_total_perdidas = calcular_perdidas_lineas(lineas, V)

        print("V (pu):", [fmt_complex(v) for v in V])
        print("\n|V|:", fmt_list(Vmag))
        print("ang (rad):", fmt_list(delta))
        
        print("\nP para actualizar V:", fmt_list(dP_iter))
        print("Q para actualizar V:", fmt_list(dQ_iter))

        print("\nPcalc:", fmt_list(Pcalc))
        print("Qcalc:", fmt_list(Qcalc))


        print("\nPérdidas en líneas:")
        if lineas is None:
            print("No disponibles: ingresaste Y directa (M).")
        elif len(perdidas) == 0:
            print("Sin líneas para reportar pérdidas.")
        else:
            for it in perdidas:
                a, b, Sab, Sba, Sloss = it
                print("Línea ({0}-{1}): S_ab={2}  S_ba={3}  S_loss={4}".format(
                    a + 1,
                    b + 1,
                    fmt_complex(Sab),
                    fmt_complex(Sba),
                    fmt_complex(Sloss)
                ))
            print("Total pérdidas red: {0}".format(fmt_complex(S_total_perdidas)))

    return V


def main():
    print("Bernhardt Gotschlich\nFlujo de potencia\nMétodo Gauss-Seidel")

    n = pedir_int("Ingrese el número de barras: ", min_val=1)

    tipos = []
    for i in range(n):
        t_sel = pedir_opcion(
            "Tipo barra {0} (1 Slack, 2 PV, 3 PQ): ".format(i + 1),
            ["1", "2", "3", "slack", "sl", "pv", "pq"]
        )
        if t_sel in ["1", "sl", "slack"]:
            t = "sl"
        elif t_sel in ["2", "pv"]:
            t = "pv"
        else:
            t = "pq"
        tipos.append(t)

    modo_Y = pedir_opcion("Ingreso de red (1 Líneas, 2 Matriz Y): ", ["1", "2", "l", "m"])
    lineas = None
    if modo_Y in ["1", "l"]:
        Yr, Yi, lineas = construir_ybus_desde_lineas(n)
    else:
        Yr = [[0.0 for _ in range(n)] for _ in range(n)]
        Yi = [[0.0 for _ in range(n)] for _ in range(n)]
        print("Ingrese Y (G+jB) (simétrica):")
        for i in range(n):
            for j in range(i, n):
                Yr[i][j] = pedir_float("G Y[{0}][{1}]: ".format(i + 1, j + 1))
                Yi[i][j] = pedir_float("B Y[{0}][{1}]: ".format(i + 1, j + 1))
                if i != j:
                    Yr[j][i] = Yr[i][j]
                    Yi[j][i] = Yi[i][j]

    print("\nMatriz Y:")
    for i in range(n):
        fila = []
        for j in range(n):
            fila.append(fmt_complex(complex(Yr[i][j], Yi[i][j])))
        print(fila)

    Pesp = [0.0] * n
    Qesp = [0.0] * n
    Vesp = [0.0] * n

    for i in range(n):
        if tipos[i] in ["pq", "pv"]:
            Pesp[i] = pedir_float("P programada barra {0} (pu): ".format(i + 1))
        if tipos[i] == "pq":
            Qesp[i] = pedir_float("Q programada barra {0} (pu): ".format(i + 1))
        if tipos[i] in ["sl", "slack", "pv"]:
            Vesp[i] = pedir_float("|V| especificado barra {0} (pu): ".format(i + 1), min_val=0.0)

    V0 = [1.0] * n
    d0 = [0.0] * n
    for i in range(n):
        V0[i] = pedir_float("V inicial barra {0} (pu): ".format(i + 1), min_val=0.0)
        d0[i] = pedir_float("delta inicial barra {0} (rad): ".format(i + 1))

    # Edición previa a iterar
    while True:
        editar = pedir_opcion("¿Editar valores ingresados antes de iterar? (1 Sí, 2 No): ", ["1", "2", "s", "n"])
        if editar not in ["1", "s"]:
            break

        print("1 Y, 2 P programada, 3 Q programada, 4 V inicial, 5 delta inicial, 6 |V| especificado, 7 Mostrar, 8 Líneas, 9 Tipo de barra")
        op = pedir_opcion("Opción (1-9): ", ["1", "2", "3", "4", "5", "6", "7", "8", "9"])

        if op == "1":
            i = pedir_int("i (1..{0}): ".format(n), min_val=1, max_val=n) - 1
            j = pedir_int("j (1..{0}): ".format(n), min_val=1, max_val=n) - 1
            Yr[i][j] = pedir_float("Nuevo G Y[{0}][{1}]: ".format(i + 1, j + 1))
            Yi[i][j] = pedir_float("Nuevo B Y[{0}][{1}]: ".format(i + 1, j + 1))
            if i != j:
                Yr[j][i] = Yr[i][j]
                Yi[j][i] = Yi[i][j]

            # si se edita Y manualmente, la lista de líneas deja de representar exactamente a Y
            if lineas is not None:
                lineas = None
                print("Aviso: al editar Y manualmente se desactiva reporte de pérdidas por línea.")

        elif op == "2":
            i = pedir_int("Barra para P (1..{0}): ".format(n), min_val=1, max_val=n) - 1
            if tipos[i] in ["pq", "pv"]:
                Pesp[i] = pedir_float("Nuevo P programada barra {0}: ".format(i + 1))
            else:
                print("La barra {0} es slack; P programada no aplica como dato de entrada.".format(i + 1))

        elif op == "3":
            i = pedir_int("Barra para Q (1..{0}): ".format(n), min_val=1, max_val=n) - 1
            if tipos[i] == "pq":
                Qesp[i] = pedir_float("Nuevo Q programada barra {0}: ".format(i + 1))
            else:
                print("Q programada solo aplica en barras PQ.")

        elif op == "4":
            i = pedir_int("Barra para V inicial (1..{0}): ".format(n), min_val=1, max_val=n) - 1
            V0[i] = pedir_float("Nuevo V inicial barra {0}: ".format(i + 1), min_val=0.0)

        elif op == "5":
            i = pedir_int("Barra para delta inicial (1..{0}): ".format(n), min_val=1, max_val=n) - 1
            d0[i] = pedir_float("Nuevo delta inicial barra {0}: ".format(i + 1))

        elif op == "6":
            i = pedir_int("Barra para |V| especificado (1..{0}): ".format(n), min_val=1, max_val=n) - 1
            if tipos[i] in ["sl", "slack", "pv"]:
                Vesp[i] = pedir_float("Nuevo |V| especificado barra {0}: ".format(i + 1), min_val=0.0)
            else:
                print("|V| especificado aplica en barras slack o PV.")

        elif op == "7":
            print("Y:")
            for ii in range(n):
                fila = []
                for jj in range(n):
                    fila.append(fmt_complex(complex(Yr[ii][jj], Yi[ii][jj])))
                print(fila)
            print("P programada:", fmt_list(Pesp))
            print("Q programada:", fmt_list(Qesp))
            print("V inicial:", fmt_list(V0))
            print("delta inicial:", fmt_list(d0))
            print("|V| especificado:", fmt_list(Vesp))

        elif op == "8":
            if lineas is None:
                print("No hay líneas editables (estás en modo matriz o editaste Y manualmente).")
                continue

            while True:
                print("Líneas: 1 mostrar, 2 editar, 3 borrar, 4 agregar, 5 volver")
                sub = pedir_opcion("sub (1-5): ", ["1", "2", "3", "4", "5", "a", "b", "c", "d", "v"])

                if sub in ["1", "a"]:
                    if len(lineas) == 0:
                        print("No hay líneas.")
                    else:
                        for idx in range(len(lineas)):
                            a, b, y_re, y_im, bs_total = lineas[idx]
                            z = y_a_z(y_re, y_im)
                            if z is None:
                                z_txt = "inf"
                            else:
                                z_txt = fmt_complex(z)
                            print("{0}: ({1}-{2}) Z={3}  bs_total={4}".format(
                                idx + 1,
                                a + 1,
                                b + 1,
                                z_txt,
                                fmt_num(bs_total)
                            ))

                elif sub in ["2", "b"]:
                    if len(lineas) == 0:
                        print("No hay líneas.")
                        continue

                    idx = pedir_int("N° línea (1..{0}): ".format(len(lineas)), min_val=1, max_val=len(lineas)) - 1
                    a, b, y_re, y_im, bs_total = lineas[idx]

                    a = pedir_int("Nuevo origen (1..{0}): ".format(n), min_val=1, max_val=n) - 1
                    b = pedir_int("Nuevo destino (1..{0}): ".format(n), min_val=1, max_val=n) - 1
                    tipo = pedir_opcion("Dato de línea (1 impedancia Z, 2 admitancia Y): ", ["1", "2", "z", "y"])
                    if tipo in ["1", "z"]:
                        r = pedir_float("R (pu): ")
                        x = pedir_float("X (pu): ")
                        den = r * r + x * x
                        if den == 0:
                            print("Impedancia nula. No se modifica.")
                            continue
                        y_re = r / den
                        y_im = -x / den
                    else:
                        y_re = pedir_float("G (pu): ")
                        y_im = pedir_float("B (pu): ")
                    bs_total = pedir_float("B shunt TOTAL (pu): ")

                    lineas[idx] = (a, b, y_re, y_im, bs_total)
                    lineas = merge_lineas_paralelas(lineas)
                    Yr, Yi = construir_ybus_desde_lista_lineas(n, lineas)
                    print("Línea actualizada y Y recalculada.")

                elif sub in ["3", "c"]:
                    if len(lineas) == 0:
                        print("No hay líneas.")
                        continue
                    idx = pedir_int("N° línea (1..{0}): ".format(len(lineas)), min_val=1, max_val=len(lineas)) - 1
                    lineas.pop(idx)
                    lineas = merge_lineas_paralelas(lineas)
                    Yr, Yi = construir_ybus_desde_lista_lineas(n, lineas)
                    print("Línea borrada y Y recalculada.")

                elif sub in ["4", "d"]:
                    a = pedir_int("Origen (1..{0}): ".format(n), min_val=1, max_val=n) - 1
                    b = pedir_int("Destino (1..{0}): ".format(n), min_val=1, max_val=n) - 1
                    tipo = pedir_opcion("Dato de línea (1 impedancia Z, 2 admitancia Y): ", ["1", "2", "z", "y"])
                    if tipo in ["1", "z"]:
                        r = pedir_float("R (pu): ")
                        x = pedir_float("X (pu): ")
                        den = r * r + x * x
                        if den == 0:
                            print("Impedancia nula. No se agrega.")
                            continue
                        y_re = r / den
                        y_im = -x / den
                    else:
                        y_re = pedir_float("G (pu): ")
                        y_im = pedir_float("B (pu): ")
                    bs_total = pedir_float("B shunt TOTAL (pu): ")

                    lineas.append((a, b, y_re, y_im, bs_total))
                    lineas = merge_lineas_paralelas(lineas)
                    Yr, Yi = construir_ybus_desde_lista_lineas(n, lineas)
                    print("Línea agregada y Y recalculada.")

                elif sub in ["5", "v"]:
                    break

        elif op == "9":
            i = pedir_int("Barra a cambiar tipo (1..{0}): ".format(n), min_val=1, max_val=n) - 1
            t_sel = pedir_opcion(
                "Nuevo tipo (1 Slack, 2 PV, 3 PQ): ",
                ["1", "2", "3", "slack", "sl", "pv", "pq"]
            )

            if t_sel in ["1", "sl", "slack"]:
                tipos[i] = "sl"
                Vesp[i] = pedir_float("Nuevo |V| especificado barra {0}: ".format(i + 1), min_val=0.0)
                Pesp[i] = 0.0
                Qesp[i] = 0.0
            elif t_sel in ["2", "pv"]:
                tipos[i] = "pv"
                Pesp[i] = pedir_float("Nuevo P programada barra {0}: ".format(i + 1))
                Vesp[i] = pedir_float("Nuevo |V| especificado barra {0}: ".format(i + 1), min_val=0.0)
                Qesp[i] = 0.0
            else:
                tipos[i] = "pq"
                Pesp[i] = pedir_float("Nuevo P programada barra {0}: ".format(i + 1))
                Qesp[i] = pedir_float("Nuevo Q programada barra {0}: ".format(i + 1))
                Vesp[i] = 0.0

            print("Tipo de barra actualizado.")

    n_iter = pedir_int("Iteraciones Gauss-Seidel (Enter=5): ", min_val=1, permitir_vacio=True, default=5)

    gauss_seidel_flujo(n, tipos, Yr, Yi, lineas, Pesp, Qesp, Vesp, V0, d0, n_iter)


main()
