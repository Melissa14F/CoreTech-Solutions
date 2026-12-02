# Informes de Lighthouse (2026-12-01)

Lighthouse 13 en Chrome (headless), **modo móvil** con la simulación de 4G y CPU lenta que trae por omisión. Cada página se midió **3 veces**; el
`.report.html` y el `.report.json` guardados son los de la **corrida mediana** por rendimiento. Para abrir un informe, basta el `.html`.

| Prefijo | Qué se midió | Cómo |
|---|---|---|
| `azure-*` | Páginas públicas del portal en línea (`/`, `/legal`, `/ingresar`, `/registro`) | Contra `https://coretech-melissa.northcentralus.cloudapp.azure.com`. Solo páginas públicas: no se usaron cuentas reales. |
| `local-*` | Pantallas con sesión del cliente, el equipo y la administración | Contra el build real (`npm run build`) servido con `vite preview` y la API de desarrollo, con las cuentas demo. Sin gzip, igual que Azure. **No son cifras de producción:** el servidor y el navegador comparten máquina. |

## Resultado

| Página | Rendimiento | Accesibilidad (peor corrida) | Prácticas | SEO | LCP (mediana) | TBT | CLS |
|---|---|---|---|---|---|---|---|
| Azure · `/` | 58 | 96 | 96 | 92 | 2,6 s | 2 671 ms | 0,093 |
| Azure · `/legal` | 87 | 100 | 96 | 92 | 2,6 s | 157 ms | 0 |
| Azure · `/ingresar` | 71 | 100 | 96 | 92 | 6,9 s | 71 ms | 0 |
| Azure · `/registro` | 70 | 100 | 96 | 92 | 6,9 s | 79 ms | 0,082 |
| Local · `/cliente/proyectos` | 89 | 98 | 100 | 92 | 3,7 s | 42 ms | 0 |
| Local · `/cliente/proyectos/P-0031` | 69 | 100 | 100 | 92 | 3,7 s | 844 ms | 0 |
| Local · `/cliente/agendar` | 79 | 100 | 100 | 92 | 3,8 s | 389 ms | 0 |
| Local · `/equipo/proyectos` | 89 | 98 | 100 | 92 | 3,6 s | 53 ms | 0 |
| Local · `/admin` | 89 | 100 | 100 | 92 | 3,4 s | 95 ms | 0,004 |
| Local · `/admin/proyectos` | 88 | 100 | 100 | 92 | 3,7 s | 82 ms | 0 |

- **RNF-07 (accesibilidad ≥ 90): se cumple** en las 10 páginas medidas (mínimo 96).
- **RNF-04 (LCP < 2,5 s en 4G): no se cumple.** Solo `/legal` está cerca (2,6 s). El rendimiento de 90 o más no lo alcanza ninguna página; `/` y `/registro` quedan en 58 y 70.
- La variación entre corridas es grande en el tiempo de bloqueo (TBT) de las pantallas con más JavaScript (por ejemplo, `/cliente/proyectos/P-0031`: 51 a 1 203 ms); por eso la mediana, no la mejor corrida.

## Causas que reporta Lighthouse (sin corregir todavía)

1. **El JavaScript y el CSS viajan sin comprimir.** La respuesta de Azure no trae `Content-Encoding` y `nginx/coretech.conf` no activa `gzip`. `index-*.js` pesa 703 KB (gzip: 190 KB) y `index-*.css` 213 KB (gzip: 34 KB): se transfieren **970 KB**, y con gzip serían unos **280 KB**.
2. **Un solo paquete de JavaScript de 703 KB** (`vite build` ya avisa «Some chunks are larger than 500 kB»): todo el portal, incluidas las pantallas de administración, se baja para ver la página de ingreso. Lighthouse estima **485 KiB de JavaScript sin usar**, y el hilo principal trabaja 5,7 s en `/` (TBT de 2,7 s).
3. **Un solo CSS de 213 KB**, de los cuales 186 a 200 KiB no se usan en la página (todas las vistas se cargan juntas).
4. **Recursos que bloquean el pintado:** el CSS propio y la hoja de **Google Fonts** (`fonts.googleapis.com`, Inter y Plus Jakarta Sans). Ahorro estimado: 1,6 s.
5. **`/ingresar` y `/registro` pintan el texto principal hasta saber si hay sesión** (la guarda `RutaSoloAnonimos` muestra «Cargando tu sesión…» hasta que responde `GET /auth/yo`). El elemento del LCP es el párrafo `p.acceso__texto`, que sale ~4 s después del primer pintado: tiene que bajar el paquete, ejecutarlo y esperar esa petición.
6. En la medición local, las pantallas de datos esperan además a su API antes de mostrar el título principal.

