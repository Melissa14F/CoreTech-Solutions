#!/usr/bin/env python3
"""Datos de prueba que dejan cada etapa del flujo de CoreTech lista para revisarse.

Se ejecuta EN EL SERVIDOR, desde la carpeta del proyecto, con el sistema encendido:

    python3 scripts/datos_prueba.py tucorreo@gmail.com

Pide una contraseña para las cuentas de prueba. Los correos de esas cuentas son variantes del correo indicado
(tucorreo+laura@gmail.com), así que todos los avisos llegan a esa bandeja y no a terceros.

Las cuentas, los equipos y los festivos se insertan con SQL (una sola transacción). Las citas y los proyectos se crean
por la API, con las mismas reglas que la página; solo se usa SQL para "que pase el tiempo" (una cita ya ocurrida, una
garantía terminada). Varios registros no se pueden editar ni borrar: haz un respaldo antes (scripts/respaldo.sh).
Al terminar escribe la guía del docente en ~/guia-profesor.md. Solo usa la biblioteca estándar de Python 3.
"""
import getpass
import json
import os
import re
import subprocess
import sys
import time
import urllib.error
import urllib.request
import uuid
from datetime import date, datetime, timedelta, timezone
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
BOGOTA = timezone(timedelta(hours=-5))
HOY = datetime.now(BOGOTA).date()
COMPOSE = os.environ.get("COMPOSE_FILE", "docker-compose.prod.yml")

# clave, nombre, celular, rol, empresa
PERSONAS = [
    ("patricia", "Patricia León", "3157781200", "ADMINISTRADOR", None),
    ("andres", "Andrés Pérez", "3204459021", "PRODUCT_OWNER", None),
    ("maria", "María Ruiz", "3118802344", "PRODUCT_OWNER", None),
    ("sebastian", "Sebastián Mora", "3009917366", "PRODUCT_OWNER", None),
    ("camila", "Camila Jaimes", "3175520918", "PRODUCT_OWNER", None),
    ("laura", "Laura Gómez", "3142208815", "CLIENTE", "Accesorios Laura"),
    ("felipe", "Felipe Ortega", "3187734410", "CLIENTE", "Gimnasio Ortega"),
    ("natalia", "Natalia Suárez", "3215547780", "CLIENTE", "Café Suárez"),
    ("carlos", "Carlos Díaz", "3008841277", "CLIENTE", "Ferretería Díaz"),
]

# Integrantes (sin cuenta) de cada equipo: clave, nombre, celular, especialidad
INTEGRANTES = {
    "andres": [("camilo", "Camilo Suárez", "3184479203", "QA"), ("diego", "Diego Castro", "3168834021", "BACKEND")],
    "maria": [("juan", "Juan Esteban Gil", "3009126648", "QA"), ("paula", "Paula Méndez", "3205531877", "UX_UI")],
    "sebastian": [("daniel", "Daniel Quintero", "3152204779", "FRONTEND"), ("mariana", "Mariana Peña", "3176648120", "QA")],
    "camila": [("isabela", "Isabela Cáceres", "3218804361", "UX_UI"), ("oscar", "Óscar Lozano", "3049917254", "MOVIL")],
}
ESPECIALIDAD_PO = {"andres": "FULL_STACK", "maria": "FRONTEND", "sebastian": "BACKEND", "camila": "MOVIL"}

FESTIVOS = [
    ("2026-12-08", "Inmaculada Concepción"), ("2026-12-25", "Navidad"), ("2027-01-01", "Año Nuevo"),
    ("2027-01-11", "Reyes Magos"), ("2027-03-22", "San José"), ("2027-03-25", "Jueves Santo"),
    ("2027-03-26", "Viernes Santo"), ("2027-05-01", "Día del Trabajo"), ("2027-05-10", "Ascensión del Señor"),
    ("2027-05-31", "Corpus Christi"), ("2027-06-07", "Sagrado Corazón"), ("2027-07-05", "San Pedro y San Pablo"),
    ("2027-07-20", "Día de la Independencia"), ("2027-08-07", "Batalla de Boyacá"),
    ("2027-08-16", "Asunción de la Virgen"), ("2027-10-18", "Día de la Raza"), ("2027-11-01", "Todos los Santos"),
    ("2027-11-15", "Independencia de Cartagena"), ("2027-12-08", "Inmaculada Concepción"),
    ("2027-12-25", "Navidad"),
]

