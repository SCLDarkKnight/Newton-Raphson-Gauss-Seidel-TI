platform.apilevel = '2.0'

----------------------------------------------------------------------
-- Flujo de Potencia  ·  Gauss-Seidel / Newton-Raphson /
--                       Desacoplado / Desacoplado rapido / Flujo DC
-- Aplicacion grafica para TI-Nspire (Lua)
--
-- Hecho con amor por Bernhardt Gotschlich
-- bernhardt.gotschlich@usach.cl
-- https://www.linkedin.com/in/bernhardt-gotschlich/
-- https://github.com/SCLDarkKnight/Newton-Raphson-Gauss-Seidel
--
-- Mismo nucleo numerico que "Gauss seidel para TI.py" y "NR para TI.py",
-- pero con interfaz grafica: menus, tablas editables y vista de
-- resultados desplazable.
--
-- Licencia GPLv3
----------------------------------------------------------------------


----------------------------------------------------------------------
-- 1. UTILIDADES
----------------------------------------------------------------------

local floor, sqrt, cos, sin = math.floor, math.sqrt, math.cos, math.sin
local atan2 = math.atan2 or function(y, x)
  if x > 0 then return math.atan(y / x) end
  if x < 0 then
    if y >= 0 then return math.atan(y / x) + math.pi end
    return math.atan(y / x) - math.pi
  end
  if y > 0 then return math.pi / 2 end
  if y < 0 then return -math.pi / 2 end
  return 0
end

-- Aritmetica compleja con pares de reales (sin crear tablas)
local function cmul(ar, ai, br, bi) return ar * br - ai * bi, ar * bi + ai * br end
local function cdiv(ar, ai, br, bi)
  local d = br * br + bi * bi
  if d == 0 then return 0, 0 end
  return (ar * br + ai * bi) / d, (ai * br - ar * bi) / d
end
local function cabs(r, i) return sqrt(r * r + i * i) end

local function fnum(x)
  if x == nil then return "" end
  if x == 0 then x = 0 end
  return string.format("%.4f", x)
end

local function fcpx(re, im)
  if re == 0 then re = 0 end
  if im == 0 then im = 0 end
  local sign = im < 0 and "-" or "+"
  return string.format("%.4f%s%.4fj", re, sign, math.abs(im))
end

-- Version compacta para celdas de tabla (sin ceros de relleno)
local function fshort(x)
  if x == nil then return "" end
  if x == 0 then x = 0 end
  local s = string.format("%.4f", x)
  s = string.gsub(s, "0+$", "")
  s = string.gsub(s, "%.$", "")
  if s == "-0" then s = "0" end
  return s
end

-- Texto inicial al editar una celda: precision completa. Si se usara el
-- formato corto (4 decimales), entrar y salir de una celda con enter
-- redondearia el valor guardado sin que el usuario lo note.
local function fedit(x)
  if x == nil then return "" end
  if x == 0 then return "0" end
  return string.format("%.10g", x)
end

local function pad(s, w)
  local n = w - string.len(s)
  if n <= 0 then return s end
  return string.rep(" ", n) .. s
end

local function clamp(v, lo, hi)
  if v < lo then return lo end
  if v > hi then return hi end
  return v
end

local function refresh() platform.window:invalidate() end


----------------------------------------------------------------------
-- 2. ESTADO DEL PROBLEMA
----------------------------------------------------------------------

local S = {
  n       = 3,          -- numero de barras
  modo    = "lineas",   -- "lineas" | "matriz"
  metodo  = "gs",       -- "gs" | "nr" | "dr"
  iters   = 5,
  barras  = {},         -- {tipo,P,Q,Vesp,V0,d0}
  lineas  = {},         -- {a,b,tipo("Z"/"Y"),p1,p2,bs}
  ycells  = {},         -- {i,j,G,B}  (triangulo superior)
}

local function buscarSlack()
  for i = 1, S.n do
    if S.barras[i] and S.barras[i].tipo == "sl" then return i end
  end
  return nil
end

local function nuevaBarra()
  return { tipo = "pq", P = 0, Q = 0, Vesp = 1.0, V0 = 1.0, d0 = 0 }
end