## Cambios propuestos (en orden de beneficio frente a esfuerzo)

| # | Cambio | Esfuerzo | Efecto esperado |
|---|---|---|---|
| 1 | **Aplicado y desplegado (2026-12-01); medido en Azure, ver abajo.** `gzip` en `nginx/coretech.conf` para los archivos de la SPA (`text/css`, JavaScript, `image/svg+xml`, JSON y texto); la API **no** se comprime a propósito (BREACH). Sin brotli: el módulo no viene en la imagen oficial. | 10 líneas | −73 % el JS y −84 % el CSS (medido); ver abajo |
| 2 | Servir Inter y Plus Jakarta Sans **desde el propio portal** (como ya se hace con OpenDyslexic), con `font-display: swap`, y quitar la hoja de Google Fonts de `index.html` y su permiso de la CSP. | Medio | −1 s de bloqueo y un tercero menos (también para la política de datos, D-53) |
| 3 | **Dividir el JavaScript por panel** con `React.lazy` y `import()` en `rutas/enrutador.tsx`: lo público, el cliente, el equipo y la administración. | Medio | Quita unos 485 KiB de lo que baja un visitante; baja el TBT |
| 4 | **Dividir el CSS por vista** (importar cada hoja `styles/vistas/*.css` en su página perezosa, en lugar de en `index.css`). | Medio | Quita unos 190 KiB de CSS sin usar |
| 5 | En `/ingresar` y `/registro`, **pintar el formulario sin esperar** a `GET /auth/yo` y redirigir solo si ya hay sesión. | Medio, toca la guarda de sesión | Acerca el LCP de esas dos páginas al del resto |

**Es una estimación, no una medición:** se espera que el cambio 1 acorte bastante el LCP porque quita unos 690 KB de la descarga, pero cuánto no se sabe hasta repetirlo; los demás sirven para
llegar a 90 de rendimiento en las pantallas con sesión. Conviene volver a medir con los mismos comandos después de cada cambio.

## Resultado de aplicar el cambio 1 (gzip), medido antes de desplegar

Mismo build, mismo Chrome y la misma máquina; solo cambia la configuración de Nginx (dos contenedores, la configuración anterior contra la nueva, apuntando a la API de desarrollo; corridas alternadas, 3 por página).

**Lo que viaja** (medido con `curl` y `Accept-Encoding: gzip`):

| Recurso | Sin gzip | Con gzip | Ahorro |
|---|---|---|---|
| `index-*.js` | 719 992 B | 198 043 B | 73 % |
| `index-*.css` | 218 306 B | 36 926 B | 84 % |
| `/` (HTML) | 1 026 B | 549 B | 47 % |
| `/api/v1/servicios` | 1 663 B | 1 663 B | 0 % (la API no se comprime) |

Una imagen `.webp` sigue sin comprimirse; un cliente sin `Accept-Encoding` recibe el archivo sin comprimir; y el JS descomprimido es idéntico al original byte a byte.

**Lighthouse** (móvil, 4G simulado; mediana de 3 corridas):

| Página | Rendimiento | LCP | FCP | Observación |
|---|---|---|---|---|
| `/ingresar` sin gzip | 74 | 6,8 s | 2,3 s | las tres corridas casi iguales |
| `/ingresar` **con gzip** | **92** | **3,3 s** | **1,6 s** | las tres corridas casi iguales |
| `/` sin gzip | 69 (de 61 a 84) | 2,3 s (de 2,3 a 5,9 s) | 2,3 s | muy ruidosa |
| `/` **con gzip** | **88** (de 72 a 89) | 2,6 s (de 1,6 a 2,6 s) | 2,6 s | muy ruidosa |

