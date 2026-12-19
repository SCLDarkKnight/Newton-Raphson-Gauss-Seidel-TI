# Hecho con amor por
# Bernhardt Gotschlich (bernhardt.gotschlich@usach.cl)
# Tu deber es pasarle este código a todas
# las personas a las que les sirva este código
# - NR Completo y Desacoplado rápido
# - Matriz de admitancias, Matrices HMNL y J
# - P y Q Calculado, delta P y Q
# - Actualización de V y ángulos
# - Edición previa a iterar
# - Pérdidas en cada línea y totales
# https://www.linkedin.com/in/bernhardt-gotschlich/
# https://github.com/SCLDarkKnight/Newton-Raphson-Gauss-Seidel


from math import sin, cos

AVISO_SALIDA = "\nPara cerrar el programa presiona ON por 5 seg"


def conj(z):
    return complex(z.real, -z.imag)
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

def fmt_value(x):
    if isinstance(x, complex):
        return fmt_complex(x)
    return fmt_num(x)

def fmt_list(lst):
    out = []
    for v in lst:
        out.append(fmt_value(v))
    return out

def fmt_matrix(mat):
    out = []
    for row in mat:
        out.append(fmt_list(row))
    return out

def imprimir_matriz(nombre, mat):
    print(nombre + ":")
    if len(mat) == 0:
        print("[]")
        return
    for row in fmt_matrix(mat):
        print(row)

def complex_round(c, n=4):
    return ("{0:." + str(n) + "f}{1:+." + str(n) + "f}j").format(c.real, c.imag)

# ---------- Entrada robusta (reintento ante error) ----------
def pedir_opcion(msg, opciones, permitir_vacio=False, default=None):
    opciones_norm = []
    for op in opciones:
        opciones_norm.append(str(op).strip().lower())

    while True:
        s = input(msg).strip().lower()
        if s == "" and permitir_vacio:
            return default
        if s in opciones_norm:
            return s
        print("Entrada inválida. \nOpciones válidas: {0} {1}".format(", ".join(opciones_norm), AVISO_SALIDA))

def pedir_int(msg, min_val=None, max_val=None, permitir_vacio=False, default=None):
    while True:
        s = input(msg).strip()
        if s == "" and permitir_vacio:
            return default
        try:
            v = int(s)
        except:
            print("Entrada inválida. \nDebe ingresar un número entero. " + AVISO_SALIDA)
            continue
        if min_val is not None and v < min_val:
            print("Valor fuera de rango. \nDebe ser >= {0}. {1}".format(min_val, AVISO_SALIDA))
            continue
        if max_val is not None and v > max_val:
            print("Valor fuera de rango. \nDebe ser <= {0}. {1}".format(max_val, AVISO_SALIDA))
            continue
        return v

def pedir_float(msg, min_val=None, max_val=None, permitir_vacio=False, default=None):
    while True:
        s = input(msg).strip()
        if s == "" and permitir_vacio:
            return default
        try:
            v = float(s)
        except:
            print("Entrada inválida. \nDebe ingresar un número. " + AVISO_SALIDA)
            continue
        if min_val is not None and v < min_val:
            print("Valor fuera de rango. \nDebe ser >= {0}. {1}".format(min_val, AVISO_SALIDA))
            continue
        if max_val is not None and v > max_val:
            print("Valor fuera de rango. \nDebe ser <= {0}. {1}".format(max_val, AVISO_SALIDA))
            continue
        return v