NOTA = "Quedó listo y ya puedes verlo funcionando en el ambiente de pruebas."


def fallar(mensaje):
    sys.exit("ERROR: " + mensaje)


def ejecutar(comando, entrada=None):
    r = subprocess.run(comando, input=entrada, capture_output=True, text=True, encoding="utf-8", cwd=RAIZ)
    if r.returncode != 0:
        fallar(f"falló «{' '.join(comando[:5])}…»:\n{r.stderr.strip()}")
    return r.stdout


def sql(sentencias):
    return ejecutar(["docker", "compose", "-f", COMPOSE, "exec", "-T", "db", "psql", "-U", "coretech", "-d", "coretech",
                     "-v", "ON_ERROR_STOP=1", "-q", "-t", "-A", "-1", "-f", "-"], sentencias).strip()


def texto(valor):
    return "NULL" if valor is None else "'" + valor.replace("'", "''") + "'"


class Sesion:
    """Una persona con sesión en la API (la cookie se reenvía a mano)."""

    def __init__(self, base, email, clave):
        self.base, self.cookie = base, None
        self.pedir("POST", "/auth/login", {"email": email, "password": clave, "recordarme": False})

    def pedir(self, metodo, ruta, cuerpo=None, tolerar=()):
        while True:
            peticion = urllib.request.Request(self.base + "/api/v1" + ruta, method=metodo)
            peticion.add_header("Accept", "application/json")
            if self.cookie:
                peticion.add_header("Cookie", self.cookie)
            datos = None
            if cuerpo is not None:
                datos = json.dumps(cuerpo).encode("utf-8")
                peticion.add_header("Content-Type", "application/json")
            try:
                with urllib.request.urlopen(peticion, datos, timeout=60) as r:
                    for valor in r.headers.get_all("Set-Cookie") or []:
                        if valor.startswith("sesion="):
                            self.cookie = valor.split(";")[0]
                    contenido = r.read().decode("utf-8")
                    return json.loads(contenido) if contenido else None
            except urllib.error.HTTPError as e:
                if e.code == 429:  # límite de intentos por IP: esperar lo que pida el servidor
                    espera = int(e.headers.get("Retry-After") or 60) + 1
                    print(f"   (el servidor pide esperar {espera} s)")
                    time.sleep(espera)
                    continue
                if e.code in tolerar:
                    return None
                fallar(f"{metodo} {ruta} → {e.code} {e.read().decode('utf-8', 'replace')}")