- **`/ingresar` mejora de forma clara y estable:** el LCP baja de 6,8 a 3,3 s (−52 %) y el rendimiento sube de 74 a 92.
- **En `/` el rendimiento sube (69 a 88), pero el LCP no mejora de forma que se distinga del ruido** (2,3 contra 2,6 s de mediana; cada serie tuvo una corrida muy distinta de las otras dos). No se puede afirmar que gzip lo arregle ahí.
- **Con gzip, el LCP sigue sin llegar a la meta de 2,5 s** en `/ingresar` (3,3 s) y queda al borde en `/`. RNF-04 **sigue Parcial**. Lo que falta, por el orden de las causas de arriba: servir las fuentes desde el propio portal (cambio 2, ~1 s de bloqueo), dividir el JavaScript por panel (cambio 3), y en `/ingresar` y `/registro` no esperar a `GET /auth/yo` para pintar el formulario (cambio 5).
- **Alcance de la medición:** local, con el servidor en la misma máquina y las fuentes de Google reales; las cifras de Azure serán distintas. Para confirmarlo hay que desplegar y repetir los comandos de abajo contra el portal en línea.

## Medición en Azure después de desplegar el gzip (2026-12-01)

Se desplegó el commit `fb3e90f` y se midió el portal en línea con el mismo método de la primera medición (móvil, 4G simulado, 3 corridas, mediana). Los informes «después» son `azure-gzip-*.report.html` (solo el `.html`); los «antes» siguen siendo `azure-*.report.*`.

| Página | Rendimiento (antes → después) | LCP (antes → después) | TBT (antes → después) |
|---|---|---|---|
| `/` | 58 → 66 | 2,6 s → **1,9 s** | 2 671 → 2 307 ms |
| `/legal` | 87 → 73 | 2,6 s → **1,9 s** | 157 → 1 253 ms |
| `/ingresar` | 71 → **90** | 6,9 s → **3,4 s** | 71 → 83 ms |
| `/registro` | 70 → **90** | 6,9 s → **3,4 s** | 79 → 55 ms |

- **LCP < 2,5 s: se cumple en `/` y `/legal` (1,9 s); no en `/ingresar` ni `/registro` (3,4 s;** una corrida de `/registro` dio 2,66 s). La medición local previa al despliegue había pronosticado 3,3 s para `/ingresar` y en Azure salió 3,4 s.
- **`/ingresar` y `/registro` llegan a 90 de rendimiento**; `/` y `/legal` se quedan en 66 a 73 por el **TBT** (el hilo principal ejecuta unos 700 KB de JavaScript: gzip reduce la descarga, no ese trabajo). Eso es lo que ataca el cambio 3 (dividir el JavaScript por panel).
- **`/legal` baja de 87 a 73 por el TBT, no por el LCP** (que mejora). El TBT varía muchísimo entre corridas en esta medición (antes: 60 a 1 007 ms; después: 889 a 1 619 ms) y no se pudo explicar con tres corridas: no se puede llamar ni mejora ni empeoramiento. Conviene repetirla.
- **Lo que falta para el LCP de `/ingresar` y `/registro`:** los cambios 2 (fuentes propias, ~1 s de bloqueo) y 5 (pintar el formulario sin esperar a `GET /auth/yo`).
- **No se volvieron a medir en Azure las pantallas con sesión** (siguen siendo las cifras locales de arriba: LCP 3,4 a 3,8 s).

## Cómo repetirlo

```powershell
$env:CHROME_PATH = "C:\Program Files\Google\Chrome\Application\chrome.exe"
npx lighthouse https://coretech-melissa.northcentralus.cloudapp.azure.com/ --output=json --output=html --output-path=./azure-inicio --chrome-flags="--headless=new --no-sandbox"
```

Para las pantallas con sesión: `npm run build`, `npx vite preview --port 4173`, iniciar sesión con una cuenta demo por la API para obtener la cookie `sesion` y pasarla a
Lighthouse con `--extra-headers='{"Cookie":"sesion=…"}'`. No se hace contra producción con cuentas reales.

> **Antes de guardar o subir un informe con sesión:** Lighthouse copia dentro del `.json` y del `.html` la cabecera que le pasaste con `--extra-headers`,
> o sea **la cookie `sesion` real**. Los `local-*` de esta carpeta ya se limpiaron (`sesion=REDACTADO`); en los nuevos hay que reemplazarla antes del commit:
> `sesion=[A-Za-z0-9._~+/=-]{20,}` → `sesion=REDACTADO`. Y comprueba que no quede ningún token con `git grep -nE "eyJ[A-Za-z0-9_-]{10,}.[A-Za-z0-9_-]{10,}."`.
