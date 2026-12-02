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
| 1 | Activar `gzip` (y, si se quiere, `brotli`) en `nginx/coretech.conf` para `text/css`, `application/javascript`, `application/json`, `image/svg+xml`. Se despliega sin tocar la aplicación. | 5 líneas | −70 % de bytes; es lo que más mejora el LCP y el FCP en 4G |
| 2 | Servir Inter y Plus Jakarta Sans **desde el propio portal** (como ya se hace con OpenDyslexic), con `font-display: swap`, y quitar la hoja de Google Fonts de `index.html` y su permiso de la CSP. | Medio | −1 s de bloqueo y un tercero menos (también para la política de datos, D-53) |
| 3 | **Dividir el JavaScript por panel** con `React.lazy` y `import()` en `rutas/enrutador.tsx`: lo público, el cliente, el equipo y la administración. | Medio | Quita unos 485 KiB de lo que baja un visitante; baja el TBT |
| 4 | **Dividir el CSS por vista** (importar cada hoja `styles/vistas/*.css` en su página perezosa, en lugar de en `index.css`). | Medio | Quita unos 190 KiB de CSS sin usar |
| 5 | En `/ingresar` y `/registro`, **pintar el formulario sin esperar** a `GET /auth/yo` y redirigir solo si ya hay sesión. | Medio, toca la guarda de sesión | Acerca el LCP de esas dos páginas al del resto |

**Es una estimación, no una medición:** se espera que el cambio 1 acorte bastante el LCP porque quita unos 690 KB de la descarga, pero cuánto no se sabe hasta repetirlo; los demás sirven para
llegar a 90 de rendimiento en las pantallas con sesión. Conviene volver a medir con los mismos comandos después de cada cambio.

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