def crear_cuentas(correo, clave):
    """Cuentas, equipos y festivos en una sola transacción. Devuelve los equipos {clave del PO: id}."""
    salida = ejecutar(["docker", "run", "--rm", "-i", "httpd:2.4-alpine", "htpasswd", "-niBC", "10", "x"], clave + "\n")
    cifrada = salida.strip().split(":", 1)[1].replace("$2y$", "$2a$", 1)
    ids = {p[0]: str(uuid.uuid4()) for p in PERSONAS}
    equipos = {po: str(uuid.uuid4()) for po in INTEGRANTES}
    s = ["SET CONSTRAINTS ALL DEFERRED;"]
    for k, nombre, celular, rol, empresa in PERSONAS:
        acepta = "now()" if rol == "CLIENTE" else "NULL"
        s.append("INSERT INTO usuarios (id, rol_id, nombre, email, celular, empresa, password_hash, acepta_datos_at) "
                 f"SELECT '{ids[k]}', id, {texto(nombre)}, {texto(correo(k))}, '{celular}', {texto(empresa)}, "
                 f"{texto(cifrada)}, {acepta} FROM roles WHERE codigo = '{rol}';")
    nombres = {p[0]: p for p in PERSONAS}
    for po, miembros in INTEGRANTES.items():
        s.append(f"INSERT INTO equipos (id, max_proyectos, activo) VALUES ('{equipos[po]}', 3, true);")
        filas = [(po, nombres[po][1], nombres[po][2], ESPECIALIDAD_PO[po], ids[po], "PRODUCT_OWNER")]
        filas += [(k, n, c, e, None, e) for k, n, c, e in miembros]
        for k, nombre, celular, especialidad, usuario, rol in filas:
            dev = str(uuid.uuid4())
            s.append("INSERT INTO desarrolladores (id, nombre, correo, celular, especialidad, usuario_id, activo, "
                     f"fecha_ingreso) VALUES ('{dev}', {texto(nombre)}, {texto(correo(k))}, '{celular}', "
                     f"'{especialidad}', {texto(usuario)}, true, current_date);")
            s.append("INSERT INTO integrantes_equipo (equipo_id, desarrollador_id, rol, desde) "
                     f"VALUES ('{equipos[po]}', '{dev}', '{rol}', current_date);")
    for fecha, motivo in FESTIVOS:
        s.append(f"INSERT INTO dias_no_habiles (fecha, motivo, actualizado_por) VALUES ('{fecha}', "
                 f"{texto('Festivo · ' + motivo)}, '{ids['patricia']}') ON CONFLICT DO NOTHING;")
    sql("\n".join(s))
    return equipos