-- Ajusta las estructuras dependientes de n sin perder lo ya ingresado
local function sincronizar()
  local n = S.n

  while #S.barras < n do S.barras[#S.barras + 1] = nuevaBarra() end
  while #S.barras > n do table.remove(S.barras) end
  if n >= 1 and S.barras[1] then
    local haySlack = false
    for i = 1, n do if S.barras[i].tipo == "sl" then haySlack = true end end
    if not haySlack then S.barras[1].tipo = "sl" end
  end

  -- celdas de la matriz Y (triangulo superior), preservando valores
  local viejo = {}
  for _, c in ipairs(S.ycells) do viejo[c.i * 1000 + c.j] = c end
  local nuevas = {}
  for i = 1, n do
    for j = i, n do
      local v = viejo[i * 1000 + j]
      nuevas[#nuevas + 1] = { i = i, j = j, G = v and v.G or 0, B = v and v.B or 0 }
    end
  end
  S.ycells = nuevas

  -- las lineas no pueden apuntar fuera de rango
  for _, L in ipairs(S.lineas) do
    L.a = clamp(L.a, 1, n)
    L.b = clamp(L.b, 1, n)
  end
end

local function cargarEjemplo()
  S.n = 3
  S.modo = "lineas"
  S.iters = 5
  S.barras = {
    { tipo = "sl", P = 0.0,  Q = 0.0,  Vesp = 1.05, V0 = 1.05, d0 = 0 },
    { tipo = "pq", P = -0.5, Q = -0.2, Vesp = 1.00, V0 = 1.00, d0 = 0 },
    { tipo = "pv", P = 0.4,  Q = 0.0,  Vesp = 1.02, V0 = 1.02, d0 = 0 },
  }
  S.lineas = {
    { a = 1, b = 2, tipo = "Z", p1 = 0.02, p2 = 0.06, bs = 0.06 },
    { a = 1, b = 3, tipo = "Z", p1 = 0.08, p2 = 0.24, bs = 0.05 },
    { a = 2, b = 3, tipo = "Z", p1 = 0.06, p2 = 0.18, bs = 0.04 },
  }
  sincronizar()
end


----------------------------------------------------------------------
-- 3. SALIDA DE RESULTADOS
----------------------------------------------------------------------

-- El Nspire solo tiene fuentes proporcionales ("sansserif" y "serif"): no
-- existe una monoespaciada, asi que las tablas no se pueden alinear con
-- espacios. Cada fila se guarda como una lista de celdas y las columnas se
-- MIDEN con la fuente real al dibujar (Out:medir): asi ninguna celda se
-- solapa, sin importar cuantos digitos tenga cada numero.
local SEP_COL = 10   -- separacion minima entre columnas, en pixeles

local Out = { lines = {}, titulo = "Resultados", grupos = {}, maxw = 0, medido = false }

function Out:clear(t)
  self.lines = {}
  self.grupos = {}
  self.maxw = 0
  self.medido = false
  self.titulo = t or "Resultados"
end

function Out:add(t, s)
  self.lines[#self.lines + 1] = { t = t or "", s = s or "n" }
  self.medido = false
end

-- Cada bloque tabular es un "grupo": sus filas comparten anchos de columna
function Out:nuevoGrupo()
  self.grupos[#self.grupos + 1] = { anchos = {} }
  return #self.grupos
end

-- celdas = { {texto, alineacion}, ... }   alineacion: "d" (defecto) o "i"
function Out:fila(g, celdas, s)
  self.lines[#self.lines + 1] = { c = celdas, g = g, s = s or "n" }
  self.medido = false
end

-- Calcula el ancho de cada columna a partir del texto mas largo.
-- Se mide en negrita, que es la variante mas ancha de las que se dibujan.
function Out:medir(gc, tam)
  if self.medido then return end
  gc:setFont("sansserif", "b", tam)

  for _, gr in ipairs(self.grupos) do gr.anchos = {} end
  for _, ln in ipairs(self.lines) do
    if ln.c then
      local gr = self.grupos[ln.g]
      for k, cel in ipairs(ln.c) do
        local w = gc:getStringWidth(cel[1]) + SEP_COL
        if (gr.anchos[k] or 0) < w then gr.anchos[k] = w end
      end
    end
  end

  self.maxw = 0
  for _, ln in ipairs(self.lines) do
    local w
    if ln.c then
      w = 0
      local gr = self.grupos[ln.g]
      for k = 1, #ln.c do w = w + (gr.anchos[k] or 0) end
    else
      w = gc:getStringWidth(ln.t) + 6
    end
    if w > self.maxw then self.maxw = w end
  end
  self.medido = true
end
function Out:h1(t) self:add(t, "h1") end
function Out:h2(t) self:add(t, "h2") end
function Out:dim(t) self:add(t, "d") end
function Out:err(t) self:add(t, "e") end
function Out:blank() self:add("", "n") end


----------------------------------------------------------------------
-- 4. NUCLEO NUMERICO
----------------------------------------------------------------------

-- Construye Ybus. Devuelve Yr, Yi y la lista de lineas ya fusionadas
-- (nil cuando se ingreso la matriz Y directamente: sin datos de linea
--  no se pueden reportar perdidas, igual que en los programas .py).
local function construirY()
  local n = S.n
  local Yr, Yi = {}, {}
  for i = 1, n do
    Yr[i] = {}; Yi[i] = {}
    for j = 1, n do Yr[i][j] = 0; Yi[i][j] = 0 end
  end

  if S.modo == "matriz" then
    for _, c in ipairs(S.ycells) do
      if c.i <= n and c.j <= n then
        Yr[c.i][c.j] = c.G; Yi[c.i][c.j] = c.B
        if c.i ~= c.j then Yr[c.j][c.i] = c.G; Yi[c.j][c.i] = c.B end
      end
    end
    return Yr, Yi, nil
  end

  -- Modo lineas: pasar a admitancia serie y fusionar lineas paralelas
  local acc, orden = {}, {}
  for _, L in ipairs(S.lineas) do
    local a, b = L.a, L.b
    if a >= 1 and a <= n and b >= 1 and b <= n and a ~= b then
      local yre, yim
      if L.tipo == "Z" then
        local den = L.p1 * L.p1 + L.p2 * L.p2
        if den ~= 0 then yre = L.p1 / den; yim = -L.p2 / den end
      else
        yre, yim = L.p1, L.p2
      end
      if yre then
        local u, v = a, b
        if u > v then u, v = v, u end
        local key = u * 1000 + v
        if not acc[key] then
          acc[key] = { u, v, 0, 0, 0 }
          orden[#orden + 1] = key
        end
        acc[key][3] = acc[key][3] + yre
        acc[key][4] = acc[key][4] + yim
        acc[key][5] = acc[key][5] + (L.bs or 0)
      end
    end
  end

  local lineas = {}
  for _, k in ipairs(orden) do lineas[#lineas + 1] = acc[k] end

  for _, t in ipairs(lineas) do
    local a, b, yre, yim, bs = t[1], t[2], t[3], t[4], t[5]
    Yr[a][b] = Yr[a][b] - yre
    Yi[a][b] = Yi[a][b] - yim
    Yr[b][a] = Yr[a][b]
    Yi[b][a] = Yi[a][b]
    Yr[a][a] = Yr[a][a] + yre
    Yi[a][a] = Yi[a][a] + yim
    Yr[b][b] = Yr[b][b] + yre
    Yi[b][b] = Yi[b][b] + yim
    Yi[a][a] = Yi[a][a] + bs / 2
    Yi[b][b] = Yi[b][b] + bs / 2
  end

  return Yr, Yi, lineas
end

-- P y Q calculadas a partir de |V| y angulos
-- Se aprovecha cos(-a) = cos(a) y sin(-a) = -sin(a): cada par (i,j) se
-- evalua una sola vez y se acumula en ambas barras.
local function calcularPQ(n, Vmag, delta, Yr, Yi)
  local P, Q = {}, {}
  for i = 1, n do
    local v2 = Vmag[i] * Vmag[i]
    P[i] = v2 * Yr[i][i]
    Q[i] = -v2 * Yi[i][i]
  end
  for i = 1, n - 1 do
    local Yri, Yii, Vi, di = Yr[i], Yi[i], Vmag[i], delta[i]
    for j = i + 1, n do
      local gij, bij, gji, bji = Yri[j], Yii[j], Yr[j][i], Yi[j][i]
      if gij ~= 0 or bij ~= 0 or gji ~= 0 or bji ~= 0 then
        local ang = di - delta[j]
        local vv = Vi * Vmag[j]
        local ca, sa = vv * cos(ang), vv * sin(ang)
        P[i] = P[i] + gij * ca + bij * sa
        Q[i] = Q[i] + gij * sa - bij * ca
        P[j] = P[j] + gji * ca - bji * sa
        Q[j] = Q[j] - gji * sa - bji * ca
      end
    end
  end
  return P, Q
end

-- Modulo de voltaje especificado de una barra slack o PV. Si |V|esp quedo
-- en cero se recurre a V0 y, en ultimo caso, a 1 pu, para no arrastrar un
-- voltaje nulo por todo el calculo.
local function vEsp(B)
  if B.Vesp > 0 then return B.Vesp end
  return (B.V0 > 0) and B.V0 or 1.0
end

-- Modulo de voltaje con el que arranca cada barra.
-- En slack y PV el modulo NO es incognita: lo fija |V|esp, y todos los
-- metodos deben partir de ahi. En PQ si es incognita, y se parte de la
-- estimacion inicial V0.
local function vInicial(B)
  if B.tipo == "sl" or B.tipo == "pv" then return vEsp(B) end
  return B.V0
end

-- Perdidas por linea con modelo pi completo
local function perdidasLineas(lineas, Vr, Vi)
  if lineas == nil then return nil, 0, 0 end
  local res, tr, ti = {}, 0, 0
  for _, t in ipairs(lineas) do
    local a, b, yre, yim, bs = t[1], t[2], t[3], t[4], t[5]
    local shr, shi = 0, bs / 2

    local dr, di = Vr[a] - Vr[b], Vi[a] - Vi[b]
    local i1r, i1i = cmul(dr, di, yre, yim)
    local i2r, i2i = cmul(Vr[a], Vi[a], shr, shi)
    local Iabr, Iabi = i1r + i2r, i1i + i2i

    local er, ei = Vr[b] - Vr[a], Vi[b] - Vi[a]
    local i3r, i3i = cmul(er, ei, yre, yim)
    local i4r, i4i = cmul(Vr[b], Vi[b], shr, shi)
    local Ibar, Ibai = i3r + i4r, i3i + i4i

    local Sabr, Sabi = cmul(Vr[a], Vi[a], Iabr, -Iabi)
    local Sbar, Sbai = cmul(Vr[b], Vi[b], Ibar, -Ibai)
    local Lr, Li = Sabr + Sbar, Sabi + Sbai

    tr = tr + Lr; ti = ti + Li
    res[#res + 1] = { a, b, Sabr, Sabi, Sbar, Sbai, Lr, Li }
  end
  return res, tr, ti
end

-- Eliminacion de Gauss con pivoteo parcial
local function resolverSistema(A_in, b_in)
  local nl = #A_in
  local A, b = {}, {}
  for i = 1, nl do
    A[i] = {}
    for j = 1, nl do A[i][j] = A_in[i][j] end
    b[i] = b_in[i]
  end

  for i = 1, nl do
    local mr = i
    for k = i + 1, nl do
      if math.abs(A[k][i]) > math.abs(A[mr][i]) then mr = k end
    end
    if mr ~= i then
      A[i], A[mr] = A[mr], A[i]
      b[i], b[mr] = b[mr], b[i]
    end
    if math.abs(A[i][i]) >= 1e-12 then
      for k = i + 1, nl do
        local c = A[k][i] / A[i][i]
        for j = i, nl do A[k][j] = A[k][j] - c * A[i][j] end
        b[k] = b[k] - c * b[i]
      end
    end
  end

  local x = {}
  for i = 1, nl do x[i] = 0 end
  for i = nl, 1, -1 do
    local s = b[i]
    for j = i + 1, nl do s = s - A[i][j] * x[j] end
    if math.abs(A[i][i]) > 1e-12 then s = s / A[i][i] end
    x[i] = s
  end
  return x
end


-- ---- Impresion de bloques al visor ----

local function imprimirY(Yr, Yi, n)
  Out:h2("Matriz de admitancia Y")
  local g = Out:nuevoGrupo()
  local hdr = { { "", "i" } }
  for j = 1, n do hdr[#hdr + 1] = { tostring(j) } end
  Out:fila(g, hdr, "d")
  for i = 1, n do
    local f = { { tostring(i) .. ":", "i" } }
    for j = 1, n do f[#f + 1] = { fcpx(Yr[i][j], Yi[i][j]) } end
    Out:fila(g, f)
  end
end

local function imprimirMatriz(nombre, M)
  Out:h2(nombre)
  if #M == 0 then Out:dim("  (vacia)") return end
  local g = Out:nuevoGrupo()
  for i = 1, #M do
    local f = { { "  ", "i" } }
    for j = 1, #M[i] do f[#f + 1] = { fnum(M[i][j]) } end
    Out:fila(g, f)
  end
end

local function imprimirTabla(titulo, cabeceras, filas)
  Out:h2(titulo)
  local g = Out:nuevoGrupo()
  local h = { { "Bar", "i" } }
  for _, c in ipairs(cabeceras) do h[#h + 1] = { c } end
  Out:fila(g, h, "d")
  for i = 1, #filas do
    local f = { { tostring(i), "i" } }
    for _, v in ipairs(filas[i]) do f[#f + 1] = { v } end
    Out:fila(g, f)
  end
end

local function imprimirPerdidas(lineas, Vr, Vi)
  Out:h2("Perdidas en lineas")
  if lineas == nil then
    Out:dim("  No disponibles: se ingreso la matriz Y directa.")
    return
  end
  local res, tr, ti = perdidasLineas(lineas, Vr, Vi)
  if #res == 0 then
    Out:dim("  Sin lineas para reportar perdidas.")
    return
  end
  for _, r in ipairs(res) do
    Out:add(string.format("  (%d-%d) S_ab=%s  S_ba=%s  S_loss=%s",
      r[1], r[2], fcpx(r[3], r[4]), fcpx(r[5], r[6]), fcpx(r[7], r[8])))
  end
  Out:add("  Total red: " .. fcpx(tr, ti))
end


-- ---- Gauss-Seidel ----

local function correrGaussSeidel(Yr, Yi, lineas)
  local n = S.n

  local slack = buscarSlack()
  if not slack then
    Out:err("No se definio barra slack. No se puede iterar.")
    return
  end

  local Vr, Vi = {}, {}
  for i = 1, n do
    local B = S.barras[i]
    local v = vInicial(B)
    Vr[i] = v * cos(B.d0)
    Vi[i] = v * sin(B.d0)
  end

  for k = 0, S.iters - 1 do
    Out:blank()
    Out:h1("Iteracion k = " .. k)

    local dP, dQ = {}, {}
    for i = 1, n do dP[i] = 0; dQ[i] = 0 end

    for i = 1, n do
      if i ~= slack then
        local B = S.barras[i]

        local sr, si = 0, 0
        for j = 1, n do
          if j ~= i then
            local pr, pi = cmul(Yr[i][j], Yi[i][j], Vr[j], Vi[j])
            sr = sr + pr; si = si + pi
          end
        end

        local Yiir, Yiii = Yr[i][i], Yi[i][i]
        if cabs(Yiir, Yiii) < 1e-12 then
          Out:err(string.format("  Aviso: Y[%d,%d] casi nulo; se omite actualizacion.", i, i))
        else
          local Vor, Voi = Vr[i], Vi[i]
          if cabs(Vor, Voi) < 1e-12 then
            Vor, Voi = vEsp(B), 0
          end

          if B.tipo == "pq" then
            dP[i] = B.P; dQ[i] = B.Q
            local ar, ai = cdiv(B.P, -B.Q, Vor, -Voi)
            local nr, ni = cdiv(ar - sr, ai - si, Yiir, Yiii)
            Vr[i], Vi[i] = nr, ni
          else
            -- PV: primero Q con el estado actual, luego actualizar y forzar |V|.
            -- La corriente inyectada es la suma ya hecha (j ~= i) mas Yii.Vi
            local pr, pi = cmul(Yiir, Yiii, Vr[i], Vi[i])
            local ir, ii = sr + pr, si + pi
            local _, Sii = cmul(Vr[i], Vi[i], ir, -ii)
            local Qc = Sii
            dP[i] = B.P; dQ[i] = Qc

            local ar, ai = cdiv(B.P, -Qc, Vor, -Voi)
            local tr, ti = cdiv(ar - sr, ai - si, Yiir, Yiii)
            local ve = vEsp(B)
            local m = cabs(tr, ti)
            if m > 1e-12 then
              Vr[i], Vi[i] = ve * tr / m, ve * ti / m
            else
              Vr[i], Vi[i] = ve, 0
            end
          end
        end
      end
    end

    local Vmag, delta = {}, {}
    for i = 1, n do
      Vmag[i] = cabs(Vr[i], Vi[i])
      delta[i] = (Vmag[i] < 1e-12) and 0 or atan2(Vi[i], Vr[i])
    end

    local Pc, Qc = calcularPQ(n, Vmag, delta, Yr, Yi)
    for i = 1, n do
      if S.barras[i].tipo == "sl" then dP[i] = Pc[i]; dQ[i] = Qc[i] end
    end

    local fv = {}
    for i = 1, n do fv[i] = { fnum(Vmag[i]), fnum(delta[i]), fcpx(Vr[i], Vi[i]) } end
    imprimirTabla("Voltajes", { "|V|", "ang(rad)", "V (rect)" }, fv)

    local fpq = {}
    for i = 1, n do fpq[i] = { fnum(dP[i]), fnum(dQ[i]) } end
    imprimirTabla("P y Q usadas para actualizar V", { "P", "Q" }, fpq)

    local fc = {}
    for i = 1, n do fc[i] = { fnum(Pc[i]), fnum(Qc[i]) } end
    imprimirTabla("Potencias calculadas", { "Pcalc", "Qcalc" }, fc)

    imprimirPerdidas(lineas, Vr, Vi)
  end
end


-- ---- Newton-Raphson completo y Desacoplado rapido ----

local function correrNewton(Yr, Yi, lineas, metodo)
  local n = S.n

  local V, delta, Pprog, Qprog = {}, {}, {}, {}
  for i = 1, n do
    local B = S.barras[i]
    V[i] = vInicial(B); delta[i] = B.d0
    Pprog[i] = B.P; Qprog[i] = B.Q
  end

  local noSlack, idxPQ = {}, {}
  for i = 1, n do
    local t = S.barras[i].tipo
    if t ~= "sl" then noSlack[#noSlack + 1] = i end
    if t == "pq" then idxPQ[#idxPQ + 1] = i end
  end

  -- B' y B'' para el desacoplado rapido
  local Bp, Bpp = {}, {}
  for a = 1, #noSlack do
    Bp[a] = {}
    for b = 1, #noSlack do Bp[a][b] = -Yi[noSlack[a]][noSlack[b]] end
  end
  for a = 1, #idxPQ do
    Bpp[a] = {}
    for b = 1, #idxPQ do Bpp[a][b] = -Yi[idxPQ[a]][idxPQ[b]] end
  end

  local nAng, nVol = #noSlack, #idxPQ
  local nTot = nAng + nVol

  for k = 0, S.iters - 1 do
    Out:blank()
    local etq = "  (NR completo)"
    if metodo == "dr" then etq = "  (Desacoplado rapido)"
    elseif metodo == "de" then etq = "  (Desacoplado)" end
    Out:h1("Iteracion k = " .. k .. etq)

    local Pc, Qc = calcularPQ(n, V, delta, Yr, Yi)
    local dP, dQ = {}, {}
    for i = 1, n do dP[i] = Pprog[i] - Pc[i]; dQ[i] = Qprog[i] - Qc[i] end

    local ft = {}
    for i = 1, n do ft[i] = { fnum(Pc[i]), fnum(Qc[i]), fnum(dP[i]), fnum(dQ[i]) } end
    imprimirTabla("Potencias y desbalances", { "Pcalc", "Qcalc", "dP", "dQ" }, ft)

    -- H N M L completas
    local H, N, M, L = {}, {}, {}, {}
    for p = 1, n do
      H[p] = {}; N[p] = {}; M[p] = {}; L[p] = {}
      for q = 1, n do
        if p == q then
          H[p][q] = -Qc[p] - (V[p] * V[p]) * Yi[p][p]
          N[p][q] =  Pc[p] + (V[p] * V[p]) * Yr[p][p]
          M[p][q] =  Pc[p] - (V[p] * V[p]) * Yr[p][p]
          L[p][q] =  Qc[p] - (V[p] * V[p]) * Yi[p][p]
        else
          local ang = delta[p] - delta[q]
          local ca, sa = cos(ang), sin(ang)
          M[p][q] = -V[p] * V[q] * (Yr[p][q] * ca + Yi[p][q] * sa)
          H[p][q] =  V[p] * V[q] * (Yr[p][q] * sa - Yi[p][q] * ca)
          N[p][q] = -M[p][q]
          L[p][q] =  H[p][q]
        end
      end
    end

    local function sub(Mat, filas, cols)
      local R = {}
      for a = 1, #filas do
        R[a] = {}
        for b = 1, #cols do R[a][b] = Mat[filas[a]][cols[b]] end
      end
      return R
    end

    local Hr = sub(H, noSlack, noSlack)
    local Nr = sub(N, noSlack, idxPQ)
    local Mr = sub(M, idxPQ, noSlack)
    local Lr = sub(L, idxPQ, idxPQ)

    local resAng, resVol = {}, {}

    if metodo == "dr" then
      imprimirMatriz("H reducida (desacoplado)", Hr)
      imprimirMatriz("L reducida (desacoplado)", Lr)

      if nAng > 0 then
        local bP = {}
        for a = 1, nAng do
          local i = noSlack[a]
          local den = (math.abs(V[i]) > 1e-9) and V[i] or 1e-9
          bP[a] = dP[i] / den
        end
        local dth = resolverSistema(Bp, bP)
        for a = 1, nAng do
          resAng[a] = dth[a]
          delta[noSlack[a]] = delta[noSlack[a]] + dth[a]
        end
      end

      if nVol > 0 then
        local _, Q2 = calcularPQ(n, V, delta, Yr, Yi)
        local bQ = {}
        for a = 1, nVol do
          local i = idxPQ[a]
          local den = (math.abs(V[i]) > 1e-9) and V[i] or 1e-9
          bQ[a] = (Qprog[i] - Q2[i]) / den
        end
        local dV = resolverSistema(Bpp, bQ)
        for a = 1, nVol do
          resVol[a] = dV[a]
          V[idxPQ[a]] = V[idxPQ[a]] + dV[a]
        end
      end

    elseif metodo == "de" then
      -- Desacoplado (no el rapido): se desprecian N y M, pero H y L son las
      -- submatrices exactas y se recalculan en cada iteracion.
      --    dP = H . d-ang        dQ = L . (dV/V)
      imprimirMatriz("H reducida", Hr)
      imprimirMatriz("L reducida", Lr)

      if nAng > 0 then
        local bP = {}
        for a = 1, nAng do bP[a] = dP[noSlack[a]] end
        local dth = resolverSistema(Hr, bP)
        for a = 1, nAng do
          resAng[a] = dth[a]
          delta[noSlack[a]] = delta[noSlack[a]] + dth[a]
        end
      end

      if nVol > 0 then
        -- el desbalance de Q se reevalua con los angulos ya actualizados
        local _, Q2 = calcularPQ(n, V, delta, Yr, Yi)
        local bQ = {}
        for a = 1, nVol do bQ[a] = Qprog[idxPQ[a]] - Q2[idxPQ[a]] end
        local x = resolverSistema(Lr, bQ)
        for a = 1, nVol do
          local i = idxPQ[a]
          resVol[a] = x[a]              -- la incognita es dV/V
          V[i] = V[i] + V[i] * x[a]
        end
      end

    else
      imprimirMatriz("H reducida", Hr)
      imprimirMatriz("N reducida", Nr)
      imprimirMatriz("M reducida", Mr)
      imprimirMatriz("L reducida", Lr)

      if nTot > 0 then
        local J, bvec = {}, {}
        for a = 1, nTot do
          J[a] = {}
          for b = 1, nTot do J[a][b] = 0 end
          bvec[a] = 0
        end

        for a = 1, nAng do
          local i = noSlack[a]
          bvec[a] = dP[i]
          for b = 1, nAng do J[a][b] = H[i][noSlack[b]] end
          for b = 1, nVol do J[a][nAng + b] = N[i][idxPQ[b]] end
        end
        for a = 1, nVol do
          local i = idxPQ[a]
          bvec[nAng + a] = dQ[i]
          for b = 1, nAng do J[nAng + a][b] = M[i][noSlack[b]] end
          for b = 1, nVol do J[nAng + a][nAng + b] = L[i][idxPQ[b]] end
        end

        local x = resolverSistema(J, bvec)

        for a = 1, nAng do
          resAng[a] = x[a]
          delta[noSlack[a]] = delta[noSlack[a]] + x[a]
        end
        -- N y L estan multiplicadas por |V| (N = V.dP/dV, L = V.dQ/dV), asi
        -- que la incognita es dV/V y el voltaje se actualiza V <- V(1 + x)
        for a = 1, nVol do
          local i = idxPQ[a]
          resVol[a] = x[nAng + a]
          V[i] = V[i] + V[i] * x[nAng + a]
        end

        imprimirMatriz("Jacobiano reducido", J)
      else
        imprimirMatriz("Jacobiano reducido", {})
      end
    end

    Out:h2("Residuos")
    local gr = Out:nuevoGrupo()
    local fA = { { "d-ang", "i" } }
    for a = 1, nAng do fA[#fA + 1] = { fnum(resAng[a] or 0) } end
    Out:fila(gr, fA)
    local fV = { { (metodo == "dr") and "d-V" or "d-V/V", "i" } }
    for a = 1, nVol do fV[#fV + 1] = { fnum(resVol[a] or 0) } end
    Out:fila(gr, fV)

    local fe = {}
    for i = 1, n do fe[i] = { fnum(V[i]), fnum(delta[i]) } end
    imprimirTabla("Estado actualizado", { "|V|", "ang(rad)" }, fe)

    local Vr, Vi = {}, {}
    for i = 1, n do Vr[i] = V[i] * cos(delta[i]); Vi[i] = V[i] * sin(delta[i]) end
    imprimirPerdidas(lineas, Vr, Vi)
  end
end


-- ---- Flujo de potencia continua (DC) ----
-- Hipotesis: |V| = 1 pu en todas las barras, resistencias despreciables,
-- sin shunts y sen(ang) ~ ang. Queda P = B' . ang, un sistema lineal que
-- se resuelve de una sola vez (no es iterativo).
local function correrDC(Yr, Yi, lineas)
  local n = S.n

  local slack = buscarSlack()
  if not slack then
    Out:err("No se definio barra slack. No se puede resolver el flujo DC.")
    return
  end

  local B = {}
  for i = 1, n do
    B[i] = {}
    for j = 1, n do B[i][j] = 0 end
  end

  local Xl = {}   -- reactancia de cada linea, para los flujos
  if lineas then
    Out:dim("B' construida con 1/X de cada linea (se ignoran R y shunts).")
    for k, t in ipairs(lineas) do
      local a, b = t[1], t[2]
      local _, zi = cdiv(1, 0, t[3], t[4])   -- X = Im(1/y_serie)
      if math.abs(zi) > 1e-12 then
        local bb = 1.0 / zi
        Xl[k] = zi
        B[a][b] = B[a][b] - bb
        B[b][a] = B[b][a] - bb
        B[a][a] = B[a][a] + bb
        B[b][b] = B[b][b] + bb
      else
        Out:err(string.format("  Linea (%d-%d) con X = 0: se omite en DC.", a, b))
      end
    end
  else
    Out:dim("B' tomada de la parte imaginaria de Y fuera de la diagonal.")
    for i = 1, n do
      for j = 1, n do
        if i ~= j then
          B[i][j] = -Yi[i][j]
          B[i][i] = B[i][i] + Yi[i][j]
        end
      end
    end
  end

  Out:blank()
  imprimirMatriz("Matriz B' de continua", B)

  local idx = {}
  for i = 1, n do
    if i ~= slack then idx[#idx + 1] = i end
  end

  local Br, Pv = {}, {}
  for a = 1, #idx do
    Br[a] = {}
    for b = 1, #idx do Br[a][b] = B[idx[a]][idx[b]] end
    Pv[a] = S.barras[idx[a]].P
  end

  Out:blank()
  Out:h2("Sistema reducido  B'.ang = P   (sin la barra " .. slack .. ", slack)")
  imprimirMatriz("B' reducida", Br)
  local g0 = Out:nuevoGrupo()
  local fP = { { "P prog", "i" } }
  for a = 1, #idx do fP[#fP + 1] = { fnum(Pv[a]) } end
  Out:fila(g0, fP)

  local th = resolverSistema(Br, Pv)

  -- el angulo de la slack fija la referencia; el DC es invariante al giro
  local ref = S.barras[slack].d0
  local delta = {}
  for i = 1, n do delta[i] = ref end
  for a = 1, #idx do delta[idx[a]] = th[a] + ref end

  -- potencia inyectada resultante (la de la slack cierra el balance)
  local P = {}
  for i = 1, n do
    local s = 0
    for j = 1, n do s = s + B[i][j] * delta[j] end
    P[i] = s
  end

  Out:blank()
  local fa = {}
  for i = 1, n do
    fa[i] = { fnum(delta[i]), fnum(delta[i] * 180.0 / math.pi),
              fnum(P[i]), (i == slack) and "slack" or S.barras[i].tipo }
  end
  imprimirTabla("Resultado", { "ang(rad)", "ang(deg)", "P (pu)", "tipo" }, fa)
  Out:dim("  |V| = 1.0000 pu en todas las barras (hipotesis del modelo DC).")

  Out:blank()
  Out:h2("Flujos por linea")
  if not lineas then
    Out:dim("  No disponibles: se ingreso la matriz Y directa.")
  elseif #lineas == 0 then
    Out:dim("  Sin lineas que reportar.")
  else
    local g1 = Out:nuevoGrupo()
    Out:fila(g1, { { "Linea", "i" }, { "X" }, { "P_ab" }, { "P_ba" } }, "d")
    for k, t in ipairs(lineas) do
      local X = Xl[k]
      if X then
        local pab = (delta[t[1]] - delta[t[2]]) / X
        Out:fila(g1, {
          { string.format("(%d-%d)", t[1], t[2]), "i" },
          { fnum(X) }, { fnum(pab) }, { fnum(-pab) },
        })
      end
    end
    Out:dim("  El modelo DC no tiene perdidas: P_ba = -P_ab.")
  end
end

local function nombreMetodo()
  if S.metodo == "gs" then return "Gauss-Seidel" end
  if S.metodo == "de" then return "Desacoplado" end
  if S.metodo == "dr" then return "Desacoplado rapido" end
  if S.metodo == "dc" then return "Flujo DC" end
  return "Newton-Raphson"
end

local irA                 -- declaracion adelantada (seccion de pantallas)
local confirmarEdiciones  -- idem: guarda la celda que se este editando

-- Revisa los datos antes de calcular. Devuelve la lista de errores (que
-- impiden calcular) y la de avisos (se calcula igual, pero conviene saberlo).
local function validar()
  local errores, avisos = {}, {}
  local nsl = 0
  for i = 1, S.n do
    local B = S.barras[i]
    if B.tipo == "sl" then nsl = nsl + 1 end
    if (B.tipo == "sl" or B.tipo == "pv") and not (B.Vesp > 0) then
      avisos[#avisos + 1] = string.format("Barra %d: |V|esp <= 0, se usa %s pu.", i, fnum(vEsp(B)))
    end
    if B.tipo == "pq" and not (B.V0 > 0) and S.metodo ~= "dc" then
      avisos[#avisos + 1] = string.format("Barra %d: V0 <= 0 (estimacion inicial dudosa).", i)
    end
  end
  if nsl == 0 then
    errores[#errores + 1] = "No hay barra slack: marca una barra como SL."
  elseif nsl > 1 then
    errores[#errores + 1] = "Hay mas de una barra slack: deja solo una como SL."
  end

  if S.modo == "lineas" then
    if #S.lineas == 0 then
      errores[#errores + 1] = "No hay lineas: agrega al menos una en la pantalla Lineas."
    end
    for k, L in ipairs(S.lineas) do
      if L.a == L.b then
        avisos[#avisos + 1] = string.format("Linea %d (%d-%d): mismos extremos, se ignora.", k, L.a, L.b)
      elseif L.tipo == "Z" and L.p1 == 0 and L.p2 == 0 then
        avisos[#avisos + 1] = string.format("Linea %d (%d-%d): Z = 0, se ignora.", k, L.a, L.b)
      end
    end
  end
  return errores, avisos
end

local function calcular()
  if confirmarEdiciones then confirmarEdiciones() end
  local Yr, Yi, lineas = construirY()

  Out:clear(nombreMetodo())
  Out:h1("Flujo de potencia - " .. nombreMetodo())
  if S.metodo == "dc" then
    Out:dim(string.format("Barras: %d   Metodo directo   Red: %s",
      S.n, S.modo == "lineas" and "lineas" or "matriz Y"))
  else
    Out:dim(string.format("Barras: %d   Iteraciones: %d   Red: %s",
      S.n, S.iters, S.modo == "lineas" and "lineas" or "matriz Y"))
  end
  local errores, avisos = validar()
  for _, a in ipairs(avisos) do Out:err("Aviso: " .. a) end
  if #errores > 0 then
    Out:blank()
    for _, e in ipairs(errores) do Out:err(e) end
    Out:dim("Corrige los datos y vuelve a calcular.")
    irA("resultados")
    return
  end

  Out:blank()
  imprimirY(Yr, Yi, S.n)

  local ok, err = pcall(function()
    if S.metodo == "gs" then
      correrGaussSeidel(Yr, Yi, lineas)
    elseif S.metodo == "dc" then
      correrDC(Yr, Yi, lineas)
    else
      correrNewton(Yr, Yi, lineas, S.metodo)
    end
  end)
  if not ok then
    Out:blank()
    Out:err("Error durante el calculo:")
    Out:err("  " .. tostring(err))
  end

  irA("resultados")
end

local function verY()
  if confirmarEdiciones then confirmarEdiciones() end
  local Yr, Yi = construirY()
  Out:clear("Matriz Y")
  Out:h1("Matriz de admitancia")
  Out:blank()
  imprimirY(Yr, Yi, S.n)
  irA("resultados")
end


----------------------------------------------------------------------
-- 5. TEMA Y HELPERS DE DIBUJO
----------------------------------------------------------------------

local T = {
  bg      = { 245, 245, 247 },
  barra   = {  22,  52,  86 },
  barraTx = { 255, 255, 255 },
  texto   = {  25,  25,  30 },
  suave   = { 120, 125, 135 },
  linea   = { 200, 203, 210 },
  acento  = {  20, 110, 200 },
  acentTx = { 255, 255, 255 },
  sel     = { 255, 220, 130 },
  celdaHd = { 226, 230, 238 },
  error   = { 190,  35,  40 },
  panel   = { 255, 255, 255 },
  barraSub = { 165, 188, 215 },  -- autoria sobre la barra de titulo
}

local AUTOR          = "Bernhardt Gotschlich"
local LINKEDIN       = "linkedin.com/in/bernhardt-gotschlich"
local LINKEDIN_CORTO = "in/bernhardt-gotschlich"

local function col(gc, c) gc:setColorRGB(c[1], c[2], c[3]) end

-- Todas las coordenadas se redondean a enteros: los calculos de layout
-- reparten anchos con divisiones y el aparato dibuja por pixel.
local function fl(v) return floor(v + 0.5) end

local function rect(gc, c, x, y, w, h)
  col(gc, c); gc:fillRect(fl(x), fl(y), fl(w), fl(h))
end

local function borde(gc, c, x, y, w, h)
  col(gc, c); gc:drawRect(fl(x), fl(y), fl(w), fl(h))
end

local function linea(gc, x1, y1, x2, y2)
  gc:drawLine(fl(x1), fl(y1), fl(x2), fl(y2))
end

local function texto(gc, s, x, y) gc:drawString(s, fl(x), fl(y), "top") end

-- El Nspire solo admite las familias "sansserif" y "serif"
local function fuente(gc, estilo, tam) gc:setFont("sansserif", estilo, tam) end

-- Mayor tamano de la lista con el que `s` cabe en `maxw`
local function tamQueCabe(gc, s, estilo, maxw, tams)
  for _, t in ipairs(tams) do
    gc:setFont("sansserif", estilo, t)
    if gc:getStringWidth(s) <= maxw then return t end
  end
  return tams[#tams]
end



----------------------------------------------------------------------
-- 6. WIDGETS
----------------------------------------------------------------------

-- ---- Boton ----
local Boton = {}
Boton.__index = Boton

function Boton.new(label, accion, opts)
  local b = setmetatable({}, Boton)
  b.label = label
  b.accion = accion
  b.x, b.y, b.w, b.h = 0, 0, 60, 20
  b.primario = opts and opts.primario or false
  b.focusable = true
  return b
end

function Boton:paint(gc, foco)
  local fondo = self.primario and T.acento or T.panel
  local tint = self.primario and T.acentTx or T.texto
  rect(gc, fondo, self.x, self.y, self.w, self.h)
  borde(gc, foco and T.acento or T.linea, self.x, self.y, self.w, self.h)
  if foco then
    borde(gc, T.acento, self.x + 1, self.y + 1, self.w - 2, self.h - 2)
  end
  fuente(gc, foco and "b" or "r", 9)
  col(gc, tint)
  local tw = gc:getStringWidth(self.label)
  local th = gc:getStringHeight(self.label)
  texto(gc, self.label, self.x + (self.w - tw) / 2, self.y + (self.h - th) / 2)
end

-- Prueba de toque comun a todos los widgets rectangulares
local function dentro(self, x, y)
  return x >= self.x and x <= self.x + self.w and y >= self.y and y <= self.y + self.h
end

Boton.hit = dentro

function Boton:click() if self.accion then self.accion() end return true end

function Boton:key(ev)
  if ev == "enter" then return self:click() end
  return false
end


-- ---- Selector ciclico ----
local Selector = {}
Selector.__index = Selector

function Selector.new(label, opciones, get, set)
  local s = setmetatable({}, Selector)
  s.label = label
  s.opciones = opciones   -- { {valor, etiqueta}, ... }
  s.get, s.set = get, set
  s.x, s.y, s.w, s.h = 0, 0, 140, 18
  s.focusable = true
  return s
end

function Selector:indice()
  local v = self.get()
  for i, o in ipairs(self.opciones) do if o[1] == v then return i end end
  return 1
end

function Selector:mover(d)
  local i = self:indice() + d
  if i > #self.opciones then i = 1 end
  if i < 1 then i = #self.opciones end
  self.set(self.opciones[i][1])
  return true
end

function Selector:paint(gc, foco)
  fuente(gc, "r", 9)
  col(gc, T.texto)
  texto(gc, self.label, self.x, self.y + 2)
  local lw = gc:getStringWidth(self.label) + 6
  local bx = self.x + lw
  local bw = self.w - lw
  rect(gc, foco and T.sel or T.panel, bx, self.y, bw, self.h)
  borde(gc, foco and T.acento or T.linea, bx, self.y, bw, self.h)
  col(gc, T.texto)
  fuente(gc, "b", 9)
  texto(gc, self.opciones[self:indice()][2], bx + 6, self.y + 2)
  col(gc, T.suave)
  fuente(gc, "r", 8)
  texto(gc, "<", bx + bw - 16, self.y + 3)
  texto(gc, ">", bx + bw - 9, self.y + 3)
end

Selector.hit = dentro

function Selector:click() return self:mover(1) end

function Selector:key(ev)
  if ev == "enter" or ev == "right" then return self:mover(1) end
  if ev == "left" then return self:mover(-1) end
  return false
end


-- ---- Contador numerico entero ----
local Contador = {}
Contador.__index = Contador

function Contador.new(label, get, set, lo, hi)
  local c = setmetatable({}, Contador)
  c.label, c.get, c.set, c.lo, c.hi = label, get, set, lo, hi
  c.x, c.y, c.w, c.h = 0, 0, 140, 18
  c.focusable = true
  return c
end

function Contador:mover(d)
  self.set(clamp(self.get() + d, self.lo, self.hi))
  return true
end

function Contador:paint(gc, foco)
  fuente(gc, "r", 9)
  col(gc, T.texto)
  texto(gc, self.label, self.x, self.y + 2)
  local lw = gc:getStringWidth(self.label) + 6
  local bx = self.x + lw
  local bw = self.w - lw
  rect(gc, foco and T.sel or T.panel, bx, self.y, bw, self.h)
  borde(gc, foco and T.acento or T.linea, bx, self.y, bw, self.h)
  col(gc, T.texto)
  fuente(gc, "b", 9)
  texto(gc, tostring(self.get()), bx + 6, self.y + 2)
  col(gc, T.suave)
  fuente(gc, "r", 8)
  texto(gc, "-", bx + bw - 16, self.y + 3)
  texto(gc, "+", bx + bw - 9, self.y + 3)
end

Contador.hit = dentro

function Contador:click(x)
  return self:mover(1)
end

function Contador:key(ev)
  if ev == "right" or ev == "enter" then return self:mover(1) end
  if ev == "left" then return self:mover(-1) end
  return false
end


-- Aviso breve en el pie de pantalla (se borra con la siguiente tecla)
local aviso = nil
local function avisar(t) aviso = t end

-- Traduce las teclas especiales del Nspire a caracteres ASCII:
--   (-)  -> U+2212 "−"      EE -> U+1D07 "ᴇ"
local function normalizarTecla(ch)
  ch = ch or ""
  if ch == "\226\136\146" then return "-" end
  if ch == "\225\180\135" or ch == "E" then return "e" end
  return ch
end

-- ---- Tabla editable ----
-- cols: { {t=titulo, w=ancho, key=campo, kind="num"|"int"|"enum",
--          enum={valores}, etiq={valor=texto}, act=function(fila) end} }
local Tabla = {}
Tabla.__index = Tabla

local FILA_H = 15
local HDR_H  = 15

function Tabla.new(cols, filasFn)
  local t = setmetatable({}, Tabla)
  t.cols = cols
  t.filasFn = filasFn
  t.r, t.c, t.top = 1, 1, 1
  t.editando, t.buf = false, ""
  t.x, t.y, t.w, t.h = 0, 0, 200, 100
  t.focusable = true
  return t
end

function Tabla:filas() return self.filasFn() end
function Tabla:nvis() return math.max(1, floor((self.h - HDR_H) / FILA_H)) end

function Tabla:activa(fila, ci)
  local c = self.cols[ci]
  if c.act then return c.act(fila) end
  return true
end

function Tabla:asegurarVisible()
  local nv = self:nvis()
  if self.r < self.top then self.top = self.r end
  if self.r > self.top + nv - 1 then self.top = self.r - nv + 1 end
  if self.top < 1 then self.top = 1 end
end

function Tabla:textoCelda(fila, ci)
  local c = self.cols[ci]
  local v = fila[c.key]
  if c.kind == "enum" then
    return (c.etiq and c.etiq[v]) or tostring(v)
  elseif c.kind == "int" then
    return tostring(v or 0)
  else
    return fshort(v)
  end
end

function Tabla:comenzarEdicion(inicial)
  local filas = self:filas()
  local fila = filas[self.r]
  if not fila then return false end
  local c = self.cols[self.c]
  if not self:activa(fila, self.c) then return false end
  if c.kind == "enum" or c.kind == "ro" then return false end
  self.editando = true
  self.buf = inicial or fedit(fila[c.key])
  return true
end

local MAX_BUF = 16   -- largo maximo de lo que se escribe en una celda

-- Guarda en el dato lo que se escribio en la celda.
-- Devuelve "ok" (guardado o nada que guardar), "vacio" (se borro todo:
-- se conserva el valor anterior) o "invalido" (el texto no es un numero:
-- la celda SIGUE en edicion para que se pueda corregir).
function Tabla:commit()
  if not self.editando then return "ok" end
  local filas = self:filas()
  local fila = filas[self.r]
  local c = self.cols[self.c]
  if fila and c then
    local txt = self.buf
    if txt == "" then
      self:cancelar()
      return "vacio"
    end
    local v = tonumber(txt)
    -- tonumber acepta "inf", "nan" y hexadecimales: no son datos validos
    if v == nil or v ~= v or v == math.huge or v == -math.huge
       or string.find(txt, "[xX]") then
      return "invalido"
    end
    if c.kind == "int" then
      v = floor(v + 0.5)
      if c.lo then v = math.max(c.lo, v) end
      if c.hi then v = math.min(c.hi, v) end
    end
    fila[c.key] = v
    if c.alCambiar then c.alCambiar(fila) end
  end
  self.editando = false
  self.buf = ""
  return "ok"
end

-- Guarda la edicion en curso al salir de la celda por cualquier camino
-- (tocar otro widget, cambiar de pantalla, menu, Calcular...). Si el texto
-- no es un numero se descarta y se avisa: nunca se queda a medias.
function Tabla:confirmar()
  if not self.editando then return true end
  if self:commit() == "invalido" then
    self:cancelar()
    return false
  end
  return true
end

function Tabla:cancelar()
  self.editando = false
  self.buf = ""
end

function Tabla:ciclarEnum(d)
  local filas = self:filas()
  local fila = filas[self.r]
  if not fila then return false end
  local c = self.cols[self.c]
  if c.kind ~= "enum" then return false end
  local v = fila[c.key]
  local idx = 1
  for i, o in ipairs(c.enum) do if o == v then idx = i end end
  idx = idx + d
  if idx > #c.enum then idx = 1 end
  if idx < 1 then idx = #c.enum end
  fila[c.key] = c.enum[idx]
  if c.alCambiar then c.alCambiar(fila) end
  return true
end

function Tabla:paint(gc, foco)
  local filas = self:filas()
  local nv = self:nvis()
  self:asegurarVisible()

  rect(gc, T.panel, self.x, self.y, self.w, self.h)

  -- Cabecera
  rect(gc, T.celdaHd, self.x, self.y, self.w, HDR_H)
  fuente(gc, "b", 7)
  col(gc, T.texto)
  local cx = self.x
  for _, c in ipairs(self.cols) do
    texto(gc, c.t, cx + 3, self.y + 3)
    cx = cx + c.w
  end
  col(gc, T.linea)
  linea(gc, self.x, self.y + HDR_H, self.x + self.w, self.y + HDR_H)

  if #filas == 0 then
    fuente(gc, "i", 8)
    col(gc, T.suave)
    texto(gc, "(sin filas)", self.x + 6, self.y + HDR_H + 4)
  end

  for k = 0, nv - 1 do
    local ri = self.top + k
    local fila = filas[ri]
    if fila then
      local fy = self.y + HDR_H + k * FILA_H
      if k % 2 == 1 then rect(gc, { 248, 249, 252 }, self.x, fy, self.w, FILA_H) end
      cx = self.x
      for ci, c in ipairs(self.cols) do
        local esCur = (ri == self.r and ci == self.c)
        local act = self:activa(fila, ci)
        if esCur then
          rect(gc, foco and T.sel or T.linea, cx, fy, c.w, FILA_H)
          borde(gc, T.acento, cx, fy, c.w, FILA_H)
        end
        fuente(gc, esCur and "b" or "r", 8)
        col(gc, act and T.texto or T.suave)
        local s
        if esCur and self.editando then
          s = self.buf .. "|"
          col(gc, T.texto)
        elseif not act then
          s = "-"
        else
          s = self:textoCelda(fila, ci)
        end
        -- Si no cabe se recorta por la DERECHA y se marca con "~": cortar
        -- por la izquierda mostraria un numero distinto del que hay.
        if gc:getStringWidth(s) > c.w - 6 then
          while string.len(s) > 1 and gc:getStringWidth(s .. "~") > c.w - 6 do
            s = string.sub(s, 1, string.len(s) - 1)
          end
          s = s .. "~"
        end
        texto(gc, s, cx + 3, fy + 2)
        cx = cx + c.w
      end
    end
  end

  -- barra de desplazamiento
  if #filas > nv then
    local trackY = self.y + HDR_H
    local trackH = self.h - HDR_H
    local bh = math.max(10, trackH * nv / #filas)
    local by = trackY + (trackH - bh) * (self.top - 1) / math.max(1, #filas - nv)
    rect(gc, T.linea, self.x + self.w - 4, trackY, 4, trackH)
    rect(gc, T.acento, self.x + self.w - 4, by, 4, bh)
  end

  borde(gc, foco and T.acento or T.linea, self.x, self.y, self.w, self.h)
end

Tabla.hit = dentro

function Tabla:click(x, y)
  if y < self.y + HDR_H then return true end
  local k = floor((y - self.y - HDR_H) / FILA_H)
  local ri = self.top + k
  local filas = self:filas()
  if not filas[ri] then return true end
  local cx, ci = self.x, 1
  for i, c in ipairs(self.cols) do
    if x >= cx and x < cx + c.w then ci = i break end
    cx = cx + c.w
  end
  if self.editando and not self:confirmar() then
    avisar("Valor no numerico descartado.")
  end
  self.r, self.c = ri, ci
  local c = self.cols[ci]
  if c.kind == "enum" then self:ciclarEnum(1) end
  return true
end

function Tabla:key(ev, arg)
  local filas = self:filas()
  local nf = #filas

  if self.editando then
    if ev == "char" then
      local ch = normalizarTecla(arg)
      if string.match(ch, "^[%d%.%-%+e]$") and string.len(self.buf) < MAX_BUF then
        self.buf = self.buf .. ch
      end
      return true
    elseif ev == "backspace" then
      self.buf = string.sub(self.buf, 1, string.len(self.buf) - 1)
      return true
    elseif ev == "escape" then
      self:cancelar()
      return true
    elseif ev == "enter" or ev == "tab" or ev == "up" or ev == "down"
        or ev == "left" or ev == "right" then
      -- salir de la celda SIEMPRE guarda lo escrito; si no es un numero
      -- valido la celda sigue abierta para corregirlo
      if self:commit() == "invalido" then
        avisar("No es un numero valido: corrigelo o pulsa esc.")
        return true
      end
      if ev == "enter" then
        if self.r < nf then self.r = self.r + 1 end
        return true
      end
      -- tab y flechas siguen con la navegacion normal de abajo
    else
      return true
    end
  end

  if ev == "up" then
    if self.r > 1 then self.r = self.r - 1 return true end
    return false
  elseif ev == "down" then
    if self.r < nf then self.r = self.r + 1 return true end
    return false
  -- Las flechas SOLO navegan. Antes, en una columna enum (Tipo, Dato)
  -- izquierda/derecha cambiaban el valor: recorrer la fila con las flechas
  -- alteraba el tipo de barra sin querer. El valor se cambia con enter o
  -- tocando la celda.
  elseif ev == "left" then
    if self.c > 1 then self.c = self.c - 1 return true end
    return false
  elseif ev == "right" then
    if self.c < #self.cols then self.c = self.c + 1 return true end
    return false
  elseif ev == "tab" then
    if self.c < #self.cols then self.c = self.c + 1
    elseif self.r < nf then self.c = 1; self.r = self.r + 1
    else return false end
    return true
  elseif ev == "enter" then
    local c = self.cols[self.c]
    if c.kind == "enum" then return self:ciclarEnum(1) end
    return self:comenzarEdicion(nil)
  elseif ev == "backspace" then
    return self:comenzarEdicion("")
  elseif ev == "char" then
    local ch = normalizarTecla(arg)
    if string.match(ch, "^[%d%.%-]$") then
      return self:comenzarEdicion(ch)
    end
    return false
  end
  return false
end


-- ---- Visor de resultados ----
local Visor = {}
Visor.__index = Visor

function Visor.new()
  local v = setmetatable({}, Visor)
  v.top, v.xoff = 1, 0
  v.x, v.y, v.w, v.h = 0, 0, 200, 100
  v.focusable = true
  return v
end

local VISOR_TAM = 9   -- tamano de fuente del cuerpo de resultados
local VISOR_ALT = 12  -- alto de cada renglon

function Visor:nvis() return math.max(1, floor(self.h / VISOR_ALT)) end

function Visor:paint(gc, foco)
  rect(gc, T.panel, self.x, self.y, self.w, self.h)
  Out:medir(gc, VISOR_TAM)
  local L = Out.lines
  local nv = self:nvis()
  if self.xoff > self:maxOff() then self.xoff = self:maxOff() end
  if self.top > math.max(1, #L - nv + 1) then self.top = math.max(1, #L - nv + 1) end
  if self.top < 1 then self.top = 1 end

  gc:clipRect("set", fl(self.x + 1), fl(self.y + 1), fl(self.w - 2), fl(self.h - 2))
  for k = 0, nv - 1 do
    local i = self.top + k
    local ln = L[i]
    if ln then
      local yy = self.y + 1 + k * VISOR_ALT
      if ln.s == "h1" then
        rect(gc, T.celdaHd, self.x + 1, yy, self.w - 2, VISOR_ALT)
        fuente(gc, "b", VISOR_TAM); col(gc, T.barra)
      elseif ln.s == "h2" then
        fuente(gc, "b", VISOR_TAM); col(gc, T.acento)
      elseif ln.s == "d" then
        fuente(gc, "r", VISOR_TAM); col(gc, T.suave)
      elseif ln.s == "e" then
        fuente(gc, "b", VISOR_TAM); col(gc, T.error)
      else
        fuente(gc, "r", VISOR_TAM); col(gc, T.texto)
      end

      if ln.c then
        -- fila por columnas, con los anchos medidos para este grupo
        local anchos = Out.grupos[ln.g].anchos
        local cx = self.x + 3 - self.xoff
        for k2, cel in ipairs(ln.c) do
          local aw = anchos[k2] or 0
          if cx + aw > self.x and cx < self.x + self.w then
            local tx
            if cel[2] == "i" then
              tx = cx
            else
              tx = cx + aw - gc:getStringWidth(cel[1]) - SEP_COL / 2
            end
            texto(gc, cel[1], tx, yy)
          end
          cx = cx + aw
        end
      else
        texto(gc, ln.t, self.x + 3 - self.xoff, yy)
      end
    end
  end
  gc:clipRect("reset")

  if #L > nv then
    local bh = math.max(10, self.h * nv / #L)
    local by = self.y + (self.h - bh) * (self.top - 1) / math.max(1, #L - nv)
    rect(gc, T.linea, self.x + self.w - 4, self.y, 4, self.h)
    rect(gc, T.acento, self.x + self.w - 4, by, 4, bh)
  end

  -- indicador horizontal: avisa que hay mas columnas a la derecha
  local mo = self:maxOff()
  if mo > 0 then
    local bw = math.max(12, self.w * self.w / (self.w + mo))
    local bx = self.x + (self.w - 8 - bw) * self.xoff / mo
    rect(gc, T.linea, self.x, self.y + self.h - 4, self.w - 8, 4)
    rect(gc, T.acento, bx, self.y + self.h - 4, bw, 4)
  end

  borde(gc, foco and T.acento or T.linea, self.x, self.y, self.w, self.h)
end

Visor.hit = dentro

function Visor:click() return true end

function Visor:maxOff()
  return math.max(0, Out.maxw - self.w + 16)
end

function Visor:key(ev, arg)
  local nv = self:nvis()
  if ev == "up" then self.top = math.max(1, self.top - 1) return true
  elseif ev == "down" then self.top = math.min(math.max(1, #Out.lines - nv + 1), self.top + 1) return true
  elseif ev == "left" then self.xoff = math.max(0, self.xoff - 24) return true
  elseif ev == "right" then self.xoff = math.min(self:maxOff(), self.xoff + 24) return true
  elseif ev == "char" then
    if arg == "7" then self.top = math.max(1, self.top - nv) return true end
    if arg == "3" then self.top = math.min(math.max(1, #Out.lines - nv + 1), self.top + nv) return true end
    if arg == "1" then self.top = 1; self.xoff = 0 return true end
    if arg == "9" then self.top = math.max(1, #Out.lines - nv + 1) return true end
    return false
  end
  return false
end


----------------------------------------------------------------------
-- 7. PANTALLAS
----------------------------------------------------------------------

local App = { actual = "inicio", pila = {}, pantallas = {} }

local function P(nombre) return App.pantallas[nombre] end

-- Confirma cualquier celda en edicion, en cualquier pantalla. Se llama
-- antes de todo lo que saca al usuario de la celda, para que lo escrito
-- quede guardado aunque no se haya pulsado enter.
confirmarEdiciones = function()
  for _, p in pairs(App.pantallas) do
    for _, w in ipairs(p.widgets) do
      if w.editando and w.confirmar and not w:confirmar() then
        avisar("Valor no numerico descartado.")
      end
    end
  end
end

irA = function(nombre, sinPila)
  confirmarEdiciones()
  if not sinPila and App.actual ~= nombre then
    App.pila[#App.pila + 1] = App.actual
    while #App.pila > 20 do table.remove(App.pila, 1) end
  end
  App.actual = nombre
  local p = P(nombre)
  if p then
    p.foco = p.foco or 1
    if p.alEntrar then p.alEntrar() end
  end
  refresh()
end

local function volver()
  confirmarEdiciones()
  if #App.pila > 0 then
    App.actual = table.remove(App.pila)
  else
    App.actual = "inicio"
  end
  local p = P(App.actual)
  if p and p.alEntrar then p.alEntrar() end
  refresh()
end

-- La lista de widgets de cada pantalla no cambia: se calcula una vez
local function focoWidgets(p)
  if not p.fw then
    local out = {}
    for _, w in ipairs(p.widgets) do
      if w.focusable then out[#out + 1] = w end
    end
    p.fw = out
  end
  return p.fw
end

local function moverFoco(p, d)
  local fw = focoWidgets(p)
  if #fw == 0 then return end
  confirmarEdiciones()
  p.foco = ((p.foco - 1 + d) % #fw) + 1
end

local function widgetEnfocado(p)
  local fw = focoWidgets(p)
  if #fw == 0 then return nil end
  if p.foco == nil or p.foco < 1 or p.foco > #fw then p.foco = 1 end
  return fw[p.foco]
end


-- Boton "atras" siempre presente en la barra de titulo (menos en Inicio).
-- No participa del foco: se toca con el touchpad y responde antes que
-- cualquier widget, para que nunca sea posible quedarse encerrado.
local ATRAS = { x = 3, y = 3, w = 22, h = 14, visible = false }

-- ---- Chrome comun: barra de titulo y pie de ayuda ----
local function dibujarChrome(gc, W, H, titulo, ayuda)
  rect(gc, T.bg, 0, 0, W, H)
  rect(gc, T.barra, 0, 0, W, 20)

  ATRAS.visible = (App.actual ~= "inicio")
  local tx = 6
  if ATRAS.visible then
    rect(gc, T.acento, ATRAS.x, ATRAS.y, ATRAS.w, ATRAS.h)
    col(gc, T.acentTx)
    -- flecha hacia la izquierda dibujada a mano
    local cx = ATRAS.x + ATRAS.w / 2
    local cy = ATRAS.y + ATRAS.h / 2
    for d = 0, 4 do
      linea(gc, cx - 3 + d, cy - d, cx - 3 + d, cy + d)
    end
    tx = ATRAS.x + ATRAS.w + 6
  end

  -- Autoria discreta, fija en la barra de titulo: pequena, en un tono
  -- apagado y fuera del area de trabajo, pero presente en toda ventana.
  fuente(gc, "r", 7)
  col(gc, T.barraSub)
  local aw = gc:getStringWidth(AUTOR)
  texto(gc, AUTOR, W - aw - 6, 7)

  -- el titulo se recorta para no invadir la autoria
  gc:clipRect("set", 0, 0, fl(math.max(1, W - aw - 12)), 20)
  fuente(gc, "b", 10)
  col(gc, T.barraTx)
  texto(gc, titulo, tx, 4)
  gc:clipRect("reset")

  -- Pie: el LinkedIn a la derecha (siempre visible, es el llamado) y a la
  -- izquierda el metodo y la ayuda de teclas, recortados con lo que quede.
  rect(gc, T.celdaHd, 0, H - 14, W, 14)
  fuente(gc, "r", 7)
  -- la URL completa solo si deja sitio suficiente para la ayuda
  local li = LINKEDIN
  if gc:getStringWidth(li) > W - 180 then li = LINKEDIN_CORTO end
  local lw = gc:getStringWidth(li)
  col(gc, T.acento)
  texto(gc, li, W - lw - 5, H - 12)

  gc:clipRect("set", 0, fl(H - 14), fl(math.max(1, W - lw - 10)), 14)
  if aviso then
    fuente(gc, "b", 7)
    col(gc, T.error)
    texto(gc, aviso, 5, H - 12)
  else
    col(gc, T.suave)
    texto(gc, ayuda or "", 5, H - 12)
  end
  gc:clipRect("reset")
end


-- =========================== INICIO ===========================
do
  local p = { titulo = "Flujo de Potencia", foco = 1, widgets = {} }

  local function metodo(nombre, id)
    return Boton.new(nombre, function()
      S.metodo = id; sincronizar(); irA("sistema")
    end, { primario = true })
  end

  local bEj = Boton.new("Cargar ejemplo (3 barras)", function()
    cargarEjemplo(); irA("sistema")
  end)
  local bAc = Boton.new("Acerca de", function() irA("acerca") end)

  p.widgets = {
    metodo("Gauss-Seidel", "gs"),
    metodo("Newton-Raphson", "nr"),
    metodo("Desacoplado", "de"),
    metodo("Desacoplado rapido", "dr"),
    metodo("Flujo DC", "dc"),
    bEj, bAc,
  }

  p.layout = function(W, H)
    local bw = math.min(200, W - 40)
    local x = (W - bw) / 2
    local y0 = 26
    -- el alto de cada boton se ajusta para que quepan todos
    local disp = (H - 18) - y0
    local paso = clamp(floor(disp / #p.widgets), 12, 26)
    local alto = clamp(paso - 3, 10, 22)
    local y = y0
    for _, b in ipairs(p.widgets) do
      b.x, b.y, b.w, b.h = x, y, bw, alto
      y = y + paso
    end
  end

  p.paint = function(gc, W, H)
    dibujarChrome(gc, W, H, "Flujo de Potencia", "Enter: elegir   Tab: mover")
    local fw = focoWidgets(p)
    for i, w in ipairs(p.widgets) do
      w:paint(gc, fw[p.foco] == w)
    end
    fuente(gc, "i", 7)
    col(gc, T.suave)
    texto(gc, "USACH  -  Licencia GPLv3", 6, H - 26)
  end

  App.pantallas["inicio"] = p
end


-- =========================== ACERCA ===========================
do
  local p = { titulo = "Acerca de", foco = 1, widgets = {} }
  local b = Boton.new("Volver", function() volver() end)
  p.widgets = { b }

  p.layout = function(W, H)
    b.x, b.y, b.w, b.h = (W - 90) / 2, H - 40, 90, 20
  end

  p.paint = function(gc, W, H)
    dibujarChrome(gc, W, H, "Acerca de", "esc: volver")
    -- se usa la URL corta si la larga no cabe a lo ancho
    fuente(gc, "b", 7)
    local li = LINKEDIN
    if gc:getStringWidth(li) > W - 20 then li = LINKEDIN_CORTO end

    local txt = {
      { "Flujo de Potencia - TI-Nspire", "b" },
      { "Gauss-Seidel, Newton-Raphson,", "r" },
      { "Desacoplado, Desac. rapido y DC", "r" },
      { "", "r" },
      { "Hecho con amor por", "r" },
      { AUTOR, "b" },
      { li, "a" },
      { "bernhardt.gotschlich@usach.cl", "r" },
      { "", "r" },
      { "Licencia GPLv3 - comparte este", "i" },
      { "programa con quien le sirva.", "i" },
    }

    -- tamano que respete a la vez el ancho y el alto disponibles
    local largo = ""
    for _, l in ipairs(txt) do
      if string.len(l[1]) > string.len(largo) then largo = l[1] end
    end
    local tam = tamQueCabe(gc, largo, "b", W - 20, { 9, 8, 7 })
    local paso = floor((H - 44 - 26) / #txt)
    if paso < tam + 3 then tam = clamp(paso - 3, 7, tam) end
    paso = clamp(paso, 8, tam + 4)

    gc:clipRect("set", 4, 24, fl(W - 8), fl(math.max(1, H - 48)))
    local y = 26
    for _, l in ipairs(txt) do
      local est = l[2]
      if est == "a" then est = "b" end
      fuente(gc, est, tam)
      if l[2] == "a" then
        col(gc, T.acento)
      elseif l[2] == "b" then
        col(gc, T.barra)
      else
        col(gc, T.texto)
      end
      texto(gc, l[1], 10, y)
      y = y + paso
    end
    gc:clipRect("reset")
    b:paint(gc, true)
  end

  App.pantallas["acerca"] = p
end


-- =========================== SISTEMA ===========================
do
  local p = { titulo = "Sistema", foco = 1, widgets = {} }

  local cN = Contador.new("N de barras:", function() return S.n end,
    function(v) S.n = v; sincronizar() end, 1, 20)
  local sModo = Selector.new("Ingreso de red:",
    { { "lineas", "Lineas (R/X o G/B)" }, { "matriz", "Matriz Y directa" } },
    function() return S.modo end, function(v) S.modo = v end)
  local sMet = Selector.new("Metodo:",
    { { "gs", "Gauss-Seidel" }, { "nr", "Newton-Raphson" }, { "de", "Desacoplado" },
      { "dr", "Desacoplado rapido" }, { "dc", "Flujo DC" } },
    function() return S.metodo end, function(v) S.metodo = v end)
  local cIt = Contador.new("Iteraciones:", function() return S.iters end,
    function(v) S.iters = v end, 1, 50)
  local bSig = Boton.new("Datos de barras >", function() irA("barras") end, { primario = true })
  local bRed = Boton.new("Datos de red >", function()
    irA(S.modo == "lineas" and "lineas" or "matrizy")
  end)

  p.widgets = { cN, sModo, sMet, cIt, bSig, bRed }

  p.layout = function(W, H)
    local x, y, w = 8, 28, W - 16
    for _, wd in ipairs({ cN, sModo, sMet, cIt }) do
      wd.x, wd.y, wd.w, wd.h = x, y, w, 18
      y = y + 22
    end
    y = y + 6
    bSig.x, bSig.y, bSig.w, bSig.h = x, y, w, 20
    bRed.x, bRed.y, bRed.w, bRed.h = x, y + 24, w, 20
  end

  p.paint = function(gc, W, H)
    dibujarChrome(gc, W, H, "1. Sistema", "flechas: cambiar   Tab: mover")
    local fw = focoWidgets(p)
    for _, w in ipairs(p.widgets) do w:paint(gc, fw[p.foco] == w) end
  end

  App.pantallas["sistema"] = p
end


-- =========================== BARRAS ===========================
do
  local p = { titulo = "Barras", foco = 1, widgets = {} }

  local function esPQoPV(f) return f.tipo == "pq" or f.tipo == "pv" end
  local function esPQ(f) return f.tipo == "pq" end
  local function esSLoPV(f) return f.tipo == "sl" or f.tipo == "pv" end

  local cols = {
    { t = "#",     w = 18, key = "idx",  kind = "ro" },
    { t = "Tipo",  w = 34, key = "tipo", kind = "enum",
      enum = { "sl", "pv", "pq" }, etiq = { sl = "SL", pv = "PV", pq = "PQ" },
      -- la slack es unica: al marcar una, las demas pasan a PQ
      alCambiar = function(f)
        if f.tipo == "sl" then
          for _, o in ipairs(S.barras) do
            if o ~= f and o.tipo == "sl" then o.tipo = "pq" end
          end
        end
      end },
    { t = "P",     w = 50, key = "P",    kind = "num", act = esPQoPV },
    { t = "Q",     w = 50, key = "Q",    kind = "num", act = esPQ },
    { t = "|V|esp",w = 50, key = "Vesp", kind = "num", act = esSLoPV },
    -- V0 solo aplica en PQ: en slack y PV el modulo lo fija |V|esp
    { t = "V0",    w = 50, key = "V0",   kind = "num", act = esPQ },
    { t = "ang0",  w = 50, key = "d0",   kind = "num" },
  }

  local tabla = Tabla.new(cols, function()
    for i, b in ipairs(S.barras) do b.idx = i end
    return S.barras
  end)

  local bRed = Boton.new("Red >", function()
    irA(S.modo == "lineas" and "lineas" or "matrizy")
  end, { primario = true })
  local bCalc = Boton.new("Calcular", function() calcular() end, { primario = true })

  p.widgets = { tabla, bRed, bCalc }

  p.layout = function(W, H)
    tabla.x, tabla.y = 4, 24
    tabla.w = W - 8
    tabla.h = H - 24 - 40
    local bw = (W - 12) / 2
    bRed.x, bRed.y, bRed.w, bRed.h = 4, H - 38, bw, 20
    bCalc.x, bCalc.y, bCalc.w, bCalc.h = 8 + bw, H - 38, bw, 20
  end

  p.paint = function(gc, W, H)
    dibujarChrome(gc, W, H, "2. Barras", "|V|esp: SL y PV    V0: solo PQ")
    local fw = focoWidgets(p)
    for _, w in ipairs(p.widgets) do w:paint(gc, fw[p.foco] == w) end
  end

  App.pantallas["barras"] = p
end


-- =========================== LINEAS ===========================
do
  local p = { titulo = "Lineas", foco = 1, widgets = {} }

  local cols = {
    { t = "#",   w = 16, key = "idx",  kind = "ro" },
    { t = "De",  w = 26, key = "a",    kind = "int", lo = 1, hi = 99,
      alCambiar = function(f) f.a = clamp(f.a, 1, S.n) end },
    { t = "A",   w = 26, key = "b",    kind = "int", lo = 1, hi = 99,
      alCambiar = function(f) f.b = clamp(f.b, 1, S.n) end },
    { t = "Dato",w = 30, key = "tipo", kind = "enum",
      enum = { "Z", "Y" }, etiq = { Z = "Z", Y = "Y" } },
    { t = "R/G", w = 60, key = "p1",   kind = "num" },
    { t = "X/B", w = 60, key = "p2",   kind = "num" },
    { t = "Bsh", w = 56, key = "bs",   kind = "num" },
  }

  local tabla = Tabla.new(cols, function()
    for i, l in ipairs(S.lineas) do l.idx = i end
    return S.lineas
  end)

  local bAdd = Boton.new("+ Linea", function()
    S.lineas[#S.lineas + 1] = { a = 1, b = math.min(2, S.n), tipo = "Z", p1 = 0.02, p2 = 0.06, bs = 0 }
    tabla.r = #S.lineas
  end)
  local bDel = Boton.new("- Linea", function()
    if #S.lineas > 0 then
      table.remove(S.lineas, math.min(tabla.r, #S.lineas))
      tabla.r = math.max(1, math.min(tabla.r, #S.lineas))
    end
  end)
  local bY = Boton.new("Ver Y", function() verY() end)
  local bCalc = Boton.new("Calcular", function() calcular() end, { primario = true })

  p.widgets = { tabla, bAdd, bDel, bY, bCalc }

  p.layout = function(W, H)
    tabla.x, tabla.y = 4, 24
    tabla.w = W - 8
    tabla.h = H - 24 - 40
    local bw = (W - 20) / 4
    local x = 4
    for _, b in ipairs({ bAdd, bDel, bY, bCalc }) do
      b.x, b.y, b.w, b.h = x, H - 38, bw, 20
      x = x + bw + 4
    end
  end

  p.paint = function(gc, W, H)
    dibujarChrome(gc, W, H, "3. Lineas", "Z: R y X    Y: G y B    Bsh: total")
    local fw = focoWidgets(p)
    for _, w in ipairs(p.widgets) do w:paint(gc, fw[p.foco] == w) end
  end

  App.pantallas["lineas"] = p
end


-- =========================== MATRIZ Y ===========================
do
  local p = { titulo = "Matriz Y", foco = 1, widgets = {} }

  local cols = {
    { t = "i",  w = 22, key = "i", kind = "ro" },
    { t = "j",  w = 22, key = "j", kind = "ro" },
    { t = "G",  w = 100, key = "G", kind = "num" },
    { t = "B",  w = 100, key = "B", kind = "num" },
  }

  local tabla = Tabla.new(cols, function() return S.ycells end)

  local bY = Boton.new("Ver Y", function() verY() end)
  local bCalc = Boton.new("Calcular", function() calcular() end, { primario = true })

  p.widgets = { tabla, bY, bCalc }

  p.layout = function(W, H)
    tabla.x, tabla.y = 4, 24
    tabla.w = W - 8
    tabla.h = H - 24 - 40
    local bw = (W - 12) / 2
    bY.x, bY.y, bY.w, bY.h = 4, H - 38, bw, 20
    bCalc.x, bCalc.y, bCalc.w, bCalc.h = 8 + bw, H - 38, bw, 20
  end

  p.paint = function(gc, W, H)
    dibujarChrome(gc, W, H, "3. Matriz Y", "Solo el triangulo superior")
    local fw = focoWidgets(p)
    for _, w in ipairs(p.widgets) do w:paint(gc, fw[p.foco] == w) end
  end

  App.pantallas["matrizy"] = p
end


-- =========================== RESULTADOS ===========================
do
  local p = { titulo = "Resultados", foco = 1, widgets = {} }

  local visor = Visor.new()
  local bVolver = Boton.new("Volver", function() volver() end)
  local bRe = Boton.new("Recalcular", function() calcular() end, { primario = true })

  p.widgets = { visor, bVolver, bRe }

  p.alEntrar = function()
    visor.top = 1; visor.xoff = 0
    p.foco = 1
  end

  p.layout = function(W, H)
    visor.x, visor.y = 4, 24
    visor.w = W - 8
    visor.h = H - 24 - 40
    local bw = (W - 12) / 2
    bVolver.x, bVolver.y, bVolver.w, bVolver.h = 4, H - 38, bw, 20
    bRe.x, bRe.y, bRe.w, bRe.h = 8 + bw, H - 38, bw, 20
  end

  p.paint = function(gc, W, H)
    dibujarChrome(gc, W, H, Out.titulo, "flechas: mover   7/3: pagina")
    local fw = focoWidgets(p)
    for _, w in ipairs(p.widgets) do w:paint(gc, fw[p.foco] == w) end
  end

  App.pantallas["resultados"] = p
end


----------------------------------------------------------------------
-- 8. EVENTOS
----------------------------------------------------------------------

local function pantalla() return P(App.actual) or P("inicio") end

local function despachar(ev, arg)
  aviso = nil
  local p = pantalla()
  local w = widgetEnfocado(p)
  if w and w.key and w:key(ev, arg) then refresh() return true end
  return false
end

function on.paint(gc)
  local W = platform.window:width()
  local H = platform.window:height()
  local p = pantalla()
  if p.layout then p.layout(W, H) end
  p.paint(gc, W, H)
end

function on.resize(w, h) refresh() end

function on.arrowKey(key)
  if despachar(key) then return end
  local p = pantalla()
  if key == "down" or key == "right" then moverFoco(p, 1)
  elseif key == "up" or key == "left" then moverFoco(p, -1) end
  refresh()
end

function on.tabKey()
  if despachar("tab") then return end
  moverFoco(pantalla(), 1)
  refresh()
end

function on.backtabKey()
  aviso = nil
  moverFoco(pantalla(), -1)
  refresh()
end

function on.enterKey() despachar("enter") end

function on.returnKey() despachar("enter") end

function on.charIn(ch)
  despachar("char", ch)
end

function on.backspaceKey() despachar("backspace") end

function on.escapeKey()
  aviso = nil
  local p = pantalla()
  local w = widgetEnfocado(p)
  if w and w.editando then
    w:cancelar(); refresh(); return
  end
  volver()
end

function on.mouseDown(x, y)
  aviso = nil
  -- el boton "atras" tiene prioridad sobre cualquier widget; volver()
  -- guarda lo que se estuviera escribiendo
  if ATRAS.visible and x >= ATRAS.x and x <= ATRAS.x + ATRAS.w
     and y >= ATRAS.y and y <= ATRAS.y + ATRAS.h then
    volver()
    return
  end

  local p = pantalla()
  local fw = focoWidgets(p)
  for i, w in ipairs(fw) do
    if w.hit and w:hit(x, y) then
      -- tocar otro widget (p. ej. "Calcular") guarda antes la celda abierta;
      -- si se toca la misma tabla, Tabla:click se encarga
      if not w.editando then confirmarEdiciones() end
      p.foco = i
      if w.click then w:click(x, y) end
      refresh()
      return
    end
  end
  -- toque fuera de todo: tambien cierra la celda guardando
  confirmarEdiciones()
  refresh()
end

toolpalette.register({
  { "Menu",
    { "Atras",             function() volver() end },
    { "Inicio",            function() irA("inicio", true) end },
    { "Sistema",           function() irA("sistema") end },
    { "Barras",            function() irA("barras") end },
    { "Lineas / Matriz Y", function() irA(S.modo == "lineas" and "lineas" or "matrizy") end },
    { "Resultados",        function() irA("resultados") end },
  },
  { "Metodo",
    { "Gauss-Seidel",       function() S.metodo = "gs"; refresh() end },
    { "Newton-Raphson",     function() S.metodo = "nr"; refresh() end },
    { "Desacoplado",        function() S.metodo = "de"; refresh() end },
    { "Desacoplado rapido", function() S.metodo = "dr"; refresh() end },
    { "Flujo DC",           function() S.metodo = "dc"; refresh() end },
  },
  { "Acciones",
    { "Calcular",                 function() calcular() end },
    { "Ver matriz Y",             function() verY() end },
    { "Cargar ejemplo 3 barras",  function() cargarEjemplo(); irA("sistema") end },
    { "Acerca de",                function() irA("acerca") end },
  },
})


----------------------------------------------------------------------
-- 9. PERSISTENCIA EN EL DOCUMENTO
----------------------------------------------------------------------
-- El Nspire llama a on.save al guardar el .tns y a on.restore al abrirlo:
-- asi los datos ingresados sobreviven a cerrar el documento o apagar la
-- calculadora (hay que guardar el documento, como cualquier .tns).

local VERSION_DATOS = 1

local function copiarFilas(src, campos)
  local out = {}
  for i, f in ipairs(src) do
    local c = {}
    for _, k in ipairs(campos) do c[k] = f[k] end
    out[i] = c
  end
  return out
end

local CAMPOS_BARRA = { "tipo", "P", "Q", "Vesp", "V0", "d0" }
local CAMPOS_LINEA = { "a", "b", "tipo", "p1", "p2", "bs" }
local CAMPOS_YCELL = { "i", "j", "G", "B" }

function on.save()
  confirmarEdiciones()
  return {
    version = VERSION_DATOS,
    n = S.n, modo = S.modo, metodo = S.metodo, iters = S.iters,
    barras = copiarFilas(S.barras, CAMPOS_BARRA),
    lineas = copiarFilas(S.lineas, CAMPOS_LINEA),
    ycells = copiarFilas(S.ycells, CAMPOS_YCELL),
  }
end

local function numOr(v, d) return (type(v) == "number" and v == v) and v or d end

function on.restore(st)
  if type(st) ~= "table" or st.version ~= VERSION_DATOS then return end
  local ok = pcall(function()
    local n = clamp(floor(numOr(st.n, 3)), 1, 20)
    local barras = {}
    for i, b in ipairs(st.barras or {}) do
      local t = (b.tipo == "sl" or b.tipo == "pv") and b.tipo or "pq"
      barras[i] = { tipo = t, P = numOr(b.P, 0), Q = numOr(b.Q, 0),
                    Vesp = numOr(b.Vesp, 1), V0 = numOr(b.V0, 1), d0 = numOr(b.d0, 0) }
    end
    local lineas = {}
    for i, l in ipairs(st.lineas or {}) do
      lineas[i] = { a = floor(numOr(l.a, 1)), b = floor(numOr(l.b, 1)),
                    tipo = (l.tipo == "Y") and "Y" or "Z",
                    p1 = numOr(l.p1, 0), p2 = numOr(l.p2, 0), bs = numOr(l.bs, 0) }
    end
    local ycells = {}
    for i, c in ipairs(st.ycells or {}) do
      ycells[i] = { i = floor(numOr(c.i, 1)), j = floor(numOr(c.j, 1)),
                    G = numOr(c.G, 0), B = numOr(c.B, 0) }
    end
    S.n = n
    S.modo = (st.modo == "matriz") and "matriz" or "lineas"
    S.metodo = ({ gs = 1, nr = 1, de = 1, dr = 1, dc = 1 })[st.metodo] and st.metodo or "gs"
    S.iters = clamp(floor(numOr(st.iters, 5)), 1, 50)
    S.barras, S.lineas, S.ycells = barras, lineas, ycells
  end)
  if not ok then cargarEjemplo() end
  sincronizar()
  refresh()
end

sincronizar()
refresh()