# ---------- Solver Gauss con pivote ----------
def resolver_sistema(A_in, b_in):
    nloc = len(A_in)
    A = []
    for fila in A_in:
        A.append(fila[:])
    b = b_in[:]

    for i in range(nloc):
        max_row = i
        for k2 in range(i + 1, nloc):
            if abs(A[k2][i]) > abs(A[max_row][i]):
                max_row = k2

        if max_row != i:
            A[i], A[max_row] = A[max_row], A[i]
            b[i], b[max_row] = b[max_row], b[i]

        if abs(A[i][i]) < 1e-12:
            continue

        for k2 in range(i + 1, nloc):
            c = A[k2][i] / A[i][i]
            for j in range(i, nloc):
                A[k2][j] -= c * A[i][j]
            b[k2] -= c * b[i]

    x = [0.0] * nloc
    for i in range(nloc - 1, -1, -1):
        s = b[i]
        for j in range(i + 1, nloc):
            s -= A[i][j] * x[j]
        if abs(A[i][i]) > 1e-12:
            s /= A[i][i]
        x[i] = s
    return x

# ---------- Rebuild Y desde lista de líneas ----------
def rebuild_Y_from_lineas(lineas_list, nbus):
    Yr = [[0.0 for _ in range(nbus)] for _ in range(nbus)]
    Yi = [[0.0 for _ in range(nbus)] for _ in range(nbus)]

    for item in lineas_list:
        if len(item) < 4:
            continue
        a = item[0]
        b = item[1]
        y_re = item[2]
        y_im = item[3]

        # off-diagonal
        Yr[a][b] -= y_re
        Yi[a][b] -= y_im
        Yr[b][a] = Yr[a][b]
        Yi[b][a] = Yi[a][b]

        # diagonales
        Yr[a][a] += y_re
        Yi[a][a] += y_im
        Yr[b][b] += y_re
        Yi[b][b] += y_im

        # shunt total (mitad-mitad)
        if len(item) >= 7:
            bs_total = item[6]
            Yi[a][a] += bs_total / 2.0
            Yi[b][b] += bs_total / 2.0

    return Yr, Yi

# ---------- Merge líneas paralelas ----------
def merge_lineas(lineas_list):
    merged = {}
    for item in lineas_list:
        a = item[0]
        b = item[1]
        y_re = item[2] if len(item) > 2 else 0.0
        y_im = item[3] if len(item) > 3 else 0.0
        bs = item[6] if len(item) > 6 else 0.0
        key = (min(a, b), max(a, b))
        if key not in merged:
            merged[key] = [y_re, y_im, bs]
        else:
            merged[key][0] += y_re
            merged[key][1] += y_im
            merged[key][2] += bs

    out = []
    for key in merged:
        aa, bb = key
        out.append((aa, bb, merged[key][0], merged[key][1], merged[key][2]))
    return out