class Flujo:
    def __init__(self, sesiones, equipos):
        self.s, self.equipos = sesiones, equipos
        self.servicios = {x["slug"]: x["servicioId"] for x in sesiones["laura"].pedir("GET", "/servicios")}
        self.usadas = set()
        self.pasadas = 0

    # ---------------------------------------------------------------- citas
    def agendar(self, cliente, slug, necesidad):
        servicio = self.servicios.get(slug) or next(iter(self.servicios.values()))
        libres = []
        primero = HOY.replace(day=1)
        for mes in (primero, (primero + timedelta(days=32)).replace(day=1)):
            bloques = self.s[cliente].pedir(
                "GET", f"/citas/disponibilidad?servicioId={servicio}&mes={mes:%Y-%m}&zona=America/Bogota")
            libres += [b["fechaHora"] for b in bloques if b["estado"] == "LIBRE" and b["fechaHora"] not in self.usadas]
        if not libres:
            fallar("no hay franjas libres para agendar")
        # Desde el final: las franjas cercanas quedan libres para las pruebas del docente
        hora = libres[-1]
        self.usadas.add(hora)
        return self.s[cliente].pedir("POST", "/citas", {
            "servicioId": servicio, "fechaHora": hora, "modalidad": "VIRTUAL", "pais": "Colombia",
            "zonaHoraria": "America/Bogota", "descripcionNecesidad": necesidad})

    def asignar(self, cita, po):
        self.s["patricia"].pedir("PATCH", f"/citas/{cita['citaId']}/asignar",
                                 {"equipoId": self.equipos[po], "nota": "Asignada según la disponibilidad del equipo"})

    def confirmar(self, cita, po):
        self.s[po].pedir("PATCH", f"/citas/{cita['citaId']}/confirmar",
                         {"enlaceReunion": "https://meet.google.com/abc-defg-hij"})

    def ocurrida(self, cita):
        """La reunión "ya pasó": cada una en un día distinto para no repetir franja."""
        self.pasadas += 1
        dia = HOY - timedelta(days=self.pasadas + 1)
        sql(f"UPDATE citas SET fecha_hora = timestamptz '{dia} 10:00-05', "
            f"confirmada_at = timestamptz '{dia} 10:00-05' - interval '3 days' WHERE id = '{cita['citaId']}';")

    def atendida(self, cliente, po, slug, necesidad):
        cita = self.agendar(cliente, slug, necesidad)
        self.asignar(cita, po)
        self.confirmar(cita, po)
        self.ocurrida(cita)
        self.s[po].pedir("POST", f"/citas/{cita['citaId']}/cuestionario", {
            "resumen": "Se revisó la necesidad del negocio y se acordó el alcance inicial del sistema.",
            "descripcionCliente": "Negocio pequeño de Cúcuta que hoy lleva sus procesos a mano y quiere ordenarlos.",
            "presupuesto": "DE_5_A_15M", "idioma": "ESPANOL", "fechaDeseada": "Primer trimestre de 2027",
            "urgencia": "MEDIA"})
        return cita

    # ---------------------------------------------------------------- proyectos
    def proyecto(self, cliente, po, slug, nombre, alcance):
        cita = self.atendida(cliente, po, slug, alcance)
        return self.s["patricia"].pedir("POST", "/proyectos", {
            "citaId": cita["citaId"], "nombre": nombre, "alcance": alcance, "fechaInicio": str(HOY),
            "fechaEstimadaEntrega": str(HOY + timedelta(days=60)), "equipoId": self.equipos[po]})["codigo"]

    def enviar(self, po, codigo, valor):
        def fase(nombre, que_es, aprueba, pasos):
            return {"nombre": nombre, "queEs": que_es, "apruebaCliente": aprueba,
                    "pasos": [{"titulo": t, "explicacion": e} for t, e in pasos]}

        self.s[po].pedir("POST", f"/proyectos/{codigo}/plan/enviar", {
            "fases": [
                fase("Diseño", "Te mostramos cómo se verá tu sistema.", True,
                     [("Bocetos de las pantallas", "Dibujamos cada pantalla antes de construirla."),
                      ("Diseño visual", "Aplicamos tus colores e imágenes.")]),
                fase("Desarrollo", "Construimos tu sistema con el diseño aprobado.", True,
                     [("Funciones principales", "Lo que más usarás cada día."),
                      ("Reportes", "Consultas para tomar decisiones.")]),
                fase("Publicación", "Dejamos tu sistema listo para usar.", True,
                     [("Pruebas finales", "Revisamos que todo funcione."),
                      ("Capacitación", "Te enseñamos a usarlo.")]),
            ],
            "valorCotizado": valor, "fechaEstimadaEntrega": str(HOY + timedelta(days=70)),
            "condicionesCotizacion": "Incluye 2 rondas de ajustes en cada fase y 30 días de garantía; no incluye hosting."})

    def aprobar_plan(self, cliente, codigo):
        self.s[cliente].pedir("POST", f"/proyectos/{codigo}/plan/aprobar", {"aceptaPlanYCotizacion": True})

    def fases(self, po, codigo):
        return sorted(self.s[po].pedir("GET", f"/proyectos/{codigo}")["fases"], key=lambda f: f["orden"])

    def hacer(self, po, paso):
        self.s[po].pedir("PATCH", f"/pasos/{paso['id']}", {"estado": "HECHO", "nota": NOTA})

    def entregar(self, po, codigo, orden):
        fase = next(f for f in self.fases(po, codigo) if f["orden"] == orden)
        for paso in fase["pasos"]:
            if paso["estado"] not in ("HECHO", "QUITADO"):
                self.hacer(po, paso)
        self.s[po].pedir("POST", f"/fases/{fase['id']}/entregar")
        return fase["id"]

    def cambio(self, po, codigo):
        return self.s[po].pedir("POST", f"/proyectos/{codigo}/cambios-plan", {
            "tipo": "AGREGAR_FASE", "nombreFase": "Capacitación del personal", "posicion": 2, "apruebaCliente": True,
            "pasos": [{"titulo": "Taller con el personal", "explicacion": "Dos sesiones"}, {"titulo": "Manual de uso"}],
            "motivo": "El cliente pidió capacitar a su personal antes del lanzamiento del sistema.",
            "nuevaEntrega": str(HOY + timedelta(days=100)), "valorAdicional": 1500000})["cambioId"]

    def reunion(self, cliente, codigo):
        ruta = f"/proyectos/{codigo}/solicitudes-reunion"
        motivo = self.s[cliente].pedir("GET", ruta)["motivos"][0]
        for dias in range(3, 25):  # se prueban fechas hasta dar con un día hábil
            dia = HOY + timedelta(days=dias)
            if dia.weekday() > 4:
                continue
            creada = self.s[cliente].pedir("POST", ruta, {
                "motivo": motivo, "razon": "Quiero revisar contigo el primer avance y resolver unas dudas.",
                "modalidad": "VIRTUAL", "opcion1": f"{dia}T10:00:00-05:00"}, tolerar=(422,))
            if creada is not None:
                return
        fallar("no se encontró una fecha válida para la solicitud de reunión")


