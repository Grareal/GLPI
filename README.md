# InventoryFront — Flutter + GLPI

App Flutter de gestión de resguardos de activos TI integrada con [GLPI](https://glpi-project.org/) vía REST API.

> Estado auditado (2026-08-16): la aplicación tiene implementación parcial y no debe considerarse lista para producción. La integración crítica read/write y recovery fue validada contra GLPI 11.0.8; atomicidad/idempotencia global/outbox siguen requiriendo BFF/plugin. Consulta [AUDITORIA_REQUISITOS.md](AUDITORIA_REQUISITOS.md), [ISSUES_FOUND.md](ISSUES_FOUND.md) y [PERFORMANCE_AUDIT.md](PERFORMANCE_AUDIT.md).

Fase 6 cierra con evidencia RF-15, RF-21 y RF-31; clasifica los 51 parciales de entrada y deja el contrato técnico —sin implementación— en [BFF_DESIGN.md](BFF_DESIGN.md). La regresión local aprobó 55 pruebas, analyze sin errores/warnings y build web release; las UAT ampliadas de perfil limitado/catálogos quedaron preparadas pero no ejecutadas sin secretos locales.

Fase 5 redujo la sincronización completa de una muestra baseline de 12.158 s a 5.067 / 5.601 / 8.498 s (min/mediana/max, tres UAT). El resguardo/PDF/firmas se guardan localmente antes de sincronizar, la pantalla de usuarios usa `/search/User` paginado y el splash ya no contiene espera fija.

La fase visual/UX consolida una identidad azul petróleo, Material 3, responsive, modo oscuro, estados accesibles y componentes compartidos sin cambiar la integración ni la lógica. Consulta [DESIGN_SYSTEM.md](DESIGN_SYSTEM.md) y las capturas automatizadas en `test/goldens/`.

## ¿Qué hace?

- Login con credenciales GLPI
- Ver y buscar activos de inventario (computadoras, monitores, impresoras, etc.)
- Crear **resguardos** de activos asignados a empleados
- Captura de **firma digital** en pantalla
- Generación de **PDF** del resguardo firmado
- Envío automático por **correo electrónico**
- Escaneo de **códigos QR** para seleccionar activos
- Modo **offline** con sincronización posterior
- Tema claro / oscuro

---

## Requisitos previos

- [Flutter SDK](https://docs.flutter.dev/get-started/install) 3.11+
- Android 6.0 / API 23 o posterior para almacenamiento seguro
- Un servidor **GLPI 11.0.8** con la Legacy REST API habilitada (versión UAT validada)
- (Opcional) XAMPP con MariaDB 10.6+ para correr GLPI localmente

---

## Configuración del servidor GLPI

### 1. Instalar GLPI localmente (con XAMPP)

1. Instala [XAMPP](https://www.apachefriends.org) y arranca Apache + MySQL
2. Instala [MariaDB 10.11 LTS](https://mariadb.org/download/) en puerto `3307`
3. Descarga GLPI desde [glpi-project.org](https://glpi-project.org/downloads/) y extrae en `C:\xampp\htdocs\glpi`
4. Configura Apache para servir GLPI desde `/public` agregando en `httpd-vhosts.conf`:

```apache
Listen 8081

<VirtualHost *:8081>
    DocumentRoot "C:/xampp/htdocs/glpi/public"
    ServerName localhost
    SetEnv OPENSSL_CONF "C:/xampp/apache/conf/openssl.cnf"

    <Directory "C:/xampp/htdocs/glpi/public">
        Options FollowSymLinks
        AllowOverride All
        Require all granted
        RewriteEngine On
        RewriteCond %{REQUEST_FILENAME} !-f
        RewriteRule ^(.*)$ index.php [QSA,L]
    </Directory>
</VirtualHost>
```

5. Activa estas extensiones en `php.ini`:
   ```
   extension=gd
   extension=intl
   extension=zip
   extension=openssl
   extension=sodium
   ```

6. Abre `http://localhost:8081` e instala GLPI conectándolo a MariaDB en `localhost:3307`

### 2. Configurar la API en GLPI

1. **Configuración → General → API**
2. Activa **"Enable Legacy REST API"**
3. Agrega un **cliente API** → copia el **App Token**
4. Ve a tu perfil → **Preferencias → Passwords and access keys** → copia el **User Token**

---

## Configurar la app

No edites el código para insertar tokens. Configura URL, App-Token y, si aplica, User-Token desde **Configuración → Servidor GLPI**. App/User Token y contraseña SMTP se guardan con `flutter_secure_storage` (Android Keystore/iOS Keychain); el Session-Token no se persiste.

En CI pueden usarse secretos del pipeline con `--dart-define=GLPI_BASE_URL=...`, `GLPI_APP_TOKEN=...` y `GLPI_USER_TOKEN=...`. No incluyas valores reales en scripts, logs o documentación.

### Catálogos al crear activos

Marca/fabricante, modelo, ubicación y estado usan selectores buscables. Al escribir un nombre inexistente, InventoryFront ofrece crearlo en GLPI y seleccionarlo. Antes del alta se vuelve a consultar el catálogo para evitar duplicados por caché desactualizada.

El perfil GLPI debe tener lectura y escritura sobre listas desplegables/catálogos, además de permiso para crear o modificar activos en la entidad activa. Un `HTTP 403` en `Location`, `State`, `Manufacturer` o `ComputerModel` es un problema de derechos del perfil: agregar un User-Token no amplía esos derechos.

---

## Cómo ejecutar

```bash
# 1. Instalar dependencias
flutter pub get

# 2. Correr en navegador (Chrome/Edge)
flutter run -d chrome

# 3. Correr en Windows Desktop
#    Requiere Visual Studio con workload "Desktop development with C++"
flutter run -d windows

# 4. Correr en Android
flutter run -d android
```

### Acceso

La aplicación no incluye usuarios, contraseñas ni tokens predeterminados. En la pantalla de login configura la URL HTTPS de GLPI y el App-Token; después inicia sesión con una cuenta existente de GLPI. También pueden inyectarse valores no secretos en CI y tokens mediante secretos del pipeline usando `--dart-define=GLPI_BASE_URL=...`, `GLPI_APP_TOKEN` y `GLPI_USER_TOKEN`.

No publiques valores reales en comandos, logs o documentación. Los tokens y credenciales que hayan existido en versiones anteriores deben rotarse.

---

## Estructura del proyecto

```
lib/
├── main.dart
├── models/          # Modelos de datos (GLPI + locales)
├── screens/         # Pantallas (prefijo glpi_ = integradas con API)
├── services/        # Servicios y repositorios GLPI
├── widgets/         # Componentes reutilizables
├── themes/          # ColorScheme, tema Material 3 y tokens visuales
└── routes/          # Navegación
assets/
└── fonts/           # Roboto local + licencia para PDF Unicode offline
test/goldens/        # Evidencia y regresión visual
```

---

## Configuración SMTP (envío de correos)

Configura host, puerto, usuario, contraseña y TLS desde Ajustes. Los defaults del repositorio están vacíos y la contraseña se guarda en almacenamiento seguro. Para retry, auditoría y envío exactamente una vez sigue siendo necesario mover el correo a un backend/outbox.

---

## Plataformas soportadas

| Plataforma | Estado |
|-----------|--------|
| Web (Chrome/Edge) | Build release aprobado; flujos externos no validados |
| Android | Build bloqueado por CA Java del entorno; cámara no validada |
| Windows Desktop | No validado; requiere VS C++ components |
| iOS / macOS | No validado; requiere macOS/Xcode y dispositivo para Keychain/cámara |
## API de colaboradores

La generación de resguardos usa esta arquitectura:

`InventoryFront -> GLPI -> ApiColaborador -> nómina`

Flutter no recibe la URL ni la llave de ApiColaborador. Usa su `Session-Token` para consultar el plugin incluido en [`glpi-plugin/colaboradores`](glpi-plugin/colaboradores/README.md). Instala y configura ese plugin en GLPI antes de abrir la pantalla de nuevo resguardo.

Consulta las equivalencias verificadas de razón social, plaza y clave en [EMPRESAS_COLABORADORES.md](EMPRESAS_COLABORADORES.md).