# ---------- MAIN ----------
def main():
    print("Bernhardt Gotschlich \nFlujo de potencia \nNR Completo / Desacoplado Rápido ")

    num_barras = pedir_int("Ingrese el número de barras: ", min_val=1)
    tipos_barras = []
    for i in range(num_barras):
        tipo = pedir_opcion("Tipo barra {0} (slack, pv, pq): ".format(i + 1), ["slack", "pv", "pq", "sl"])
        tipos_barras.append(tipo)

    Y_real = [[0.0 for _ in range(num_barras)] for _ in range(num_barras)]
    Y_imag = [[0.0 for _ in range(num_barras)] for _ in range(num_barras)]

    modo_Y = pedir_opcion("Ingresar Líneas (L) ó matriz directa (M) (L/M): ", ["l", "m"])
    lineas = []

    if modo_Y == "l":
        n_lineas = pedir_int("Número de líneas: ", min_val=0)
        for k in range(n_lineas):
            print("Línea {0}:".format(k + 1))
            a = pedir_int("Bus origen (1..{0}): ".format(num_barras), min_val=1, max_val=num_barras) - 1
            b = pedir_int("Bus destino (1..{0}): ".format(num_barras), min_val=1, max_val=num_barras) - 1
            if not (0 <= a < num_barras and 0 <= b < num_barras):
                print("Fuera de rango, se ignora.")
                continue

            tipo = pedir_opcion("Dato ('z' impedancia, 'y' admitancia): ", ["z", "y"])
            if tipo == "z":
                r = pedir_float("R (pu): ")
                x = pedir_float("X (pu): ")
                denom = r * r + x * x
                if denom == 0:
                    print("Impedancia nula, se ignora.")
                    continue
                y_re = r / denom
                y_im = -x / denom
                r_var, x_var = r, x
            else:
                y_re = pedir_float("G (pu): ")
                y_im = pedir_float("B (pu): ")
                y_c = complex(y_re, y_im)
                if abs(y_c) > 1e-12:
                    z = 1 / y_c
                    r_var, x_var = z.real, z.imag
                else:
                    r_var, x_var = 0.0, 0.0

            # actualizar Y
            Y_real[a][b] -= y_re
            Y_imag[a][b] -= y_im
            Y_real[b][a] = Y_real[a][b]
            Y_imag[b][a] = Y_imag[a][b]
            Y_real[a][a] += y_re
            Y_imag[a][a] += y_im
            Y_real[b][b] += y_re
            Y_imag[b][b] += y_im

            bs_total = 0.0
            sh = pedir_opcion("¿Agregar shunt? (s/n): ", ["s", "n"])
            if sh == "s":
                bs_total = pedir_float("B shunt TOTAL (pu): ")
                Y_imag[a][a] += bs_total / 2.0
                Y_imag[b][b] += bs_total / 2.0

            lineas.append((a, b, y_re, y_im, r_var, x_var, bs_total))

        print("Matriz Y construida desde líneas.")
    else:
        print("Ingrese Y (G+jB) (simétrica):")
        for i in range(num_barras):
            for j in range(i, num_barras):
                Y_real[i][j] = pedir_float("G Y[{0}][{1}]: ".format(i + 1, j + 1))
                Y_imag[i][j] = pedir_float("B Y[{0}][{1}]: ".format(i + 1, j + 1))
                if i != j:
                    Y_real[j][i] = Y_real[i][j]
                    Y_imag[j][i] = Y_imag[i][j]

    # potencias programadas
    P_prog = [0.0] * num_barras
    Q_prog = [0.0] * num_barras
    for i in range(num_barras):
        t = tipos_barras[i]
        if t == "pq" or t == "pv":
            P_prog[i] = pedir_float("P prog barra {0}: ".format(i + 1))
        if t == "pq":
            Q_prog[i] = pedir_float("Q prog barra {0}: ".format(i + 1))

    # estado inicial
    V = [1.0] * num_barras
    delta = [0.0] * num_barras
    for i in range(num_barras):
        V[i] = pedir_float("V inicial barra {0}: ".format(i + 1))
        delta[i] = pedir_float("delta inicial (rad) barra {0}: ".format(i + 1))

    # editar
    while True:
        editar = pedir_opcion("¿Editar antes de iterar? (s/n): ", ["s", "n"])
        if editar != "s":
            break

        print("1 Y, 2 P, 3 Q, 4 V, 5 delta, 6 Mostrar, 7 Líneas")
        op = pedir_opcion("Opción (1-7): ", ["1", "2", "3", "4", "5", "6", "7"])

        if op == "1":
            i = pedir_int("i (1..{0}): ".format(num_barras), min_val=1, max_val=num_barras) - 1
            j = pedir_int("j (1..{0}): ".format(num_barras), min_val=1, max_val=num_barras) - 1
            if 0 <= i < num_barras and 0 <= j < num_barras:
                Y_real[i][j] = pedir_float("Nuevo G: ")
                Y_imag[i][j] = pedir_float("Nuevo B: ")
                if i != j:
                    Y_real[j][i] = Y_real[i][j]
                    Y_imag[j][i] = Y_imag[i][j]
        elif op == "2":
            i = pedir_int("Barra (1..{0}): ".format(num_barras), min_val=1, max_val=num_barras) - 1
            if 0 <= i < num_barras:
                P_prog[i] = pedir_float("Nuevo P: ")
        elif op == "3":
            i = pedir_int("Barra (1..{0}): ".format(num_barras), min_val=1, max_val=num_barras) - 1
            if 0 <= i < num_barras:
                Q_prog[i] = pedir_float("Nuevo Q: ")
        elif op == "4":
            i = pedir_int("Barra (1..{0}): ".format(num_barras), min_val=1, max_val=num_barras) - 1
            if 0 <= i < num_barras:
                V[i] = pedir_float("Nuevo V: ")
        elif op == "5":
            i = pedir_int("Barra (1..{0}): ".format(num_barras), min_val=1, max_val=num_barras) - 1
            if 0 <= i < num_barras:
                delta[i] = pedir_float("Nuevo delta: ")
        elif op == "6":
            print("Y_real:")
            for row in fmt_matrix(Y_real):
                print(row)
            print("Y_imag:")
            for row in fmt_matrix(Y_imag):
                print(row)
            print("P:", fmt_list(P_prog))
            print("Q:", fmt_list(Q_prog))
            print("V:", fmt_list(V))
            print("Ang (rad):", fmt_list(delta))
        elif op == "7":
            while True:
                print("a mostrar, b editar, c borrar, d agregar, v volver")
                sub = pedir_opcion("sub: ", ["a", "b", "c", "d", "v"])

                if sub == "a":
                    if len(lineas) == 0:
                        print("No hay líneas.")
                    else:
                        for idx in range(len(lineas)):
                            it = lineas[idx]
                            print("{0}: {1}-{2} y={3} bs={4}".format(
                                idx + 1, it[0] + 1, it[1] + 1,
                                complex_round(complex(it[2], it[3])),
                                fmt_num(it[6])
                            ))
                elif sub == "b":
                    if len(lineas) == 0:
                        print("No hay líneas.")
                        continue
                    idx = pedir_int("N° línea (1..{0}): ".format(len(lineas)), min_val=1, max_val=len(lineas)) - 1
                    if idx < 0 or idx >= len(lineas):
                        continue
                    cur = list(lineas[idx])

                    inp = input("Nuevo origen (Enter mantiene {0}): ".format(cur[0] + 1)).strip()
                    if inp == "":
                        a_new = cur[0]
                    else:
                        while True:
                            try:
                                a_new = int(inp) - 1
                            except:
                                print("Valor inválido. " + AVISO_SALIDA)
                                inp = input("Nuevo origen (1..{0}): ".format(num_barras)).strip()
                                continue
                            if 0 <= a_new < num_barras:
                                break
                            print("Fuera de rango. " + AVISO_SALIDA)
                            inp = input("Nuevo origen (1..{0}): ".format(num_barras)).strip()

                    inp = input("Nuevo destino (Enter mantiene {0}): ".format(cur[1] + 1)).strip()
                    if inp == "":
                        b_new = cur[1]
                    else:
                        while True:
                            try:
                                b_new = int(inp) - 1
                            except:
                                print("Valor inválido. " + AVISO_SALIDA)
                                inp = input("Nuevo destino (1..{0}): ".format(num_barras)).strip()
                                continue
                            if 0 <= b_new < num_barras:
                                break
                            print("Fuera de rango. " + AVISO_SALIDA)
                            inp = input("Nuevo destino (1..{0}): ".format(num_barras)).strip()

                    tipo = pedir_opcion("('z'/'y', Enter mantiene): ", ["z", "y"], permitir_vacio=True, default="")
                    if tipo == "z":
                        r = pedir_float("R: ")
                        x = pedir_float("X: ")
                        denom = r * r + x * x
                        if denom != 0:
                            y_re = r / denom
                            y_im = -x / denom
                            r_var, x_var = r, x
                        else:
                            y_re, y_im, r_var, x_var = cur[2], cur[3], cur[4], cur[5]
                    elif tipo == "y":
                        y_re = pedir_float("G: ")
                        y_im = pedir_float("B: ")
                        y_c = complex(y_re, y_im)
                        if abs(y_c) > 1e-12:
                            z = 1 / y_c
                            r_var, x_var = z.real, z.imag
                        else:
                            r_var, x_var = 0.0, 0.0
                    else:
                        y_re, y_im = cur[2], cur[3]
                        r_var, x_var = cur[4], cur[5]

                    bs_total = pedir_float(
                        "B shunt total (Enter mantiene {0}): ".format(fmt_num(cur[6])),
                        permitir_vacio=True,
                        default=cur[6]
                    )

                    lineas[idx] = (a_new, b_new, y_re, y_im, r_var, x_var, bs_total)
                    Y_real, Y_imag = rebuild_Y_from_lineas(lineas, num_barras)
                    print("OK.")
                elif sub == "c":
                    if len(lineas) == 0:
                        print("No hay líneas.")
                        continue
                    idx = pedir_int("N° línea (1..{0}): ".format(len(lineas)), min_val=1, max_val=len(lineas)) - 1
                    if 0 <= idx < len(lineas):
                        lineas.pop(idx)
                        Y_real, Y_imag = rebuild_Y_from_lineas(lineas, num_barras)
                        print("Eliminada.")
                elif sub == "d":
                    a = pedir_int("Origen (1..{0}): ".format(num_barras), min_val=1, max_val=num_barras) - 1
                    b = pedir_int("Destino (1..{0}): ".format(num_barras), min_val=1, max_val=num_barras) - 1
                    tipo = pedir_opcion("('z'/'y'): ", ["z", "y"])
                    if tipo == "z":
                        r = pedir_float("R: ")
                        x = pedir_float("X: ")
                        denom = r * r + x * x
                        if denom == 0:
                            print("No agregada.")
                            continue
                        y_re = r / denom
                        y_im = -x / denom
                        r_var, x_var = r, x
                    else:
                        y_re = pedir_float("G: ")
                        y_im = pedir_float("B: ")
                        y_c = complex(y_re, y_im)
                        if abs(y_c) > 1e-12:
                            z = 1 / y_c
                            r_var, x_var = z.real, z.imag
                        else:
                            r_var, x_var = 0.0, 0.0

                    bs_total = 0.0
                    sh = pedir_opcion("¿shunt? (s/n): ", ["s", "n"])
                    if sh == "s":
                        bs_total = pedir_float("B shunt total: ")

                    lineas.append((a, b, y_re, y_im, r_var, x_var, bs_total))
                    Y_real, Y_imag = rebuild_Y_from_lineas(lineas, num_barras)
                    print("Agregada.")
                elif sub == "v":
                    break
        else:
            print("Opción inválida. " + AVISO_SALIDA)

    # Mostrar Y final antes de iterar
    print("Matriz de admitancia Y:")
    for i in range(num_barras):
        row = []
        for j in range(num_barras):
            row.append(complex_round(complex(Y_real[i][j], Y_imag[i][j])))
        print(row)

    metodo = pedir_opcion("Método ('nr'/'dr'): ", ["nr", "dr"], permitir_vacio=True, default="nr")
    if metodo != "dr":
        metodo = "nr"

    n_iter = pedir_int("Iteraciones (Enter=2): ", min_val=1, permitir_vacio=True, default=2)
    if n_iter < 1:
        n_iter = 2

    # índices
    indices_no_slack = []
    indices_pq = []
    for i in range(num_barras):
        t = tipos_barras[i]
        if t != "sl" and t != "slack":
            indices_no_slack.append(i)
        if t == "pq":
            indices_pq.append(i)

    # B' y B'' para desacoplado rápido
    Bp_red = [[-Y_imag[i][j] for j in indices_no_slack] for i in indices_no_slack]
    Bpp_red = [[-Y_imag[i][j] for j in indices_pq] for i in indices_pq]

    # calcular potencias
    def calcular_potencias():
        P_calc = [0.0] * num_barras
        Q_calc = [0.0] * num_barras
        for p in range(num_barras):
            for q in range(num_barras):
                ang = delta[p] - delta[q]
                P_calc[p] += V[p] * V[q] * (Y_real[p][q] * cos(ang) + Y_imag[p][q] * sin(ang))
                Q_calc[p] += V[p] * V[q] * (Y_real[p][q] * sin(ang) - Y_imag[p][q] * cos(ang))
        return P_calc, Q_calc

    # pérdidas
    def imprimir_perdidas_lineas(iter_k):
        print("Pérdidas líneas k={0}:".format(iter_k))
        if len(lineas) == 0:
            print("Sin líneas.")
            return

        Vc = []
        for i in range(num_barras):
            Vc.append(V[i] * complex(cos(delta[i]), sin(delta[i])))

        merged = merge_lineas(lineas)
        S_total_pi = complex(0.0, 0.0)

        for it in merged:
            a, b, y_re, y_im, bs_total = it
            y_series = complex(y_re, y_im)
            y_sh_half = complex(0.0, bs_total / 2.0)

            Va = Vc[a]
            Vb = Vc[b]

            I_ab = (Va - Vb) * y_series + Va * y_sh_half
            I_ba = (Vb - Va) * y_series + Vb * y_sh_half

            # >>> corrección clave: usar conj() en vez de .conjugate()
            S_ab = Va * conj(I_ab)
            S_ba = Vb * conj(I_ba)

            # Pérdida del modelo pi completo
            S_loss_pi = S_ab + S_ba
            S_total_pi += S_loss_pi

            qtxt = "Absorbe reactivos" if S_loss_pi.imag >= 0 else "Inyecta reactivos"
            print("({0}-{1}) S_pi={2} {3}".format(
                a + 1,
                b + 1,
                complex_round(S_loss_pi),
                qtxt
            ))

        print("Total red S_total_pi={0}".format(complex_round(S_total_pi)))

    # iteraciones
    for k in range(n_iter):
        print("Iteración k={0}".format(k))

        P_calc, Q_calc = calcular_potencias()
        delta_P = [P_prog[i] - P_calc[i] for i in range(num_barras)]
        delta_Q = [Q_prog[i] - Q_calc[i] for i in range(num_barras)]

        print("P_calc:", fmt_list(P_calc))
        print("Q_calc:", fmt_list(Q_calc))
        print("dP:", fmt_list(delta_P))
        print("dQ:", fmt_list(delta_Q))

        # H N M L
        H = [[0.0 for _ in range(num_barras)] for _ in range(num_barras)]
        N = [[0.0 for _ in range(num_barras)] for _ in range(num_barras)]
        M = [[0.0 for _ in range(num_barras)] for _ in range(num_barras)]
        L = [[0.0 for _ in range(num_barras)] for _ in range(num_barras)]

        for p in range(num_barras):
            for q in range(num_barras):
                if p == q:
                    H[p][q] = -Q_calc[p] - (V[p] * V[p]) * Y_imag[p][p]
                    N[p][q] =  P_calc[p] + (V[p] * V[p]) * Y_real[p][p]
                    M[p][q] =  P_calc[p] - (V[p] * V[p]) * Y_real[p][p]
                    L[p][q] =  Q_calc[p] - (V[p] * V[p]) * Y_imag[p][p]
                else:
                    ang = delta[p] - delta[q]
                    M[p][q] = -V[p] * V[q] * (Y_real[p][q] * cos(ang) + Y_imag[p][q] * sin(ang))
                    H[p][q] =  V[p] * V[q] * (Y_real[p][q] * sin(ang) - Y_imag[p][q] * cos(ang))
                    N[p][q] = -M[p][q]
                    L[p][q] =  H[p][q]

        n_ang = len(indices_no_slack)
        n_vol = len(indices_pq)
        n_total = n_ang + n_vol

        # Submatrices reducidas
        H_red = [[H[i][j] for j in indices_no_slack] for i in indices_no_slack]
        N_red = [[N[i][j] for j in indices_pq] for i in indices_no_slack]
        M_red = [[M[i][j] for j in indices_no_slack] for i in indices_pq]
        L_red = [[L[i][j] for j in indices_pq] for i in indices_pq]

        if metodo == "dr":
            imprimir_matriz("H reducida (desacoplado)", H_red)
            imprimir_matriz("L reducida (desacoplado)", L_red)

            residuos_ang = []
            residuos_volt = []

            if n_ang > 0:
                bP = []
                for i in indices_no_slack:
                    den = V[i] if abs(V[i]) > 1e-9 else 1e-9
                    bP.append(delta_P[i] / den)
                dth = resolver_sistema(Bp_red, bP)
                residuos_ang = dth[:]
                for idx in range(n_ang):
                    i = indices_no_slack[idx]
                    delta[i] += dth[idx]

            if n_vol > 0:
                _, Q2 = calcular_potencias()
                dQ2 = [Q_prog[i] - Q2[i] for i in range(num_barras)]
                bQ = []
                for i in indices_pq:
                    den = V[i] if abs(V[i]) > 1e-9 else 1e-9
                    bQ.append(dQ2[i] / den)
                dV = resolver_sistema(Bpp_red, bQ)
                residuos_volt = dV[:]
                for idx in range(n_vol):
                    i = indices_pq[idx]
                    V[i] += dV[idx]

            print("Residuo ángulos (Δδ):", fmt_list(residuos_ang))
            print("Residuo voltajes (ΔV):", fmt_list(residuos_volt))

            print("Método: DR")
        else:
            imprimir_matriz("H reducida", H_red)
            imprimir_matriz("N reducida", N_red)
            imprimir_matriz("M reducida", M_red)
            imprimir_matriz("L reducida", L_red)

            residuos_ang = []
            residuos_volt = []

            if n_total > 0:
                J = [[0.0 for _ in range(n_total)] for _ in range(n_total)]
                bvec = [0.0 for _ in range(n_total)]

                for ii in range(n_ang):
                    i = indices_no_slack[ii]
                    bvec[ii] = delta_P[i]
                    for jj in range(n_ang):
                        j = indices_no_slack[jj]
                        J[ii][jj] = H[i][j]
                    for jj in range(n_vol):
                        j = indices_pq[jj]
                        J[ii][n_ang + jj] = N[i][j]

                for ii in range(n_vol):
                    i = indices_pq[ii]
                    bvec[n_ang + ii] = delta_Q[i]
                    for jj in range(n_ang):
                        j = indices_no_slack[jj]
                        J[n_ang + ii][jj] = M[i][j]
                    for jj in range(n_vol):
                        j = indices_pq[jj]
                        J[n_ang + ii][n_ang + jj] = L[i][j]

                x = resolver_sistema(J, bvec)

                residuos_ang = x[:n_ang]
                residuos_volt = x[n_ang:]

                for ii in range(n_ang):
                    i = indices_no_slack[ii]
                    delta[i] += x[ii]
                # N y L van multiplicadas por |V|: la incognita es dV/V
                for ii in range(n_vol):
                    i = indices_pq[ii]
                    V[i] += V[i] * x[n_ang + ii]

                imprimir_matriz("Jacobiano reducido", J)
            else:
                imprimir_matriz("Jacobiano reducido", [])

            print("Residuo ángulos (Δδ):", fmt_list(residuos_ang))
            print("Residuo voltajes (ΔV/V):", fmt_list(residuos_volt))

            print("Método: NR")

        print("V:", fmt_list(V))
        print("Ang (rad):", fmt_list(delta))
        imprimir_perdidas_lineas(k)

main()