def poblar(f):
    citas, proyectos = [], []

    def cita(c, escenario, cuenta, accion):
        citas.append((c["codigo"], escenario, cuenta, accion))

    def proyecto(codigo, escenario, cuenta, accion):
        proyectos.append((codigo, escenario, cuenta, accion))
        print(f"   {codigo}: {escenario}")

    print("2. Proyectos…")
    p = f.proyecto("carlos", "camila", "web-corporativa", "Web de la ferretería",
                   "Página web para mostrar el catálogo de la ferretería y recibir cotizaciones.")
    f.enviar("camila", p, 6500000)
    f.aprobar_plan("carlos", p)
    for orden in (1, 2, 3):
        fase = f.entregar("camila", p, orden)
        f.s["carlos"].pedir("POST", f"/fases/{fase}/aprobar")
    proyecto(p, "En garantía", "carlos / camila", "Carlos reporta una corrección sobre una fase aprobada.")

    p = f.proyecto("felipe", "camila", "app-movil", "App de reservas del gimnasio",
                   "Aplicación para que los socios del gimnasio reserven sus clases.")
    f.enviar("camila", p, 12000000)
    f.aprobar_plan("felipe", p)
    for orden in (1, 2, 3):
        fase = f.entregar("camila", p, orden)
        f.s["felipe"].pedir("POST", f"/fases/{fase}/aprobar")
    sql(f"UPDATE proyectos SET garantia_hasta = current_date - 1, estado = 'FINALIZADO', finalizado_at = now() "
        f"WHERE codigo = '{p}';")
    proyecto(p, "Finalizado", "felipe", "Consultar el historial completo.")

    p = f.proyecto("natalia", "camila", "sistema-inventario", "Inventario del café",
                   "Sistema para controlar las existencias del café y avisar cuando algo se acaba.")
    f.enviar("camila", p, 8000000)
    f.s["natalia"].pedir("POST", f"/proyectos/{p}/plan/rechazar",
                         {"motivo": "Por ahora el valor se sale de nuestro presupuesto para este año."})
    proyecto(p, "Pausado por plan rechazado", "patricia", "La administradora lo reanuda eligiendo un equipo.")

    p = f.proyecto("felipe", "andres", "web-corporativa", "Web del gimnasio",
                   "Página web con los horarios, planes y sedes del gimnasio.")
    proyecto(p, "Plan en borrador", "andres", "Ajustar el plan y enviarlo con la cotización.")

    p = f.proyecto("carlos", "andres", "sistema-inventario", "Inventario de la ferretería",
                   "Sistema para controlar las existencias por bodega, las entradas y las salidas.")
    f.enviar("andres", p, 9500000)
    f.aprobar_plan("carlos", p)
    f.hacer("andres", f.fases("andres", p)[0]["pasos"][0])
    tema = f.s["carlos"].pedir("GET", f"/proyectos/{p}/mensajes")["temas"][0]
    f.s["carlos"].pedir("POST", f"/proyectos/{p}/mensajes",
                        {"tema": tema, "contenido": "¿Cuándo podré ver el primer avance de mi sistema de inventario?"})
    f.s["andres"].pedir("POST", f"/proyectos/{p}/mensajes",
                        {"contenido": "Hola, Carlos. Esta semana te compartimos los bocetos para que los revises."})
    f.reunion("carlos", p)
    proyecto(p, "En desarrollo, con mensajes y una reunión pendiente", "andres / carlos",
             "Andrés registra pasos, entrega la fase y programa la reunión.")

    p = f.proyecto("laura", "andres", "tienda-en-linea", "Tienda en línea de Laura",
                   "Tienda en línea de accesorios con catálogo, carrito y pagos en línea.")
    f.enviar("andres", p, 11000000)
    f.aprobar_plan("laura", p)
    f.entregar("andres", p, 1)
    proyecto(p, "Fase entregada", "laura", "Aprobar la fase o pedir cambios (se aprueba sola en 3 días hábiles).")

    p = f.proyecto("laura", "maria", "sistema-inventario", "Inventario del salón",
                   "Sistema de inventario para el salón con alertas de existencias bajas.")
    f.enviar("maria", p, 7800000)
    proyecto(p, "Plan enviado", "laura", "Aprobar, pedir ajustes o rechazar el plan y la cotización.")

    p = f.proyecto("laura", "maria", "web-corporativa", "Web del salón de belleza",
                   "Página web del salón con los servicios, los precios y la forma de pedir cita.")
    f.enviar("maria", p, 5500000)
    f.aprobar_plan("laura", p)
    f.s["patricia"].pedir("PATCH", f"/cambios-plan/{f.cambio('maria', p)}/autorizar")
    proyecto(p, "Cambio de plan autorizado", "laura", "Aceptar o no el cambio.")

    p = f.proyecto("natalia", "sebastian", "tienda-en-linea", "Tienda del café",
                   "Tienda en línea para vender café en grano y molido con domicilios.")
    f.enviar("sebastian", p, 10500000)
    f.s["natalia"].pedir("POST", f"/proyectos/{p}/plan/ajustes",
                         {"comentario": "Quisiera que la última fase incluya también la capacitación del personal."})
    proyecto(p, "Ajustes pedidos al plan", "sebastian", "Corregir el plan y volver a enviarlo.")

    p = f.proyecto("natalia", "sebastian", "app-movil", "App de pedidos del café",
                   "Aplicación para que los clientes del café hagan pedidos y acumulen puntos.")
    f.enviar("sebastian", p, 14000000)
    f.aprobar_plan("natalia", p)
    f.cambio("sebastian", p)
    proyecto(p, "Cambio de plan propuesto", "patricia", "La administradora lo autoriza o lo rechaza.")

    print("3. Citas…")
    c = f.agendar("felipe", "sistema-inventario", "Quiero controlar los implementos y las ventas del gimnasio.")
    cita(c, "Pendiente sin equipo", "patricia", "Asignarla a un equipo.")
    c = f.agendar("carlos", "app-movil", "Necesito una aplicación para que mis vendedores tomen pedidos.")
    f.asignar(c, "andres")
    cita(c, "Pendiente con equipo", "andres", "Confirmarla.")
    c = f.agendar("laura", "app-movil", "Quiero una aplicación para que mis clientas reserven sus citas.")
    f.asignar(c, "maria")
    f.confirmar(c, "maria")
    cita(c, "Confirmada a futuro", "laura / maria", "Revisar el enlace o cancelarla.")
    c = f.agendar("felipe", "tienda-en-linea", "Quiero vender en línea la ropa deportiva del gimnasio.")
    f.asignar(c, "sebastian")
    f.confirmar(c, "sebastian")
    f.ocurrida(c)
    cita(c, "Confirmada y ya ocurrida", "sebastian", "Llenar el cuestionario.")
    c = f.atendida("carlos", "camila", "tienda-en-linea",
                   "Quiero vender en línea las herramientas de la ferretería.")
    cita(c, "Atendida sin proyecto", "patricia", "Crear el proyecto y asignarle un equipo.")
    c = f.agendar("natalia", "web-corporativa", "Quiero una página web para dar a conocer el café.")
    f.s["natalia"].pedir("PATCH", f"/citas/{c['citaId']}/cancelar",
                         {"motivo": "Ya no puedo asistir ese día por un viaje de trabajo."})
    cita(c, "Cancelada", "natalia", "Consultar el historial.")
    return citas, proyectos


def guia(base, correo, citas, proyectos):
    lineas = ["# Guía de revisión de CoreTech", "", f"Dirección: {base}", "",
              f"Datos cargados el {HOY}. La contraseña de las cuentas de prueba se entrega aparte.", "",
              "## Cuentas", "", "| Nombre corto | Persona | Rol | Correo |", "|---|---|---|---|"]
    roles = {"ADMINISTRADOR": "Administradora", "PRODUCT_OWNER": "Desarrollador (Product Owner)", "CLIENTE": "Cliente"}
    lineas += [f"| {k} | {n} | {roles[r]} | {correo(k)} |" for k, n, _, r, _ in PERSONAS]
    for titulo, filas in (("Citas", citas), ("Proyectos", proyectos)):
        lineas += ["", f"## {titulo}", "", "| Código | Escenario | Entrar como | Qué hacer |", "|---|---|---|---|"]
        lineas += [f"| {c} | {e} | {q} | {a} |" for c, e, q, a in filas]
    lineas += ["", "Los plazos corren desde la carga: una fase entregada se aprueba sola a los 3 días hábiles y un plan "
               "sin respuesta vence a los 10.", ""]
    destino = Path.home() / "guia-profesor.md"
    destino.write_text("\n".join(lineas), encoding="utf-8")
    return destino


def main():
    if len(sys.argv) != 2 or not re.fullmatch(r"[a-z0-9._-]+@[a-z0-9-]+(\.[a-z0-9-]+)+", sys.argv[1].lower()):
        fallar("uso: python3 scripts/datos_prueba.py tucorreo@gmail.com (sin «+»)")
    usuario, dominio = sys.argv[1].lower().split("@")

    def correo(clave):
        return f"{usuario}+{clave}@{dominio}"

    base = os.environ.get("CORETECH_URL")
    if not base:
        env = RAIZ / ".env"
        valores = dict(l.split("=", 1) for l in env.read_text(encoding="utf-8").splitlines()
                       if "=" in l and not l.startswith("#")) if env.exists() else {}
        base = valores.get("CORETECH_URL_PORTAL", "").strip()
    if not base:
        fallar("falta CORETECH_URL_PORTAL en .env")
    base = base.rstrip("/")

    if sql("SELECT count(*) FROM flyway_schema_history WHERE version = '17' AND success;") != "1":
        fallar("el sistema no está actualizado: ejecuta git pull y docker compose up -d --build")
    if sql(f"SELECT count(*) FROM usuarios WHERE lower(email) = {texto(correo('patricia'))};") != "0":
        fallar("los datos de prueba ya se cargaron (o quedaron a medias) con este correo; restaura el respaldo "
               "antes de repetir")

    clave = os.environ.get("CORETECH_CLAVE_PRUEBA")
    if not clave:
        clave = getpass.getpass("Contraseña para las cuentas de prueba: ")
        if clave != getpass.getpass("Repítela: "):
            fallar("las contraseñas no coinciden")
    if not (8 <= len(clave) <= 64 and re.search(r"[A-ZÁÉÍÓÚÑ]", clave) and re.search(r"\d", clave)
            and re.search(r"[^\w\s]", clave)):
        fallar("la contraseña necesita de 8 a 64 caracteres, con mayúscula, número y símbolo")

    print("1. Cuentas, equipos y festivos…")
    equipos = crear_cuentas(correo, clave)
    print("   Iniciando sesiones (puede tardar un minuto)…")
    sesiones = {p[0]: Sesion(base, correo(p[0]), clave) for p in PERSONAS}
    citas, proyectos = poblar(Flujo(sesiones, equipos))
    destino = guia(base, correo, citas, proyectos)
    print(f"\nListo: {len(citas)} citas y {len(proyectos)} proyectos de escenario. Guía del docente: {destino}")


if __name__ == "__main__":
    main()
